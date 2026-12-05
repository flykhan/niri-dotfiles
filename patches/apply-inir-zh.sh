#!/usr/bin/env bash
# 给 iNiR 的中文翻译打补丁。
# `inir update` 会覆盖 ~/.config/quickshell/inir/translations/ 与 ~/.local/share/inir/plugins/*/translations/，
# 覆盖后重跑本脚本即可。注意：插件的 zh_CN.json 优先级高于随包主目录，所以两边都要打。
set -euo pipefail
here=$(dirname "$0")
python3 - "$here/inir-zh_CN.fixes.json" <<'PY'
import json, sys, glob
fixes = json.load(open(sys.argv[1]))
files = ["__HOME__/.config/quickshell/inir/translations/zh_CN.json"] if False else []
import os
sh = os.path.expanduser("~/.config/quickshell/inir/translations/zh_CN.json")
targets = [sh] + sorted(glob.glob(os.path.expanduser("~/.local/share/inir/plugins/*/translations/zh_CN.json")))
total = 0
for p in targets:
    try: zh = json.load(open(p))
    except FileNotFoundError: continue
    n = 0
    for k, v in fixes.items():
        if zh.get(k) != v:
            zh[k] = v; n += 1
    if n:
        json.dump(zh, open(p, "w"), ensure_ascii=False, indent=1)
    total += n
    print(f"{p.replace(os.path.expanduser('~'), '~')}: 修正 {n} 条（共 {len(zh)}）")
print(f"合计修正 {total} 条")
PY
echo "重启壳生效: inir restart"
