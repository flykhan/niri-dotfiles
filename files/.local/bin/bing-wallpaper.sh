#!/usr/bin/env bash
# 必应每日壁纸（Bing daily wallpaper）
# 抓取 https://www.bing.com/HPImageArchive.aspx 当天那张图（UHD 优先），
# 存到 ~/Pictures/Wallpapers/bing/，然后交给 iNiR 的 switchwall.sh 应用
# （会自动重新生成主题配色）；iNiR 没在跑时退回 awww / swaybg。
#
# 用法:
#   bing-wallpaper.sh              # 抓今天的并应用
#   bing-wallpaper.sh --no-apply   # 只下载，不换壁纸
#   bing-wallpaper.sh --idx 1      # 抓昨天的（0=今天, 1..7=往前）
set -euo pipefail

DIR="${BING_WALLPAPER_DIR:-$HOME/Pictures/Wallpapers/bing}"
KEEP="${BING_WALLPAPER_KEEP:-14}"
MKT="${BING_MARKET:-zh-CN}"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}"
LOG="$LOG_DIR/bing-wallpaper.log"
IDX=0
APPLY=1

while [ $# -gt 0 ]; do
    case "$1" in
        --no-apply) APPLY=0 ;;
        --idx) shift; IDX="${1:-0}" ;;
        *) echo "未知参数: $1" >&2; exit 2 ;;
    esac
    shift
done

mkdir -p "$DIR" "$LOG_DIR"
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }

json=$(curl -fsS --max-time 20 --retry 3 \
    "https://www.bing.com/HPImageArchive.aspx?format=js&idx=${IDX}&n=1&mkt=${MKT}") || {
    log "ERROR: 取 Bing API 失败"; exit 1; }

urlbase=$(printf '%s' "$json" | jq -r '.images[0].urlbase // empty')
startdate=$(printf '%s' "$json" | jq -r '.images[0].startdate // empty')
copyright=$(printf '%s' "$json" | jq -r '.images[0].copyright // empty')

if [ -z "$urlbase" ] || [ -z "$startdate" ]; then
    log "ERROR: API 返回里没有 urlbase/startdate"
    exit 1
fi

out="$DIR/bing-${startdate}.jpg"

if [ ! -s "$out" ]; then
    tmp="$out.part"
    if ! curl -fsSL --max-time 90 --retry 2 "https://www.bing.com${urlbase}_UHD.jpg" -o "$tmp"; then
        log "UHD 下载失败，退回 1920x1080"
        curl -fsSL --max-time 90 --retry 2 "https://www.bing.com${urlbase}_1920x1080.jpg" -o "$tmp" || {
            log "ERROR: 图片下载失败"; rm -f "$tmp"; exit 1; }
    fi
    mv "$tmp" "$out"
    # 记录当天版权说明，方便日后翻
    printf '%s\n%s\n' "$startdate" "$copyright" >"$DIR/bing-${startdate}.txt"
    log "已下载 $out （$copyright）"
else
    log "已存在，跳过下载: $out"
fi

# 只保留最近 N 张
ls -1t "$DIR"/bing-*.jpg 2>/dev/null | tail -n +$((KEEP + 1)) | while read -r old; do
    rm -f "$old" "${old%.jpg}.txt"
done

[ "$APPLY" -eq 1 ] || { printf '%s\n' "$out"; exit 0; }

# 让 systemd --user 环境里的 Wayland 变量补齐
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    WAYLAND_DISPLAY=$(systemctl --user show-environment 2>/dev/null | sed -n 's/^WAYLAND_DISPLAY=//p')
    [ -n "$WAYLAND_DISPLAY" ] && export WAYLAND_DISPLAY
fi
if [ -z "${XDG_RUNTIME_DIR:-}" ] && [ -d "/run/user/$(id -u)" ]; then
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
fi

SW=""
for cand in "$HOME/.config/quickshell/inir/scripts/colors/switchwall.sh" \
            "$HOME/.config/inir/scripts/colors/switchwall.sh" \
            "/usr/share/inir/scripts/colors/switchwall.sh" \
            "/usr/lib/inir/scripts/colors/switchwall.sh"; do
    [ -x "$cand" ] && { SW="$cand"; break; }
done

if [ -n "$SW" ] && pgrep -f "inir" >/dev/null 2>&1; then
    log "调用 iNiR switchwall.sh"
    "$SW" --image "$out" --mode dark >>"$LOG" 2>&1 || log "WARN: switchwall.sh 返回非 0"
elif command -v awww >/dev/null 2>&1 && [ -S "/run/user/$(id -u)/${WAYLAND_DISPLAY:-wayland-1}-awww-daemon.sock" ]; then
    log "iNiR 未运行，用 awww 直接设置"
    awww img "$out" --transition-type grow --transition-duration 1 >>"$LOG" 2>&1 || true
elif command -v swww >/dev/null 2>&1; then
    swww img "$out" --transition-type grow --transition-duration 1 >>"$LOG" 2>&1 || true
else
    log "WARN: 没有可用的壁纸后端"
fi

printf '%s\n' "$out"