#!/usr/bin/env python3
"""把 files/ 镜像里的个人信息换成占位符，供公开仓库与换机恢复使用。

替换规则（只处理文本文件）：
    /home/<某人>        →  __HOME__
    <user>@<hostname>   →  __USER__@__HOST__

restore.sh 在把文件写回 $HOME 之前会把占位符展开成当前机器/用户的值，
所以仓库里不出现真实用户名，恢复到哪里都自动匹配。

sync-in.sh 末尾会自动调用本脚本（在 sanitize.py 之前/之后都可以，两者互不干扰）。
"""
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join(REPO, "files")
DOCS = os.path.join(REPO, "docs")

HOME_RE = re.compile(r"/home/[A-Za-z0-9._-]+")
USERHOST_RE = re.compile(r"\b[A-Za-z0-9._-]+@[A-Za-z0-9][A-Za-z0-9.-]*\b")
# 这些"user@host"不是个人信息，别动
SKIP_USERHOST = ("users.noreply.github.com", "example.com", "example.org", "noreply")

check_only = "--check" in sys.argv
changed = []


def is_text(path):
    with open(path, "rb") as fh:
        chunk = fh.read(4096)
    return b"\0" not in chunk


def scrub_docs(text, user, hostname):
    """docs/ 里的真实用户名/家目录换成 $HOME / $USER，作为文档更好读。"""
    text = HOME_RE.sub("$HOME", text)
    text = re.sub(r"\b" + re.escape(user) + r"\b", "$USER", text)
    text = re.sub(r"\b" + re.escape(user) + r"@" + re.escape(hostname) + r"\b",
                  "$USER@$HOSTNAME", text, flags=re.IGNORECASE)
    return text


def scrub(text, hostname):
    text = HOME_RE.sub("__HOME__", text)

    def repl(m):
        s = m.group(0)
        if any(s.endswith(skip) for skip in SKIP_USERHOST):
            return s
        # 只认 "<user>@<本机名>" 这一种，避免误伤邮箱
        if s.split("@", 1)[1].split(".")[0].lower() == hostname.lower():
            return "__USER__@__HOST__"
        return s

    return USERHOST_RE.sub(repl, text)


def main():
    if not os.path.isdir(TARGET):
        print(f"⚠ 没有 {TARGET}")
        return 0
    hostname = os.uname().nodename.split(".")[0]
    user = os.environ.get("USER") or os.getlogin()
    for root, _dirs, names in os.walk(TARGET):
        for name in names:
            path = os.path.join(root, name)
            if not is_text(path):
                continue
            try:
                text = open(path, encoding="utf-8").read()
            except UnicodeDecodeError:
                continue
            new = scrub(text, hostname)
            if new != text:
                rel = os.path.relpath(path, REPO)
                changed.append(rel)
                if not check_only:
                    open(path, "w", encoding="utf-8").write(new)

    if os.path.isdir(DOCS):
        for name in sorted(os.listdir(DOCS)):
            path = os.path.join(DOCS, name)
            if not os.path.isfile(path) or not is_text(path):
                continue
            try:
                text = open(path, encoding="utf-8").read()
            except UnicodeDecodeError:
                continue
            new = scrub_docs(text, user, hostname)
            if new != text:
                changed.append(os.path.relpath(path, REPO))
                if not check_only:
                    open(path, "w", encoding="utf-8").write(new)

    if not changed:
        print("✓ 镜像与文档里都没有需要替换的本机路径")
        return 0
    for rel in changed:
        print(f"{'（check）' if check_only else ''}替换 {rel}")
    print(f"{'发现' if check_only else '✓ 已替换'} {len(changed)} 个文件")
    return 1 if check_only else 0


sys.exit(main())