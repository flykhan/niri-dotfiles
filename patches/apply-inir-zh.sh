#!/usr/bin/env bash
# 给 iNiR 的中文翻译打补丁。
#
# `inir update` 会覆盖 ~/.config/quickshell/inir/translations/ 和
# ~/.local/share/inir/plugins/*/translations/，覆盖后重跑本脚本即可。
# 注意：插件的 zh_CN.json 优先级高于随包主目录，所以两边都要打。
#
# 2026-12-15 起按字典分文件（zh/*.json），不再是"一份 fixes 打所有文件"：
#   zh/shell.json   → ~/.config/quickshell/inir/translations/zh_CN.json
#   zh/ii.json      → ~/.local/share/inir/plugins/ii/translations/zh_CN.json      (Material 家族)
#   zh/iris.json    → …/plugins/iris/translations/zh_CN.json                      (iRiS 家族)
#   zh/waffle.json  → …/plugins/waffle/translations/zh_CN.json                    (Waffle 家族)
#   zh/nihil.json   → …/plugins/nihil/translations/zh_CN.json                     (NiHiL 家族)
# 旧的 inir-zh_CN.fixes.json（147 条）已并入 zh/shell.json，仅作存档保留。
#
# 幂等：只补差异，重复跑安全。
set -euo pipefail
here=$(dirname "$0")

python3 - "$here/zh" <<'PY'
import glob, json, os, sys

zhdir = sys.argv[1]
home = os.path.expanduser("~")

targets = {"shell": os.path.join(home, ".config/quickshell/inir/translations/zh_CN.json")}
for plug in ("ii", "iris", "waffle", "nihil"):
    targets[plug] = os.path.join(home, f".local/share/inir/plugins/{plug}/translations/zh_CN.json")

total = 0
for name, path in targets.items():
    fix_path = os.path.join(zhdir, f"{name}.json")
    if not os.path.exists(fix_path):
        continue
    fixes = json.load(open(fix_path, encoding="utf-8"))
    if not os.path.exists(path):
        print(f"⚠ 跳过（找不到目标）: {path}")
        continue
    zh = json.load(open(path, encoding="utf-8"))
    n = 0
    for k, v in fixes.items():
        if zh.get(k) != v:
            zh[k] = v
            n += 1
    if n:
        json.dump(zh, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    total += n
    rel = path.replace(home, "~")
    print(f"{rel}: 修正 {n} 条（字典 {len(zh)}，补丁 {len(fixes)}）")

print(f"合计修正 {total} 条")
PY

echo "重启壳生效: inir restart"