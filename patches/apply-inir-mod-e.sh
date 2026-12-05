#!/usr/bin/env bash
# Mod+E 打开 iNiR Files 而不是 nautilus（`inir update` 可能重置 config.d/70-binds.kdl）
set -euo pipefail
f="$HOME/.config/niri/config.d/70-binds.kdl"
[ -f "$f" ] || { echo "找不到 $f"; exit 1; }
cp -n "$f" "$f.bak.$(date +%H%M%S)" 2>/dev/null || true
sed -i 's|^\( *\)Super+E { spawn "nautilus"; }|\1Super+E { spawn "__HOME__/.local/bin/inir-files"; }|' "$f"
grep -n 'Super+E' "$f"
niri validate -c "$HOME/.config/niri/config.kdl" 2>&1 | tail -1
