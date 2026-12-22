# 2026-12-22: first AMD test

Tester: Arch Linux, KDE Wayland, i5-10400F, RX 9070 (RADV, Mesa 26.3.2). Installed; PCB editing works, 3D is smooth.
Both faults below also happen on NVIDIA and are fixed by the `ui-fixes` step in `setup.sh` (checked on NVIDIA only).

- **Wide apostrophe in "Don't Save".** The dialog is WPF, whose fallback list starts with Segoe UI. With that font
  missing, U+2019 was taken from Microsoft YaHei. Fix: Wine font replacement Segoe UI -> Arial.
- **Black context menu in Manufacturer Part Search.** A layered WPF window drawn through Direct3D 9 (DXVK) and copied
  to the window with UpdateLayeredWindow; the copied pixels are black. Fix: WPF's own switch for software drawing,
  `HKCU\Software\Microsoft\Avalon.Graphics` DisableHWAcceleration=1. The cause inside Wine or DXVK was not found.
- **Routing with polygons lags.** While routing on the test board, 74% of the main thread's CPU time was in code
  outside Wine's libraries (Altium itself), but that thread was only about half busy. Blender was using the GPU and CPU
  at the time, so the frame rates (3-11 fps) say little. To repeat on an idle machine, with and without polygons.
