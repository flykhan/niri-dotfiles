#!/usr/bin/env bash
# restore.sh —— 把仓库里的 files/ 恢复回 $HOME
# 用法:
#   ./tools/restore.sh                      # 全部恢复（先备份现有配置）
#   ./tools/restore.sh --only .config/niri  # 只恢复某一项（可重复）
#   ./tools/restore.sh --dry-run            # 只打印会做什么
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO/files"
HOME_DIR="${HOME}"
STAMP="$(date '+%Y%m%d-%H%M%S')"
BACKUP="$HOME_DIR/backups/dotfiles-restore-$STAMP"

DRY=0
ONLY=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1 ;;
    --only)    shift; ONLY+=("$1") ;;
    *)         echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

targets=()
if [ ${#ONLY[@]} -gt 0 ]; then
  for o in "${ONLY[@]}"; do
    [ -e "$SRC/$o" ] || { echo "! 仓库里没有 $o" >&2; exit 1; }
    targets+=("$o")
  done
else
  while IFS= read -r -d '' f; do
    rel="${f#$SRC/}"
    # 只取最上层的路径（目录整体恢复，文件单独恢复）
    case "$rel" in
      .config/niri/*)               top=".config/niri" ;;
      .config/*/*)                  top="${rel%/*}" ;;
      .local/bin/*)                 top=".local/bin/${rel##*/}" ;;
      .local/share/applications/*)  top=".local/share/applications/${rel##*/}" ;;
      *)                            top="$rel" ;;
    esac
    targets+=("$top")
  done < <(find "$SRC" -mindepth 1 -print0 | sort -zu)
fi
# 去重
mapfile -t targets < <(printf '%s\n' "${targets[@]}" | awk '!seen[$0]++')

echo "▸ 将恢复 ${#targets[@]} 项："
printf '    %s\n' "${targets[@]}"

if [ "$DRY" = 1 ]; then
  echo "（--dry-run，未改动任何文件）"
  exit 0
fi

mkdir -p "$BACKUP"
for t in "${targets[@]}"; do
  src="$SRC/$t"; dst="$HOME_DIR/$t"
  [ -e "$src" ] || { echo "  ! 仓库缺 $t"; continue; }
  if [ -e "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "$t")"
    cp -a "$dst" "$BACKUP/$t"
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -d "$src" ]; then
    rsync -a --delete "$src/" "$dst/"
  else
    cp -a "$src" "$dst"
  fi
  printf '  ✓ %s\n' "$t"
done

echo
echo "✓ 恢复完成。恢复前的原文件已存到: $BACKUP"
cat <<'EOS'

建议接着执行：
  niri validate -c ~/.config/niri/config.kdl
  systemctl --user daemon-reload
  systemctl --user restart bing-wallpaper.timer
  inir restart          # 或 inir stop && inir start
EOS