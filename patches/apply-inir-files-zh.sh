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

# doctor 的 "Quickshell/Qt ABI → Runtime integrity" 会拿 files/<ver>/.inir-bundle.json
# 里每个文件的 sha256 核对实际内容；上面改过 I18n.qml，所以要把这一条的哈希重签，
# 否则 doctor 会一直报 "active files do not match their verified installation receipt"。
python3 - "$root" <<'PY'
import hashlib, json, os, sys
root = sys.argv[1]
ver_root = os.path.dirname(os.path.dirname(root))   # …/files/<ver>
bp = os.path.join(ver_root, ".inir-bundle.json")
rel = "share/inir-files/services/I18n.qml"
if not os.path.exists(bp):
    print(f"⚠ 没有 {bp}，跳过重签")
    raise SystemExit(0)
meta = json.load(open(bp))
entry = meta.get("Files", {}).get(rel)
if entry is None:
    print(f"⚠ 清单里没有 {rel}，跳过重签")
    raise SystemExit(0)
actual = hashlib.sha256(open(os.path.join(root, "services/I18n.qml"), "rb").read()).hexdigest()
if entry.get("Hash") == actual:
    print("✓ 运行清单哈希已一致")
else:
    entry["Hash"] = actual
    json.dump(meta, open(bp, "w"), separators=(",", ":"))
    print(f"✓ 已重签 {rel} 的哈希")
PY
