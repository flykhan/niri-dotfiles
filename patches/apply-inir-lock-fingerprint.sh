#!/usr/bin/env bash
# 给 iNiR 锁屏加"指纹探测重试"
#
# 问题：fprintd 是 D-Bus 激活的，开机时服务/传感器常常还没就绪，上游只探测一次
#       （inir __has-command fprintd-list + fprintd-list），一次失败就把
#       fingerprintsConfigured 置为 false，整场会话锁屏都不再显示指纹按钮。
#       结果就是第一次锁屏只有密码、过一会儿重启壳才恢复。
#
# 修法：探测失败/无结果时每 2 秒重试，最多 20 次（约 40 秒）；只有重试耗尽
#       才认定"没有指纹"，避免误判。
#
# `inir update` 会用上游版本覆盖 modules/shared/lock/LockContext.qml，更新后重跑本脚本。
# 幂等：已经打过（文件里有 fingerprintProbeAvailable）就跳过。
set -euo pipefail

live="${INIR_LOCK_CONTEXT:-$HOME/.config/quickshell/inir/modules/shared/lock/LockContext.qml}"
[ -f "$live" ] || { echo "找不到 $live"; exit 1; }

python3 - "$live" <<'PY'
import sys

path = sys.argv[1]
src = open(path, encoding="utf-8").read()

if "fingerprintProbeAvailable" in src:
    print("✓ 已经打过指纹重试补丁，跳过")
    raise SystemExit(0)

head_anchor = '''    Process {
        running: true
        command: [Directories.inir, "__has-command", "fprintd-list"]
        onExited: code => { if (code === 0) fingerprintCheckProc.running = true }
    }'''

tail_anchor = '''        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                // fprintd not installed or no fingerprints configured
                root.fingerprintsConfigured = false;
            }
        }
    }
'''

start = src.find(head_anchor)
if start < 0:
    sys.exit("✗ 找不到上游的探测块（上游可能又改过结构），请手动检查 " + path)
end = src.find(tail_anchor, start)
if end < 0:
    sys.exit("✗ 找不到上游探测块的结尾，请手动检查 " + path)
end += len(tail_anchor)

replacement = '''    // fprintd is D-Bus activated, and at boot the sensor or its service is
    // often not ready yet. A single failed probe used to hide the fingerprint
    // button for the whole session, so probe again every couple of seconds
    // until one answers — bounded, so a machine without fingerprints settles.
    property bool fingerprintProbeAvailable: false
    property int fingerprintCheckTries: 0
    readonly property int fingerprintCheckMaxTries: 20

    Process {
        running: true
        command: [Directories.inir, "__has-command", "fprintd-list"]
        onExited: code => {
            if (code !== 0)
                return;
            root.fingerprintProbeAvailable = true;
            root.probeFingerprints();
        }
    }

    Timer {
        id: fingerprintProbeTimer
        interval: 2000
        repeat: true
        running: root.fingerprintProbeAvailable && !root.fingerprintsConfigured
            && root.fingerprintCheckTries < root.fingerprintCheckMaxTries
        onTriggered: root.probeFingerprints()
    }

    function probeFingerprints() {
        if (!root.fingerprintProbeAvailable || fingerprintCheckProc.running || root.fingerprintsConfigured)
            return;
        if (root.fingerprintCheckTries >= root.fingerprintCheckMaxTries)
            return;
        root.fingerprintCheckTries += 1;
        fingerprintCheckProc.running = true;
    }

    Process {
        id: fingerprintCheckProc
        running: false
        command: ["fprintd-list", SystemInfo.username]
        stdout: StdioCollector {
            id: fingerprintOutputCollector
            onStreamFinished: {
                // fprintd's enrolled-print rows are stable machine-readable finger
                // identifiers; do not depend on the localized heading text.
                root.fingerprintsConfigured = /(^|\\n)\\s*-\\s+#\\d+:/.test(fingerprintOutputCollector.text);
                if (root.fingerprintsConfigured && GlobalStates.screenLocked)
                    Qt.callLater(root.tryFingerUnlock);
            }
        }
        onExited: (exitCode, exitStatus) => {
            // Only conclude "no fingerprints" once the retries are spent: a
            // transient D-Bus activation failure must not hide the button.
            if (exitCode !== 0 && root.fingerprintCheckTries >= root.fingerprintCheckMaxTries)
                root.fingerprintsConfigured = false;
        }
    }
'''

open(path, "w", encoding="utf-8").write(src[:start] + replacement + src[end:])
print("✓ 指纹重试补丁已写入 " + path)
PY

echo "重启壳生效: inir restart"