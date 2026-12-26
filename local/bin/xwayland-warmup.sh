#!/bin/bash
# Wake XWayland and wait until it actually reports display modes.
# (Cold XWayland answers mode queries with an empty list for a moment,
#  which crashes old LWJGL2 games. PolyMC runs this as pre-launch command.)
export DISPLAY="${DISPLAY:-:0}"
W="$HOME/.local/share/xwayland-warmup"
for i in $(seq 1 30); do
  if /usr/lib/jvm/java-8-openjdk/jre/bin/java -Djava.library.path=$W/natives \
      -cp $W:$W/lwjgl.jar TestModes 2>/dev/null | grep -q " x "; then
    exit 0
  fi
  sleep 1
done
exit 0
