#!/bin/bash
# One-shot restore of the Moonlit-Ember Arch desktop + laptop integration.
# Run as the desktop user (miz), NOT root; sudo is used where needed.
#
#   bash bootstrap.sh
#
# Restores packages (repo + AUR), all user configs/theme/launchers, safe system
# configs/services, then rebuilds the Unified Kernel Image.
set -euo pipefail

BACKUP_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ "$(id -u)" -eq 0 ]; then
    echo "Run bootstrap.sh as your normal desktop user (miz); it calls sudo for system steps." >&2
    exit 1
fi
cd "$BACKUP_DIR"

echo "==> [1/5] Installing repo packages (explicit list)..."
sudo pacman -S --needed --noconfirm - < "$BACKUP_DIR/packages/explicit.txt"

echo "==> [2/5] Installing AUR packages..."
if ! command -v yay >/dev/null 2>&1; then
    echo "    yay not found — building yay-bin first..."
    sudo pacman -S --needed --noconfirm base-devel git
    rm -rf /tmp/yay-bin-build
    git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin-build
    (cd /tmp/yay-bin-build && makepkg -si --noconfirm)
    rm -rf /tmp/yay-bin-build
fi
if [ -s "$BACKUP_DIR/packages/aur.txt" ]; then
    yay -S --needed --noconfirm - < "$BACKUP_DIR/packages/aur.txt"
fi

echo "==> [3/5] Restoring user + system configs (install.sh --system)..."
"$BACKUP_DIR/install.sh" --system

echo "==> [4/5] Enabling user services..."
systemctl --user daemon-reload 2>/dev/null || true
if systemctl --user enable laptop-volume-sync.service 2>/dev/null; then
    :
else
    mkdir -p "$HOME/.config/systemd/user/default.target.wants"
    for unit in laptop-volume-sync.service; do
        ln -sf "$HOME/.config/systemd/user/$unit" \
            "$HOME/.config/systemd/user/default.target.wants/$unit"
    done
fi

echo "==> [5/5] Rebuilding UKI (mkinitcpio -P)..."
sudo mkinitcpio -P

cat <<'EOF'

╔══════════════════════════════════════════════════════════════╗
║  Moonlit-Ember restore complete.                             ║
║                                                              ║
║  Next steps:                                                 ║
║  1. Review system/etc/{fstab,kernel/cmdline} and             ║
║     system/boot/limine.conf — update disk UUIDs/PARTUUID     ║
║     for a new disk and copy to /boot/EFI/BOOT/limine.conf.   ║
║  2. Reboot (Ly logs miz straight into Sway).                 ║
║  3. Connect the OnePlus 8T via USB (tethering); authorize    ║
║     ADB only if you re-enable phone mic — see README.md.     ║
║  4. Open Zen -> Settings -> enable DRM content if needed.    ║
║  See README.md for laptop-side setup and details.            ║
╚══════════════════════════════════════════════════════════════╝
EOF
