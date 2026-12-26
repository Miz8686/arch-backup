#!/bin/sh
# Keep the laptop's built-in speaker sink at 100% and unmuted.  The desktop's
# default sink volume is the single master volume control: the VBAN stream
# carries post-volume desktop audio, so the laptop speakers follow it directly.
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

for _ in $(seq 1 60); do
    wpctl get-volume @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1 && break
    sleep 0.5
done
# Let WirePlumber finish restoring saved device state, then lock at 100%.
sleep 1
wpctl set-volume @DEFAULT_AUDIO_SINK@ 1.0 >/dev/null 2>&1 || true
wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 >/dev/null 2>&1 || true
