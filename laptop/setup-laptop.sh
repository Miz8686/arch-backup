#!/bin/sh
# One-time laptop-side setup: install the fullscreen VNC viewer and stop the
# laptop from blanking/locking while it serves as the desktop's second monitor.
# Run as the laptop user (miz) from a copy of this repo.
set -eu

case "$(id -u)" in
  0) SUDO="" ;;
  *) SUDO="sudo" ;;
esac

$SUDO pacman -S --needed --noconfirm tigervnc openssh xdotool xorg-xprop lxqt-openssh-askpass pipewire pipewire-pulse wireplumber
$SUDO systemctl enable --now sshd

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
# The VNC password is not stored in this public repo.  Prompt once (or pass
# VNC_PASSWORD=...) and bake it into the installed viewer script.
VNC_PASSWORD="${VNC_PASSWORD:-}"
if grep -q 'CHANGE_ME_VNC_PASSWORD' "$REPO_DIR/laptop/laptop-viewer.sh" && [ -z "$VNC_PASSWORD" ]; then
  printf 'VNC password configured on the desktop (wayvnc): ' >&2
  IFS= read -r VNC_PASSWORD
  if [ -z "$VNC_PASSWORD" ]; then
    echo "A VNC password is required." >&2
    exit 1
  fi
fi
VNC_ESC=$(printf '%s' "${VNC_PASSWORD:-}" | sed -e 's/[\\&|]/\\&/g')
install -d "$HOME/.config/autostart" "$HOME/.config/tigervnc" "$HOME/.config/lxqt" \
  "$HOME/.config/laptop" "$HOME/.config/pipewire/pipewire.conf.d" \
  "$HOME/.config/systemd/user"
sed "s|CHANGE_ME_VNC_PASSWORD|$VNC_ESC|g" "$REPO_DIR/laptop/laptop-viewer.sh" \
  > "$HOME/.config/tigervnc/laptop-viewer.sh"
chmod 0755 "$HOME/.config/tigervnc/laptop-viewer.sh"
install -m 0644 "$REPO_DIR/laptop/laptop-display.desktop" "$HOME/.config/autostart/laptop-display.desktop"
sed -i "s|/home/miz|$HOME|g" "$HOME/.config/autostart/laptop-display.desktop"
install -m 0644 "$REPO_DIR/laptop/lxqt-screensaver-off.desktop" \
  "$HOME/.config/autostart/lxqt-xscreensaver-autostart.desktop"

# Desktop Ly login fallback: when the desktop is logged out (Sway/wayvnc gone),
# show a password dialog on the laptop and forward it over a restricted SSH key.
install -m 0755 "$REPO_DIR/laptop/ly-login-fallback.sh" \
  "$HOME/.config/laptop/ly-login-fallback.sh"
install -m 0644 "$REPO_DIR/laptop/ly-login-fallback.desktop" \
  "$HOME/.config/autostart/laptop-ly-login-fallback.desktop"
sed -i "s|/home/miz|$HOME|g" "$HOME/.config/autostart/laptop-ly-login-fallback.desktop"
install -d -m 0700 "$HOME/.ssh"
if [ ! -f "$HOME/.ssh/id_ed25519_ly" ]; then
  ssh-keygen -q -t ed25519 -N "" -C "laptop-ly-login" -f "$HOME/.ssh/id_ed25519_ly"
fi
chmod 600 "$HOME/.ssh/id_ed25519_ly"
echo "Laptop Ly-login public key (must be authorized on the desktop's ~/.ssh/authorized_keys):"
cat "$HOME/.ssh/id_ed25519_ly.pub"

# Receive desktop audio over the direct Ethernet link (VBAN) and play it on
# the laptop's default output (built-in speakers). node.linger in this config
# lets WirePlumber hold the stream until the ALSA sink is ready at boot.
install -m 0644 "$REPO_DIR/laptop/10-desktop-audio.conf" \
  "$HOME/.config/pipewire/pipewire.conf.d/10-desktop-audio.conf"
# Clean up the obsolete wait-network drop-in from earlier installs.
rm -f "$HOME/.config/systemd/user/pipewire.service.d/wait-network.conf" \
  "$HOME/.config/pipewire/wait-network.sh"
rmdir "$HOME/.config/systemd/user/pipewire.service.d" 2>/dev/null || true
# Lock the laptop speaker sink at 100% unmuted: desktop volume is the only control.
install -m 0755 "$REPO_DIR/laptop/lock-volume.sh" "$HOME/.config/laptop/lock-volume.sh"
install -m 0644 "$REPO_DIR/laptop/laptop-volume.service" \
  "$HOME/.config/systemd/user/laptop-volume.service"
sed -i "s|/home/miz|$HOME|g" "$HOME/.config/systemd/user/laptop-volume.service"
if command -v systemctl >/dev/null 2>&1 && [ -n "${XDG_RUNTIME_DIR:-}" ]; then
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service laptop-volume.service 2>/dev/null || true
  systemctl --user try-restart pipewire.service pipewire-pulse.service wireplumber.service 2>/dev/null || true
  systemctl --user start laptop-volume.service 2>/dev/null || true
fi

# Ly display manager: log miz straight into LXQt on boot so the viewer and
# VBAN audio receiver start automatically without a password prompt.
if [ -f /etc/ly/config.ini ]; then
  $SUDO sed -i \
    -e 's/^auto_login_service = .*/auto_login_service = ly-autologin/' \
    -e 's/^auto_login_user = .*/auto_login_user = miz/' \
    -e 's/^auto_login_session = .*/auto_login_session = lxqt/' \
    -e 's/^clear_password = .*/clear_password = true/' \
    /etc/ly/config.ini
fi

conf="$HOME/.config/lxqt/lxqt-powermanagement.conf"
if [ -f "$conf" ]; then
  sed -i 's/^enableIdlenessWatcher=.*/enableIdlenessWatcher=false/' "$conf"
else
  printf '[General]\n__userfile__=true\nenableIdlenessWatcher=false\n' > "$conf"
fi

# Stop the running screensaver / old power manager; LXQt autostart handles next login.
pkill -x xscreensaver 2>/dev/null || true
pkill -x xscreensaver-systemd 2>/dev/null || true
pkill -x lxqt-powermanagement 2>/dev/null || true

echo "Laptop side installed (VNC viewer, Ly-login fallback, screensaver off, Ly LXQt autologin, VBAN receiver with boot-race handling, locked 100% volume sink). Log out and back in (or run ~/.config/tigervnc/laptop-viewer.sh) to connect."
