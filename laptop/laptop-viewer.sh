#!/bin/sh
# Fullscreen TigerVNC viewer for the desktop secondary display (HEADLESS-1 via wayvnc).
# Runs from LXQt autostart; waits for the desktop VNC server to be reachable.
# -RemoteResize=0 keeps the remote HEADLESS-1 output at its configured 1366x768
# (otherwise TigerVNC resizes it to the local viewer window size on connect).
while true; do
  if timeout 1 bash -c "</dev/tcp/192.168.50.1/5900" 2>/dev/null; then
    VNC_USERNAME=miz VNC_PASSWORD=CHANGE_ME_VNC_PASSWORD \
      vncviewer -FullScreen -FullScreenMode=Current -FullscreenSystemKeys=1 \
        -Shared=1 -ReconnectOnError=0 -AlertOnFatalError=0 \
        -RemoteResize=0 -SecurityTypes=RA2_256,RA2 \
        192.168.50.1:5900 &
    vpid=$!

    # On some boots Openbox maps the viewer maximized instead of fullscreen,
    # leaving the LXQt panel/titlebar visible.  Force EWMH fullscreen (via
    # TigerVNC's Ctrl+Alt+Return shortcut) if it did not stick on its own.
    wid=""
    for _ in $(seq 1 40); do
      wid="$(xdotool search --onlyvisible --class vncviewer 2>/dev/null | head -1 || true)"
      [ -n "$wid" ] && break
      sleep 0.25
    done
    if [ -n "$wid" ]; then
      sleep 0.5
      case "$(xprop -id "$wid" _NET_WM_STATE 2>/dev/null || true)" in
        *FULLSCREEN*) ;;
        *) xdotool windowactivate "$wid" key ctrl+alt+Return 2>/dev/null || true ;;
      esac
    fi
    wait "$vpid"
  fi
  sleep 2
done
