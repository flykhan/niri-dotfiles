#!/usr/bin/env bash
# save.sh —— 一键存档：同步 $HOME 配置到仓库 → 有变化就提交并推送
# 用法:
#   ./tools/save.sh                    # 自动生成提交信息（含时间戳）
#   ./tools/save.sh "调了顶栏时钟"      # 用你自己的说明
#   ./tools/save.sh --no-push          # 只提交，不推
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"

PUSH=1
MSG=""
for arg in "$@"; do
  case "$arg" in
    --no-push) PUSH=0 ;;
    *)         MSG="$arg" ;;
  esac
done

echo "▸ 同步 $HOME 配置进仓库…"
./tools/sync-in.sh

if [ -z "$(git status --porcelain)" ]; then
  echo "✓ 没有变化，跳过提交"
  exit 0
fi

if [ -z "$MSG" ]; then
  MSG="snapshot: $(date '+%Y-%m-%d %H:%M')（自动存档）"
fi

echo "▸ 变更文件："
git status --porcelain | sed 's/^/    /'

git add -A
git commit -q -m "$MSG"
echo "✓ 已提交：$(git log -1 --pretty='%h %s')"

if [ "$PUSH" = 1 ]; then
  if git remote get-url origin >/dev/null 2>&1; then
    echo "▸ 推送到 origin…"
    git push -q && echo "✓ 已推送"
  else
    echo "! 没有 origin 远端，只做了本地提交"
  fi
fi