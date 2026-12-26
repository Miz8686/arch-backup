#!/bin/bash
# Powermenu — fuzzel dmenu, matches Moonlit-Ember theme
choice=$(printf "  Lock\n󰍃  Logout\n󰜉  Reboot\n  Shutdown\n󰤄  Suspend" | fuzzel --dmenu --prompt="⏻ " --lines=5 --width=20)
case "$choice" in
  *Lock)    ~/.config/sway/scripts/lock.sh ;;
  *Logout)  swaymsg exit ;;
  *Reboot)  systemctl reboot ;;
  *Shutdown) systemctl poweroff ;;
  *Suspend) systemctl suspend ;;
esac
