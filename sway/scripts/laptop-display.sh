#!/bin/bash
# Moonlit-Ember — secondary monitor on the Ethernet-connected laptop.
#
# 1. Ensures the virtual Sway output HEADLESS-1 exists (1366x768, right of HDMI-A-1).
# 2. Serves that output over VNC with wayvnc on the direct Ethernet address.
# The laptop's autostart runs a fullscreen TigerVNC viewer pointed at this port;
# its keyboard and touchpad become virtual input devices in Sway.
set -u

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"
if [ -z "${SWAYSOCK:-}" ]; then
    SWAYSOCK="$(ls "$XDG_RUNTIME_DIR"/sway-ipc.*.sock 2>/dev/null | head -1 || true)"
    export SWAYSOCK
fi

# Wait until Sway IPC is reachable (service is started from Sway's autostart).
for _ in $(seq 1 60); do
    swaymsg -t get_outputs >/dev/null 2>&1 && break
    sleep 0.25
done

has_output() {
    swaymsg -t get_outputs 2>/dev/null | grep -q '"name": "HEADLESS-1"'
}

if ! has_output; then
    swaymsg create_output >/dev/null 2>&1 || true
fi

for _ in $(seq 1 50); do
    has_output && break
    sleep 0.1
done

swaymsg output HEADLESS-1 mode 1366x768 >/dev/null 2>&1 || true
swaymsg output HEADLESS-1 position 1366 0 >/dev/null 2>&1 || true
swaymsg output HEADLESS-1 bg "$HOME/Pictures/wallpapers/moonlit-ember-3840x2160.jpg" fill >/dev/null 2>&1 || true

# The laptop should always show one of its workspaces (6-10). Sway normally
# auto-creates workspace 6 when HEADLESS-1 appears because of the workspace
# output policy in the Sway config; this fallback covers late output creation
# and restarts of this service.
has_laptop_workspace() {
    swaymsg -t get_workspaces 2>/dev/null | python3 -c '
import json, sys
try:
    wss = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for ws in wss:
    num = ws.get("num") or 0
    if (ws.get("output") == "HEADLESS-1" and 6 <= num <= 10
            and ws.get("visible")):
        sys.exit(0)
sys.exit(1)
'
}
if ! has_laptop_workspace; then
    current_ws="$(swaymsg -t get_workspaces 2>/dev/null | python3 -c '
import json, sys
try:
    for ws in json.load(sys.stdin):
        if ws.get("focused"):
            print(ws.get("name", ""))
            break
except Exception:
    pass
')"
    swaymsg "workspace 6" >/dev/null 2>&1 || true
    if [ -n "$current_ws" ] && [ "$current_ws" != "6" ]; then
        swaymsg "workspace $current_ws" >/dev/null 2>&1 || true
    fi
fi

# A fresh wayvnc instance creates a new virtual pointer with the default
# HEADLESS-1 mapping from the Sway config; drop any stale toggle state.
rm -f "$XDG_RUNTIME_DIR/laptop-pointer-target"

# wayvnc reads auth/keys/address from ~/.config/wayvnc/config.
# -r renders the cursor into the stream so the remote pointer is visible.
# -f 60 keeps touchpad motion smooth (static screens stay nearly idle).
exec wayvnc -o HEADLESS-1 -r -f 60 -n "Archie Laptop Display"
