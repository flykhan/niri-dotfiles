#!/usr/bin/env bash
# sync-in.sh —— 把 $HOME 里的配置同步进本仓库的 files/ 镜像
# 只处理白名单里的路径，不会误抓缓存/运行时数据。
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$REPO/files"
HOME_DIR="${HOME}"

# 白名单：相对 $HOME 的文件或目录
PATHS=(
  .config/niri
  .config/inir/config.json
  .config/kitty/kitty.conf
  .config/fuzzel/fuzzel.ini
  .config/xdg-desktop-portal/portals.conf
  .config/environment.d/cursor.conf
  .config/gtk-3.0/settings.ini
  .config/gtk-4.0/settings.ini
  .config/systemd/user/inir.service
  .config/systemd/user/bing-wallpaper.service
  .config/systemd/user/bing-wallpaper.timer
  .local/bin/bing-wallpaper.sh
  .local/bin/bing-wallpaper-daily.sh
  .local/share/applications/bing-daily-toggle.desktop
  .local/share/applications/dsh-desktop.desktop
  .local/share/applications/google-chrome.desktop
  .local/share/applications/inir-files.desktop
  .local/share/applications/inir-settings.desktop
)

missing=0
for p in "${PATHS[@]}"; do
  src="$HOME_DIR/$p"
  if [ ! -e "$src" ]; then
    printf '  ! 跳过（不存在）: %s\n' "$p"
    missing=$((missing + 1))
    continue
  fi
  mkdir -p "$DEST/$(dirname "$p")"
  if [ -d "$src" ]; then
    rsync -a --delete --exclude '*.bak*' "$src/" "$DEST/$p/"
  else
    cp -a "$src" "$DEST/$p"
  fi
done

# 文档：把工作区的交接文档与升级速查表一起纳入版本控制
mkdir -p "$REPO/docs"
# 交接文档的"线上正本"是 ~/.config/inir/README-本地改动.md（工作区那份早已不存在，别再指向它）
for pair in "$HOME_DIR/.config/inir/README-本地改动.md:handover.md" \
            "$HOME_DIR/backups/UPGRADE-44-to-45.md:UPGRADE-44-to-45.md"; do
  src="${pair%%:*}"; dst="${pair##*:}"
  [ -f "$src" ] && cp -a "$src" "$REPO/docs/$dst"
done

# GNOME 应用抽屉分类（dconf 导出），niri 下用不到，但换个会话还要用
if command -v dconf >/dev/null 2>&1; then
  mkdir -p "$REPO/gnome"
  dconf dump /org/gnome/desktop/app-folders/ > "$REPO/gnome/app-folders.conf"
  dconf read /org/gnome/shell/app-picker-layout > "$REPO/gnome/app-picker-layout.txt"
  gsettings get org.gnome.desktop.interface color-scheme > "$REPO/gnome/gsettings-snapshot.txt"
  gsettings get org.gnome.desktop.interface gtk-theme        >> "$REPO/gnome/gsettings-snapshot.txt"
  gsettings get org.gnome.desktop.interface icon-theme       >> "$REPO/gnome/gsettings-snapshot.txt"
  gsettings get org.gnome.desktop.interface text-scaling-factor >> "$REPO/gnome/gsettings-snapshot.txt"
  gsettings get org.gnome.desktop.interface font-name        >> "$REPO/gnome/gsettings-snapshot.txt"
fi

# 换成 __HOME__ / __USER__@__HOST__ 占位符（仓库公开，且换机恢复要能自动匹配）
"$REPO/tools/scrub-home.py"

# 仓库是公开的：同步完立刻把凭据字段涂掉（hotspot.password 等）
"$REPO/tools/sanitize.py"

printf '✓ 已同步 %d 项到 %s\n' "${#PATHS[@]}" "$DEST"
[ "$missing" -gt 0 ] && printf '  （%d 项在本机不存在，已跳过）\n' "$missing"
exit 0