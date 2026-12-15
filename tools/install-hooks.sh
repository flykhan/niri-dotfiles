#!/usr/bin/env bash
# 安装仓库里的 git 钩子（当前只有 pre-commit：脱敏闸门）
set -euo pipefail
repo=$(git rev-parse --show-toplevel)
hooks=$(git rev-parse --git-dir)/hooks
mkdir -p "$hooks"
for h in "$repo"/tools/hooks/*; do
  name=$(basename "$h")
  ln -sf "$h" "$hooks/$name"
  chmod +x "$h"
  echo "✓ 已链接 $name → $hooks/$name"
done
