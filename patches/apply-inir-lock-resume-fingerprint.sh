#!/usr/bin/env bash
# 修 iNiR 锁屏"指纹入口永久消失"（两处）
#
# 根因（2026-12-23 现场 + 2026-12-24 复现）：
#   /etc/pam.d/inir-fprintd 里 pam_fprintd.so 没传 timeout=，默认 30 秒。
#   锁屏后 30 秒内没按传感器 → pam_authenticate() 返回 6 = PAM_PERM_DENIED
#   （实测：helper 打印 "Verification timed out" 后 30.0 秒返回 X4）。
#   qs-rs 把它映射成 PamResult.Error(2)，iNiR 的 fingerPam.onCompleted 直接把
#   Error 当永久失败 → disableFingerprint() 置 fingerprintUnavailable = true。
#   只有 startFingerprintSession() 会复位，而它只在 screenLocked false→true
#   边沿调用；锁屏横跨整段睡眠，边沿从未出现 → 指纹整场消失，唤醒也不回来。
#
# 修法：
#   1) LockContext.qml：PamResult.Error 不再立即永久禁用，改为计入
#      fingerprintFailures（6 次才禁用），让 30 秒超时变成可重试。
#   2) Lock.qml：focus()（after-resume）里如果 fingerprintUnavailable 为真，
#      先 startFingerprintSession() 重新探测，再走原来的 reset()。
#
# `inir update` 会覆盖 modules/，更新后重跑本脚本。幂等。
set -euo pipefail

root="${INIR_SHELL:-$HOME/.config/quickshell/inir}"
lock_ctx="$root/modules/shared/lock/LockContext.qml"
lock_qml="$root/modules/shared/lock/Lock.qml"

for f in "$lock_ctx" "$lock_qml"; do
    [ -f "$f" ] || { echo "找不到 $f"; exit 1; }
done

python3 - "$lock_ctx" "$lock_qml" <<'PY'
import sys

ctx_path, qml_path = sys.argv[1], sys.argv[2]

# ---------- 1) LockContext.qml：Error 改为可重试 ----------
ctx = open(ctx_path, encoding="utf-8").read()
ctx_marker = "// pam_fprintd returns PAM_PERM_DENIED when its 30 s timeout fires"
ctx_old = "            } else if (result === PamResult.Error || result === PamResult.MaxTries || ++root.fingerprintFailures >= 3) {"
ctx_new = """            // pam_fprintd returns PAM_PERM_DENIED when its 30 s timeout fires;
            // that is a retryable timeout, not a permanent failure.
            } else if (result === PamResult.MaxTries || ++root.fingerprintFailures > 5) {"""

if ctx_marker in ctx:
    print("✓ LockContext.qml 已修过（30 秒超时可重试），跳过")
elif ctx.count(ctx_old) == 1:
    open(ctx_path, "w", encoding="utf-8").write(ctx.replace(ctx_old, ctx_new, 1))
    print("✓ 已修 " + ctx_path + "：PamResult.Error 改为可重试")
else:
    print("⚠ LockContext.qml 锚点不唯一/不存在，未改动，请手工检查")

# ---------- 2) Lock.qml：唤醒时重新探测 ----------
qml = open(qml_path, encoding="utf-8").read()
qml_marker = "// disable fingerprint for the whole session. Re-probe on resume so"
qml_old = '''            Idle.notifyResumed();
            if (GlobalStates.screenLocked && !root.receding)
                lockContext.reset();
'''
qml_new = '''            Idle.notifyResumed();
            // A transient PAM error during the lock/suspend transition can
            // disable fingerprint for the whole session. Re-probe on resume so
            // the fingerprint button comes back after the lid opens.
            if (GlobalStates.screenLocked && lockContext.fingerprintUnavailable)
                lockContext.startFingerprintSession();
            if (GlobalStates.screenLocked && !root.receding)
                lockContext.reset();
'''

if qml_marker in qml:
    print("✓ Lock.qml 已修过（唤醒重探指纹），跳过")
elif qml.count(qml_old) == 1:
    open(qml_path, "w", encoding="utf-8").write(qml.replace(qml_old, qml_new, 1))
    print("✓ 已修 " + qml_path + "：focus() 唤醒时重新探测指纹")
else:
    print("⚠ Lock.qml 锚点不唯一/不存在，未改动，请手工检查")
PY

echo "生效需要重启外壳：inir restart"