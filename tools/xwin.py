#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""Screenshot / drive the Wine Desktop window (XWayland) only.

Usage:
  xwin.py info                      window id, geometry
  xwin.py shot OUT.png [x y w h]    screenshot of the window (optional crop)
  xwin.py move X Y                  move pointer (window-relative)
  xwin.py click X Y [button] [n]    click at window-relative coords
  xwin.py drag X1 Y1 X2 Y2          left-drag
  xwin.py scroll X Y up|down [n]
  xwin.py key KEYSPEC...            e.g. Return, Escape, ctrl+o, alt+f, 3
  xwin.py type TEXT                 type ASCII text

Coordinates are relative to the Wine Desktop window's top-left (= Windows
screen coords inside the virtual desktop). Uses XTest via ctypes; only X11
(XWayland) clients receive these events.
"""
import ctypes as C
import ctypes.util
import os
import subprocess
import sys
import time

DISPLAY = os.environ.get("DISPLAY", ":0")
x11 = C.cdll.LoadLibrary("libX11.so.6")
xtst = C.cdll.LoadLibrary("libXtst.so.6")

x11.XOpenDisplay.restype = C.c_void_p
x11.XOpenDisplay.argtypes = [C.c_char_p]
x11.XDefaultRootWindow.restype = C.c_ulong
x11.XDefaultRootWindow.argtypes = [C.c_void_p]
x11.XInternAtom.restype = C.c_ulong
x11.XInternAtom.argtypes = [C.c_void_p, C.c_char_p, C.c_int]
x11.XGetWindowProperty.argtypes = [C.c_void_p, C.c_ulong, C.c_ulong, C.c_long, C.c_long, C.c_int,
                                   C.c_ulong, C.POINTER(C.c_ulong), C.POINTER(C.c_int),
                                   C.POINTER(C.c_ulong), C.POINTER(C.c_ulong),
                                   C.POINTER(C.c_void_p)]
x11.XFetchName.argtypes = [C.c_void_p, C.c_ulong, C.POINTER(C.c_char_p)]
x11.XTranslateCoordinates.argtypes = [C.c_void_p, C.c_ulong, C.c_ulong, C.c_int, C.c_int,
                                      C.POINTER(C.c_int), C.POINTER(C.c_int), C.POINTER(C.c_ulong)]
x11.XKeysymToKeycode.argtypes = [C.c_void_p, C.c_ulong]
x11.XKeysymToKeycode.restype = C.c_ubyte
x11.XStringToKeysym.argtypes = [C.c_char_p]
x11.XStringToKeysym.restype = C.c_ulong
x11.XFlush.argtypes = [C.c_void_p]
x11.XRaiseWindow.argtypes = [C.c_void_p, C.c_ulong]
x11.XSetInputFocus.argtypes = [C.c_void_p, C.c_ulong, C.c_int, C.c_ulong]


class XWindowAttributes(C.Structure):
    _fields_ = [("x", C.c_int), ("y", C.c_int), ("width", C.c_int), ("height", C.c_int),
                ("border_width", C.c_int), ("depth", C.c_int), ("visual", C.c_void_p),
                ("root", C.c_ulong), ("class", C.c_int), ("bit_gravity", C.c_int),
                ("win_gravity", C.c_int), ("backing_store", C.c_int),
                ("backing_planes", C.c_ulong), ("backing_pixel", C.c_ulong),
                ("save_under", C.c_int), ("colormap", C.c_ulong),
                ("map_installed", C.c_int), ("map_state", C.c_int),
                ("all_event_masks", C.c_long), ("your_event_mask", C.c_long),
                ("do_not_propagate_mask", C.c_long), ("override_redirect", C.c_int),
                ("screen", C.c_void_p)]


x11.XGetWindowAttributes.argtypes = [C.c_void_p, C.c_ulong, C.POINTER(XWindowAttributes)]
xtst.XTestFakeMotionEvent.argtypes = [C.c_void_p, C.c_int, C.c_int, C.c_int, C.c_ulong]
xtst.XTestFakeButtonEvent.argtypes = [C.c_void_p, C.c_uint, C.c_int, C.c_ulong]
xtst.XTestFakeKeyEvent.argtypes = [C.c_void_p, C.c_uint, C.c_int, C.c_ulong]

dpy = x11.XOpenDisplay(DISPLAY.encode())
if not dpy:
    sys.exit("cannot open display " + DISPLAY)
root = x11.XDefaultRootWindow(dpy)


def client_windows():
    atom = x11.XInternAtom(dpy, b"_NET_CLIENT_LIST", 1)
    if not atom:  # no window manager
        return []
    t, f, n, after = C.c_ulong(), C.c_int(), C.c_ulong(), C.c_ulong()
    data = C.c_void_p()
    x11.XGetWindowProperty(dpy, root, atom, 0, 1024, 0, 0, C.byref(t), C.byref(f),
                           C.byref(n), C.byref(after), C.byref(data))
    if not data.value:
        return []
    arr = C.cast(data, C.POINTER(C.c_ulong))
    return [arr[i] for i in range(n.value)]


def name(w):
    p = C.c_char_p()
    x11.XFetchName(dpy, w, C.byref(p))
    return p.value.decode(errors="replace") if p.value else ""


x11.XQueryTree.argtypes = [C.c_void_p, C.c_ulong, C.POINTER(C.c_ulong), C.POINTER(C.c_ulong),
                           C.POINTER(C.POINTER(C.c_ulong)), C.POINTER(C.c_uint)]


def root_children():
    """Top-level windows when no window manager runs (tools/testdisplay.sh)."""
    r, p, n = C.c_ulong(), C.c_ulong(), C.c_uint()
    arr = C.POINTER(C.c_ulong)()
    x11.XQueryTree(dpy, root, C.byref(r), C.byref(p), C.byref(arr), C.byref(n))
    return [arr[i] for i in range(n.value)]


def find_wine_desktop():
    if os.environ.get("XWIN_ROOT"):  # drive the whole (test) display
        return root
    for w in client_windows() or root_children():
        if name(w) == "Wine Desktop":
            return w
    sys.exit("Wine Desktop window not found")


WIN = find_wine_desktop()


def geom():
    a = XWindowAttributes()
    x11.XGetWindowAttributes(dpy, WIN, C.byref(a))
    rx, ry, child = C.c_int(), C.c_int(), C.c_ulong()
    x11.XTranslateCoordinates(dpy, WIN, root, 0, 0, C.byref(rx), C.byref(ry), C.byref(child))
    return rx.value, ry.value, a.width, a.height


class XClientMessageEvent(C.Structure):
    _fields_ = [("type", C.c_int), ("serial", C.c_ulong), ("send_event", C.c_int),
                ("display", C.c_void_p), ("window", C.c_ulong), ("message_type", C.c_ulong),
                ("format", C.c_int), ("data", C.c_long * 5)]


class XEvent(C.Union):
    _fields_ = [("xclient", XClientMessageEvent), ("pad", C.c_long * 24)]


x11.XSendEvent.argtypes = [C.c_void_p, C.c_ulong, C.c_int, C.c_long, C.POINTER(XEvent)]


def activate():
    ev = XEvent()
    ev.xclient.type = 33  # ClientMessage
    ev.xclient.send_event = 1
    ev.xclient.window = WIN
    ev.xclient.message_type = x11.XInternAtom(dpy, b"_NET_ACTIVE_WINDOW", 0)
    ev.xclient.format = 32
    ev.xclient.data[0] = 2  # source: pager
    ev.xclient.data[1] = 0
    mask = (1 << 20) | (1 << 19)  # SubstructureRedirect | SubstructureNotify
    x11.XSendEvent(dpy, root, 0, mask, C.byref(ev))
    x11.XFlush(dpy)


def move(x, y):
    ox, oy, _, _ = geom()
    xtst.XTestFakeMotionEvent(dpy, -1, ox + x, oy + y, 0)
    x11.XFlush(dpy)
    time.sleep(0.05)


def button(b, down):
    xtst.XTestFakeButtonEvent(dpy, b, 1 if down else 0, 0)
    x11.XFlush(dpy)


def click(x, y, b=1, n=1):
    move(x, y)
    time.sleep(0.1)
    for _ in range(n):
        button(b, True); time.sleep(0.04); button(b, False); time.sleep(0.08)


MOD = {"ctrl": "Control_L", "shift": "Shift_L", "alt": "Alt_L", "super": "Super_L"}


def keycode(ks):
    sym = x11.XStringToKeysym(ks.encode())
    if not sym:
        sys.exit("unknown keysym " + ks)
    return x11.XKeysymToKeycode(dpy, sym)


def key(spec):
    parts = spec.split("+")
    mods = [keycode(MOD[p.lower()]) for p in parts[:-1]]
    k = keycode(parts[-1])
    for m in mods:
        xtst.XTestFakeKeyEvent(dpy, m, 1, 0)
    xtst.XTestFakeKeyEvent(dpy, k, 1, 0)
    xtst.XTestFakeKeyEvent(dpy, k, 0, 0)
    for m in reversed(mods):
        xtst.XTestFakeKeyEvent(dpy, m, 0, 0)
    x11.XFlush(dpy)
    time.sleep(0.08)


SPECIAL = {" ": "space", ".": "period", ",": "comma", "/": "slash", "\\": "backslash",
           "-": "minus", "_": "shift+minus", ":": "shift+semicolon", ";": "semicolon",
           "'": "apostrophe", '"': "shift+apostrophe", "(": "shift+9", ")": "shift+0",
           "\n": "Return", "=": "equal", "*": "shift+8"}


def type_text(s):
    for ch in s:
        if ch in SPECIAL:
            key(SPECIAL[ch])
        elif ch.isupper():
            key("shift+" + ch.lower())
        else:
            key(ch)


def shot(out, crop=None):
    tmp = out + ".full.png"
    subprocess.run(["import", "-silent", "-window", hex(WIN), tmp], check=True)
    if crop:
        x, y, w, h = crop
        subprocess.run(["magick", tmp, "-crop", f"{w}x{h}+{x}+{y}", "+repage", out], check=True)
        os.remove(tmp)
    else:
        os.replace(tmp, out)
    print(out)


def main(a):
    cmd = a[0]
    if cmd == "info":
        print(hex(WIN), name(WIN), "geom(x,y,w,h)=", geom())
    elif cmd == "activate":
        activate()
    elif cmd == "shot":
        shot(a[1], tuple(map(int, a[2:6])) if len(a) >= 6 else None)
    elif cmd == "move":
        move(int(a[1]), int(a[2]))
    elif cmd == "click":
        click(int(a[1]), int(a[2]), int(a[3]) if len(a) > 3 else 1, int(a[4]) if len(a) > 4 else 1)
    elif cmd == "drag":
        x1, y1, x2, y2 = map(int, a[1:5])
        move(x1, y1); button(1, True); time.sleep(0.1)
        for i in range(1, 11):
            move(x1 + (x2 - x1) * i // 10, y1 + (y2 - y1) * i // 10)
        button(1, False)
    elif cmd == "stress":
        # stress pan|zoom|rotate|move X Y SECONDS: continuous input at 125 Hz, prints events sent
        import math
        mode, x, y, secs = a[1], int(a[2]), int(a[3]), float(a[4])
        ox, oy, _, _ = geom()
        shift = keycode("Shift_L")
        move(x, y); time.sleep(0.2)
        if mode == "rotate":
            xtst.XTestFakeKeyEvent(dpy, shift, 1, 0)
        if mode in ("pan", "rotate"):
            button(3, True)
        t0 = time.time(); n = 0
        while time.time() - t0 < secs:
            ph = (time.time() - t0) * 2.5
            if mode == "zoom":
                b = 4 if int(ph * 0.8) % 2 == 0 else 5
                if n % 4 == 0:
                    button(b, True); button(b, False)
            else:
                xtst.XTestFakeMotionEvent(dpy, -1, ox + int(x + 180 * math.sin(ph)), oy + int(y + 110 * math.sin(ph * 1.7)), 0)
                x11.XFlush(dpy)
            n += 1
            time.sleep(0.008)
        if mode in ("pan", "rotate"):
            button(3, False)
        if mode == "rotate":
            xtst.XTestFakeKeyEvent(dpy, shift, 0, 0); x11.XFlush(dpy)
        print(mode, "events", n)
    elif cmd == "scroll":
        b = 4 if a[3] == "up" else 5
        move(int(a[1]), int(a[2]))
        for _ in range(int(a[4]) if len(a) > 4 else 1):
            button(b, True); button(b, False); time.sleep(0.05)
    elif cmd == "key":
        for k in a[1:]:
            key(k)
    elif cmd == "type":
        type_text(" ".join(a[1:]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
