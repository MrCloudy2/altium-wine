# 28 December 2026: Windows and Linux compared

Made with `benchmark/report.py`, three runs each on the same PC. Linux ran with the normal processor setting (powersave),
Windows with High performance. "Ours" means slower on Linux, not that the cause is known.

By hand on Windows (one try each, done by an AI agent, no Linux number yet for routing):
- Panel edge: only a thin line moves, the panel follows on release. The same as on Linux, so this is Altium's design.
- Maximized window dragged by its title bar: restores at once and follows the mouse.
- Routing near large polygons on AFCKU: only about 6 visible updates per second. So the lag is there on Windows too.
- Closing with X while AFCKU is open: 3.1 s.

Trap: with the second monitor switched off, Windows held most drawing at about 60 fps. Both monitors were on for this run.

| | Windows | Linux |
|---|---|---|
| cpu | 11th Gen Intel(R) Core(TM) i9-11900 @ 2.50GHz | 11th Gen Intel(R) Core(TM) i9-11900 @ 2.50GHz  |
| memory | 32 GB | 31 GB  |
| gpu | Intel(R) UHD Graphics 750 31.0.101.5334 60 Hz; NVIDIA GeForce RTX 3060 32.0.16.2101 180 Hz | NVIDIA GeForce RTX 3060; 620.85.02  |
| os | Microsoft Windows 11 Pro N for Workstations 10.0.26300 | CachyOS; kernel 7.4.0-6-cachyos; KDE wayland  |
| governor | Power Scheme GUID: 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c  (High performance) | powersave  |
| load_before | 2 | 2.01 2.19 2.03  |
| defender | True | - |
| altium | 26.12.2.9 | 26.12.2.9   |
| screen width | 2560 | 2560 |
| screen height | 1440 | 1440 |
| wine | - | wine-11.23 (Staging) 7ee6a89a886c  |

Median (lowest-highest). The ratio is always "how much worse is Linux": 2.00 = twice as bad, 0.50 = twice as good.

