#!/usr/bin/env bash
# 必应壁纸「每日自动换」开关
#
# 用法:
#   bing-wallpaper-daily.sh              # 看当前状态（默认）
#   bing-wallpaper-daily.sh status
#   bing-wallpaper-daily.sh on           # 打开每日自动（07:00 换一次 + 登录后 2 分钟补一次）
#   bing-wallpaper-daily.sh off          # 关掉每日自动（不再自动换，手动跑不受影响）
#   bing-wallpaper-daily.sh toggle       # 开/关一键切
#   bing-wallpaper-daily.sh now          # 立刻换一张，但不改自动开关
#   bing-wallpaper-daily.sh at 08:30     # 改每天的时间（顺带打开）
#
# 附加参数:
#   --notify    同时发桌面通知（给 .desktop 入口用）
#
# 说明: 关闭的只是 systemd 定时器，~/.local/bin/bing-wallpaper.sh 仍可随时手动用，
#       已经下载的图片也不会删。
set -euo pipefail

TIMER="bing-wallpaper.timer"
SERVICE="bing-wallpaper.service"
FETCH="$HOME/.local/bin/bing-wallpaper.sh"

NOTIFY=0
ARGS=()
for a in "$@"; do
    case "$a" in
        --notify) NOTIFY=1 ;;
        *)        ARGS+=("$a") ;;
    esac
done
set -- ${ARGS[@]+"${ARGS[@]}"}
CMD="${1:-status}"

say() {
    printf '%s\n' "$*"
    if [ "$NOTIFY" -eq 1 ]; then
        notify-send -a "必应壁纸" -i preferences-desktop-wallpaper "必应壁纸" "$*" 2>/dev/null || true
    fi
}

next_run() {
    local t
    t=$(systemctl --user show "$TIMER" -p NextElapseUSecRealtime --value 2>/dev/null || true)
    case "$t" in
        ""|n/a|infinity) printf '（无）' ;;
        *)               printf '%s' "$t" ;;
    esac
}

is_on() { [ "$(systemctl --user is-enabled "$TIMER" 2>/dev/null || true)" = "enabled" ]; }

do_status() {
    if is_on; then
        if [ "$(systemctl --user is-active "$TIMER" 2>/dev/null || true)" = "active" ]; then
            say "每日自动换壁纸：开 ｜ 下次 $(next_run)"
        else
            say "每日自动换壁纸：开（但定时器没在跑，试试 off 再 on）"
        fi
    else
        say "每日自动换壁纸：关 ｜ 想手动换就跑 bing-wallpaper.sh"
    fi
}

do_on() {
    systemctl --user enable --now "$TIMER" >/dev/null 2>&1
    say "已开启每日自动换壁纸 ｜ 下次 $(next_run)"
}

do_off() {
    systemctl --user disable --now "$TIMER" >/dev/null 2>&1
    say "已关闭每日自动换壁纸 ｜ 壁纸就停在这张，不会再变"
}

do_now() {
    if [ ! -x "$FETCH" ]; then
        say "找不到 $FETCH"
        exit 1
    fi
    if out=$("$FETCH" 2>/dev/null); then
        say "已换好：$(basename "${out:-壁纸}")"
    else
        say "换壁纸失败，看日志：~/.local/state/bing-wallpaper.log"
        exit 1
    fi
}

do_at() {
    local when="${1:-}"
    if ! [[ "$when" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]]; then
        say "时间格式要 HH:MM，比如 08:30"
        exit 2
    fi
    local unit="$HOME/.config/systemd/user/$TIMER"
    [ -f "$unit" ] || { say "找不到 $unit"; exit 1; }
    sed -i -E "s|^OnCalendar=.*|OnCalendar=*-*-* ${when}:00|" "$unit"
    systemctl --user daemon-reload
    systemctl --user enable --now "$TIMER" >/dev/null 2>&1
    say "已改成每天 ${when} 换壁纸 ｜ 下次 $(next_run)"
}

case "$CMD" in
    status)        do_status ;;
    on|enable)     do_on ;;
    off|disable)   do_off ;;
    toggle)        if is_on; then do_off; else do_on; fi ;;
    now|run)       do_now ;;
    at)            do_at "${2:-}" ;;
    -h|--help|help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//' ;;
    *)             say "未知参数: $CMD（试试 --help）"; exit 2 ;;
esac