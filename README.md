# Altium Designer on Linux through Wine

Wine patches, a launcher and notes that make **Altium Designer 26.12** usable on Linux: menus, dialogs, the Home
page, schematic, PCB in 2D and 3D, xSignals, rules, DRC, layer stack and ActiveBOM.

> **Experimental.** Developed on one machine (CachyOS, KDE Wayland, RTX 3060, driver 620) and tested on a virtual
> display. The steps below have not yet been repeated from scratch by anyone else. Keep backups of your projects.

This repository contains **no Altium or Microsoft software**. You need your own Altium installer, account and
licence. Not affiliated with or endorsed by Altium. Altium is a trademark of its owner.

## What the patches fix
| Patch | Fixes |
|---|---|
| `0001` user32 | Crash when opening menus (missing `InheritWindowMonitor`) |
| `0002` win32u, winex11 | Crash when closing Messages, heads-up display, tooltip shadows, maximised offset, slow GDI+ text |
| `0003` dcomp, dxgi | Garbled Home page, WebView2 using ~90% CPU |
| `0004` d2d1 | Schematic at 1-2 fps with unreadable text; panning now runs at about 80-90 fps |

Causes and measurements: [notes/2026-12-21-rendering-and-fps.md](notes/2026-12-21-rendering-and-fps.md).

## Setup
The scripts expect this repository in `~/Documents/altium-wine`; set `ALTIUM_WINE_HOME` for another location.

1. **Build the patched modules.** You need the sources of Wine 11.23 with the matching wine-staging patches applied
   in `build/wine-11.23`, plus clang, lld and the usual Wine build dependencies.
   ```sh
   cd build/wine-11.23
   for p in ../../patches/000*.patch; do patch -p1 < "$p"; done
   mkdir -p ../obj && cd ../obj
   ../wine-11.23/configure --enable-archs=x86_64 --disable-tests
   make -j"$(nproc)" dlls/{user32,win32u,winex11.drv,dcomp,dxgi,d2d1}/all
   ```
2. **Create the private runtime.** Copy the `bin`, `lib` and `share` parts of an installed wine-staging 11.23 into
   `wine-runtime/`, so that `wine-runtime/bin/wine` and `wine-runtime/lib/wine` exist. Copy
   `build/obj/dlls/user32/x86_64-windows/user32.dll` to `wine-runtime/lib/wine/x86_64-windows/`, then run
   `tools/deploy.sh` for the others. The prefix must never be used with the system Wine.
3. **Create the prefix.**
   ```sh
   source env.sh
   WINEDLLOVERRIDES="mscoree,mshtml=" wineboot -i
   winetricks -q --force win10 corefonts vcrun2022 d3dcompiler_47 msxml6 dotnet48
   winetricks -q win10 dxvk
   ```
4. **Replace `start.exe`**, which overflows on the long sign-in URL: build and install the stub as described in
   [tools/startfix/REBUILD.md](tools/startfix/REBUILD.md), and add the DLL override `start.exe` = `native`.
5. **Configure WebView2** (the Home page). It must use Wine's own Direct3D, Altium itself uses DXVK.
   ```sh
   K='HKCU\Software\Wine\AppDefaults\msedgewebview2.exe\DllOverrides'
   for d in dxgi d3d11 d3d10core d3d9; do wine reg add "$K" /v $d /d builtin /f; done
   wine reg add 'HKLM\SOFTWARE\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments' \
       /v X2.EXE /d "--disable-gpu --disable-software-rasterizer" /f
   ```
6. **Install Altium** with your own installer. If the installer only shows an orange box, turn on a Wine virtual
   desktop for the installation and turn it off again afterwards (it breaks shadows and panels):
   ```sh
   wine reg add 'HKCU\Software\Wine\Explorer' /v Desktop /d Default /f
   wine reg add 'HKCU\Software\Wine\Explorer\Desktops' /v Default /d 1600x1000 /f
   wine reg delete 'HKCU\Software\Wine\Explorer' /v Desktop /f     # after installing
   ```
7. **Run it:** `./altium.sh [project.PrjPcb]`. Logs go to `logs/`.

## Known limits
- Not tested: several monitors, AMD and Intel GPUs, output jobs.
- The heads-up display has an opaque background.
- After clicking inside the Home page, Escape does not close an open menu. A click elsewhere in Altium does.

## Ground rules
- Fixes go into Wine or the prefix configuration, never into Altium's files.
- Nothing here patches, skips or fakes sign-in or licensing, and such contributions are not accepted.
- Do not attach Altium files, licence files or a Wine prefix to issues. Check logs for personal paths first.

## Layout
- `altium.sh`, `env.sh`: launcher and environment
- `patches/`: Wine patches, under Wine's licence, LGPL 2.1 or later ([COPYING.LIB](patches/COPYING.LIB))
- `tools/`: deployment, the `start.exe` stub, an isolated test display (`testdisplay.sh`), UI automation
- `tests/test-launchers.sh`: launcher tests, no Wine needed
- `notes/`: findings by date