## Slower on Linux: ours to fix

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| inner.sch.zoom_step | time ms | 6 (6-6) | 30 (30-31) | 5.00 | **ours** |
| sch.small.zoom_lag | lag_p95 ms | 12.47 (12.42-14.03) | 32.18 (30.39-32.21) | 2.58 | **ours** |
| sch.large.zoom | gap_p95 ms | 22.41 (22.31-27.66) | 55.88 (54.82-58.13) | 2.49 | **ours** |
| pcb.small.flip | first_change ms | 44.43 (43.94-44.48) | 107.8 (80.37-129.6) | 2.43 | **ours** |
| sch.large.zoom_lag | lag_p95 ms | 25.14 (25.14-29.1) | 56.61 (44.64-59.41) | 2.25 | **ours** |
| base.process | time ms | 21.23 (21.15-21.52) | 46.31 (45.83-49.03) | 2.18 | **ours** |
| pcb.menu_design | window ms | 41.64 (41.56-41.78) | 89.43 (88.79-90.85) | 2.15 | **ours** |
| sch.large.zoom | fps | 62.44 (62.11-63.1) | 29.24 (29.23-30.23) | 2.14 | **ours** |
| sch.large.zoom | gap_max ms | 32.68 (28.67-38.84) | 64.58 (62.39-65.2) | 1.98 | **ours** |
| pcb.large.3d_cursor_fast_mouse | gap_max ms | 15.83 (12.08-19.44) | 31.01 (23.12-32.08) | 1.96 | **ours** |
| mem.small | memory MB | 1555 (1554-1556) | 3001 (2999-3006) | 1.93 | **ours** |
| sch.open_second | settled ms | 1353 (1273-1372) | 2604 (2598-2652) | 1.92 | **ours** |
| sch.open_small | settled ms | 1971 (1906-2046) | 3794 (3733-3801) | 1.92 | **ours** |
| sch.open_large | settled ms | 2011 (1996-2029) | 3852 (3798-3884) | 1.92 | **ours** |
| mem.start | memory MB | 945.8 (945.7-951.6) | 1669 (1661-1678) | 1.76 | **ours** |
| project.open_large | first_change ms | 1070 (1064-1134) | 1888 (1872-1914) | 1.76 | **ours** and Altium (slow on Windows, slower on Linux) |
| project.open_small | first_change ms | 1082 (1074-1083) | 1863 (1771-1863) | 1.72 | **ours** and Altium (slow on Windows, slower on Linux) |
| sch.open_second | first_change ms | 1182 (1173-1213) | 2012 (2003-2075) | 1.70 | **ours** and Altium (slow on Windows, slower on Linux) |
| app.start | window ms | 4269 (4267-4286) | 7248 (7042-7431) | 1.70 | **ours** and Altium (slow on Windows, slower on Linux) |
| pcb.menu_design | drawn ms | 53.08 (52.92-55.09) | 89.6 (89.03-91.01) | 1.69 | **ours** |
| pcb.small.2d_zoom_lag | lag_p95 ms | 30.31 (30.3-36.05) | 49.13 (46.79-54.8) | 1.62 | **ours** |
| sch.open_large | first_change ms | 1476 (1462-1480) | 2386 (2374-2448) | 1.62 | **ours** and Altium (slow on Windows, slower on Linux) |
| pcb.menu_context | window ms | 118.5 (118.5-118.6) | 190.4 (190.3-196.7) | 1.61 | **ours** |
| pcb.small.3d_cursor_lag | lag_p95 ms | 26.53 (26.29-27.28) | 42.47 (31.97-46.48) | 1.60 | **ours** |
| sch.panel_filter_toggle1 | first_change ms | 49.44 (46.37-49.6) | 77.32 (53.81-80.28) | 1.56 | **ours** |
| sch.menu_context | window ms | 171.5 (170.1-175.3) | 267.3 (257-267.8) | 1.56 | **ours** |
| mem.large | memory MB | 3425 (3399-3432) | 5306 (5292-5313) | 1.55 | **ours** |
| pcb.menu_context | drawn ms | 134.3 (134.1-138.1) | 206.3 (196.8-211.4) | 1.54 | **ours** |
| pcb.open_large | first_change ms | 1744 (1743-1770) | 2644 (2603-2682) | 1.52 | **ours** and Altium (slow on Windows, slower on Linux) |
| sch.menu_context | drawn ms | 191.2 (185.2-196.2) | 288.7 (287.3-291.4) | 1.51 | **ours** |
| sch.panel_filter_toggle1 | settled ms | 72.04 (71.6-72.43) | 106.2 (84.84-108.7) | 1.47 | **ours** (small) |
| inner.close_all | time ms | 1563 (1544-1605) | 2254 (2241-2304) | 1.44 | **ours** (small) |
| pcb.large.2d_zoom_lag | lag_p95 ms | 41.75 (41.54-44.79) | 60.15 (54.61-60.51) | 1.44 | **ours** (small) |
| app.close | exit ms | 1923 (1720-2024) | 2699 (2104-2801) | 1.40 | **ours** (small) |
| sch.large.pan | fps | 56.25 (55.91-56.56) | 41.56 (40.61-41.61) | 1.35 | **ours** (small) |
| pcb.open_small | first_change ms | 2551 (2512-2552) | 3432 (3360-3457) | 1.35 | **ours** and Altium (slow on Windows, slower on Linux) |
| base.small_files | time ms | 649.5 (636.7-669.7) | 871.9 (866.3-912.7) | 1.34 | **ours** (small) |
| pcb.large.3d_cursor | fps | 177.6 (176.7-177.8) | 134.3 (133.1-137) | 1.32 | **ours** (small) |
| pcb.large.3d_cursor_fast_mouse | fps | 177.7 (177.4-177.9) | 136.6 (129.9-139.6) | 1.30 | **ours** (small) |
| pcb.panel_viewconfig | drawn ms | 441.8 (423.2-477.6) | 561.2 (561-568.4) | 1.27 | **ours** (small) |
| app.start | ready ms | 10024 (9469-10873) | 12699 (12241-13803) | 1.27 | **ours** (small) |
| pcb.open_small | settled ms | 6515 (6467-6517) | 8205 (8098-8220) | 1.26 | **ours** (small) |
| window.resize_small | settled ms | 91.25 (90.83-94.38) | 114.6 (112.5-120.6) | 1.26 | **ours** (small) |
| window.resize_big | settled ms | 99.32 (94.2-107.4) | 122.6 (115.8-138.4) | 1.23 | **ours** (small) |
| pcb.small.3d_cursor_fast_mouse | fps | 162.9 (161.7-164.7) | 138.8 (132.2-140.5) | 1.17 | **ours** (small) |
| pcb.small.3d_cursor | fps | 157.1 (155.9-159.2) | 134.5 (133.8-137.8) | 1.17 | **ours** (small) |

