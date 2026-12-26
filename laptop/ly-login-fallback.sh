#!/bin/bash
# Moonlit-Ember — desktop Ly login fallback from the laptop keyboard.
#
# Normally the laptop runs the fullscreen VNC viewer and its keyboard/touchpad
# drive the Sway session (including unlocking swaylock).  If the desktop is
# logged out, Sway and wayvnc are gone and the desktop sits at the Ly password
# prompt on tty1.  This watcher notices VNC is down and Ly is waiting, shows a
# local password dialog on the laptop, and sends the password over the laptop's
# restricted SSH key to ly-keyinjectd on the desktop, which types it into tty1.
set -u

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-/run/user/$(id -u)/lyxauth}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"

DESKTOP="miz@192.168.50.1"
KEY="$HOME/.ssh/id_ed25519_ly"
SSH_OPTS=(
    -i "$KEY"
    -o IdentitiesOnly=yes
    -o BatchMode=yes
    -o StrictHostKeyChecking=accept-new
    -o ConnectTimeout=3
    -o LogLevel=ERROR
)

# Single instance.
if [ -d "$XDG_RUNTIME_DIR" ]; then
    exec 9>"$XDG_RUNTIME_DIR/ly-login-fallback.lock"
    flock -n 9 || exit 0
fi

port_open() {
    timeout 1 bash -c "</dev/tcp/192.168.50.1/$1" 2>/dev/null
}

vnc_up() { port_open 5900; }
desktop_ssh_up() { port_open 22; }

desktop_status() {
    printf 'STATUS\n' | timeout 6 ssh "${SSH_OPTS[@]}" "$DESKTOP" 2>/dev/null || true
}

# Returns 0 if the user submitted a password, 1 if cancelled/obscured.
show_prompt() {
    local tmp apid wid rc pw
    tmp="$(mktemp "$XDG_RUNTIME_DIR/ly-login-pw.XXXXXX")" || return 1
    chmod 600 "$tmp"

    lxqt-openssh-askpass "Archie desktop login - enter the Ly password for miz" \
        >"$tmp" 2>/dev/null &
    apid=$!

    # Make sure the dialog (not some leftover window) has keyboard focus.
    wid=""
    for _ in $(seq 1 30); do
        wid="$(xdotool search --onlyvisible --pid "$apid" 2>/dev/null | head -1 || true)"
        [ -n "$wid" ] && break
        kill -0 "$apid" 2>/dev/null || break
        sleep 0.15
    done
    if [ -n "$wid" ]; then
        xdotool windowactivate --sync "$wid" 2>/dev/null \
            || xdotool windowfocus "$wid" 2>/dev/null || true
    fi

    # If the desktop session comes back (physical login) or the desktop goes
    # away (shutdown/reboot), drop the local prompt.
    while kill -0 "$apid" 2>/dev/null; do
        if vnc_up || ! desktop_ssh_up; then
            kill "$apid" 2>/dev/null || true
            break
        fi
        sleep 1
    done
    wait "$apid" 2>/dev/null
    rc=$?

    if [ "$rc" -eq 0 ] && [ -s "$tmp" ]; then
        pw="$(cat "$tmp")"
        # ly-keyinjectd expects the "LOGIN\n<password>\n" request envelope.
        printf 'LOGIN\n%s\n' "$pw" | timeout 10 ssh "${SSH_OPTS[@]}" "$DESKTOP" >/dev/null 2>&1 || true
        unset pw
        rm -f "$tmp"
        return 0
    fi
    rm -f "$tmp"
    return 1
}

down_since=0
hold_until=0
while true; do
    now="$(date +%s)"

    if vnc_up; then
        down_since=0
        sleep 2
        continue
    fi

    if [ "$down_since" -eq 0 ]; then
        down_since="$now"
    fi

    # Wait briefly before reacting to a normal viewer reconnect/disconnect, and
    # hold off after a submitted password while Ly/PAM/Sway start up.
    if [ "$now" -lt "$hold_until" ] || [ $((now - down_since)) -lt 4 ]; then
        sleep 2
        continue
    fi

    if [ ! -f "$KEY" ]; then
        sleep 5
        continue
    fi

    if [ "$(desktop_status)" = "ly" ]; then
        if show_prompt; then
            # Give Ly/PAM + Sway + wayvnc time to come up (and avoid popping
            # the dialog again while PAM is still checking a wrong password).
            hold_until=$(( $(date +%s) + 25 ))
        else
            hold_until=$(( $(date +%s) + 15 ))
        fi
        down_since="$(date +%s)"
    fi
    sleep 2
done
