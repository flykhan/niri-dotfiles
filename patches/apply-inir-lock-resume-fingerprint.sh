#!/usr/bin/env bash
# 修 iNiR 锁屏"指纹入口永久消失"：唤醒后重新探测指纹
#
# 问题（2026-12-23 现场）：
#   LockContext.qml 的 fingerPam.onCompleted 把一次**瞬时**的 PAM_PERM_DENIED(6)
#   当成永久错误：disableFingerprint() 置 fingerprintUnavailable = true、
#   fingerprintsConfigured = false。只有 startFingerprintSession() 会复位这两个值，
#   而它只在 GlobalStates.screenLocked 从 false→true 时调用（Lock.qml 的
#   onScreenLockedChanged）。swayidle 在 after-resume 时通过 `inir lock focus`
#   调 Lock.qml 的 focus()，focus() 只调 lockContext.reset()（不复位
#   fingerprintUnavailable），于是锁屏期间一次抖动之后指纹按钮整场不再出现，
#   睡眠唤醒后也不会回来。
#
# 证据：23:56:24（锁屏后 31 秒，早于 00:56 挂起）出现
#   pam: error while authenticating: Permission denied
#   [LockContext] Fingerprint unavailable: PAM result 2
#   唤醒后（10:18:50）整个 boot 再没调用过 PAM helper，fprintd 也没被激活。
#
# 修法：focus() 里如果 fingerprintUnavailable 为真，先 startFingerprintSession()
#       重新探测，再走原来的 reset()。只改 Lock.qml，不动 LockContext.qml。
#
# `inir update` 会用上游 Lock.qml 覆盖，更新后重跑本脚本。幂等。
set -euo pipefail

root="${INIR_SHELL:-$HOME/.config/quickshell/inir}"
live="$root/modules/shared/lock/Lock.qml"
[ -f "$live" ] || { echo "找不到 $live"; exit 1; }

python3 - "$live" <<'PY'
import sys

path = sys.argv[1]
src = open(path, encoding="utf-8").read()

# 幂等标记：新插入的守卫注释，上游不会出现
marker = "// disable fingerprint for the whole session. Re-probe on resume so"
if marker in src:
    print("✓ Lock.qml 已修过（唤醒重探指纹补丁），跳过")
    raise SystemExit(0)

old = '''            Idle.notifyResumed();
            if (GlobalStates.screenLocked && !root.receding)
                lockContext.reset();
'''

new = '''            Idle.notifyResumed();
            // A transient PAM error during the lock/suspend transition can
            // disable fingerprint for the whole session. Re-probe on resume so
            // the fingerprint button comes back after the lid opens.
            if (GlobalStates.screenLocked && lockContext.fingerprintUnavailable)
                lockContext.startFingerprintSession();
            if (GlobalStates.screenLocked && !root.receding)
                lockContext.reset();
'''

hits = src.count(old)
if hits == 0:
    print("⚠ 没找到 focus() 里的原三行（上游可能改过 Lock.qml），未改动，请手工检查 " + path)
    raise SystemExit(0)
if hits > 1:
    print(f"⚠ focus() 的原三行出现了 {hits} 次，锚点不唯一，未改动，请手工检查 " + path)
    raise SystemExit(0)

open(path, "w", encoding="utf-8").write(src.replace(old, new))
print("✓ 已修 " + path + "：focus() 唤醒时重新探测指纹")
PY

echo "生效需要重启外壳：inir restart"