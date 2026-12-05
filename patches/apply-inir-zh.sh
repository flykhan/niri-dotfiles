#!/usr/bin/env bash
# 给 iNiR 的中文翻译打补丁（`inir update` 会覆盖 translations/zh_CN.json，覆盖后重跑本脚本）
set -euo pipefail
here=$(dirname "$0")
target="$HOME/.config/quickshell/inir/translations/zh_CN.json"
[ -f "$target" ] || { echo "找不到 $target"; exit 1; }
python3 - "$here/inir-zh_CN.fixes.json" "$target" <<'PY'
import json,sys
fixes=json.load(open(sys.argv[1])); p=sys.argv[2]
zh=json.load(open(p)); n=0
for k,v in fixes.items():
    if zh.get(k)!=v: zh[k]=v; n+=1
json.dump(zh,open(p,"w"),ensure_ascii=False,indent=2)
print(f"已修正 {n} 条（共 {len(zh)} 条）")
PY
echo "重启壳生效: inir stop && inir start"
