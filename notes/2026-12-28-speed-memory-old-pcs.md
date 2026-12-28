# 28 December 2026: speed, memory and older PCs (patches 0009, 0010, runtime 11.23-3)

## Runtime 11.23-2 did not start on many processors
`wineserver: CPU ISA level is lower than required` on an i7-3520M (x86-64-v2). The code was generic, but `crt1.o` of CachyOS
marks every program linked with it as needing x86-64-v4 (AVX-512). Only `wineserver` was affected (libraries do not get the
marker). Tests in containers did not show it, because they use the processor of the host.
Now `tools/build-modules.sh` builds in a plain Arch container and `make-runtime.sh` refuses such files.

## Schematics (0009, d2d1)
A large schematic is about 14,000 draws per picture. Every one set all states and filled 3 to 4 constant buffers.
Solid shapes and text are now collected and drawn together, glyphs come from an atlas. A batch ends at anything that must
see the result (other brushes, layers, GDI, reading or changing the target).

| Large schematic, test display | 1.0 | now |
|---|---|---|
| RTX 3060: pan / zoom | 41 / 35 fps | 101 to 113 / 98 fps |
| Intel UHD, Vulkan: pan / zoom | 40 / 12 fps | 88 / 69 fps |
| "Slow PC": pan / zoom | 16 / 4.6 fps | 61 / 49 fps |
| Zoom, delay | 30 ms | 18 to 24 ms |

"Slow PC" is the same computer with 2 cores at 75% of their time, 6 GB and the Intel graphics. On a real i7-3520M with a
Radeon HD 7550M, a synthetic picture with 12,000 lines and 2,500 labels went from 3.4 / 2.2 to 19 / 16 fps.
Pictures: batches alone are identical in 8 of 8 views; with the glyph cache at most 157 of 1.6 million pixels differ slightly.
Wine's d2d1 tests give the same result as before with DXVK, and no failure with OpenGL (also on the Radeon).

## Memory (0010, ntdll)
Altium's libraries have sections aligned to 512 bytes. Linux cannot map those, so Wine read about 700 MB into private memory
of every process. With `$WINEPREFIX/image-cache/` an aligned copy is kept on the disk and mapped. Checked: replaced file,
damaged copy, read-only folder, no folder. Without the folder Wine works as before.

| Private memory | 1.0 | now |
|---|---|---|
| After the start | 1385 MB | 794 MB |
| Large board (AFCKU) | 3277 MB | 2619 MB |

## Graphics cards without Vulkan 1.3
DXVK cannot run there. `bin/vkcheck` (tools/vkcheck.c) looks for a real graphics card with Vulkan 1.3; without one, `altium.sh`
uses Wine's own Direct3D on OpenGL (large schematic 69 / 56 fps instead of 90 / 78). Known errors there: no 3D cursor, some pad holes drawn closed.

## What is left is mostly not Wine
- Opening the large board: under 10% of the processor time is in Wine, the rest in Altium and .NET.
- Double-click on a file: Altium starts a second complete X2.EXE (1.4 s, .NET starting up) which hands over the name. Opening
  the document itself takes 56 ms. Reading the fonts is about 50 ms of it, .NET settings change nothing.

## Traps
- A display without a window manager (`tools/testdisplay.sh start`) keeps an empty window after the Messages panel is closed, and
  the benchmark then measures that. Use `tools/testdisplay.sh kwin` for `full.scn`.
- On a PC with two graphics cards the test display must run on the card that is tested, otherwise the copy between the cards
  is measured (or nothing is shown).
- Another runtime in the same prefix: Wine updates the prefix when the date of `wine.inf` differs. Run `wineboot -u` first.

## All values, 1.0 and 2.0 in turns, 3 runs each, hidden display 2560x1440
Median. Windows is from the [comparison](2026-12-28-windows-comparison.md).

