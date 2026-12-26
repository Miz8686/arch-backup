#!/bin/sh
# Recolor the Papirus folder icons to Moonlit-Ember copper/peach (run as root).
# Mirrors what is applied on this machine: all folder/user folder symlinks switch
# to the "orange" variants, then the orange SVG fills are replaced with
# #cb8661 (copper), #e0a17d (bright peach) and #5a3a2b (deep ember shadow).
set -eu

SIZES="22x22 24x24 32x32 48x48 64x64"

for theme in Papirus Papirus-Dark; do
  for size in $SIZES; do
    dir="/usr/share/icons/$theme/$size/places"
    [ -d "$dir" ] || continue
    for f in "$dir"/folder-orange*.svg "$dir"/user-orange*.svg; do
      [ -f "$f" ] && [ ! -L "$f" ] || continue
      name=$(basename "$f")
      ln -sf "$name" "$dir/${name/-orange/}"
    done
  done
done

python3 - <<'PY'
import glob
repl = {'#dd772f': '#cb8661', '#ee923a': '#e0a17d', '#533314': '#5a3a2b'}
for pat in ('folder-orange*.svg', 'user-orange*.svg'):
    for f in glob.glob('/usr/share/icons/Papirus*/**/places/' + pat, recursive=True):
        try:
            s = open(f, encoding='utf-8').read()
        except Exception:
            continue
        o = s
        for a, b in repl.items():
            s = s.replace(a, b)
        if s != o:
            open(f, 'w', encoding='utf-8').write(s)
PY

gtk-update-icon-cache -qf /usr/share/icons/Papirus-Dark 2>/dev/null || true
gtk-update-icon-cache -qf /usr/share/icons/Papirus 2>/dev/null || true
echo "Papirus folders recolored to Moonlit-Ember copper."
