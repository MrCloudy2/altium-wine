#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Isolated GPU-accelerated X display (:7) for UI automation: headless KWin +
# rootful Xwayland. XTest input (xwin.py) works here and never touches the
# user's pointer. Usage: [WIDTH=2560 HEIGHT=1440] testdisplay.sh start|stop   then DISPLAY=:7 ./altium.sh
D="${XDG_RUNTIME_DIR:?}/altium-testdisplay"; mkdir -p "$D"
case "$1" in
start)
  setsid env -u DISPLAY -u WAYLAND_DISPLAY dbus-run-session -- kwin_wayland --virtual --width $((${WIDTH:-1600} + 100)) --height $((${HEIGHT:-1000} + 100)) \
    --no-lockscreen --no-global-shortcuts --socket altium-test >"$D/kwin.log" 2>&1 & echo $! >"$D/kwin.pid"
  for i in $(seq 40); do [ -S "$XDG_RUNTIME_DIR/altium-test" ] && break; sleep .25; done
  WAYLAND_DISPLAY=altium-test setsid Xwayland :7 -geometry "${WIDTH:-1600}x${HEIGHT:-1000}" -ac >"$D/xwl.log" 2>&1 & echo $! >"$D/xwl.pid"
  for i in $(seq 40); do DISPLAY=:7 xdpyinfo >/dev/null 2>&1 && { echo ":7 ready"; exit 0; }; sleep .25; done
  echo "failed, see $D" >&2; exit 1 ;;
kwin)  # real KWin session (window manager + compositor) nested in :7; its Xwayland is :8 (see kwin8.display)
  mkdir -p "$D/cfg"; printf '[Xwayland]\nXwaylandEisNoPrompt=true\n[Windows]\nFocusStealingPreventionLevel=0\n' >"$D/cfg/kwinrc"
  printf '#!/bin/sh\necho $DISPLAY >"%s"\nexec sleep infinity\n' "$D/kwin8.display" >"$D/inner.sh"; chmod +x "$D/inner.sh"
  setsid env -u WAYLAND_DISPLAY DISPLAY=:7 XDG_CONFIG_HOME="$D/cfg" dbus-run-session -- kwin_wayland --x11-display :7 \
    --width "${WIDTH:-1600}" --height "${HEIGHT:-1000}" --no-lockscreen --no-global-shortcuts --socket altium-test8 --xwayland \
    "$D/inner.sh" >"$D/kwin8.log" 2>&1 & echo $! >"$D/kwin8.pid"
  for i in $(seq 60); do [ -s "$D/kwin8.display" ] && break; sleep .25; done; cat "$D/kwin8.display" ;;
stop) kill -- -$(cat "$D/kwin8.pid") 2>/dev/null; rm -f "$D/kwin8.display"; kill $(cat "$D/xwl.pid") 2>/dev/null; kill -- -$(cat "$D/kwin.pid") 2>/dev/null; true ;;
*) echo "usage: $0 start|kwin|stop" >&2; exit 2 ;;
esac
