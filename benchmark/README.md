# Windows and Linux compared on the same PC

The same program (`altbench.cs`) runs on both systems, uses Altium like a person with mouse and keyboard and
measures what really appears on the screen. `AltBench.pas` runs inside Altium and times single commands.

State: runs completely on Linux (28 December 2026), about 7 minutes per run. Complete on Windows 11 too;
the result is in [notes](../notes/2026-12-28-windows-comparison.md). Start with `smoke.scn` on a new PC.

## Run
Linux: `./make-package.sh` (once), then `./run-linux.sh smoke.scn 1`, then `./run-linux.sh full.scn 5`.

Windows: unpack `altbench-windows.zip`, close Altium, double-click `1-trial.cmd` (2 minutes). If that works,
`2-full.cmd` (about 25 minutes, 3 runs). Results: `results\windows-<time>.csv` in the same folder.

On Windows an AI agent can do all of it: tell it to follow `LLM-INSTRUCTIONS.md`.

Compare: `./report.py results/windows-*.csv results/linux-*.csv > results/report.md`

Do not touch mouse and keyboard while it runs. The screens are kept awake during the
run, because a sleeping screen gives black pictures. It refuses to start when Altium is open. It works on copies of
the test projects in `C:\altbench\work`. To stop, create `C:\altbench\stop`.

## Same conditions
Same Altium version, preferences and licence. Same monitor, resolution, refresh rate and 100% scaling. The same
monitors switched on. Real desktop session, not the test display. Plugged in, high performance, nothing else running.
Altium was opened once before (the first start after an installation is not measured). Three to five runs.
Also note one start directly after a reboot by hand: the scripts only measure warm starts.

## What is measured
| Group | Tests | Values |
|---|---|---|
| Base, without Altium | processor, 2000 small files, GDI text, process start | ms |
| Altium | start until window, until ready; close with X; stuck, processes left behind | ms, yes/no |
| Menus, dialogs | File, View, Place, Design, context menus, Panels button, Preferences | window there, window drawn |
| Panels | Properties, Filter, View Configuration: on and off | first reaction, finished |
| Window | restore, two sizes, maximize | first reaction, finished |
| Schematic, small and large | open, pan, zoom, scroll, mouse over objects | ms, pictures/s, longest gap, delay |
| PCB 2D, small and large | the same | the same |
| PCB 3D, small and large | switch, orbit, pan, zoom, orange cursor, flip | the same |
| Inside Altium | redraw, zoom step, 2D/3D switch, compile, repour all, save | ms |
| Resources | memory, GDI and USER objects, processor use | MB, count, cores |

By hand for now: routing, dragging a panel edge, DRC, output jobs, STEP export, and Altium's own graphics test
(`PCB:TestGraphicsSystem`, started with Altium's Run Process command).

## Who is to blame
- Slower on Linux and the runs do not overlap: **ours**. If the base test is slower too, look at Wine, driver or disk first.
- Slow on both (limits at the top of `report.py`): **Altium**.
- Faster on Linux: **Linux is better**.
- Differences under 15%, or overlapping runs: same.
- Fewer than three runs: no verdict.

## Limits of the method
- Processor time (`cpu_*`) and GDI/USER object counts are not reliable in Wine. Compare only times, pictures/s and memory.
- Mouse input is sent 250 times per second, wheel steps 100 times. Values near that are the limit of the test.
- Pictures/s counts visible changes, not frames sent to the graphics card. Reading the screen has its own top
  speed, on Windows often about the refresh rate. Results near it are marked and get no winner.
- NVIDIA uses different drivers on both systems. That difference is counted as ours.
