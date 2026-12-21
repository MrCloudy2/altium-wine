# 2026-12-07 — online installer 26.12.2 under Wine 11.23 Staging

## 1. Orange box after EULA "Next" (WineHQ bug 55216) — FIXED by virtual desktop
- Symptom: page dims, solid orange box, no content. Installer log just stops.
- Installer is a 32-bit Delphi app (no browser engine loaded); the box is the
  modal Sign In dialog (layered window) not being drawn on KWin/XWayland.
- Fix: Wine virtual desktop for the prefix:
  `HKCU\Software\Wine\Explorer` Desktop=Default,
  `HKCU\Software\Wine\Explorer\Desktops` Default=1600x1000.
  (`explorer /desktop=... relative.exe` did not start the exe — use the registry.)
- Screenshot: shots/installer-01-eula.png (before).

## 2. "Use your browser to complete the sign in" but no browser — FIXED (Wine bug)
- Sign-in is done by `authorizer.exe` (self-contained .NET, 32-bit) extracted to
  `%TEMP%\{GUID}.ai\`, args: client id, https://auth.altium.com,
  https://actionwait.altium.com/await (browser sign-in + server polling; no
  localhost callback).
- It opens the OAuth URL via `cmd /c start <url>`. Trace (`+exec,+process`)
  showed start.exe launched but never reaching ShellExecute; start.exe's main
  thread died with EXCEPTION_STACK_OVERFLOW.
- Reproduced standalone: Wine 11.23 `start.exe` (both syswow64 and system32)
  crashes when the target arg is longer than ~270 chars (URL len 267 OK, 287
  crash). 32-bit crash address 0x00610061 == UTF-16 "aa" from the padding:
  a stack buffer overflow on the argument (likely a MAX_PATH-sized buffer).
  Short URLs work fine (winebrowser -> xdg-open -> the default browser).
- Fix (prefix only, nothing in Altium touched): `tools/startfix/start.cs`,
  compiled with the prefix's .NET 4.8 csc.exe, copied over
  `C:\windows\system32\start.exe` and `C:\windows\syswow64\start.exe`, plus
  DllOverride `start.exe=native`. Originals in `tools/startfix/orig/`.
  Undo: copy originals back, delete the override.
- Caveat: `wineboot -u` (e.g. after a Wine upgrade) may restore the builtin
  files; re-copy the stub.
- TODO: file a WineHQ bug for the start.exe overflow (minimal repro:
  `wine cmd /c start "https://x.invalid/?x=<300 a's>"`), check whether it's
  already reported / fixed upstream.

## Other observations
- Many EXCEPTION_ACCESS_VIOLATION warnings from .NET processes — normal .NET
  runtime behaviour, not failures by themselves.
- RPC_S_SERVER_UNAVAILABLE at start: harmless so far.

## 3. Install + first launch — OK
- Install via online installer (browser sign-in after start.exe fix), default
  paths, 5.4 GB, "Installation completed" with no errors (~2 min at ~40 MB/s).
- Installer also installed Microsoft Edge WebView2 Runtime 158.0.4370.61
  (Program Files (x86)/Microsoft/EdgeWebView); MicrosoftEdgeUpdate.exe runs in bg.
- Altium bundles its own .NET 10.0.10 runtime (System/DotNet/Runtime).
- First launch: `cd "prefix/drive_c/Program Files/Altium/AD26" && wine X2.EXE`
  (log: logs/10-x2-first-launch.log). DXP_Startup.log: main form at ~4.4 s,
  servers (PCB, MechatronicAD, UnifiedComponent, ...) started by ~13 s, no errors.
  WebView2 cache created -> embedded WebView2 runs. User: "looks normal".
- Next: license activation, then exercise schematic, PCB 2D/3D (DXVK), output jobs.

## 4. License — OK
- Signed in normally with the own account; the license activates and is stored in the prefix.

## 5. C06D007F on File menu / license "Continue" — FIXED (missing Wine API)
- Altium's menus create popup windows and then delay-load
  `user32.InheritWindowMonitor` (Win10 1607+). Wine 11.23 (and upstream master,
  "# @ stub InheritWindowMonitor") doesn't export it -> GetProcAddress NULL ->
  delay-load helper raises C06D007F ("External exception ... kernelbase.dll"),
  followed by an access violation in X2.EXE reading FFFFFFFFFFFFFFFF.
- Found with relay tracing (HKCU\Software\Wine\Debug RelayInclude =
  kernel32/kernelbase GetProcAddress + RaiseException) — line before the
  RaiseException(c06d007f): GetProcAddress(user32, "InheritWindowMonitor") = 0.
- Fix: patches/0001-user32-Add-InheritWindowMonitor.patch (semi-stub, returns
  TRUE for valid windows). Built from wine 11.23 + wine-staging 11.23
  (build/, `configure --enable-archs=x86_64 --disable-tests`, `make dlls/user32/all`,
  clang/lld PE build, ~1 min). Export list identical to system user32 + 1.
- Deploy: WINEDLLPATH does NOT work (Wine's own dll_dir is searched first);
  replacing prefix system32/user32.dll does nothing (builtin from dll_dir wins)
  and forcing user32=native crashes. So: private runtime `wine-runtime/`
  (copy of /usr/{bin,lib,share}/wine of wine-staging 11.23, 540 MB) with the
  patched x86_64-windows/user32.dll; env.sh puts wine-runtime/bin first in PATH.
  Never mix with the system wineserver on this prefix (`wineserver -k` first).
- Verified: tools/gpatest/gpatest.exe finds the export; Altium logs
  `fixme:win:InheritWindowMonitor ... semi-stub` and no more C06D007F.
- TODO: send the patch upstream (gitlab.winehq.org MR) — trivially reviewable.

## 6. WebView2 (Home page, License page, sign-in panels) — FIXED
- Symptom: blank Home page, laggy popups. WebView2 158's GPU process needs
  IDXGIFactory2::CreateSwapChainForComposition, which DXVK 3.2 doesn't
  implement -> "Restarting GPU process" x6 -> "GPU process isn't usable.
  Goodbye." -> browser process CHECK-fails (crash dumps in
  ProgramData/.../WebView2Cache/EBWebView/Crashpad/reports, tools/mdinfo.py).
- WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS env var is IGNORED by Altium's setup.
  Flags only reach WebView2 via policy:
  HKLM\SOFTWARE\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments
  value "X2.EXE".
- --disable-direct-composition and --disable-gpu alone did not help (still DXVK).
- Fix: per-app DLL overrides so only WebView2 uses wined3d:
  HKCU\Software\Wine\AppDefaults\msedgewebview2.exe\DllOverrides
  dxgi,d3d11,d3d10core,d3d9 = builtin; plus policy `--disable-gpu` so it goes
  straight to software compositing (no GPU-process restart loop).
  Result: Home page renders, 0 WebView2 crash dumps. (User: pictures visible.)

## 7. Project test (ODrive v3, copied to test-projects/)
- Opened via command line forwarding to the running instance:
  `wine X2.EXE 'Z:\...\two_ax_PCB.PrjPcb'` (also works for .SchDoc/.PcbDoc).
- Schematic: renders correctly (shots/odrive-top-schdoc.png).
- PCB 2D via DXVK: correct (shots/odrive-pcb-2d.png).
- PCB 3D (key 3) and angled view (key 8) via DXVK: correct
  (shots/odrive-pcb-3d.png, shots/odrive-pcb-3d-iso.png).
- Missing CustomComponents.SchLib / CustomFootprints.PcbLib messages: corpus
  copy lacks those libs, not a Wine issue.

## Known issues / next
- Floating Messages panel (TClientBarControl) ends up behind the main window
  (z-order) — cosmetic, check whether docking it works.
- Menus: user to confirm File menu now opens without the crash (automation
  can't test it: XWayland ignores pointer warps while the real pointer is
  outside the Wine window; keyboard Alt+F didn't open it either).
- Overall UI "a bit slow" — measure after the WebView2 fix.

## Test tooling (tools/)
- xwin.py: screenshot/activate the Wine Desktop X window (XTest input is
  ignored by KWin's XWayland, so input goes through winput instead).
- winput/winput.exe (+ winput.sh): SetCursorPos/SendInput/EnumWindows inside
  the prefix; keys work, clicks only while the real pointer is over the window.
- mdinfo.py: exception code/module from minidumps.

## 8. Crash when closing the floating Messages panel (fixed 2026-12-21)

Symptom: closing the floating Messages panel (×) → Altium error "Control 'View4295842240' has no parent window"
(Delphi EInvalidOperation, exception 0eedfade). Reproducible. Also seen after zooming once the session was degraded.

Relay trace (logs/run-20261207-141339.log, RelayInclude = SetParent/DestroyWindow/ShowWindow/CreateWindowExW/
SetWindowPos/SetWindowLongPtrW/RaiseException, which also logs window procs):
1. Panel content is torn down: SetWindowPos(0x10600, SWP_HIDEWINDOW) hides the view window, then its children are destroyed.
2. DestroyWindow(0x201F0), the focused child of the hidden 0x10600: Wine sends it WM_SHOWWINDOW(FALSE) and
   ShowWindow(SW_HIDE) moves the focus to the parent ("Revert focus to parent", win32u/window.c ~5141), so the
   already-hidden 0x10600 gets WM_SETFOCUS, and Delphi records it as the form's focused control again.
3. DestroyWindow(0x10600), then ShowWindow(panel 0x10564, SW_HIDE) → the main window activates → WM_SETFOCUS on the
   Home Page view → Delphi sends CM_DEACTIVATE (0xB001) to the panel's form 0x204A2 → the form touches its
   (now parentless) view control → HandleNeeded → exception. The control name embeds 0x1000D59C0 = 4295842240.
Suspect: on Windows the focus may not move to a parent that is itself hidden (untested in Wine's test_SetFocus).
That needs a small test program run on real Windows (the VM) before changing Wine.
Workaround: dock the Messages panel instead of floating it, or leave it open; pick Close (not Send) if the error appears.
