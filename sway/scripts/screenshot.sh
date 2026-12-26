#!/bin/bash
# Screenshots: sel | full | win — grim + slurp + wl-copy, dated files
set -euo pipefail
DIR=~/Pictures/screenshots
mkdir -p "$DIR"
FILE="$DIR/$(date +%Y-%m-%d_%H-%M-%S).png"

case "${1:-sel}" in
  sel)
    geom=$(slurp) || exit 0          # cancelled selection: silent exit
    grim -g "$geom" "$FILE"
    ;;
  full)
    grim "$FILE"
    ;;
  win)
    # `..` walks into numbers too, so filter to objects first; take the one focused con
    geom=$(swaymsg -t get_tree | jq -r '.. | objects | select(.focused == true) | .rect | "\(.x),\(.y) \(.width)x\(.height)"' | head -1)
    [ -n "$geom" ] || { notify-send "Screenshot failed" "No focused window"; exit 1; }
    grim -g "$geom" "$FILE"
    ;;
esac

wl-copy < "$FILE" >/dev/null 2>&1 || true
notify-send "Screenshot saved" "$FILE" -i "$FILE" 2>/dev/null || true
