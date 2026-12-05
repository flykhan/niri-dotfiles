#!/usr/bin/env bash
# 重新安装 inir-files 中文翻译（inir update 会覆盖运行时目录，跑这个恢复）
set -euo pipefail
DST="$HOME/.local/share/inir/files/current/share/inir-files/i18n"
install -m 644 "$(dirname "$0")/inir-files-zh_CN.json" "$DST/zh_CN.json"
echo "已安装: $DST/zh_CN.json"
