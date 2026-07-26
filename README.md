# miz@Archie — Arch Linux Restore

## What This Is

Complete system restore for a Catppuccin-themed i3 setup on Arch Linux.
One bootstrap script installs all packages, configs, and services.

## Keybinds

| Key | Action |
|---|---|
| `$mod+Return` | Terminal (alacritty) |
| `$mod+d` | Rofi combi launcher |
| `$mod+Shift+d` | Rofi drun launcher |
| `$mod+a` | Zen browser |
| `$mod+t` | Thunar file manager |
| `$mod+z` | MPD music browser |
| `$mod+period` | Rofi emoji picker |
| `$mod+Escape` | Rofi powermenu |
| `$mod+h/j/k/l` or arrows | Focus direction |
| `$mod+Shift+h/j/k/l` or arrows | Move window |
| `$mod+q` | Kill window |
| `$mod+f` | Fullscreen toggle |
| `$mod+v` / `$mod+Shift+v` | Split vert / horiz |
| `$mod+s/w/e` | Layout stacking/tabbed/toggle |
| `$mod+r` | Resize mode |
| `$mod+Shift+minus` / `$mod+minus` | Scratchpad |
| `$mod+Shift+Return` | Dropdown terminal |
| `$mod+1-0` | Switch workspace |
| `$mod+Shift+1-0` | Move to workspace |
| `Print` | Area screenshot (clipboard) |
| `Shift+Print` | Full screenshot (clipboard) |
| `$mod+Print` | Active window screenshot (file) |
| `$mod+Shift+x` | Lock screen |
| `$mod+Shift+c` | Reload i3 |
| `$mod+Shift+r` | Restart i3 |
| `$mod+Shift+e` | Exit i3 |
| `XF86AudioRaiseVolume` | Vol +5% |
| `XF86AudioLowerVolume` | Vol -5% |
| `XF86AudioMute` | Toggle mute |
| `XF86AudioMicMute` | Toggle mic |
| `XF86AudioPlay/Next/Prev` | Media controls |
| `XF86MonBrightnessUp/Down` | Brightness ±5% |

## Stack

- **WM:** i3-wm (Catppuccin Mocha)
- **Bar:** Polybar (bottom)
- **Launcher:** Rofi (Catppuccin, combi+drun+emoji+powermenu)
- **Terminal:** Alacritty (opacity 0.92)
- **Notifications:** Dunst
- **Compositor:** Picom (optional — commented out in i3 config)
- **Shell:** Zsh + Powerlevel10k
- **Audio:** Pipewire + Wireplumber
- **Music:** MPD + MPC
- **Clipboard:** Clipmenu
- **Display Manager:** LY (auto-login disabled)
- **Bootloader:** Limine (UKI)
- **Kernel:** Linux-Zen

## Performance Tweaks

- **Kernel:** linux-zen (better desktop latency)
- **zram:** zstd compression, 3.7G swap
- **sysctl:** swappiness=10, vfs_cache_pressure=50
- **fstrim.timer:** enabled for SSD TRIM
- **MTU:** 1492 (PPPoE fix — video streaming without buffering)
- **Bloot removed:** plymouth, xterm, i3blocks/i3status, nano/vim → neovim

## Idle / Lock

- Screen locks + display off after **30 minutes** of inactivity
- Configured via `xset` + `xss-lock` in i3 config

## Audio: Viper Surround

Spatial audio via Pipewire filter chain:
`~/.config/pipewire/filter-chain.conf.d/surround-sound.conf`

Enabled as user service: `viper-surround.service`

## OnePlus Microphone

Connects OnePlus 8T as PC mic input via ADB/scrcpy.
- Script: `/usr/local/bin/oneplus-mic.sh`
- udev rule: auto-triggers when phone connected (vendor=22d9, product=908c)
- Service: `oneplus-mic.service` (user, enabled)
- Virtual source: `output.phone-mic-input` (default input)

## Files

```
arch-backup/
├── README.md              ← this file
├── bootstrap.sh           ← run after fresh Arch install + user creation
├── manifest.json          ← machine-readable system manifest
├── packages/
│   ├── explicit.txt       ← pacman -Qqe output
│   └── aur.txt            ← AUR packages (install via yay)
├── core-configs.tar.gz    ← shell, audio, mpd, gtk/qt, services
├── wm-configs.tar.gz      ← i3, polybar, rofi, alacritty, dunst
├── etc/                   ← system configs (review + apply manually)
│   ├── kernel/cmdline
│   ├── limine/limine.conf
│   ├── mkinitcpio/mkinitcpio.conf
│   ├── sysctl.d/99-performance.conf
│   ├── systemd-network/20-ethernet.network
│   ├── pacman-hooks/99-limine.hook
│   └── zram/zram-generator.conf
├── oneplus-mic/           ← OnePlus mic scripts + systemd + udev
├── wallpaper.jpg          ← Catppuccin wallpaper (horizon)
```

## Fresh Install Steps

```bash
# 1. Install Arch Linux (base + base-devel + linux-zen)
# 2. Create user miz
# 3. Clone/extract this repo to /home/miz/arch-backup
# 4. Mount your backup drive if needed:
#    udisksctl mount -b /dev/sdX1

# 5. Run bootstrap
cd /path/to/arch-backup
bash bootstrap.sh

# 6. Verify bootloader config in etc/limine/
#    Update root PARTUUID in etc/limine/limine.conf
#    Copy to ESP: cp etc/limine/limine.conf /boot/EFI/BOOT/limine.conf

# 7. Reboot
# 8. Open Zen → enable DRM in about:preferences#general
```

## One-Time Post-Install

1. **Zen browser** — open `about:preferences#general` → check "Play DRM-controlled content"
2. **MPD** — `mpc add /path/to/music && mpc save default`
3. **Zerotier** — `sudo zerotier-cli join <network-id>`
4. **OnePlus mic** — connect phone via USB, accept ADB pairing
