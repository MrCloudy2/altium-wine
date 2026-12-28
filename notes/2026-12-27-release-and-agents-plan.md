# 2026-12-27: plan for release and for AI agents

## Release
1. Fix: close with X, black area after resizing, dragging a maximized window, panel edges.
2. Updates and rollback for existing installs in `setup.sh`.
3. Flatpak prototype in our own repository (Flathub takes Wine apps only from the original developer).
   Risks: /dev/ntsync, project folders, links. Plan B: `setup.sh` with Wine built for glibc 2.35 (now 2.38).
4. Setup window: choose installer, progress, repair, uninstall, report.
5. Beta, then 1.0. Condition for 1.0: Gerber, drill, PDF, STEP and BOM equal to Windows, saved files reopen there.

## Agents (MCP)
| Way | Can do | Needs | On Linux |
|---|---|---|---|
| A. Altium's own MCP Server extension (26.5+) | schematic data, ERC, history, comments, symbols; no PCB or 3D | add-on licence, Early Access | to test: its Install button probably writes the client config inside the Wine prefix, a Linux client needs a copy |
| B. Script bridge, for example salitronic/eda-agent (Apache-2.0, experimental) | schematic, PCB, libraries, projects | scripting; upstream says Windows only | to test: the server talks to Altium through files, so it might run on Linux with translated paths |
| C. Our own small bridge | open, compile, read, screenshots, run output jobs | the script start used by `benchmark/` | same parts as the benchmark |

Order: benchmark first (proves script start and files), then B, then A if the licence has it, C only for what is missing.
Goal: `altium-mcp` as an optional part of the setup, one command to connect an agent.
Rules: off by default, this PC only, on copies or with a backup, ask before saving or changing, nothing goes to
Altium 365 without a question. Test: the same ten tasks on Windows and on Linux must give the same result.