| Test | Value | 2.0 | 1.0 | Windows |
|---|---|---|---|---|
| app.start | ready | 12969 | 14523 | 10024 |
| mem.start | memory | 1395 | 1679 | 946 |
| menu.file | drawn | 73 | 72 | 81 |
| menu.view | drawn | 61 | 61 | 62 |
| menu.panels_button | drawn | 78 | 80 | 81 |
| dialog.preferences | drawn | 169 | 168 | 393 |
| window.restore | settled | 264 | 251 | 351 |
| window.resize_small | settled | 126 | 128 | 91 |
| window.resize_big | settled | 147 | 127 | 99 |
| window.maximize | settled | 234 | 239 | 329 |
| project.open_small | settled | 1936 | 2046 | 2306 |
| sch.open_small | settled | 4061 | 4232 | 1971 |
| sch.open_second | settled | 2598 | 2729 | 1353 |
| sch.small.pan | fps | 162 | 161 | 171 |
| sch.small.zoom | fps | 99 | 98 | 100 |
| sch.small.scroll | fps | 100 | 100 | 100 |
| sch.small.hover | fps | 24 | 24 | 22 |
| sch.small.zoom_lag | lag | 22 | 21 | 12 |
| sch.menu_context | drawn | 298 | 292 | 191 |
| sch.menu_place | drawn | 21 | 21 | 21 |
| sch.panel_properties_toggle1 | settled | 398 | 401 | 423 |
| sch.panel_properties_toggle2 | settled | 43 | 56 | 39 |
| sch.panel_filter_toggle1 | settled | 95 | 92 | 72 |
| sch.panel_filter_toggle2 | settled | 46 | 54 | 42 |
| pcb.open_small | settled | 8546 | 8502 | 6515 |
| pcb.small.2d_pan | fps | 154 | 148 | 160 |
| pcb.small.2d_zoom | fps | 99 | 100 | 100 |
| pcb.small.2d_hover | fps | 142 | 142 | 151 |
| pcb.small.2d_zoom_lag | lag | 32 | 32 | 29 |
| pcb.menu_context | drawn | 209 | 205 | 134 |
| pcb.menu_design | drawn | 95 | 93 | 53 |
| pcb.panel_viewconfig | drawn | 549 | 531 | 442 |
| pcb.panel_properties_toggle1 | settled | 1217 | 1217 | 1028 |
| pcb.panel_properties_toggle2 | settled | 44 | 54 | 41 |
| pcb.small.to_3d_first | settled | 418 | 427 | 408 |
| pcb.small.3d_orbit | fps | 154 | 158 | 174 |
| pcb.small.3d_pan | fps | 158 | 161 | 178 |
| pcb.small.3d_zoom | fps | 159 | 171 | 179 |
| pcb.small.3d_cursor | fps | 120 | 127 | 157 |
| pcb.small.3d_cursor_fast_mouse | fps | 122 | 122 | 163 |
| pcb.small.3d_cursor_lag | lag | 17 | 21 | 18 |
| pcb.small.flip | settled | 610 | 571 | 526 |
| pcb.small.flip_back | settled | 591 | 570 | 535 |
| pcb.small.to_2d | settled | 894 | 900 | 959 |
| pcb.small.to_3d_again | settled | 1043 | 1020 | 1055 |
| mem.small | memory | 2702 | 2997 | 1555 |
| tab.pcb_to_sch | settled | 196 | 209 | 306 |
| tab.sch_to_pcb | settled | 350 | 597 | 1093 |
| project.open_large | settled | 2518 | 2734 | 2773 |
| sch.open_large | settled | 4032 | 4088 | 2011 |
| sch.large.pan | fps | 102 | 41 | 56 |
| sch.large.zoom | fps | 79 | 28 | 62 |
| sch.large.zoom_lag | lag | 37 | 37 | 23 |
| pcb.open_large | settled | 38179 | 37932 | 32040 |
| pcb.large.2d_pan | fps | 70 | 71 | 79 |
| pcb.large.2d_zoom | fps | 56 | 56 | 61 |
| pcb.large.2d_hover | fps | 163 | 163 | 178 |
| pcb.large.2d_zoom_lag | lag | 47 | 37 | 39 |
| pcb.large.to_3d_first | settled | 1007 | 1037 | 1027 |
| pcb.large.3d_orbit | fps | 65 | 65 | 70 |
| pcb.large.3d_zoom | fps | 55 | 58 | 61 |
| pcb.large.3d_cursor | fps | 125 | 132 | 178 |
| pcb.large.3d_cursor_fast_mouse | fps | 123 | 123 | 178 |
| mem.large | memory | 4979 | 5309 | 3425 |
| app.close | exit | 2562 | 2808 | 1923 |