## Better on Linux

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| pcb.large.3d_orbit | gap_max ms | 94.64 (72.18-99.67) | 19.14 (18.15-19.59) | 0.20 | **Linux is better** |
| sch.open_small | first_change ms | 1352 (1337-1465) | 544.6 (500.7-830.9) | 0.40 | **Linux is better**, still slow |
| pcb.small.3d_orbit | gap_max ms | 78.37 (77.81-84.05) | 36.85 (29.47-40.73) | 0.47 | **Linux is better** |
| dialog.preferences | drawn ms | 392.7 (391.9-395.1) | 232.1 (225.3-253.7) | 0.59 | **Linux is better** |
| window.restore | settled ms | 350.9 (330.1-355.8) | 207.9 (203-236.2) | 0.59 | **Linux is better** |
| pcb.large.2d_pan | gap_max ms | 75.69 (74.76-81.22) | 55.33 (53.93-56.29) | 0.73 | **Linux is better** |
| window.maximize | settled ms | 329.2 (326.7-333.2) | 249.6 (245.4-265) | 0.76 | **Linux is better** |
| sch.small.hover | gap_max ms | 161.8 (150-172.2) | 126.4 (114.2-133.4) | 0.78 | **Linux is better** |
| pcb.small.to_3d_first | first_change ms | 172.6 (164.6-175.5) | 146.8 (124.4-153.5) | 0.85 | **Linux is better** |

## Slow on both: Altium

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| pcb.open_large | settled ms | 32040 (31955-32044) | 36383 (36358-36594) | 1.14 | **Altium** (slow on both) |
| pcb.large.to_3d_first | first_change ms | 618.7 (615.6-623.8) | 616 (615.2-634.2) | 1.00 | **Altium** (slow on both) |
| sch.small.hover | fps | 21.97 (21.97-23.64) | 23.97 (23.63-27.63) | 0.92 | **Altium** (slow on both) |
| sch.panel_properties_toggle1 | first_change ms | 338.9 (334.5-341.9) | 295.2 (276.4-302.8) | 0.87 | **Altium** (slow on both) |
| tab.sch_to_pcb | first_change ms | 1025 (1019-1041) | 487.4 (424.6-1797) | 0.48 | **Altium** (slow on both) |

