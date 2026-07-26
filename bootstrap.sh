#!/bin/bash
set -euo pipefail

BACKUP_DIR="$(cd "$(dirname "$0")" && pwd)"
USER_HOME="/home/miz"

# ── 1. Packages ────────────────────────────────────────────────────────────
echo "==> Installing repo packages..."
sudo pacman -S --needed --noconfirm - < "$BACKUP_DIR/packages/explicit.txt"

echo "==> Installing AUR packages..."
if ! command -v yay &>/dev/null; then
    echo "yay not found — installing it first..."
    cd /tmp
    sudo pacman -S --needed --noconfirm base-devel git
    git clone https://aur.archlinux.org/yay-bin.git
    cd yay-bin
    chown -R "$USER:$USER" .
    su "$USER" -c "makepkg -si --noconfirm"
    cd /
fi
yay -S --needed --noconfirm - < "$BACKUP_DIR/packages/aur.txt"

# ── 2. Configs (core: shell, audio, mpd, gtk/qt, services) ────────────────
echo "==> Restoring core configs..."
sudo tar -xzf "$BACKUP_DIR/core-configs.tar.gz" -C "$USER_HOME"
sudo chown -R "$USER:$USER" "$USER_HOME"

# ── 3. WM configs (i3, polybar, rofi, alacritty, dunst) ───────────────────
echo "==> Restoring WM configs..."
sudo tar -xzf "$BACKUP_DIR/wm-configs.tar.gz" -C "$USER_HOME"
sudo chown -R "$USER:$USER" "$USER_HOME"
chmod +x "$USER_HOME/.config/i3/autotiling.py" "$USER_HOME/.config/i3/lock.sh"
chmod +x "$USER_HOME/.config/polybar/scripts/"* "$USER_HOME/.config/rofi/"*.sh

# ── 4. OnePlus microphone ─────────────────────────────────────────────────
echo "==> Restoring OnePlus microphone setup..."
sudo cp "$BACKUP_DIR/oneplus-mic/oneplus-mic.sh" /usr/local/bin/
sudo chmod +x /usr/local/bin/oneplus-mic.sh
cp "$BACKUP_DIR/oneplus-mic/oneplus-mic.service" "$USER_HOME/.config/systemd/user/"
cp "$BACKUP_DIR/oneplus-mic/override.conf" "$USER_HOME/.config/systemd/user/mpd.service.d/"
sudo cp "$BACKUP_DIR/oneplus-mic/99-oneplus-mic.rules" /etc/udev/rules.d/
sudo udevadm control --reload-rules

# ── 5. Wallpaper ───────────────────────────────────────────────────────────
echo "==> Restoring wallpaper..."
mkdir -p "$USER_HOME/Pictures/wallpapers" "$USER_HOME/Pictures/screenshots"
cp "$BACKUP_DIR/wallpaper.jpg" "$USER_HOME/Pictures/wallpapers/horizon.jpg"

# ── 6. System services ────────────────────────────────────────────────────
echo "==> Enabling user services..."
systemctl --user daemon-reload
systemctl --user enable mpd.service viper-surround.service oneplus-mic.service

echo "==> Enabling system services..."
sudo systemctl enable --now fstrim.timer bluetooth
sudo systemctl enable zerotier-one
sudo systemctl enable ly

# ── 7. Shell ───────────────────────────────────────────────────────────────
echo "==> Setting zsh as default shell..."
sudo chsh -s /usr/bin/zsh "$USER"

# ── 8. Boot ────────────────────────────────────────────────────────────────
echo "==> Generating UKI..."
sudo mkinitcpio -P

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  Restore complete!                                      ║"
echo "║                                                          ║"
echo "║  Next steps:                                             ║"
echo "║  1. Verify bootloader (update limine.conf if needed)     ║"
echo "║  2. Reboot                                               ║"
echo "║  3. $mod+Shift+c to reload i3 config                     ║"
echo "║  4. Open Zen → about:preferences → enable DRM            ║"
echo "║                                                          ║"
echo "║  See README.md for full documentation                    ║"
echo "╚══════════════════════════════════════════════════════════╝"
