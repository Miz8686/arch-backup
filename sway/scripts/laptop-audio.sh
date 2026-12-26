#!/bin/bash
# Moonlit-Ember — mirror the desktop output to the laptop speakers over Ethernet.
#
# The VBAN sink "laptop_speakers" (192.168.50.40:6980) is created by
# ~/.config/pipewire/pipewire.conf.d/10-laptop-audio.conf.  This script waits
# for PipeWire + the local ALSA sink + the VBAN sink, then runs a pw-loopback
# that captures the built-in sink monitor and feeds it to the VBAN sink.
# Local audio keeps playing normally; if the laptop is off, VBAN packets are
# simply dropped and the desktop speakers continue uninterrupted.
set -u

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

for _ in $(seq 1 120); do
    sinks="$(pactl list short sinks 2>/dev/null || true)"
    if printf '%s\n' "$sinks" | grep -q 'laptop_speakers' && \
       printf '%s\n' "$sinks" | grep -q 'alsa_output\.pci-0000_00_1b\.0\.analog-stereo'; then
        break
    fi
    sleep 0.5
done

# Keep the network sink at unity/unmuted so the desktop default sink is the
# only master volume control for both the desktop and laptop speakers.
pactl set-sink-volume laptop_speakers 100% >/dev/null 2>&1 || true
pactl set-sink-mute laptop_speakers 0 >/dev/null 2>&1 || true

exec pw-loopback \
    -n desktop-audio-mirror \
    -C alsa_output.pci-0000_00_1b.0.analog-stereo \
    -i 'stream.capture.sink=true' \
    -P laptop_speakers \
    -l 30
