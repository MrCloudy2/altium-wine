# 28 December 2026: four fixes, measured on the real desktop

Machine: i9-11900, RTX 3060 (620.85.02), kernel 7.4.0, KDE Wayland, 2560x1440 at 180 Hz, Xwayland 26.1.

## 0005 winex11: last frame of offscreen windows
A single mouse move in the 3D view became visible only after about half a second, because the window was copied before
the new frame had arrived. Now the copy is repeated when the X server reports new contents (XDamage).
Same test, old and new alternating, three runs each:

| | old | new |
|---|---|---|
| cursor delay in 3D | 519 ms | 15-19 ms |
| cursor moving in 3D | 85-90 fps | 115 fps |
| 3D orbit | 131-139 fps | 163-167 fps |
| 2D pan | 96-104 fps | 122-125 fps |

Needs libXdamage; without it the old behaviour remains.

## 0006 winex11: drag a maximized window
Dragging the title bar restores the window and moves it. A click does nothing, double-click still toggles (checked in a
nested KWin session). Not checked: two screens, auto-hiding taskbar, other desktops.

## 0007 win32u: freeze when a second board is closed (NVIDIA)
Open a board, close it, open it again, close it: Altium spins at 100% in vkDestroySwapchainKHR, inside NVIDIA's driver.
With X the program took 36 s to end instead of 2.9 s. It needs a large picture (2155x1193 hangs, 1675x963 does not) and
the real desktop; it did not happen on the test displays. Not the cause: present mode, present_wait and similar
extensions, explicit sync, Vulkan layers, second GPU, the offscreen window.
It does not happen while the first device of the process stays alive, so that one is kept (NVIDIA's driver only).
Result: no hang in 9 closes and one X, graphics memory does not grow. The driver bug itself is not fixed.
Not known: whether the tester's stuck close on AMD has another cause.

## 0008 server: too many mouse moves
Pictures per second of the 3D cursor, depending on how many mouse moves arrive per second:

| moves/s | 125 | 180 | 250 | 500 | 1000 |
|---|---|---|---|---|---|
| released version | 87 | 102 | 32 | 4 | 4 |
| with 0005-0007 | 117 | 134 | 22 | 4 | 3 |
| with 0008 too | 114 | 124 | 138 | 140 | 136 |

Altium handles every move and repaints only when none is waiting. The server now queues a move at most every 6 ms; clicks
and keys are not delayed and keep their order. Orbit and pan are unchanged. Measured with generated input, one run each (then three full passes at 250 and 1000: 134-139 fps);
not yet confirmed by hand with a real mouse.

## Seen, not a fault of Wine as far as known
- The 70 MB board opens in about 36 s. The main thread computes in Altium's own .NET code. Compare with Windows.
- Dragging a panel edge shows a thin guide line and moves the panel on release.
- MicrosoftEdgeUpdate.exe keeps the Wine session alive for minutes after Altium has ended.

## Release 1.0: what was tested
- Update from runtime 1 to runtime 2 with `setup.sh` on a copy of a real installation; Altium runs, prefix not changed.
- `setup.sh` from zero in clean Arch and Fedora 45 containers, up to the Altium installer.
- `tools/build-wine.sh` in clean Ubuntu 26.04 and openSUSE Tumbleweed containers: about 18 minutes.
- Flatpak: first start from zero up to the Altium installer window; then a copy of an installation, full benchmark twice, no
  failures, the same speed as `setup.sh`.
- Trap: starting an existing prefix with a Wine whose `wine.inf` has another date makes Wine update the prefix. That can wait
  forever for a hidden question unless mscoree and mshtml are disabled for that step.
