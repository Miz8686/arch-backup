#!/bin/bash
# Moonlit-Ember — switch the wayvnc virtual pointer between the laptop screen
# (HEADLESS-1) and the main monitor (HDMI-A-1).
#
# wayvnc creates a per-client virtual pointer bound to the output it streams.
# Sway can remap that pointer (and therefore the laptop touchpad, clicks and
# wheel) with `swaymsg input ... map_to_output`.  On HEADLESS-1 the touchpad
# drives the laptop display; on HDMI-A-1 the same touchpad drives the main
# monitor while the laptop keeps showing HEADLESS-1.  Bound to Super+Shift+p;
# Sway reload resets the static mapping and clears the toggle state file.
set -u

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
if [ -z "${SWAYSOCK:-}" ]; then
    SWAYSOCK="$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*.sock 2>/dev/null | head -1 || true)"
    export SWAYSOCK
fi
state_file="$XDG_RUNTIME_DIR/laptop-pointer-target"

find_pointer() {
    swaymsg -t get_inputs 2>/dev/null | python3 -c '
import json, sys
try:
    devices = json.load(sys.stdin)
except Exception:
    devices = []
for dev in devices:
    if dev.get("type") == "pointer" and dev.get("name") == "wlr_virtual_pointer_v1":
        print(dev.get("identifier", ""))
        break
'
}

pointer_id=""
for _ in $(seq 1 20); do
    pointer_id="$(find_pointer)"
    [ -n "$pointer_id" ] && break
    sleep 0.1
done
if [ -z "$pointer_id" ]; then
    notify-send -t 1500 "Touchpad target" "Laptop VNC pointer is not connected" 2>/dev/null || true
    exit 1
fi

current="$(cat "$state_file" 2>/dev/null || echo HEADLESS-1)"
if [ "$current" = "HDMI-A-1" ]; then
    next="HEADLESS-1"
    label="laptop display"
else
    next="HDMI-A-1"
    label="main monitor"
fi

if swaymsg input "$pointer_id" map_to_output "$next" >/dev/null 2>&1; then
    printf '%s\n' "$next" > "$state_file"
    notify-send -t 1200 "Touchpad → $label" 2>/dev/null || true
else
    notify-send -t 1500 "Touchpad target" "Could not map pointer to $next" 2>/dev/null || true
    exit 1
fi
