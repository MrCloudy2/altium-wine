# 28 December 2026: Windows and Linux compared

Made with `benchmark/report.py`, three runs each on the same PC. Both ran in performance mode with the same two monitors
on ("powersave" in the table is only the name of the Linux driver mode). An earlier Linux run gave the same values. "Ours" means slower on Linux, not that the cause is known.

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
| load_before | 2 | 1.68 1.14 0.51  |
| defender | True | - |
| altium | 26.12.2.9 | 26.12.2.9   |
| screen width | 2560 | 2560 |
| screen height | 1440 | 1440 |
| power | - | performance performance  |
| screens | - | 2 on  |
| wine | - | wine-11.23 (Staging) 7ee6a89a886c  |

Median (lowest-highest). The ratio is always "how much worse is Linux": 2.00 = twice as bad, 0.50 = twice as good.

## Slower on Linux: ours to fix

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| inner.sch.zoom_step | time ms | 6 (6-6) | 30 (30-30) | 5.00 | **ours** |
| sch.large.zoom | gap_p95 ms | 22.41 (22.31-27.66) | 55.79 (54.62-59.96) | 2.49 | **ours** |
| sch.small.zoom_lag | lag_p95 ms | 12.47 (12.42-14.03) | 29.6 (29.25-30.76) | 2.37 | **ours** |
| pcb.menu_design | window ms | 41.64 (41.56-41.78) | 94.47 (86.15-95.2) | 2.27 | **ours** |
| sch.open_small | first_change ms | 1352 (1337-1465) | 3053 (2994-3055) | 2.26 | **ours** and Altium (slow on Windows, slower on Linux) |
| pcb.small.flip | first_change ms | 44.43 (43.94-44.48) | 97.7 (95.73-101) | 2.20 | **ours** |
| base.process | time ms | 21.23 (21.15-21.52) | 45.52 (44.96-48.12) | 2.14 | **ours** |
| sch.open_small | settled ms | 1971 (1906-2046) | 3916 (3854-3921) | 1.99 | **ours** |
| sch.large.zoom | fps | 62.44 (62.11-63.1) | 31.56 (30.23-33.89) | 1.98 | **ours** |
| sch.large.zoom | gap_max ms | 32.68 (28.67-38.84) | 63.69 (61.11-64.14) | 1.95 | **ours** |
| mem.small | memory MB | 1555 (1554-1556) | 2989 (2981-3007) | 1.92 | **ours** |
| sch.open_large | settled ms | 2011 (1996-2029) | 3844 (3760-3963) | 1.91 | **ours** |
| sch.open_second | settled ms | 1353 (1273-1372) | 2530 (2479-2560) | 1.87 | **ours** |
| pcb.menu_design | drawn ms | 53.08 (52.92-55.09) | 94.63 (86.33-95.34) | 1.78 | **ours** |
| mem.start | memory MB | 945.8 (945.7-951.6) | 1658 (1654-1670) | 1.75 | **ours** |
| pcb.small.3d_cursor_lag | lag_p95 ms | 26.53 (26.29-27.28) | 45.47 (40.01-52.51) | 1.71 | **ours** |
| project.open_large | first_change ms | 1070 (1064-1134) | 1800 (1752-1825) | 1.68 | **ours** and Altium (slow on Windows, slower on Linux) |
| app.start | window ms | 4269 (4267-4286) | 7081 (6956-7429) | 1.66 | **ours** and Altium (slow on Windows, slower on Linux) |
| project.open_small | first_change ms | 1082 (1074-1083) | 1789 (1783-1874) | 1.65 | **ours** and Altium (slow on Windows, slower on Linux) |
| sch.open_second | first_change ms | 1182 (1173-1213) | 1902 (1824-1942) | 1.61 | **ours** and Altium (slow on Windows, slower on Linux) |
| app.close | exit ms | 1923 (1720-2024) | 3064 (3052-3151) | 1.59 | **ours** |
| pcb.menu_context | window ms | 118.5 (118.5-118.6) | 188.1 (187.3-189.5) | 1.59 | **ours** |
| sch.open_large | first_change ms | 1476 (1462-1480) | 2308 (2245-2447) | 1.56 | **ours** and Altium (slow on Windows, slower on Linux) |
| mem.large | memory MB | 3425 (3399-3432) | 5303 (5301-5340) | 1.55 | **ours** |
| sch.menu_context | window ms | 171.5 (170.1-175.3) | 257 (256.2-272.5) | 1.50 | **ours** (small) |
| sch.menu_context | drawn ms | 191.2 (185.2-196.2) | 285.7 (277.5-296.4) | 1.49 | **ours** (small) |
| sch.panel_filter_toggle1 | settled ms | 72.04 (71.6-72.43) | 107.5 (105.7-116.4) | 1.49 | **ours** (small) |
| pcb.open_large | first_change ms | 1744 (1743-1770) | 2602 (2587-2640) | 1.49 | **ours** and Altium (slow on Windows, slower on Linux) |
| pcb.menu_context | drawn ms | 134.3 (134.1-138.1) | 199.1 (187.5-203.4) | 1.48 | **ours** (small) |
| app.start | ready ms | 10024 (9469-10873) | 13875 (12683-14042) | 1.38 | **ours** (small) |
| pcb.large.2d_zoom_lag | lag_p95 ms | 41.75 (41.54-44.79) | 56.97 (54.69-66.39) | 1.36 | **ours** (small) |
| inner.close_all | time ms | 1563 (1544-1605) | 2129 (2128-2143) | 1.36 | **ours** (small) |
| sch.large.pan | fps | 56.25 (55.91-56.56) | 41.6 (41.27-42.27) | 1.35 | **ours** (small) |
| pcb.open_small | first_change ms | 2551 (2512-2552) | 3425 (3337-3468) | 1.34 | **ours** and Altium (slow on Windows, slower on Linux) |
| base.small_files | time ms | 649.5 (636.7-669.7) | 863.7 (862.6-868) | 1.33 | **ours** (small) |
| pcb.open_small | settled ms | 6515 (6467-6517) | 8083 (8047-8178) | 1.24 | **ours** (small) |
| pcb.large.3d_cursor_fast_mouse | fps | 177.7 (177.4-177.9) | 144.8 (128-145.2) | 1.23 | **ours** (small) |
| pcb.large.3d_cursor | fps | 177.6 (176.7-177.8) | 144.8 (122.5-146.4) | 1.23 | **ours** (small) |
| window.resize_small | settled ms | 91.25 (90.83-94.38) | 111.6 (101.8-124.8) | 1.22 | **ours** (small) |
| window.resize_big | settled ms | 99.32 (94.2-107.4) | 120.8 (114.7-136.2) | 1.22 | **ours** (small) |

