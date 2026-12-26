#!/bin/sh
# Restore the Moonlit-Ember Sway desktop from this complete arch-backup repo.
#   ./install.sh                  user configs + theme + local launchers (run as miz)
#   ./install.sh --packages       also install repo packages (+ AUR list if yay is present)
#   sudo ./install.sh --system    also restore safe /etc configs, helpers and services
# Flags can be combined.  Running --system with sudo still restores user files into
# the invoking user's home (not /root).
set -eu

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

DO_PACKAGES=0
DO_SYSTEM=0
for arg in "$@"; do
  case "$arg" in
    --packages) DO_PACKAGES=1 ;;
    --system)   DO_SYSTEM=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

# Who are we restoring for?  (sudo ./install.sh --system => the sudo caller, not root)
if [ "$(id -u)" -eq 0 ]; then
  TARGET_USER="${SUDO_USER:-miz}"
  [ "$TARGET_USER" = "root" ] && TARGET_USER="miz"
  TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
  [ -n "$TARGET_HOME" ] || TARGET_HOME="/home/$TARGET_USER"
  TARGET_GROUP="$(id -gn "$TARGET_USER")"
  TARGET_UID="$(id -u "$TARGET_USER")"
else
  TARGET_USER="$(id -un)"
  TARGET_HOME="$HOME"
  TARGET_GROUP="$(id -gn)"
  TARGET_UID="$(id -u)"
fi
HOME="$TARGET_HOME"
export HOME

as_user() {
  if [ "$(id -u)" -eq 0 ]; then
    runuser -u "$TARGET_USER" -- env \
      HOME="$TARGET_HOME" \
      XDG_RUNTIME_DIR="/run/user/$TARGET_UID" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" \
      "$@"
  else
    "$@"
  fi
}

umkdir() {
  install -d -m 0755 "$1"
  [ "$(id -u)" -eq 0 ] && chown "$TARGET_USER:$TARGET_GROUP" "$1" || true
}

uinstall() { # mode src dst
  install -m "$1" "$2" "$3"
  [ "$(id -u)" -eq 0 ] && chown "$TARGET_USER:$TARGET_GROUP" "$3" || true
}

fix_home() {
  sed -i -e "s|/home/miz|$TARGET_HOME|g" \
         -e "s|/run/user/1000|/run/user/$TARGET_UID|g" "$1"
}

# --- user directories -----------------------------------------------------
umkdir "$HOME/.config/sway/scripts"
for d in waybar fuzzel systemd/user alacritty foot mako gtk-3.0 gtk-4.0 \
         qt5ct/colors qt6ct/colors environment.d cava/themes micro/colorschemes \
         btop/themes featherpad wayvnc pipewire/pipewire.conf.d; do
  umkdir "$HOME/.config/$d"
done
for d in .local/bin .local/share .local/share/themes .themes Pictures/wallpapers Pictures/screenshots notes; do
  umkdir "$HOME/$d"
done

