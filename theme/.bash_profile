#
# ~/.bash_profile
#

# Custom launchers (colin, nfsu2, mc-java, xwayland-warmup)
export PATH="$HOME/.local/bin:$PATH"

[[ -f ~/.bashrc ]] && . ~/.bashrc

# Wayland app theming + native Wayland for Firefox/Zen (LY -> sway inherits this)
export GTK_THEME=moonlit-ember
export QT_QPA_PLATFORMTHEME=qt6ct
export QT_STYLE_OVERRIDE=Fusion
export MOZ_ENABLE_WAYLAND=1
export LIBVA_DRIVER_NAME=i965
export XCURSOR_THEME=Bibata-Modern-Classic
export XCURSOR_SIZE=24