## Better on Linux

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| pcb.large.3d_orbit | gap_max ms | 94.64 (72.18-99.67) | 21.61 (20.11-21.63) | 0.23 | **Linux is better** |
| pcb.small.3d_orbit | gap_max ms | 78.37 (77.81-84.05) | 20.42 (14.73-44.83) | 0.26 | **Linux is better** |
| dialog.preferences | drawn ms | 392.7 (391.9-395.1) | 227.4 (207.4-234.6) | 0.58 | **Linux is better** |
| window.restore | settled ms | 350.9 (330.1-355.8) | 222.3 (219.5-236.6) | 0.63 | **Linux is better** |
| project.open_large | settled ms | 2773 (2739-2842) | 1825 (1800-2553) | 0.66 | **Linux is better** |
| pcb.large.2d_pan | gap_max ms | 75.69 (74.76-81.22) | 51.03 (48.86-53.34) | 0.67 | **Linux is better** |
| sch.panel_properties_toggle1 | first_change ms | 338.9 (334.5-341.9) | 281.6 (269.6-288.8) | 0.83 | **Linux is better**, still slow |
| pcb.panel_properties_toggle1 | first_change ms | 200.1 (185.6-208.4) | 172 (147.4-183.4) | 0.86 | **Linux is better** |

## Slow on both: Altium

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| tab.sch_to_pcb | first_change ms | 1025 (1019-1041) | 1719 (325-1765) | 1.68 | **Altium** (slow on both) |
| pcb.open_large | settled ms | 32040 (31955-32044) | 35744 (35629-35846) | 1.12 | **Altium** (slow on both) |
| sch.small.hover | fps | 21.97 (21.97-23.64) | 23.64 (23.64-24.63) | 0.93 | **Altium** (slow on both) |
| pcb.large.to_3d_first | first_change ms | 618.7 (615.6-623.8) | 573.4 (561.1-605.1) | 0.93 | **Altium** (slow on both) |

