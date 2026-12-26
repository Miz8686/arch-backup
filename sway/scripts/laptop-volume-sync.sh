#!/bin/bash
# Moonlit-Ember — keep the desktop VBAN sink's volume/mute in sync with the
# desktop's default sink, so the desktop volume keys / waybar / wpctl are the
# single master volume control for both the desktop speakers and the laptop.
#
# PipeWire's sink monitor (which pw-loopback captures for the laptop mirror)
# is pre-volume and pre-mute, so the attenuation must be applied on the
# desktop VBAN sink itself; its volume/mute affects the outgoing VBAN packets.
set -u

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

sink_volumes() {
    pactl get-sink-volume "$1" 2>/dev/null \
        | grep -oE '[0-9]+%' | head -2 | tr '\n' ' ' | sed 's/ $//'
}

sink_muted() {
    pactl get-sink-mute "$1" 2>/dev/null | awk '{print $2; exit}'
}

sync_once() {
    local default_sink dvol lvol dm lm
    default_sink="$(pactl get-default-sink 2>/dev/null)" || return 0
    # Never sync the VBAN sink to itself.
    [ -n "$default_sink" ] && [ "$default_sink" != "laptop_speakers" ] || return 0

    dvol="$(sink_volumes "$default_sink")"
    lvol="$(sink_volumes laptop_speakers)"
    [ -n "$dvol" ] && [ -n "$lvol" ] || return 0
    if [ "$lvol" != "$dvol" ]; then
        # Two values (left right) so channel balance follows the desktop sink.
        set -- $dvol
        pactl set-sink-volume laptop_speakers "$1" "${2:-$1}" 2>/dev/null || true
    fi

    dm="$(sink_muted "$default_sink")"
    lm="$(sink_muted laptop_speakers)"
    if [ -n "$dm" ] && [ "$lm" != "$dm" ]; then
        case "$dm" in
            yes) pactl set-sink-mute laptop_speakers 1 2>/dev/null || true ;;
            no)  pactl set-sink-mute laptop_speakers 0 2>/dev/null || true ;;
        esac
    fi
}

# Wait for PipeWire + the VBAN sink to appear after login.
for _ in $(seq 1 60); do
    pactl get-sink-volume laptop_speakers >/dev/null 2>&1 && break
    sleep 0.5
done
sync_once

# React quickly to any sink/server change (volume keys, waybar slider, mute).
exec pactl subscribe 2>/dev/null | while IFS= read -r event; do
    case "$event" in
        "Event 'change' on sink "*|"Event 'new' on sink "*|"Event 'remove' on sink "*|"Event 'change' on server"*)
            sync_once
            ;;
    esac
done
