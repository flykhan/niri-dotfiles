#!/usr/bin/env python3
"""重新签 `.inir-manifest` 里被本地补丁改过的文件哈希。

`inir doctor` 的 "Quickshell/Qt ABI → Runtime integrity" 一项，是拿
`~/.config/quickshell/inir/.inir-manifest` 里每个文件的 sha256 去核对实际内容。
我们在壳里打了补丁（LockContext.qml、FilePickerSheet.qml …），这一项就会报
"active files do not match their verified installation receipt"。

本脚本只把**确实存在且哈希不符**的条目的哈希改写为当前值，其余条目、注释、
生成时间、commit 行一律保留不动。

用法：
    ./reseal-manifest.py                       # 自动修掉所有不一致的条目
    ./reseal-manifest.py --dry-run             # 只报告
    ./reseal-manifest.py modules/shared/lock/LockContext.qml ...   # 只修指定文件
"""
import hashlib
import os
import sys

ROOT = os.environ.get("INIR_SHELL", os.path.expanduser("~/.config/quickshell/inir"))
MANIFEST = os.path.join(ROOT, ".inir-manifest")

args = [a for a in sys.argv[1:]]
dry = "--dry-run" in args
targets = {a for a in args if not a.startswith("-")}

if not os.path.exists(MANIFEST):
    sys.exit(f"找不到 {MANIFEST}")

lines = open(MANIFEST, encoding="utf-8").read().split("\n")
changed = []

current = None
for i, line in enumerate(lines):
    if not line or line.startswith("#"):
        continue
    if ":" not in line:
        continue
    path, _, sha = line.rpartition(":")
    if not sha:                      # 形如 "path:" 的占位行（无哈希）保持原样
        continue
    if path.endswith("/") or path.startswith(" "):
        continue
    if targets and path not in targets:
        continue
    full = os.path.join(ROOT, path)
    if not os.path.exists(full):
        continue
    actual = hashlib.sha256(open(full, "rb").read()).hexdigest()
    if actual != sha:
        changed.append((path, sha[:12], actual[:12]))
        lines[i] = f"{path}:{actual}"

if not changed:
    print("✓ 清单已是一致的，无需重签")
    sys.exit(0)

for path, old, new in changed:
    print(f"{'（dry-run）' if dry else ''}{path}: {old} → {new}")

if dry:
    sys.exit(0)

open(MANIFEST, "w", encoding="utf-8").write("\n".join(lines))
print(f"✓ 已重签 {len(changed)} 条（{MANIFEST}）")