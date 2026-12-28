# Instructions for an AI agent on the Windows side

You are on the Windows installation of a PC that also runs Altium Designer on Linux through Wine. Run the same
benchmark here, so that both can be compared. The Linux results are finished (`linux-baseline\`). The Windows script
has worked on one PC so far, so you may have to fix small things in it.

## What must be there
- Altium Designer 26.12.2 (the same version as on Linux), signed in, opened at least once, and now **closed**.
- .NET Framework 4.x (part of Windows; its `csc.exe` compiles the test program). Nothing needs to be installed.
- This folder at `C:\altium-benchmark` with `projects\odrive` and `projects\afcku`, and about 2 GB of free space.
- A normal desktop session on the real screen: no remote desktop, not locked. Main monitor at 2560x1440, 180 Hz and
  **100% scaling**. Leave a second monitor switched on: without it Windows held most drawing at 60 fps.
- Power plan High performance. No updates, downloads or other programs running.

Check these first and tell the user what is different. Ask before you change a setting, and put it back afterwards.

## Steps
1. Tell the user: the test takes over mouse and keyboard, they must not touch anything until it ends.
   Your own window will be covered; that is fine. Start it and wait, do not click around meanwhile.
2. Trial, about 2 minutes:
   `powershell -NoProfile -ExecutionPolicy Bypass -File C:\altium-benchmark\run-windows.ps1 -Scenario smoke.scn -Runs 1`
3. Check the newest `results\windows-*.csv`: no lines with `failed`, `stuck`, `question` or `aborted`; all tests of
   `smoke.scn` are there; the fps are not 0. Look at the pictures in `C:\altbench\shots` if there are any.
4. If something failed, fix the cause (see below) and repeat step 2. Do not start the full run before the trial is clean.
5. Full run, about 25 minutes:
   `powershell -NoProfile -ExecutionPolicy Bypass -File C:\altium-benchmark\run-windows.ps1 -Scenario full.scn -Runs 3`
   To stop it early, create the file `C:\altbench\stop`.
6. By hand, with the user, write the answers to `results\notes.txt`:
   - Drag the edge of a docked panel: does the panel follow the mouse, or is there only a thin line until release?
   - Drag the maximized window down by its title bar: does it restore and follow?
   - Route a track near large polygons in `projects\afcku` (a copy): smooth or laggy?
   - Close with X while the AFCKU board is open: how many seconds until X2.EXE is gone in Task Manager?
7. If Python 3 is there: `python report.py results\windows-<time>.csv linux-baseline\<file>.csv > results\report.md`.
   Otherwise leave it, it is done later on Linux.
8. Tell the user the main differences, what failed and what you changed. Leave everything in `results\`: it is read
   from Linux afterwards. Shut Windows down fully (`shutdown /s /t 0`), otherwise Linux cannot write to the drive.

## If something fails
- `altbench.cs` is the whole test program; the script compiles it again on every run. `full.scn` lists the tests,
  `AltBench.pas` runs inside Altium. The commands are explained in `README.md` and at the top of `full.scn`.
- Clicks are given relative to a corner of the Altium window (`TL`, `TR`, `BL`, `BR`, `C`). With another title bar height or
  scaling they miss. Change the position for Windows only, and write it down.
- Numbers must stay comparable: do not change durations, mouse speed, projects or how something is measured.
- A question window from Altium (sign-in, update, recovery) blocks the test. Let the user answer it, then start again.
- Write every change you make to `results\changes.txt`.

## Do not
- open, change or upload the user's own projects; work only with the copies in this folder
- save or share anything to Altium 365, or change the licence, account or Altium installation
- turn off Windows Defender or other protection; write its state down instead (the script does)
- invent or fill in missing numbers; a failed test stays failed