# --- sway ---------------------------------------------------------------
uinstall 0644 "$REPO_DIR/sway/config" "$HOME/.config/sway/config"
fix_home "$HOME/.config/sway/config"
for f in "$REPO_DIR/sway/scripts"/*.sh; do
  dst="$HOME/.config/sway/scripts/$(basename "$f")"
  uinstall 0755 "$f" "$dst"
  fix_home "$dst"
done

# --- waybar + fuzzel ----------------------------------------------------
uinstall 0644 "$REPO_DIR/waybar/config.jsonc" "$HOME/.config/waybar/config.jsonc"
uinstall 0644 "$REPO_DIR/waybar/style.css"    "$HOME/.config/waybar/style.css"
uinstall 0644 "$REPO_DIR/waybar/waybar.service" "$HOME/.config/systemd/user/waybar.service"
uinstall 0644 "$REPO_DIR/fuzzel/fuzzel.ini"   "$HOME/.config/fuzzel/fuzzel.ini"

# --- secondary laptop display: HEADLESS-1 + authenticated wayvnc ---------
uinstall 0600 "$REPO_DIR/wayvnc/config" "$HOME/.config/wayvnc/config"
fix_home "$HOME/.config/wayvnc/config"
uinstall 0644 "$REPO_DIR/wayvnc/laptop-display.service" "$HOME/.config/systemd/user/laptop-display.service"
fix_home "$HOME/.config/systemd/user/laptop-display.service"
# The VNC password is not stored in this public repo.  Use VNC_PASSWORD=...
# or let install.sh generate a random one (printed once below).
VNC_GENERATED=""
if grep -q '^password=CHANGE_ME_VNC_PASSWORD$' "$HOME/.config/wayvnc/config" 2>/dev/null; then
  VNC_PASSWORD="${VNC_PASSWORD:-}"
  if [ -z "$VNC_PASSWORD" ]; then
    VNC_PASSWORD="$(openssl rand -base64 32 | tr -dc 'A-Za-z0-9' | cut -c1-16)"
    VNC_GENERATED="$VNC_PASSWORD"
  fi
  VNC_ESC="$(printf '%s' "$VNC_PASSWORD" | sed -e 's/[\\&|]/\\&/g')"
  sed -i "s|^password=CHANGE_ME_VNC_PASSWORD\$|password=$VNC_ESC|" "$HOME/.config/wayvnc/config"
  sed -i "s|^username=.*|username=$TARGET_USER|" "$HOME/.config/wayvnc/config"
fi
# wayvnc needs a TLS cert/key plus an RSA key in traditional PKCS#1 format.
if [ ! -s "$HOME/.config/wayvnc/tls_key.pem" ]; then
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$HOME/.config/wayvnc/tls_key.pem" 2>/dev/null
  openssl req -new -x509 -key "$HOME/.config/wayvnc/tls_key.pem" \
    -out "$HOME/.config/wayvnc/tls_cert.pem" -days 3650 -subj "/CN=$(uname -n)" 2>/dev/null
  openssl genrsa -traditional -out "$HOME/.config/wayvnc/rsa_key.pem" 2048 2>/dev/null
  chmod 600 "$HOME/.config/wayvnc/tls_key.pem" "$HOME/.config/wayvnc/tls_cert.pem" "$HOME/.config/wayvnc/rsa_key.pem"
  [ "$(id -u)" -eq 0 ] && chown "$TARGET_USER:$TARGET_GROUP" "$HOME/.config/wayvnc/"*.pem || true
fi

# --- laptop speakers over Ethernet: VBAN sink + live mirror + volume sync -
uinstall 0644 "$REPO_DIR/pipewire/10-laptop-audio.conf" \
  "$HOME/.config/pipewire/pipewire.conf.d/10-laptop-audio.conf"
uinstall 0644 "$REPO_DIR/pipewire/laptop-audio.service" \
  "$HOME/.config/systemd/user/laptop-audio.service"
fix_home "$HOME/.config/systemd/user/laptop-audio.service"
uinstall 0644 "$REPO_DIR/pipewire/laptop-volume-sync.service" \
  "$HOME/.config/systemd/user/laptop-volume-sync.service"
fix_home "$HOME/.config/systemd/user/laptop-volume-sync.service"

# --- OnePlus 8T microphone user unit (optional; disabled by default to avoid
# USB keyboard latency because scrcpy shares the keyboard's USB controller)
uinstall 0644 "$REPO_DIR/system/user/oneplus-mic.service" \
  "$HOME/.config/systemd/user/oneplus-mic.service"

# --- Moonlit-Ember theming ----------------------------------------------
uinstall 0644 "$REPO_DIR/theme/alacritty/alacritty.toml" "$HOME/.config/alacritty/alacritty.toml"
uinstall 0644 "$REPO_DIR/theme/foot/foot.ini"            "$HOME/.config/foot/foot.ini"
uinstall 0644 "$REPO_DIR/theme/mako/config"              "$HOME/.config/mako/config"
uinstall 0644 "$REPO_DIR/theme/gtk-3.0/gtk.css"          "$HOME/.config/gtk-3.0/gtk.css"
uinstall 0644 "$REPO_DIR/theme/gtk-3.0/settings.ini"     "$HOME/.config/gtk-3.0/settings.ini"
uinstall 0644 "$REPO_DIR/theme/gtk-4.0/gtk.css"          "$HOME/.config/gtk-4.0/gtk.css"
uinstall 0644 "$REPO_DIR/theme/gtk-4.0/settings.ini"     "$HOME/.config/gtk-4.0/settings.ini"
uinstall 0644 "$REPO_DIR/theme/qt5ct/qt5ct.conf"         "$HOME/.config/qt5ct/qt5ct.conf"
uinstall 0644 "$REPO_DIR/theme/qt5ct/colors/moonlit-ember.conf" "$HOME/.config/qt5ct/colors/moonlit-ember.conf"
uinstall 0644 "$REPO_DIR/theme/qt6ct/qt6ct.conf"         "$HOME/.config/qt6ct/qt6ct.conf"
uinstall 0644 "$REPO_DIR/theme/qt6ct/colors/moonlit-ember.conf" "$HOME/.config/qt6ct/colors/moonlit-ember.conf"
uinstall 0644 "$REPO_DIR/theme/environment.d/theme.conf" "$HOME/.config/environment.d/theme.conf"
uinstall 0644 "$REPO_DIR/theme/pavucontrol.ini"          "$HOME/.config/pavucontrol.ini"
uinstall 0644 "$REPO_DIR/theme/mimeapps.list"            "$HOME/.config/mimeapps.list"
uinstall 0644 "$REPO_DIR/theme/cava/config"              "$HOME/.config/cava/config"
uinstall 0644 "$REPO_DIR/theme/cava/themes/moonlit-ember" "$HOME/.config/cava/themes/moonlit-ember"
uinstall 0644 "$REPO_DIR/theme/micro/settings.json"      "$HOME/.config/micro/settings.json"
uinstall 0644 "$REPO_DIR/theme/micro/colorschemes/moonlit-ember.micro" "$HOME/.config/micro/colorschemes/moonlit-ember.micro"
uinstall 0644 "$REPO_DIR/theme/btop/btop.conf"           "$HOME/.config/btop/btop.conf"
uinstall 0644 "$REPO_DIR/theme/btop/themes/moonlit-ember.theme" "$HOME/.config/btop/themes/moonlit-ember.theme"
uinstall 0644 "$REPO_DIR/theme/featherpad/fp.conf"       "$HOME/.config/featherpad/fp.conf"
uinstall 0644 "$REPO_DIR/theme/.bashrc"                  "$HOME/.bashrc"
uinstall 0644 "$REPO_DIR/theme/.bash_profile"            "$HOME/.bash_profile"
fix_home "$HOME/.config/qt5ct/qt5ct.conf"
fix_home "$HOME/.config/qt6ct/qt6ct.conf"

# --- custom launchers in ~/.local/bin + xwayland-warmup helper -----------
for f in "$REPO_DIR/local/bin"/*; do
  dst="$HOME/.local/bin/$(basename "$f")"
  uinstall 0755 "$f" "$dst"
  fix_home "$dst"
done
umkdir "$HOME/.local/share/xwayland-warmup/natives"
cp -a "$REPO_DIR/local/share/xwayland-warmup/." "$HOME/.local/share/xwayland-warmup/"
if [ "$(id -u)" -eq 0 ]; then
  chown -R "$TARGET_USER:$TARGET_GROUP" "$HOME/.local/share/xwayland-warmup"
fi

# --- GTK3/GTK4 theme in both legacy (~/.themes) and XDG locations --------
for themes_dir in "$HOME/.local/share/themes" "$HOME/.themes"; do
  rm -rf "$themes_dir/moonlit-ember"
  cp -a "$REPO_DIR/themes/moonlit-ember" "$themes_dir/moonlit-ember"
  [ "$(id -u)" -eq 0 ] && chown -R "$TARGET_USER:$TARGET_GROUP" "$themes_dir/moonlit-ember" || true
done

# --- Zen Browser userChrome/user.js (copied into existing profiles) -------
for profile in "$HOME"/.config/zen/*.Default* "$HOME"/.config/zen/*default*; do
  [ -d "$profile" ] || continue
  umkdir "$profile/chrome"
  uinstall 0644 "$REPO_DIR/theme/zen/user.js" "$profile/user.js"
  uinstall 0644 "$REPO_DIR/theme/zen/userChrome.css" "$profile/chrome/userChrome.css"
done

# --- GTK app settings ----------------------------------------------------
if command -v gsettings >/dev/null 2>&1; then
  as_user gsettings set org.gnome.desktop.interface gtk-theme 'moonlit-ember' 2>/dev/null || true
  as_user gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
  as_user gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic' 2>/dev/null || true
  as_user gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
  as_user gsettings set org.gnome.desktop.interface font-name 'JetBrainsMono Nerd Font 10' 2>/dev/null || true
  as_user gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 10' 2>/dev/null || true
fi

# --- wallpapers ----------------------------------------------------------
for f in "$REPO_DIR"/wallpapers/*.jpg; do
  uinstall 0644 "$f" "$HOME/Pictures/wallpapers/$(basename "$f")"
done

# --- user systemd units --------------------------------------------------
if command -v systemctl >/dev/null 2>&1; then
  as_user systemctl --user daemon-reload 2>/dev/null || true
  # oneplus-mic.service is intentionally NOT enabled; see README (USB keyboard lag)
  as_user systemctl --user disable oneplus-mic.service 2>/dev/null || true
  for unit in laptop-volume-sync.service; do
    if ! as_user systemctl --user enable "$unit" 2>/dev/null; then
      umkdir "$HOME/.config/systemd/user/default.target.wants"
      ln -sf "$HOME/.config/systemd/user/$unit" "$HOME/.config/systemd/user/default.target.wants/$unit" 2>/dev/null || true
      [ "$(id -u)" -eq 0 ] && chown -h "$TARGET_USER:$TARGET_GROUP" "$HOME/.config/systemd/user/default.target.wants/$unit" || true
    fi
  done
  as_user systemctl --user try-restart pipewire.service pipewire-pulse.service wireplumber.service 2>/dev/null || true
fi

echo "User configs installed in $HOME (.config, .local/bin, .local/share/xwayland-warmup, themes, wallpapers)."
if [ -n "$VNC_GENERATED" ]; then
  echo "VNC password generated and saved in $HOME/.config/wayvnc/config: $VNC_GENERATED"
  echo "Use the same password (VNC_PASSWORD=...) when running laptop/setup-laptop.sh on the laptop."
fi

# --- system-wide configs, helpers and services ---------------------------
if [ "$DO_SYSTEM" = 1 ]; then
  SUDO=""
  [ "$(id -u)" -ne 0 ] && SUDO=sudo
  SRC="$REPO_DIR/system"

  # GTK/env defaults + shell profile
  $SUDO install -d /etc/gtk-3.0 /etc/gtk-4.0 /etc/profile.d
  $SUDO install -m 0644 "$SRC/etc/gtk-3.0/settings.ini" /etc/gtk-3.0/settings.ini
  $SUDO install -m 0644 "$SRC/etc/gtk-4.0/settings.ini" /etc/gtk-4.0/settings.ini
  $SUDO install -m 0644 "$SRC/etc/profile.d/moonlit-ember.sh" /etc/profile.d/moonlit-ember.sh
  $SUDO install -m 0644 "$SRC/etc/environment" /etc/environment
  $SUDO install -m 0644 "$SRC/etc/hostname" /etc/hostname
  $SUDO install -m 0644 "$SRC/etc/locale.conf" /etc/locale.conf
  $SUDO install -m 0644 "$SRC/etc/vconsole.conf" /etc/vconsole.conf
  $SUDO install -m 0644 "$SRC/etc/hosts" /etc/hosts
  command -v hostnamectl >/dev/null 2>&1 && $SUDO hostnamectl set-hostname "$(cat "$SRC/etc/hostname")" 2>/dev/null || true
  $SUDO sh "$SRC/papirus-folders-ember.sh"

  # Performance tunables + pacman/journal cache caps
  $SUDO install -d /etc/sysctl.d /etc/systemd/journald.conf.d /etc/conf.d
  $SUDO install -m 0644 "$SRC/etc/sysctl.d/99-performance.conf" /etc/sysctl.d/99-performance.conf
  $SUDO install -m 0644 "$SRC/etc/sysctl.d/90-enp2s0-nat.conf" /etc/sysctl.d/90-enp2s0-nat.conf
  $SUDO sysctl -q -p /etc/sysctl.d/99-performance.conf 2>/dev/null || true
  $SUDO sysctl -q -w net.ipv4.ip_forward=1 2>/dev/null || true
  $SUDO install -m 0644 "$SRC/etc/systemd/zram-generator.conf" /etc/systemd/zram-generator.conf
  $SUDO install -m 0644 "$SRC/etc/systemd/journald.conf.d/10-size.conf" /etc/systemd/journald.conf.d/10-size.conf
  $SUDO systemctl restart systemd-journald 2>/dev/null || true
  $SUDO install -m 0644 "$SRC/etc/conf.d/pacman-contrib" /etc/conf.d/pacman-contrib

  # Ignore the USB keyboard's spurious hardware Sleep/Suspend key.  It was
  # suspending the desktop unprompted and triggering swayidle's before-sleep
  # lock; the Sway power menu's `systemctl suspend` still works.
  $SUDO install -d /etc/systemd/logind.conf.d
  $SUDO install -m 0644 "$SRC/etc/systemd/logind.conf.d/10-ignore-suspend-key.conf" \
    /etc/systemd/logind.conf.d/10-ignore-suspend-key.conf
  $SUDO systemctl reload systemd-logind 2>/dev/null || true

  # Direct Ethernet link to the desktop: desktop is 192.168.50.1 + DHCP server
  # with a fixed lease for the laptop (192.168.50.40), and shares the phone
  # USB-tether internet with it via NAT.
  $SUDO install -d /etc/systemd/network
  $SUDO install -m 0644 "$SRC/etc/systemd/network/"*.network /etc/systemd/network/
  $SUDO install -d /etc/systemd/system/sshd.service.d \
    /etc/systemd/system/systemd-networkd-wait-online.service.d
  $SUDO install -m 0644 "$SRC/etc/systemd/system/enp2s0-nat.service" /etc/systemd/system/enp2s0-nat.service
  $SUDO install -m 0644 "$SRC/etc/systemd/system/systemd-networkd-wait-online.service.d/10-any.conf" \
    /etc/systemd/system/systemd-networkd-wait-online.service.d/10-any.conf
  $SUDO install -m 0644 "$SRC/etc/systemd/system/sshd.service.d/10-laptop-address.conf" \
    /etc/systemd/system/sshd.service.d/10-laptop-address.conf

  # udev rules: CPU governor, SSD scheduler, EDL mode; OnePlus mic trigger is
  # installed as .disabled (scrcpy on the shared USB controller caused keyboard lag)
  $SUDO install -d /etc/udev/rules.d
  $SUDO install -m 0644 "$SRC/etc/udev/rules.d/"*.rules /etc/udev/rules.d/
  $SUDO rm -f /etc/udev/rules.d/99-oneplus-mic.rules
  $SUDO install -m 0644 "$SRC/etc/udev/rules.d/99-oneplus-mic.rules.disabled" /etc/udev/rules.d/99-oneplus-mic.rules.disabled
  $SUDO udevadm control --reload-rules 2>/dev/null || true

  # Ly display manager: autologin into Sway, Moonlit-Ember palette, clear_password
  if [ -d /etc/ly ] || [ -f /etc/ly/config.ini ]; then
    $SUDO install -d /etc/ly
    $SUDO install -m 0644 "$SRC/etc/ly/config.ini" /etc/ly/config.ini
    $SUDO sed -i \
      -e "s/^auto_login_service = .*/auto_login_service = ly-autologin/" \
      -e "s/^auto_login_user = .*/auto_login_user = $TARGET_USER/" \
      -e "s/^auto_login_session = .*/auto_login_session = sway/" \
      -e "s/^clear_password = .*/clear_password = true/" \
      /etc/ly/config.ini
  fi

  # Laptop -> desktop Ly login fallback: restricted SSH forced command on the
  # direct Ethernet link + root uinput injector into tty1 while Ly waits.
  $SUDO install -d /usr/local/libexec /usr/local/bin /etc/ssh/sshd_config.d
  $SUDO install -m 0755 "$SRC/usr/local/libexec/ly-keyinjectd" /usr/local/libexec/ly-keyinjectd
  for f in "$SRC/usr/local/bin/"*; do
    $SUDO install -m 0755 "$f" "/usr/local/bin/$(basename "$f")"
  done
  $SUDO install -m 0644 "$SRC/etc/systemd/system/ly-keyinject.service" /etc/systemd/system/ly-keyinject.service
  $SUDO install -m 0644 "$SRC/etc/ssh/sshd_config.d/10-laptop-ly-login.conf" \
    /etc/ssh/sshd_config.d/10-laptop-ly-login.conf

  $SUDO systemctl daemon-reload
  $SUDO systemctl enable --now enp2s0-nat.service ly-keyinject.service sshd.service 2>/dev/null || true
  $SUDO systemctl enable ly@tty1.service systemd-networkd.service systemd-resolved.service \
    systemd-timesyncd.service systemd-networkd-wait-online.service systemd-oomd.service \
    fstrim.timer paccache.timer reflector.timer 2>/dev/null || true
  $SUDO networkctl reload 2>/dev/null || true

  # Authorize the laptop's dedicated Ly-login key with a forced command.
  if [ -f "$REPO_DIR/laptop/ly-login.pub" ]; then
    $SUDO install -d -m 0700 -o "$TARGET_USER" -g "$TARGET_GROUP" "$TARGET_HOME/.ssh"
    $SUDO touch "$TARGET_HOME/.ssh/authorized_keys"
    $SUDO chown "$TARGET_USER:$TARGET_GROUP" "$TARGET_HOME/.ssh/authorized_keys"
    $SUDO chmod 600 "$TARGET_HOME/.ssh/authorized_keys"
    KEYDATA="$(awk '{print $2}' "$REPO_DIR/laptop/ly-login.pub")"
    if [ -n "$KEYDATA" ] && ! $SUDO grep -qF "$KEYDATA" "$TARGET_HOME/.ssh/authorized_keys"; then
      printf 'restrict,command="/usr/local/bin/ly-keyinject-client" %s\n' \
        "$(cat "$REPO_DIR/laptop/ly-login.pub")" | $SUDO tee -a "$TARGET_HOME/.ssh/authorized_keys" >/dev/null
    fi
  fi

  echo "System-wide defaults, Ethernet laptop link/NAT, Ly autologin, udev rules, and laptop lock-screen/Ly fallback configured."
  echo "Machine-specific boot/storage files (fstab, limine.conf, kernel cmdline, mkinitcpio, pacman mirrorlist) are in system/etc + system/boot — review UUIDs/PARTUUID before copying manually; see README.md."
fi

if [ "$DO_PACKAGES" = 1 ]; then
  SUDO=""
  [ "$(id -u)" -ne 0 ] && SUDO=sudo
  $SUDO pacman -S --needed --noconfirm - < "$REPO_DIR/packages/explicit.txt"
  if [ -s "$REPO_DIR/packages/aur.txt" ]; then
    if command -v yay >/dev/null 2>&1; then
      if [ "$(id -u)" -eq 0 ]; then
        as_user yay -S --needed --noconfirm - < "$REPO_DIR/packages/aur.txt" || true
      else
        yay -S --needed --noconfirm - < "$REPO_DIR/packages/aur.txt" || true
      fi
    else
      echo "AUR packages not installed yet (no yay): $(tr '\n' ' ' < "$REPO_DIR/packages/aur.txt")"
    fi
  fi
  echo "Packages installed."
fi

echo "Done — start Sway and press Super+Shift+c to reload (or reboot). Restart open GTK/Qt apps and Zen Browser to pick up the theme."
