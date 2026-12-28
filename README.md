# Altium Designer on Linux

Runs **Altium Designer 26.12** on Linux through a patched Wine, set up with one command. Schematic, PCB in 2D and 3D,
menus, panels, rules, DRC, layer stack, ActiveBOM and the Home page work, with a small board in 3D at 130-160 fps on the test PC (RTX 3060).

This repository contains **no Altium or Microsoft software**. You need your own Altium installer, account and licence.
Not affiliated with or endorsed by Altium. Altium is a trademark of its owner.

> Used so far on two PCs: NVIDIA on CachyOS and AMD on Arch. Keep a backup of your projects, and read the
> [known limits](#known-limits).

## Install
You need a 64-bit PC (any x86-64 processor), a graphics driver, 17 GB of free space and about half an hour, mostly waiting.
Graphics cards without Vulkan 1.3 are drawn through OpenGL, see [older PCs](#older-and-slower-pcs).

| Way | For | State |
|---|---|---|
| **[Flatpak](#flatpak-recommended)**, the easiest | any distribution | setup and Altium tested on CachyOS; the sign-in inside the Altium installer not yet |
| [Setup script](#setup-script-for-arch-and-fedora) | Arch, CachyOS, EndeavourOS, Manjaro, Fedora | works on Arch and CachyOS; on Fedora the setup is tested, Altium itself not yet |
| [Build Wine yourself](#other-distributions-build-wine-yourself) | Debian, Ubuntu, openSUSE and others | build tested; Altium runs on that build (tested on CachyOS) |

All three use the same patched Wine and are equally fast. With the first two it is ready-made.

### Flatpak (recommended)
The same patched Wine for every distribution with Flatpak. Altium is not inside: the first start asks for your own installer.
1. Download the Altium Designer installer from altium.com and leave it in your `Downloads` folder.
2. Install this app:
   ```sh
   flatpak install --user https://mrcloudy2.github.io/altium-wine-flatpak/altium-wine.flatpakref
   ```
   No Flatpak on your system yet? See [flatpak.org/setup](https://flatpak.org/setup/).
3. Start **Altium Designer (Wine)** from the app menu and click Start. It prepares Wine first. Small windows appear and
   close by themselves; leave them alone.
4. When the Altium installer opens, sign in (this opens your browser) and keep the default folder. On the last page
   untick **Run Altium Designer**, close the installer and click OK. Altium starts, from now on directly.

If something stops halfway, start it again: it continues where it left off.

Drawbacks compared to the setup script:
- It is a separate installation. Altium installed with `setup.sh` is not used, and both together need twice the space.
- While Altium is running, a double-click on a file does not open it there. Use File > Open.
- It can read your home folder and drives under `/mnt`, `/media` and `/run/media`. For other places:
  `flatpak override --user --filesystem=/your/folder io.github.MrCloudy2.AltiumWine`

Speed is no drawback: with version 1.0 it was the same as with the setup script.

### Setup script for Arch and Fedora
1. Download the Altium Designer installer from altium.com and leave it in your `Downloads` folder.
2. NVIDIA only: install NVIDIA's own driver (on Fedora from [RPM Fusion](https://rpmfusion.org/Howto/NVIDIA)).
3. Update your system, restart if it asks for it, and make sure `git` is installed. Then:
   ```sh
   git clone https://github.com/MrCloudy2/altium-wine ~/altium-wine
   cd ~/altium-wine
   ./setup.sh
   ```
4. The script asks for your password to install missing packages, then prepares Wine. Small windows appear and close by
   themselves; leave them alone.
5. When the Altium installer opens, sign in (this opens your browser) and keep the default folder. On the last page
   untick **Run Altium Designer**, close the installer and press Enter in the terminal.
6. Start **Altium Designer (Wine)** from the app menu, or `./altium.sh`.

If something stops halfway, run `./setup.sh` again: it continues where it left off. An installer in another place:
`./setup.sh path/to/AltiumDesignerSetup.exe`. On Silverblue, Kinoite and Bazzite the script first prints an `rpm-ostree` command.

### Other distributions: build Wine yourself
Also for anyone who prefers their own build. You need 8 GB of memory and 6 GB more free space. The first command prints
the exact line that installs what your distribution needs.
```sh
git clone https://github.com/MrCloudy2/altium-wine ~/altium-wine
cd ~/altium-wine
tools/build-wine.sh --deps      # prints the install command; run what it prints
tools/build-wine.sh             # downloads Wine, applies the patches, builds: 10 to 40 minutes
./setup.sh                      # continue with step 4 above
```
Nothing is installed into the system. Tested on clean Ubuntu 26.04 and openSUSE Tumbleweed.

## Update
**Flatpak:** updates come with your other apps, through Discover, GNOME Software or `flatpak update`. Version 1.0 cannot do that yet:
close Altium and install it once more, Altium and your settings stay:
```sh
flatpak uninstall --user io.github.MrCloudy2.AltiumWine      # without --delete-data
flatpak install --user https://mrcloudy2.github.io/altium-wine-flatpak/altium-wine.flatpakref
```
Without internet later on? The [releases](https://github.com/MrCloudy2/altium-wine/releases) also have it as one file.

**Setup script:** close Altium, then:
```sh
cd ~/altium-wine
git pull
./setup.sh
```
Altium, your licence and your projects stay as they are. If you built Wine yourself, run `tools/build-wine.sh` before
`./setup.sh`. What is new: see the [releases](https://github.com/MrCloudy2/altium-wine/releases).

## Remove
**Flatpak:** `flatpak uninstall --user --delete-data io.github.MrCloudy2.AltiumWine`

**Setup script:**
```sh
cd ~/altium-wine && ./wine-runtime/bin/wineserver -k; cd ~
rm -rf ~/altium-wine ~/.local/share/applications/altium-wine.desktop
```
Both also delete the Altium installation inside. Move any projects you saved there first.

## Will it keep working without updates?
That is the plan. Your system's Wine is never used, so a new Wine version cannot break anything here. Wine, DXVK,
winetricks and the Visual C++ files are fixed versions with a checksum, and this repository's release keeps copies of
everything that may be copied. An installation that works needs no downloads any more.

What nobody here can fix in advance: Microsoft removing its old downloads (.NET 4.8, Visual C++, fonts; only a new
installation needs them), Altium's online services changing, the Home page's browser engine updating itself, and
Altium versions newer than 26.12. Keep your Altium installer. If the ready-made Wine ever stops starting on a new
distribution, build it yourself.

## Known limits
- Not tested: several monitors, output jobs (compare Gerber files before you order boards).
- Slower than on Windows: starting, opening files by double-click; more memory ([numbers](#speed-compared-with-windows)).
- The same on Windows: routing near large polygons lags (hiding the polygons helps), very large boards (70 MB) take about
  half a minute to open, and a panel edge moves only when you release the mouse.
- The heads-up display has an opaque background.
- After clicking inside the Home page, Escape does not close an open menu. A click elsewhere in Altium does.

## Older and slower PCs
- **Graphics cards without Vulkan 1.3** (about 2012 and older) are detected when Altium starts and use OpenGL. Large
  schematics are about a quarter slower with it, and the 3D view of boards has small errors: no 3D cursor, and some holes are drawn closed. To choose yourself, start with
  `ALTIUM_RENDERER=opengl` or `ALTIUM_RENDERER=vulkan`, for example `ALTIUM_RENDERER=opengl ./altium.sh`, with the Flatpak
  `flatpak run --env=ALTIUM_RENDERER=opengl io.github.MrCloudy2.AltiumWine`.
- **Little memory:** Altium needs about 1.5 GB after the start and more than 3 GB with a very large board.
- `prefix/image-cache/` (1.4 GB) holds copies of Altium's libraries that Linux can load without filling the memory. The first
  start after the setup writes them and takes longer. You can delete the folder at any time, Altium makes it again.

## Speed compared with Windows
Measured on the same PC (i9-11900, RTX 3060, 2560x1440) with the same [test program](benchmark/README.md).
**In short:** large schematics are faster than on Windows since version 2.0, and boards are about a tenth slower. Windows is still
ahead at opening files by double-click (half the time), it starts faster and needs less memory.

| Test | Linux, 2.0 | Linux, 1.0 | Windows |
|---|---|---|---|
| Start Altium until ready | 13.0 s | 14.5 s | 10.0 s |
| Close Altium with X | 2.6 s | 2.8 s | 1.9 s |
| Open the Preferences | 0.2 s | 0.2 s | 0.4 s |
| Open a schematic by double-click | 4.1 s | 4.2 s | 2.0 s |
| Schematic, pan | 162 fps | 161 fps | 171 fps |
| **Large schematic, pan** | **102 fps** | 41 fps | 56 fps |
| **Large schematic, zoom** | **79 fps** | 28 fps | 62 fps |
| Open a small board (ODrive) | 8.5 s | 8.5 s | 6.5 s |
| Small board 2D, pan | 154 fps | 148 fps | 160 fps |
| Small board 3D, rotate | 154 fps | 158 fps | 174 fps |
| Large schematic, reaction to one zoom step | 37 ms | 37 ms | 23 ms |
| 3D cursor, delay | 17 ms | 21 ms | 18 ms |
| Open a large board (AFCKU, 70 MB) | 38.2 s | 37.9 s | 32.0 s |
| Large board 2D, pan | 70 fps | 71 fps | 79 fps |
| Large board 3D, rotate | 65 fps | 65 fps | 70 fps |
| Memory after the start | 1.4 GB | 1.7 GB | 0.9 GB |
| Memory with the large board | 5.0 GB | 5.3 GB | 3.4 GB |

Middle value of 3 runs each, 28 December 2026. Both Linux versions ran in turns on a hidden display of the same size, Windows on
its normal desktop; on the normal Linux desktop 3D was a few percent faster than on the hidden one. All values:
[2.0 and 1.0](notes/2026-12-28-speed-memory-old-pcs.md), [1.0 and Windows](notes/2026-12-28-windows-comparison.md).
On a simulated slow PC (2 cores, 6 GB, Intel graphics) the large schematic went from 16 to 61 fps when panning and from 5 to 49 when zooming.

## Something does not work?
[TESTING.md](TESTING.md) says where the logs are, what to try and how to report it. Reports from other graphics
cards and distributions help most, also when everything works.

## How it works
`setup.sh` downloads the patched Wine from the [releases](https://github.com/MrCloudy2/altium-wine/releases), checks it
and creates a separate Windows environment in `prefix/` with .NET 4.8, fonts, the Visual C++ runtime and DXVK 3.2. It
replaces Wine's `start.exe`, which crashes on the long sign-in address ([start.cs](tools/startfix/start.cs)), and gives the
Home page (WebView2) Wine's own Direct3D, while Altium itself uses DXVK.

| Patch | Fixes |
|---|---|
| `0001` user32 | Crash when opening menus (missing `InheritWindowMonitor`) |
| `0002` win32u, winex11 | Crash when closing Messages, heads-up display, tooltip shadows, maximized offset, slow GDI+ text |
| `0003` dcomp, dxgi | Garbled Home page, WebView2 using ~90% CPU |
| `0004` d2d1 | Schematic at 1-2 fps with unreadable text |
| `0005` winex11 | 3D cursor shown half a second late |
| `0006` winex11 | A maximized window could not be dragged out of full size |
| `0007` win32u | Hang in NVIDIA's driver when a second large board is closed |
| `0008` wineserver | 3D view stopped redrawing while the mouse moved fast |
| `0009` d2d1 | Large schematics panned and zoomed slowly, most of all on weak processors |
| `0010` ntdll | Every Altium library was read into memory instead of being shared with the disk cache |

Causes and measurements are in [notes/](notes/). The patches apply to Wine 11.23 with all of wine-staging 11.23, in order,
with `patch -p1`; both source archives are attached to the release. `tools/build-modules.sh` and
`tools/make-runtime.sh` make the release archive.

- `setup.sh`, `altium.sh`, `env.sh`: setup, launcher, environment
- `patches/`: Wine patches; `flatpak/`: launcher of the Flatpak; `tools/`: builds, the `start.exe` stub, an isolated test display, UI automation
- `benchmark/`: the same speed test for Windows and Linux; `tests/`: launcher tests, no Wine needed

**Ground rules.** Fixes go into Wine or its configuration, never into Altium's files. Nothing here patches, skips or
fakes sign-in or licensing, and such contributions are not accepted.

## Licence
Everything in this repository is under the GNU LGPL, version 2.1 or later, like Wine itself. See [LICENSE](LICENSE).
