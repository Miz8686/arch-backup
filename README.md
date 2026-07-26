<div align="center">

# 🐧 miz@Archie

**Complete Arch Linux restore for a Catppuccin-themed i3 setup**

One bootstrap script. 107 packages. Performance tweaks. OnePlus mic integration. From bare metal to fully configured in minutes.

![License](https://img.shields.io/badge/License-MIT-00d275?style=for-the-badge)
![Arch](https://img.shields.io/badge/Arch_Linux-1793d1?style=for-the-badge&logo=archlinux&logoColor=white)
![i3](https://img.shields.io/badge/WM-i3-5e52ff?style=for-the-badge)
![Catppuccin](https://img.shields.io/badge/Theme-Catppuccin_Mocha-f5c2e7?style=for-the-badge)
![Shell](https://img.shields.io/badge/Shell-Zsh-4e8dfc?style=for-the-badge&logo=zsh&logoColor=white)

[Report Issue](../../issues)

</div>

---

## What This Is

A complete system restore for my personal Arch Linux setup — **hostname "Archie"**, Catppuccin-themed i3 desktop, optimized for daily use with performance tweaks and a OnePlus 8T microphone hack.

Run `bootstrap.sh` on a fresh install and get everything back.

---

## Stack

| Layer | Choice |
|:------|:-------|
| **WM** | i3-wm (Catppuccin Mocha) |
| **Bar** | Polybar (bottom) |
| **Launcher** | Rofi (combi + drun + emoji + powermenu) |
| **Terminal** | Alacritty (opacity 0.92) |
| **Notifications** | Dunst |
| **Shell** | Zsh + Powerlevel10k |
| **Audio** | Pipewire + Wireplumber + Viper Surround |
| **Music** | MPD + MPC |
| **Clipboard** | Clipmenu |
| **Display Manager** | LY |
| **Bootloader** | Limine (UKI) |
| **Kernel** | linux-zen |

---

## Quick Start

```bash
# 1. Install Arch Linux (base + base-devel + linux-zen)
# 2. Create user miz
# 3. Clone this repo
git clone https://github.com/Miz8686/arch-backup.git
cd arch-backup

# 4. Run bootstrap
bash bootstrap.sh

# 5. Update PARTUUID in etc/limine/limine.conf
# 6. Reboot
```

<details>
<summary><strong>Full install steps</strong></summary>

1. Install Arch Linux (`base` + `base-devel` + `linux-zen`)
2. Create user `miz`
3. Clone/extract this repo to `/home/miz/arch-backup`
4. Mount backup drive if needed: `udisksctl mount -b /dev/sdX1`
5. Run `bash bootstrap.sh`
6. Verify bootloader config in `etc/limine/`
7. Update root `PARTUUID` in `etc/limine/limine.conf`
8. Copy to ESP: `cp etc/limine/limine.conf /boot/EFI/BOOT/limine.conf`
9. Reboot
10. Open Zen → enable DRM in `about:preferences#general`

</details>

---

## Performance Tweaks

| Tweak | Value | Why |
|:------|:------|:----|
| **Kernel** | linux-zen | Better desktop latency |
| **zram** | zstd, 3.7G swap | Compressed RAM swap |
| **swappiness** | 10 | Avoid unnecessary swaps |
| **vfs_cache_pressure** | 50 | Keep inode/dentry caches longer |
| **fstrim.timer** | Enabled | SSD TRIM on schedule |
| **MTU** | 1492 | PPPoE fix — smooth video streaming |

**Bloat removed:** plymouth, xterm, i3blocks, i3status, nano, vim → neovim, stock kernel

---

## Keybinds

<details open>
<summary><strong>Core</strong></summary>

| Key | Action |
|:----|:-------|
| `$mod+Return` | Terminal (Alacritty) |
| `$mod+d` | Rofi combi launcher |
| `$mod+Shift+d` | Rofi drun launcher |
| `$mod+a` | Zen browser |
| `$mod+t` | Thunar file manager |
| `$mod+z` | MPD music browser |
| `$mod+period` | Rofi emoji picker |
| `$mod+Escape` | Rofi powermenu |

</details>

<details open>
<summary><strong>Window Management</strong></summary>

| Key | Action |
|:----|:-------|
| `$mod+h/j/k/l` or arrows | Focus direction |
| `$mod+Shift+h/j/k/l` or arrows | Move window |
| `$mod+q` | Kill window |
| `$mod+f` | Fullscreen toggle |
| `$mod+v` / `$mod+Shift+v` | Split vert / horiz |
| `$mod+s/w/e` | Layout stacking/tabbed/toggle |
| `$mod+r` | Resize mode |
| `$mod+Shift+minus` / `$mod+minus` | Scratchpad |
| `$mod+Shift+Return` | Dropdown terminal |

</details>

<details open>
<summary><strong>Workspaces</strong></summary>

| Key | Action |
|:----|:-------|
| `$mod+1-0` | Switch workspace |
| `$mod+Shift+1-0` | Move to workspace |

</details>

<details>
<summary><strong>Screenshots & Lock</strong></summary>

| Key | Action |
|:----|:-------|
| `Print` | Area screenshot (clipboard) |
| `Shift+Print` | Full screenshot (clipboard) |
| `$mod+Print` | Active window screenshot (file) |
| `$mod+Shift+x` | Lock screen |

</details>

<details>
<summary><strong>System</strong></summary>

| Key | Action |
|:----|:-------|
| `$mod+Shift+c` | Reload i3 |
| `$mod+Shift+r` | Restart i3 |
| `$mod+Shift+e` | Exit i3 |

</details>

<details>
<summary><strong>Media & Hardware</strong></summary>

| Key | Action |
|:----|:-------|
| `XF86AudioRaiseVolume` | Vol +5% |
| `XF86AudioLowerVolume` | Vol -5% |
| `XF86AudioMute` | Toggle mute |
| `XF86AudioMicMute` | Toggle mic |
| `XF86AudioPlay/Next/Prev` | Media controls |
| `XF86MonBrightnessUp/Down` | Brightness ±5% |

</details>

---

## OnePlus Microphone

Connects your OnePlus 8T as a PC microphone over ADB via scrcpy.

| Component | Details |
|:----------|:--------|
| **Script** | `/usr/local/bin/oneplus-mic.sh` |
| **Service** | `oneplus-mic.service` (user, auto-start via udev) |
| **udev rule** | Triggers on USB connect (`vendor=22d9, product=908c`) |
| **Virtual source** | `output.phone-mic-input` (default input) |

<details>
<summary><strong>How it works</strong></summary>

1. Creates a null PulseAudio sink (`phone-mic-sink`)
2. Creates a virtual source (`output.phone-mic-input`) that loops back from it
3. Sets it as default input
4. Runs `scrcpy --audio-source=mic` to capture phone mic audio over ADB
5. Routes audio into the null sink

Requires USB debugging enabled on the OnePlus 8T and ADB authorized.

</details>

---

## Autostart

```
xrdb -load ~/.Xresources
feh --randomize --bg-fill ~/Pictures/wallpapers/*
xset s 1800 1800 + xset dpms 0 0 1800
polybar main (after pactl ready, up to 10s wait)
polkit-gnome authentication agent
autotiling.py
dunst, nm-applet, clipmenud, volumeicon
xss-lock → lock.sh
sleep 3 && pactl set-default-sink effect_input.viper_surround
```

---

## Services

<details>
<summary><strong>User services</strong></summary>

- `mpd.service` — music player daemon
- `viper-surround.service` — Pipewire spatial audio filter
- `oneplus-mic.service` — OnePlus 8T mic forwarding

</details>

<details>
<summary><strong>System services</strong></summary>

- `ly` — display manager
- `systemd-networkd` — networking
- `systemd-resolved` — DNS
- `systemd-timesyncd` — time sync
- `udisks2` — disk management
- `fstrim.timer` — SSD TRIM
- `bluetooth` — Bluetooth
- `zerotier-one` — VPN mesh

</details>

---

## File Structure

```
arch-backup/
├── README.md              ← you are here
├── bootstrap.sh           ← run after fresh install
├── manifest.json          ← machine-readable system manifest
├── packages/
│   ├── explicit.txt       ← pacman -Qqe output (107 packages)
│   └── aur.txt            ← AUR packages (5, install via yay)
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
└── quicknote.sh           ← opens today's note in micro
```

---

## Post-Install

1. **Zen browser** — `about:preferences#general` → check "Play DRM-controlled content"
2. **MPD** — `mpc add /path/to/music && mpc save default`
3. **Zerotier** — `sudo zerotier-cli join <network-id>`
4. **OnePlus mic** — connect phone via USB, accept ADB pairing

---

## License

[MIT](LICENSE)
