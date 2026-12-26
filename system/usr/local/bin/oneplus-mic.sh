#!/bin/bash
SERIAL="26d938b1"
SINK_NAME="phone-mic-sink"
SOURCE_NAME="phone-mic-input"
MIZ_UID=$(id -u miz)
export XDG_RUNTIME_DIR="/run/user/$MIZ_UID"
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$MIZ_UID/bus"

wait_for_pipewire() {
    for i in $(seq 1 15); do
        pactl info &>/dev/null && return 0
        sleep 1
    done
    return 1
}

ensure_null_sink() {
    if ! pactl list sinks short 2>/dev/null | grep -q "^[0-9]*[[:space:]]*$SINK_NAME"; then
        pactl load-module module-null-sink \
            sink_name="$SINK_NAME" \
            sink_properties="device.description=OnePlus_8T_Microphone" &>/dev/null
    fi
}

ensure_virtual_source() {
    if ! pactl list sources short 2>/dev/null | grep -q "output.$SOURCE_NAME"; then
        pactl load-module module-virtual-source \
            source_name="$SOURCE_NAME" \
            master="$SINK_NAME.monitor" \
            source_properties="device.description=OnePlus_8T_Microphone" &>/dev/null
    fi
}

wait_for_adb() {
    for i in $(seq 1 30); do
        if adb devices 2>/dev/null | grep -q "${SERIAL}[[:space:]]*device"; then
            return 0
        fi
        sleep 1
    done
    return 1
}

move_all_scrcpy_to_null_sink() {
    local target_sink
    target_sink=$(pactl list sinks short 2>/dev/null | grep "$SINK_NAME" | awk '{print $1}')
    [ -z "$target_sink" ] && return

    while IFS= read -r input_id; do
        [ -z "$input_id" ] && continue
        local current_sink
        current_sink=$(pactl list sink-inputs 2>/dev/null | grep -B 25 "Sink Input #$input_id" | grep "Sink:" | head -1 | awk '{print $2}')
        if [ "$current_sink" != "$target_sink" ]; then
            pactl move-sink-input "$input_id" "$target_sink" 2>/dev/null
        fi
    done < <(pactl list sink-inputs 2>/dev/null | grep -B 25 'application.name = "scrcpy"' | grep "Sink Input #" | sed 's/Sink Input #//')
}

wait_for_pipewire || exit 1
ensure_null_sink
ensure_virtual_source
pactl set-default-source "output.$SOURCE_NAME" &>/dev/null

# No phone attached at boot is not an error: the udev rule starts us when it appears.
wait_for_adb || exit 0

export SDL_AUDIODRIVER=pulse
scrcpy --no-video --no-window \
    --audio-source=mic \
    --serial "$SERIAL" &
PID=$!

# Wait for scrcpy's playback stream, route it to the null sink, then just wait.
# (No permanent 2-second pactl polling loop: saves fork/CPU on the old i3.)
for _ in $(seq 1 30); do
    kill -0 "$PID" 2>/dev/null || break
    if pactl list sink-inputs 2>/dev/null | grep -q 'application.name = "scrcpy"'; then
        move_all_scrcpy_to_null_sink
        sleep 0.5
        move_all_scrcpy_to_null_sink
        break
    fi
    sleep 0.5
done
wait "$PID"
