#!/bin/bash
# Dropdown terminal toggle: focuses existing scratchpad term or creates one.
# The for_window rule in the sway config does move+show on creation, so the
# first press reveals it immediately (this script only handles toggling).
if swaymsg -t get_tree | jq -e '.. | objects | select(.app_id?=="scratchpad")' >/dev/null; then
  swaymsg '[app_id="scratchpad"] scratchpad show'
else
  swaymsg exec 'alacritty --class scratchpad'
fi
