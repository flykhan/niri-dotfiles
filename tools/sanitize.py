#!/usr/bin/env python3
"""把 files/ 镜像里的敏感值涂掉，供公开仓库使用。

sync-in.sh 末尾会调用本脚本，所以每次存档都不会把热点密码之类的值重新提交上去。

规则（刻意保守，只动"键名本身就是一个凭据字段"的字符串值）：
  - 键名（最后一段，忽略大小写）属于 SECRET_KEYS 之一
  - 值是字符串、非空
  - 值不像 URL、不像说明文字（跳过 *key_get_link / *key_get_description 这类）
满足就替换为 "REDACTED"，并在旁边不留原文。

用法：
    tools/sanitize.py            # 就地涂掉
    tools/sanitize.py --check    # 只检查，有残留则退出码 1
"""
import json
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join(REPO, "files", ".config", "inir", "config.json")

# 这些键名（最后一段）里如果出现非空字符串，就当作凭据涂掉
SECRET_KEYS = {"password", "passwd", "psk", "secret", "apiKey", "api_key", "token", "authToken"}
# 这些后缀的键名虽然含 "key"，但内容不是凭据
SAFE_SUFFIXES = ("_link", "_description", "_id", "requires_key", "_get_link", "_get_description")

# 额外的定点脱敏：具体的位置信息（键名不像凭据，但会暴露住址所在城区）
EXTRA_PATHS = {"weather.city"}

check_only = "--check" in sys.argv


def redact(node, path=""):
    hits = []
    if isinstance(node, dict):
        for k, v in node.items():
            kl = str(k)
            full = f"{path}.{kl}" if path else kl
            low = kl.lower()
            if (
                (low in {s.lower() for s in SECRET_KEYS} or full in EXTRA_PATHS)
                and not low.endswith(SAFE_SUFFIXES)
                and isinstance(v, str)
                and v.strip()
                and not v.startswith(("http://", "https://"))
            ):
                hits.append((full, v))
                if not check_only:
                    node[k] = ""
                continue
            hits += redact(v, full)
    elif isinstance(node, list):
        for i, v in enumerate(node):
            hits += redact(v, f"{path}[{i}]")
    return hits


def main():
    if not os.path.exists(TARGET):
        print(f"⚠ 没有 {TARGET}，跳过")
        return 0
    data = json.load(open(TARGET, encoding="utf-8"))
    hits = redact(data)
    if not hits:
        print("✓ 没有需要脱敏的值")
        return 0
    for path, value in hits:
        shown = re.sub(r".", "*", value) if len(value) > 4 else "***"
        print(f"{'（check）' if check_only else ''}脱敏 {path} = {shown}")
    if check_only:
        return 1
    with open(TARGET, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=4)
        fh.write("\n")
    print(f"✓ 已脱敏 {len(hits)} 处（{os.path.relpath(TARGET, REPO)}）")
    return 0


sys.exit(main())