## Same or unclear

| Test | Value | Windows | Linux | Linux / Windows | Verdict |
|---|---|---|---|---|---|
| tab.pcb_to_sch | settled ms | 305.9 (294.8-1086) | 819.3 (231.3-821.5) | 2.68 | same |
| pcb.large.3d_cursor_fast_mouse | gap_p95 ms | 5.82 (5.82-5.84) | 12.36 (12.27-15.36) | 2.12 | same |
| pcb.large.3d_cursor | gap_p95 ms | 5.82 (5.8-5.82) | 12.28 (11.89-16.28) | 2.11 | same |
| inner.sch.redraw | time ms | 5 (5-5) | 10 (9-14) | 2.00 | same |
| pcb.small.3d_zoom | gap_max ms | 14.47 (12.02-16.77) | 25.19 (20.29-25.54) | 1.74 | same |
| pcb.small.flip_back | first_change ms | 36.74 (35.96-42.26) | 63.52 (39.91-88.38) | 1.73 | same |
| tab.sch_to_pcb | settled ms | 1093 (1081-1094) | 1767 (377-1814) | 1.62 | same |
| sch.large.zoom_lag | lag_p95 ms | 25.14 (25.14-29.1) | 40.06 (37.97-40.24) | 1.59 | same |
| pcb.small.to_2d | settled ms | 959.2 (951.7-965.8) | 1494 (886-1511) | 1.56 | same |
| sch.small.zoom | gap_max ms | 16.02 (16-17.1) | 24.72 (24.53-26) | 1.54 | same |
| pcb.large.3d_cursor_fast_mouse | gap_max ms | 15.83 (12.08-19.44) | 24.36 (22.84-36.63) | 1.54 | same |
| pcb.small.3d_zoom | gap_p95 ms | 6.58 (6.47-6.59) | 10.1 (5.04-10.19) | 1.53 | same |
| sch.large.zoom_lag | lag ms | 23.1 (22.98-24.37) | 34.81 (34.58-35.35) | 1.51 | same |
| tab.pcb_to_sch | first_change ms | 24.88 (21.93-27.33) | 35.46 (33.02-35.74) | 1.43 | same |
| pcb.small.2d_zoom_lag | lag_p95 ms | 30.31 (30.3-36.05) | 40.66 (39.79-47.07) | 1.34 | same |
| pcb.small.3d_orbit | gap_p95 ms | 6.54 (6.52-6.6) | 8.74 (8.61-11.31) | 1.34 | same |
| sch.small.scroll | gap_max ms | 16.9 (12.37-17.3) | 22.15 (21.82-29.1) | 1.31 | same |
| sch.small.pan | gap_p95 ms | 7.2 (6.26-7.53) | 9.42 (9.23-9.57) | 1.31 | same |
| pcb.large.2d_hover | gap_p95 ms | 6.05 (5.9-6.2) | 7.79 (7.79-8.16) | 1.29 | same |
| sch.large.pan | gap_max ms | 40.84 (40.71-41.52) | 50.53 (49.75-56.82) | 1.24 | same |
| pcb.panel_viewconfig | drawn ms | 441.8 (423.2-477.6) | 539.7 (477.5-551.2) | 1.22 | same |
| pcb.large.3d_cursor | gap_max ms | 16.91 (15.87-18.97) | 20.52 (19.95-69.02) | 1.21 | same |
| pcb.small.to_3d_again | settled ms | 1055 (1050-1069) | 1276 (1038-1297) | 1.21 | same |
| pcb.small.to_3d_again | first_change ms | 40.33 (39.4-66.99) | 48.75 (48.4-50.01) | 1.21 | same |
| pcb.small.3d_pan | gap_p95 ms | 6.63 (6.54-6.66) | 7.9 (7.89-8.37) | 1.19 | same |
| sch.small.zoom_lag | lag ms | 11.85 (11.74-11.92) | 14.02 (13.6-28.44) | 1.18 | same |
| project.open_small | settled ms | 2306 (1083-2314) | 2697 (1954-2922) | 1.17 | same |
| sch.small.pan | gap_max ms | 26.97 (24.06-27.3) | 31.35 (31.12-31.71) | 1.16 | same |
| pcb.large.2d_zoom | gap_p95 ms | 17.14 (17.09-17.4) | 19.9 (19.38-21.34) | 1.16 | same |
| pcb.small.3d_cursor | gap_p95 ms | 11.22 (11.17-11.24) | 13.02 (12.59-13.25) | 1.16 | same |
| sch.large.pan | gap_p95 ms | 22.8 (22.76-22.82) | 26.3 (25.71-27.1) | 1.15 | same |
| pcb.small.2d_hover | gap_p95 ms | 11.22 (11.21-11.28) | 12.94 (12.53-13.7) | 1.15 | same |
| pcb.small.flip | settled ms | 525.8 (525.1-536) | 603.5 (586-604) | 1.15 | same |
| pcb.small.2d_hover | gap_max ms | 33.25 (33.16-33.28) | 37.96 (34.21-40.42) | 1.14 | same |
| inner.pcb.repour | time ms | 592 (591-598) | 674 (663-689) | 1.14 | same |
| pcb.panel_properties_toggle1 | settled ms | 1028 (200-1121) | 1161 (1054-1180) | 1.13 | same |
| pcb.small.3d_cursor_fast_mouse | fps | 162.9 (161.7-164.7) | 145.2 (142.5-145.9) | 1.12 | same |
| pcb.small.3d_cursor | fps | 157.1 (155.9-159.2) | 140.8 (138.4-141.1) | 1.12 | same |
| window.resize_big | first_change ms | 81.9 (80.63-86.5) | 90.22 (81.63-90.72) | 1.10 | same |
| pcb.small.flip_back | settled ms | 534.7 (525.4-541.7) | 588 (587.3-588.7) | 1.10 | same |
| pcb.small.2d_hover | fps | 151.5 (150.3-153.4) | 137.8 (136.5-140.2) | 1.10 | same |
| pcb.large.2d_hover | fps | 177.9 (176.6-178) | 163 (162.4-163.6) | 1.09 | same |
| pcb.small.to_2d | first_change ms | 40.51 (39.15-42.36) | 44.17 (41.7-45.04) | 1.09 | same |
| base.cpu | time ms | 69.82 (69.82-69.88) | 76.02 (75.21-76.05) | 1.09 | same |
| sch.panel_properties_toggle2 | first_change ms | 38.95 (36.66-41.54) | 42.32 (41.06-43.52) | 1.09 | same |
| sch.panel_properties_toggle2 | settled ms | 38.95 (36.66-41.54) | 42.32 (41.06-43.52) | 1.09 | same |
| pcb.small.3d_cursor_fast_mouse | gap_p95 ms | 11.11 (11.09-11.15) | 12.06 (11.96-12.24) | 1.09 | same |
| inner.pcb2d.redraw | time ms | 25.5 (16-39) | 27.5 (13-36) | 1.08 | same |
| pcb.small.3d_orbit | fps | 174.4 (173.7-174.4) | 161.8 (160.1-165.1) | 1.08 | same |
| inner.project.compile | time ms | 39 (39-40) | 42 (40-42) | 1.08 | same |
| pcb.small.3d_zoom | fps | 178.7 (178.3-179.6) | 166.4 (165.1-237.8) | 1.07 | unclear, at the limit of the measurement |
| pcb.small.2d_zoom | gap_p95 ms | 11.49 (11.47-11.49) | 12.28 (12.26-12.89) | 1.07 | same |
| sch.small.pan | fps | 171.3 (171-174.6) | 161.3 (161.1-162.1) | 1.06 | same |
| pcb.large.2d_pan | fps | 78.85 (76.85-79.18) | 74.23 (71.9-75.55) | 1.06 | same |
| sch.panel_properties_toggle1 | settled ms | 423 (422-423) | 447.8 (386.5-467.3) | 1.06 | same |
| pcb.small.to_3d_first | settled ms | 408.1 (377.6-444.8) | 430.5 (339.4-448.2) | 1.05 | same |
| pcb.small.3d_pan | fps | 178 (177.7-178.1) | 169.7 (166.4-170.1) | 1.05 | same |
| menu.file | window ms | 68.28 (65.17-69.89) | 71.33 (71.15-72.69) | 1.04 | same |
| sch.small.zoom | gap_p95 ms | 12.2 (12.19-12.32) | 12.7 (12.56-12.89) | 1.04 | same |
| sch.panel_filter_toggle1 | first_change ms | 49.44 (46.37-49.6) | 51.46 (49.06-80.79) | 1.04 | same |
| window.resize_small | first_change ms | 75.85 (74.57-80.31) | 78.86 (75.35-79.59) | 1.04 | same |
| inner.sch.open | time ms | 54 (48-58) | 56 (50-56) | 1.04 | same |
| inner.pcb.switch_3d_first | time ms | 1146 (1043-1273) | 1186 (1016-1226) | 1.04 | same |
| pcb.large.3d_orbit | fps | 70.2 (68.89-71.19) | 68.47 (66.9-68.57) | 1.03 | same |
| sch.small.zoom | fps | 99.95 (99.65-99.96) | 97.65 (97.01-97.68) | 1.02 | same |
| inner.pcb.save | time ms | 472 (465-476) | 483 (481-515) | 1.02 | same |
| sch.panel_filter_toggle2 | first_change ms | 41.96 (41.53-42.85) | 42.73 (41.16-42.74) | 1.02 | same |
| sch.panel_filter_toggle2 | settled ms | 41.96 (41.53-42.85) | 42.73 (41.16-42.74) | 1.02 | same |
| pcb.panel_properties_toggle2 | first_change ms | 41.19 (38.38-41.24) | 41.47 (41.23-42.14) | 1.01 | same |
| pcb.panel_properties_toggle2 | settled ms | 41.19 (38.38-41.24) | 41.47 (41.23-42.14) | 1.01 | same |
| pcb.large.2d_zoom | fps | 61.45 (61.44-62.45) | 61.12 (59.8-62.13) | 1.01 | same |
| pcb.panel_viewconfig | window ms | 20.64 (20.61-20.69) | 20.73 (20.6-20.76) | 1.00 | same |
| pcb.large.2d_zoom | gap_max ms | 27.97 (27.06-28.23) | 28.06 (27.46-35.18) | 1.00 | same |
| pcb.small.2d_pan | fps | 159.7 (157.4-164.3) | 159.4 (156.3-160.4) | 1.00 | same |
| sch.small.scroll | fps | 99.65 (99.64-99.68) | 99.64 (98.99-99.66) | 1.00 | same |
| sch.small.zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.small.2d_zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.small.3d_cursor_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| inner.pcb.open | time ms | 0 (0-1) | 0 (0-1) | 1.00 | same |
| inner.pcb2d.zoom_step | time ms | 11 (10-12) | 11 (10-12) | 1.00 | same |
| sch.large.zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.large.2d_zoom_lag | never_shown | 0 (0-0) | 0 (0-0) | 1.00 | same |
| pcb.small.2d_zoom | fps | 99.63 (99.31-99.64) | 99.66 (99.65-99.67) | 1.00 | same |
| pcb.small.3d_cursor_lag | lag ms | 18.34 (18.21-19.72) | 18.23 (17.93-18.37) | 0.99 | same |
| pcb.large.3d_zoom | gap_max ms | 23.85 (22.49-25.83) | 23.69 (21.81-23.79) | 0.99 | same |
| window.maximize | first_change ms | 192.7 (135-202.2) | 190.8 (181.5-253.4) | 0.99 | same |
| sch.small.scroll | gap_p95 ms | 12.14 (12.13-12.17) | 11.97 (11.72-12.21) | 0.99 | same |
| menu.view | drawn ms | 61.92 (61.81-62.5) | 60.93 (60.81-60.94) | 0.98 | same |
| pcb.large.3d_zoom | fps | 61.44 (60.1-62.11) | 62.44 (61.8-62.46) | 0.98 | same |
| menu.view | window ms | 61.8 (61.68-62.38) | 60.79 (60.71-60.81) | 0.98 | same |
| sch.menu_place | window ms | 20.9 (20.42-20.99) | 20.53 (20.53-20.56) | 0.98 | same |
| sch.menu_place | drawn ms | 21.04 (20.54-21.08) | 20.66 (20.62-20.68) | 0.98 | same |
| dialog.preferences | window ms | 121.1 (121-121.3) | 118.8 (118.6-119.2) | 0.98 | same |
| pcb.small.2d_zoom | gap_max ms | 17.8 (15.99-22.76) | 17.39 (16.44-18.1) | 0.98 | same |
| menu.panels_button | window ms | 65.09 (64.66-65.17) | 63.3 (63.19-65.63) | 0.97 | same |
| menu.panels_button | drawn ms | 81.07 (80.83-82.9) | 78.72 (77.01-81.09) | 0.97 | same |
| pcb.large.3d_orbit | gap_p95 ms | 17.2 (17.11-17.26) | 16.48 (16.47-16.85) | 0.96 | same |
| inner.pcb.switch_2d_3d | time ms | 627.5 (597-662) | 600.5 (550-634) | 0.96 | same |
| inner.pcb3d.zoom_step | time ms | 69 (61-79) | 66 (58-76) | 0.96 | same |
| inner.pcb3d.redraw | time ms | 135 (68-202) | 126.5 (64-195) | 0.94 | same |
| pcb.small.3d_cursor_fast_mouse | gap_max ms | 27.93 (27.59-38.85) | 25.76 (18.31-34.77) | 0.92 | same |
| window.restore | first_change ms | 172.1 (170.9-172.8) | 157.6 (155.2-158.2) | 0.92 | same |
| pcb.large.2d_pan | gap_p95 ms | 16.96 (16.93-17.13) | 15.45 (15.34-16.35) | 0.91 | same |
| pcb.large.to_3d_first | settled ms | 1027 (982-1032) | 929.9 (902.8-958.3) | 0.91 | same |
| menu.file | drawn ms | 81.11 (68.49-93.1) | 72.83 (71.45-80.89) | 0.90 | same |
| sch.small.hover | gap_p95 ms | 88.2 (78.14-89.31) | 78.93 (66.44-80.01) | 0.89 | same |
| pcb.large.2d_hover | gap_max ms | 15.34 (13.89-16.2) | 13.72 (13.57-14.41) | 0.89 | same |
| base.gdi_text | time ms | 214 (211.3-222.5) | 191 (190.6-191.6) | 0.89 | same |
| pcb.small.to_3d_first | first_change ms | 172.6 (164.6-175.5) | 153.2 (114.3-180.3) | 0.89 | same |
| pcb.large.3d_zoom | gap_p95 ms | 21.77 (17.27-22.37) | 18.44 (18.24-18.68) | 0.85 | same |
| pcb.small.3d_cursor | gap_max ms | 27.82 (22.54-28.32) | 22.97 (18.57-34.1) | 0.83 | same |
| sch.small.hover | gap_max ms | 161.8 (150-172.2) | 130.9 (127.2-150.4) | 0.81 | same |
| window.maximize | settled ms | 329.2 (326.7-333.2) | 255 (248.8-332.4) | 0.77 | same |
| pcb.small.2d_pan | gap_max ms | 44.67 (38.98-69.03) | 33.59 (33.28-43.75) | 0.75 | same |
| pcb.large.2d_zoom_lag | lag ms | 39.47 (39.09-39.78) | 29.1 (28.37-36.44) | 0.74 | same |
| pcb.small.2d_pan | gap_p95 ms | 11.18 (11.11-11.43) | 8.14 (7.94-8.21) | 0.73 | same |
| pcb.small.2d_zoom_lag | lag ms | 29.3 (28.75-29.46) | 19.8 (19.15-29.09) | 0.68 | same |
| pcb.small.3d_pan | gap_max ms | 24.13 (18.83-24.18) | 15.25 (14.35-15.3) | 0.63 | same |

## Problems

| System | What | Note | Runs |
|---|---|---|---|
| linux | Wine still running after Altium closed | 1 lsass.exe  1 MicrosoftEdgeUp  1 plugplay.exe  1 rpcss.exe  1 services.exe  1 svchost.exe  2 winedevice.exe | 1, 2, 3 |