## Same or unclear

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| pcb.small.flip_back | first_change ms | 36.74 (35.96-42.26) | 88.56 (41.78-90.97) | 2.41 | same |
| pcb.large.3d_cursor | gap_p95 ms | 5.82 (5.8-5.82) | 13.57 (12.47-13.58) | 2.33 | same |
| pcb.large.3d_cursor_fast_mouse | gap_p95 ms | 5.82 (5.82-5.84) | 13.3 (12-14.04) | 2.29 | same |
| inner.sch.redraw | time ms | 5 (5-5) | 11 (8-12) | 2.20 | same |
| sch.small.zoom_lag | lag ms | 11.85 (11.74-11.92) | 23.92 (13.95-26.97) | 2.02 | same |
| pcb.small.3d_zoom | gap_max ms | 14.47 (12.02-16.77) | 25.58 (22.11-26.43) | 1.77 | same |
| sch.small.zoom | gap_max ms | 16.02 (16-17.1) | 26.82 (26.71-27.29) | 1.67 | same |
| sch.large.zoom_lag | lag ms | 23.1 (22.98-24.37) | 37.07 (37.06-37.36) | 1.60 | same |
| pcb.small.3d_zoom | gap_p95 ms | 6.58 (6.47-6.59) | 10.5 (6.27-10.57) | 1.60 | same |
| tab.pcb_to_sch | first_change ms | 24.88 (21.93-27.33) | 37.94 (36.18-46.54) | 1.52 | same |
| pcb.small.3d_orbit | gap_p95 ms | 6.54 (6.52-6.6) | 9.9 (9.5-10.07) | 1.51 | same |
| pcb.small.3d_cursor | gap_max ms | 27.82 (22.54-28.32) | 38.17 (23.23-41.4) | 1.37 | same |
| sch.small.pan | gap_p95 ms | 7.2 (6.26-7.53) | 9.75 (9.66-9.92) | 1.35 | same |
| pcb.small.3d_pan | gap_p95 ms | 6.63 (6.54-6.66) | 8.92 (8.9-9.43) | 1.35 | same |
| pcb.large.2d_hover | gap_p95 ms | 6.05 (5.9-6.2) | 8.1 (7.92-8.54) | 1.34 | same |
| pcb.small.2d_hover | gap_max ms | 33.25 (33.16-33.28) | 41.88 (41.73-43.44) | 1.26 | same |
| sch.large.pan | gap_max ms | 40.84 (40.71-41.52) | 50 (49.54-51.85) | 1.22 | same |
| pcb.small.to_3d_again | first_change ms | 40.33 (39.4-66.99) | 49.33 (45.91-75.04) | 1.22 | same |
| pcb.large.3d_cursor | gap_max ms | 16.91 (15.87-18.97) | 20.53 (20.5-51.93) | 1.21 | same |
| pcb.small.3d_cursor | gap_p95 ms | 11.22 (11.17-11.24) | 13.49 (13.42-13.61) | 1.20 | same |
| sch.small.pan | gap_max ms | 26.97 (24.06-27.3) | 32.27 (30.32-35.85) | 1.20 | same |
| sch.large.pan | gap_p95 ms | 22.8 (22.76-22.82) | 26.49 (26.33-28.25) | 1.16 | same |
| pcb.small.3d_cursor_fast_mouse | gap_p95 ms | 11.11 (11.09-11.15) | 12.75 (12.52-13.17) | 1.15 | same |
| pcb.small.2d_hover | gap_p95 ms | 11.22 (11.21-11.28) | 12.79 (12.69-13.01) | 1.14 | same |
| pcb.large.2d_zoom | gap_max ms | 27.97 (27.06-28.23) | 31.48 (26.48-32.29) | 1.13 | same |
| pcb.large.2d_zoom | gap_p95 ms | 17.14 (17.09-17.4) | 19.27 (19.26-19.59) | 1.12 | same |
| pcb.panel_properties_toggle1 | settled ms | 1028 (200-1121) | 1155 (1150-1157) | 1.12 | same |
| pcb.small.3d_orbit | fps | 174.4 (173.7-174.4) | 156.8 (153.1-161.1) | 1.11 | same |
| pcb.small.flip_back | settled ms | 534.7 (525.4-541.7) | 593.2 (576.2-605) | 1.11 | same |
| inner.pcb.repour | time ms | 592 (591-598) | 656 (644-661) | 1.11 | same |
| pcb.small.flip | settled ms | 525.8 (525.1-536) | 580.3 (560-585.3) | 1.10 | same |
| window.resize_big | first_change ms | 81.9 (80.63-86.5) | 90.25 (76.63-92.21) | 1.10 | same |
| sch.panel_properties_toggle2 | first_change ms | 38.95 (36.66-41.54) | 42.59 (42.43-42.85) | 1.09 | same |
| sch.panel_properties_toggle2 | settled ms | 38.95 (36.66-41.54) | 42.59 (42.43-42.85) | 1.09 | same |
| pcb.large.2d_hover | fps | 177.9 (176.6-178) | 163.1 (162.1-163.4) | 1.09 | same |
| base.cpu | time ms | 69.82 (69.82-69.88) | 76.11 (75.56-76.89) | 1.09 | same |
| pcb.small.3d_pan | fps | 178 (177.7-178.1) | 163.8 (162.1-164.5) | 1.09 | same |
| pcb.small.2d_zoom | gap_p95 ms | 11.49 (11.47-11.49) | 12.46 (12.11-12.81) | 1.08 | same |
| sch.panel_properties_toggle1 | settled ms | 423 (422-423) | 457 (404.4-470) | 1.08 | same |
| pcb.small.3d_zoom | fps | 178.7 (178.3-179.6) | 165.4 (159.8-229.5) | 1.08 | unclear, at the limit of the measurement |
| pcb.small.2d_hover | fps | 151.5 (150.3-153.4) | 140.3 (139-140.8) | 1.08 | same |
| inner.project.compile | time ms | 39 (39-40) | 42 (40-43) | 1.08 | same |
| pcb.large.2d_pan | fps | 78.85 (76.85-79.18) | 74.23 (70.57-74.89) | 1.06 | same |
| sch.small.pan | fps | 171.3 (171-174.6) | 161.4 (160.8-161.7) | 1.06 | same |
| pcb.small.3d_cursor_fast_mouse | gap_max ms | 27.93 (27.59-38.85) | 29.57 (24.2-41.48) | 1.06 | same |
| inner.pcb.save | time ms | 472 (465-476) | 498 (498-502) | 1.06 | same |
| pcb.small.to_2d | first_change ms | 40.51 (39.15-42.36) | 42.68 (42.36-43.84) | 1.05 | same |
| menu.file | window ms | 68.28 (65.17-69.89) | 71.56 (71.39-71.9) | 1.05 | same |
| pcb.small.3d_cursor_lag | lag ms | 18.34 (18.21-19.72) | 19.13 (18.82-20.48) | 1.04 | same |
| sch.panel_filter_toggle2 | first_change ms | 41.96 (41.53-42.85) | 43.67 (42.64-44.62) | 1.04 | same |
| sch.panel_filter_toggle2 | settled ms | 41.96 (41.53-42.85) | 43.67 (42.64-44.62) | 1.04 | same |
| pcb.large.3d_orbit | fps | 70.2 (68.89-71.19) | 67.56 (66.24-68.24) | 1.04 | same |
| sch.small.zoom | gap_p95 ms | 12.2 (12.19-12.32) | 12.66 (12.61-13.3) | 1.04 | same |
| pcb.panel_properties_toggle2 | first_change ms | 41.19 (38.38-41.24) | 42.61 (42.34-43.17) | 1.03 | same |
| pcb.panel_properties_toggle2 | settled ms | 41.19 (38.38-41.24) | 42.61 (42.34-43.17) | 1.03 | same |
| pcb.small.2d_pan | fps | 159.7 (157.4-164.3) | 154.4 (150.8-159.8) | 1.03 | same |
| inner.pcb.switch_3d_first | time ms | 1146 (1043-1273) | 1178 (1005-1271) | 1.03 | same |
| sch.small.zoom | fps | 99.95 (99.65-99.96) | 97.33 (96.99-97.98) | 1.03 | same |
| pcb.large.3d_zoom | gap_max ms | 23.85 (22.49-25.83) | 24.42 (24.05-25.7) | 1.02 | same |
| pcb.small.2d_zoom_lag | lag ms | 29.3 (28.75-29.46) | 29.66 (23.77-42.23) | 1.01 | same |
| sch.small.scroll | gap_p95 ms | 12.14 (12.13-12.17) | 12.28 (11.95-12.33) | 1.01 | same |
| pcb.large.2d_zoom | fps | 61.45 (61.44-62.45) | 60.79 (60.13-61.78) | 1.01 | same |
| pcb.large.3d_zoom | fps | 61.44 (60.1-62.11) | 60.79 (60.14-62.13) | 1.01 | same |
| dialog.preferences | window ms | 121.1 (121-121.3) | 122 (118.5-127.4) | 1.01 | same |
| menu.panels_button | window ms | 65.09 (64.66-65.17) | 65.56 (63.05-66.21) | 1.01 | same |
| pcb.panel_viewconfig | window ms | 20.64 (20.61-20.69) | 20.65 (20.58-20.72) | 1.00 | same |
| sch.small.zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.small.2d_zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.small.3d_cursor_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| inner.pcb.open | time ms | 0 (0-1) | 0 (0-1) | 1.00 | same |
| inner.pcb2d.redraw | time ms | 25.5 (16-39) | 25.5 (13-40) | 1.00 | same |
| inner.pcb2d.zoom_step | time ms | 11 (10-12) | 11 (10-13) | 1.00 | same |
| sch.large.zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.large.2d_zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| sch.small.scroll | fps | 99.65 (99.64-99.68) | 99.66 (99.65-99.67) | 1.00 | same |
| pcb.small.2d_zoom | fps | 99.63 (99.31-99.64) | 99.65 (99.64-99.65) | 1.00 | same |
| window.resize_small | first_change ms | 75.85 (74.57-80.31) | 75.18 (72.29-77.68) | 0.99 | same |
| menu.panels_button | drawn ms | 81.07 (80.83-82.9) | 80.02 (79.9-82.03) | 0.99 | same |
| menu.view | drawn ms | 61.92 (61.81-62.5) | 60.93 (60.81-60.99) | 0.98 | same |
| sch.menu_place | window ms | 20.9 (20.42-20.99) | 20.56 (20.55-20.58) | 0.98 | same |
| menu.view | window ms | 61.8 (61.68-62.38) | 60.78 (60.7-60.85) | 0.98 | same |
| sch.menu_place | drawn ms | 21.04 (20.54-21.08) | 20.69 (20.66-20.71) | 0.98 | same |
| pcb.small.to_3d_again | settled ms | 1055 (1050-1069) | 1036 (1005-1312) | 0.98 | same |
| pcb.large.3d_orbit | gap_p95 ms | 17.2 (17.11-17.26) | 16.74 (16.47-17.38) | 0.97 | same |
| inner.pcb.switch_2d_3d | time ms | 627.5 (597-662) | 604 (550-638) | 0.96 | same |
| inner.pcb3d.redraw | time ms | 135 (68-202) | 129.5 (65-199) | 0.96 | same |
| inner.pcb3d.zoom_step | time ms | 69 (61-79) | 66 (58-77) | 0.96 | same |
| window.maximize | first_change ms | 192.7 (135-202.2) | 182.2 (180.5-183.8) | 0.95 | same |
| project.open_large | settled ms | 2773 (2739-2842) | 2614 (2497-2690) | 0.94 | same |
| pcb.large.to_3d_first | settled ms | 1027 (982-1032) | 967.1 (942.9-1000) | 0.94 | same |
| window.restore | first_change ms | 172.1 (170.9-172.8) | 160.9 (153.7-162) | 0.94 | same |
| pcb.large.2d_hover | gap_max ms | 15.34 (13.89-16.2) | 14.33 (13.71-14.6) | 0.93 | same |
| pcb.small.to_2d | settled ms | 959.2 (951.7-965.8) | 886.6 (877-1486) | 0.92 | same |
| pcb.small.to_3d_first | settled ms | 408.1 (377.6-444.8) | 375.6 (361.5-379.3) | 0.92 | same |
| pcb.large.2d_pan | gap_p95 ms | 16.96 (16.93-17.13) | 15.54 (15.26-16.76) | 0.92 | same |
| base.gdi_text | time ms | 214 (211.3-222.5) | 195.6 (191.9-198.9) | 0.91 | same |
| inner.sch.open | time ms | 54 (48-58) | 49 (46-62) | 0.91 | same |
| pcb.small.2d_zoom | gap_max ms | 17.8 (15.99-22.76) | 16.08 (14.61-17.36) | 0.90 | same |
| pcb.panel_properties_toggle1 | first_change ms | 200.1 (185.6-208.4) | 179.6 (148.2-187.6) | 0.90 | same |
| menu.file | drawn ms | 81.11 (68.49-93.1) | 71.68 (71.5-72.02) | 0.88 | same |
| sch.small.hover | gap_p95 ms | 88.2 (78.14-89.31) | 77.51 (68.12-79.6) | 0.88 | same |
| pcb.large.3d_zoom | gap_p95 ms | 21.77 (17.27-22.37) | 18.81 (18.68-19.52) | 0.86 | same |
| project.open_small | settled ms | 2306 (1083-2314) | 1863 (1771-2029) | 0.81 | same |
| sch.small.scroll | gap_max ms | 16.9 (12.37-17.3) | 13.63 (13.58-14.58) | 0.81 | same |
| pcb.small.2d_pan | gap_p95 ms | 11.18 (11.11-11.43) | 8.77 (8.08-11.03) | 0.78 | same |
| pcb.small.3d_pan | gap_max ms | 24.13 (18.83-24.18) | 18.74 (15.24-31.22) | 0.78 | same |
| pcb.small.2d_pan | gap_max ms | 44.67 (38.98-69.03) | 32.1 (31.12-39.39) | 0.72 | same |
| pcb.large.2d_zoom_lag | lag ms | 39.47 (39.09-39.78) | 28.25 (27.48-50.39) | 0.72 | same |
| tab.pcb_to_sch | settled ms | 305.9 (294.8-1086) | 203.7 (176.7-814.2) | 0.67 | same |
| tab.sch_to_pcb | settled ms | 1093 (1081-1094) | 519.2 (508-1825) | 0.47 | same |

## Problems

| System | What | Note | Runs |
|---|---|---|---|
| linux | Wine still running after Altium closed | 1 lsass.exe  1 MicrosoftEdgeUp  1 plugplay.exe  1 rpcss.exe  1 services.exe  2 svchost.exe  2 winedevice.exe | 1, 2, 3 |
