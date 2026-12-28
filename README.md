# Altium Designer on Linux

Runs **Altium Designer 26.12** on Linux through a patched Wine, set up with one command. Schematic, PCB in 2D and 3D,
menus, panels, rules, DRC, layer stack, ActiveBOM and the Home page work, with a small board in 3D at 130-160 fps on the test PC (RTX 3060).

This repository contains **no Altium or Microsoft software**. You need your own Altium installer, account and licence.
Not affiliated with or endorsed by Altium. Altium is a trademark of its owner.

> Used so far on two PCs: NVIDIA on CachyOS and AMD on Arch. Keep a backup of your projects, and read the
> [known limits](#known-limits).

## Install
You need a 64-bit PC with a Vulkan graphics driver, 15 GB of free space and about half an hour, mostly waiting.

| Way | For | State |
|---|---|---|
| **[Flatpak](#flatpak-recommended)**, the easiest | any distribution | setup and Altium tested on CachyOS; the sign-in inside the Altium installer not yet |
| [Setup script](#setup-script-for-arch-and-fedora) | Arch, CachyOS, EndeavourOS, Manjaro, Fedora | works on Arch and CachyOS; on Fedora the setup is tested, Altium itself not yet |
| [Build Wine yourself](#other-distributions-build-wine-yourself) | Debian, Ubuntu, openSUSE and others | build tested; Altium runs on that build (tested on CachyOS) |

All three use the same patched Wine and are equally fast. With the first two it is ready-made.

### Flatpak (recommended)
The same patched Wine in one file, for every distribution with Flatpak. Altium is not inside: the first start asks for
your own installer.
1. Download the Altium Designer installer from altium.com and leave it in your `Downloads` folder.
2. Download [`altium-wine-x86_64.flatpak`](https://github.com/MrCloudy2/altium-wine/releases/latest/download/altium-wine-x86_64.flatpak) and install it:
   ```sh
   flatpak install --user ~/Downloads/altium-wine-x86_64.flatpak
   ```
   No Flatpak on your system yet? See [flatpak.org/setup](https://flatpak.org/setup/).
3. Start **Altium Designer (Wine)** from the app menu and click Start. It prepares Wine first. Small windows appear and
   close by themselves; leave them alone.
4. When the Altium installer opens, sign in (this opens your browser) and keep the default folder. On the last page
   untick **Run Altium Designer**, close the installer and click OK. Altium starts, from now on directly.

If something stops halfway, start it again: it continues where it left off.

Drawbacks compared to the setup script:
- It does not update by itself. Download the new file and install it the same way; Altium and your settings stay.
- It is a separate installation. Altium installed with `setup.sh` is not used, and both together need twice the space.
- While Altium is running, a double-click on a file does not open it there. Use File > Open.
- It can read your home folder and drives under `/mnt`, `/media` and `/run/media`. For other places:
  `flatpak override --user --filesystem=/your/folder io.github.MrCloudy2.AltiumWine`

Speed is no drawback: in our test it is the same as with the setup script ([numbers](#speed-compared-with-windows)).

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
**Flatpak:** close Altium, download the new file from the [releases](https://github.com/MrCloudy2/altium-wine/releases) and
install it with the same command as the first time.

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
- Not tested: Intel graphics, several monitors, output jobs (compare Gerber files before you order boards).
- Slower than on Windows: opening files by double-click and zooming large schematics; more memory ([numbers](#speed-compared-with-windows)).
- The same on Windows: routing near large polygons lags (hiding the polygons helps), very large boards (70 MB) take about
  half a minute to open, and a panel edge moves only when you release the mouse.
- The heads-up display has an opaque background.
- After clicking inside the Home page, Escape does not close an open menu. A click elsewhere in Altium does.

## Speed compared with Windows
Measured on the same PC (i9-11900, RTX 3060, 2560x1440 at 180 Hz) with the same [test program](benchmark/README.md).
**In short:** working on boards is about as fast as on Windows. Schematics are where Windows is ahead: large sheets
zoom twice as fast there, and a double-clicked file opens in half the time (from inside Altium 1.0 s against 1.5 s here). Altium also needs about 1.5 times the memory here and starts a bit slower.

| Test | Linux, `setup.sh` | Linux, Flatpak | Windows |
|---|---|---|---|
| Start Altium until ready | 13.9 s | 13.6 s | 10.0 s |
| Close Altium with X | 3.1 s | 2.7 s | 1.9 s |
| Open the Preferences | 0.2 s | 0.2 s | 0.4 s |
| Open a schematic by double-click | 3.9 s | 3.9 s | 2.0 s |
| Schematic, pan | 161 fps | 157 fps | 171 fps |
| Large schematic, pan | 42 fps | 42 fps | 56 fps |
| Large schematic, zoom | 32 fps | 29 fps | 62 fps |
| Open a small board (ODrive) | 8.1 s | 7.9 s | 6.5 s |
| Small board 2D, pan | 159 fps | 158 fps | 160 fps |
| Small board 3D, rotate | 162 fps | 177 fps | 174 fps |
| 3D cursor, delay | 18 ms | 16 ms | 18 ms |
| Open a large board (AFCKU, 70 MB) | 35.7 s | 37.0 s | 32.0 s |
| Large board 2D, pan | 74 fps | 77 fps | 79 fps |
| Large board 3D, rotate | 68 fps | 67 fps | 70 fps |
| Memory with the large board | 5.2 GB | 5.2 GB | 3.3 GB |

Middle value of 3 runs (Windows 11 and `setup.sh`) and 2 runs (Flatpak), 28 December 2026. Both systems
ran in their performance power mode with the same two monitors on. All values: [comparison](notes/2026-12-28-windows-comparison.md).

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

Causes and measurements are in [notes/](notes/). The patches apply to Wine 11.23 with all of wine-staging 11.23, in order,
with `patch -p1`; both source archives are attached to the release. `tools/make-runtime.sh` makes the release archive.

- `setup.sh`, `altium.sh`, `env.sh`: setup, launcher, environment
- `patches/`: Wine patches; `flatpak/`: launcher of the Flatpak; `tools/`: builds, the `start.exe` stub, an isolated test display, UI automation
- `benchmark/`: the same speed test for Windows and Linux; `tests/`: launcher tests, no Wine needed

**Ground rules.** Fixes go into Wine or its configuration, never into Altium's files. Nothing here patches, skips or
fakes sign-in or licensing, and such contributions are not accepted.

## Licence
Everything in this repository is under the GNU LGPL, version 2.1 or later, like Wine itself. See [LICENSE](LICENSE).
