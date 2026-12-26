#!/bin/bash
# Lock: live screenshot + blur/vignette (one-time cost, fine on HD 2500),
# Moonlit-Ember indicator + clock

# privacy: drop clipboard history the moment the screen locks
cliphist wipe >/dev/null 2>&1 || true

swaylock -f \
  --screenshots \
  --effect-blur 7x5 \
  --effect-vignette 0.5:0.5 \
  --fade-in 0.2 \
  --clock --timestr "%H:%M" --datestr "%a, %d %b" \
  --font "JetBrainsMono Nerd Font" \
  --indicator --indicator-radius 90 --indicator-thickness 8 \
  --ring-color cb8661 \
  --key-hl-color e0a17d \
  --line-color 00000000 \
  --inside-color 131b1d \
  --inside-ver-color 1a2527 \
  --ring-ver-color 7e9ba8 \
  --inside-wrong-color 131b1d \
  --ring-wrong-color c9614f \
  --separator-color 00000000 \
  --text-color eadfd2 \
  --show-failed-attempts
