#!/bin/bash
# One-shot system update
echo "=== System Update ==="
sudo pacman -Syu --noconfirm
if command -v yay &>/dev/null; then
    echo "=== AUR Update ==="
    yay -Syu --devel --noconfirm
fi
echo "=== Cleanup ==="
sudo paccache -rk2 --noconfirm 2>/dev/null
echo "Done."
read -p "Press Enter to close..."
