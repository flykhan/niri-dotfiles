#!/usr/bin/env bash
# iNiR 的小型 QML 修正：翻译键语义冲突之类，改代码比改字典干净。
#
# 1. FilePickerSheet 的"上一级"用 Translation.tr("Up")，与网络模块的"Up"（上传速率）撞键 → 改 "Go up"。
# 2. iRiS ledger 仪表盘的运行时长格写成 Figure{value:"1d"; label:"Up"}：
#    标签取到 Up（上行/向上都不对），单位还是英文 d → 改按天/时/分取值、单位走字典。
# 3. Translation.tr("Free") 被四处不同含义共用（AI 免费模型、吉祥物空闲、小组件自由摆放、
#    锁屏绑定"未绑定"），字典只能给一个值 → 除 AI 的"免费"外，其余各用专用键。
#
# `inir update` 会覆盖 modules/ 与插件目录，更新后重跑本脚本。幂等。
set -euo pipefail

root="${INIR_SHELL:-$HOME/.config/quickshell/inir}"
plugins="${INIR_PLUGINS:-$HOME/.local/share/inir/plugins}"

python3 - "$root" "$plugins" <<'PY'
import os
import sys

root, plugins = sys.argv[1], sys.argv[2]

# (说明, 文件, 原串, 新串)
edits = [
    # 1. 文件选择器的"上一级"
    ("FilePickerSheet: Up → Go up",
     f"{root}/modules/common/widgets/FilePickerSheet.qml",
     'tip: Translation.tr("Up")',
     'tip: Translation.tr("Go up")'),

    # 2. iRiS ledger 仪表盘的运行时长格
    ("ledger: Up → Uptime（单位本地化）",
     f"{plugins}/iris/bar/island/designs/ledger/Desktop.qml",
     'Figure { value: String(DateTime.uptime).split(",")[0]; unit: ""; label: "Up" }',
     '''Figure {
                // Uptime, not "Up": the key "Up" belongs to the network rates, and
                // the raw uptime string carries English units ("1d").
                readonly property var upReading: {
                    const s = String(DateTime.uptime);
                    const d = s.match(/(\\d+)d/);
                    const h = s.match(/(\\d+)h/);
                    if (d)
                        return { value: d[1], unit: Translation.tr("d") };
                    if (h)
                        return { value: h[1], unit: Translation.tr("h") };
                    return { value: String((s.match(/(\\d+)m/) ?? [null, "0"])[1]), unit: Translation.tr("min") };
                }
                value: upReading.value
                unit: upReading.unit
                label: Translation.tr("Uptime")
            }'''),

    # 3a. 吉祥物：坐姿 / 自由（不是"免费"）
    ("MascotWidget: Free → Idle",
     f"{root}/modules/shared/background/widgets/mascot/MascotWidget.qml",
     ': Translation.tr("Free") }',
     ': Translation.tr("Idle") }'),

    # 3b. 小组件摆放策略：自由摆放 / 最安静 / 最热闹
    ("WidgetPlacementControls: Free → Free placement",
     f"{root}/modules/shared/background/widgets/WidgetPlacementControls.qml",
     'label: Translation.tr("Free") }',
     'label: Translation.tr("Free placement") }'),

    # 3c. 小组件锁定：未锁定 / 已锁定
    ("DesktopWidgetsConfig: Free → Unlocked",
     f"{plugins}/ii/settings/DesktopWidgetsConfig.qml",
     'displayName: Translation.tr("Free"), icon: "lock_open", value: "false"',
     'displayName: Translation.tr("Unlocked"), icon: "lock_open", value: "false"'),

    # 3d. 快捷键检查器：未绑定（这才是用户看到的那一处）
    ("IrisBindInspector: Free → Unbound",
     f"{plugins}/iris/settings/IrisBindInspector.qml",
     ': Translation.tr("Free")',
     ': Translation.tr("Unbound")'),
]

for label, path, old, new in edits:
    if not os.path.exists(path):
        print(f"⚠ 跳过 {label}（找不到 {path}）")
        continue
    s = open(path, encoding="utf-8").read()
    if new in s:
        print(f"✓ {label} 已改过")
        continue
    if old not in s:
        print(f"⚠ 跳过 {label}（上游可能改过，没找到原串）")
        continue
    open(path, "w", encoding="utf-8").write(s.replace(old, new, 1))
    print(f"✓ {label}")
PY

echo "重启壳生效: inir restart"