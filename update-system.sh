#!/bin/bash
# Routine maintenance: update repo + AUR packages, trim the package cache to
# the newest version of each package and cap the journal at 200 MiB.
set -euo pipefail

echo "=== System update (pacman) ==="
sudo pacman -Syu --noconfirm

if command -v yay >/dev/null 2>&1; then
    echo "=== AUR update (yay) ==="
    yay -Syu --devel --noconfirm
fi

echo "=== Cache + journal cleanup ==="
sudo paccache -rk1 >/dev/null 2>&1 || true
sudo journalctl --vacuum-size=200M >/dev/null 2>&1 || true

orphans="$(pacman -Qtdq 2>/dev/null || true)"
if [ -n "$orphans" ]; then
    echo "=== Orphaned packages (review with: sudo pacman -Rns <pkg>) ==="
    printf '  %s\n' $orphans
else
    echo "No orphaned packages."
fi

echo "Done."
