#!/usr/bin/env bash
# 恢复 inir-files 的中文：
#   1) 复制 640 条译文到 i18n/zh_CN.json
#   2) 把 zh_CN 加进 I18n.qml 的 supportedLocales（0.2.3 起上游只白名单了 es_419，
#      不在白名单里的语言文件即使存在也不会被加载 —— 这就是"更新后翻译没了"的原因）
# `inir update` 会整体覆盖运行时目录，更新后跑这个再重启 inir-files 即可。
set -euo pipefail
here=$(dirname "$0")
root="$HOME/.local/share/inir/files/current/share/inir-files"
[ -d "$root" ] || { echo "找不到 $root"; exit 1; }
install -m 644 "$here/inir-files-zh_CN.json" "$root/i18n/zh_CN.json"
echo "✓ 已安装译文: $root/i18n/zh_CN.json（$(python3 -c "import json,sys;print(len(json.load(open('$here/inir-files-zh_CN.json'))))") 条）"
python3 - "$root/services/I18n.qml" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
m = re.search(r'supportedLocales:\s*\[([^\]]*)\]', s)
if not m:
    print("⚠ 没找到 supportedLocales 行，请手动在 $p 里把 zh_CN 加进白名单"); sys.exit(0)
cur = [x.strip().strip('"\'') for x in m.group(1).split(",") if x.strip()]
if "zh_CN" in cur:
    print(f"✓ supportedLocales 已含 zh_CN: {cur}"); sys.exit(0)
cur += ["zh_CN", "zh"]
new = "supportedLocales: [" + ", ".join(f'"{c}"' for c in cur) + "]"
s2 = s[:m.start()] + new + s[m.end():]
open(p, "w", encoding="utf-8").write(s2)
print(f"✓ supportedLocales 已改为: {cur}")
PY
echo "重启文件管理器生效（关掉窗口再开，或：pkill -f 'inir-files/.*shell.qml'）"
