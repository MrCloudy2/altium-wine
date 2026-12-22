# Altium Designer on Linux through Wine

A setup script and Wine patches that make **Altium Designer 26.12** usable on Linux: menus, dialogs, the Home page,
schematic, PCB in 2D and 3D, xSignals, rules, DRC, layer stack and ActiveBOM.

> **Experimental.** Developed on one machine (CachyOS, KDE Wayland, RTX 3060) and tested on a virtual display.
> First AMD test (Arch Linux, RX 9070, Mesa 26.3): installs and runs, PCB editing in 2D and 3D works.
> Work on copies of your projects.

This repository contains **no Altium or Microsoft software**. You need your own Altium installer, account and
licence. Not affiliated with or endorsed by Altium. Altium is a trademark of its owner.

## Quick start (Arch-based systems and Fedora)
1. Download the Altium Designer installer from altium.com and leave it in your `Downloads` folder.
2. Run:
   ```sh
   git clone https://github.com/MrCloudy2/altium-wine ~/altium-wine
   cd ~/altium-wine
   ./setup.sh
   ```
3. Start it with `./altium.sh`, or **Altium Designer (Wine)** in the app menu.

The script finds the installer by itself. To use another file: `./setup.sh path/to/AltiumDesignerSetup.exe`.

## Testing on Arch Linux with an AMD graphics card
You need about 15 GB of free space and an Altium account with a licence. Allow about half an hour, mostly waiting.

**1. Update the system and install git**
```sh
sudo pacman -Syu git vulkan-tools
```
Restart if the kernel or Mesa was updated.

**2. Check the graphics driver**
```sh
vulkaninfo --summary | grep -E 'deviceName|driverName'
```
Your AMD card should be listed with `radv`. If it is not, run `sudo pacman -S vulkan-radeon` and check again.

**3. Install.** Put the Altium installer in `Downloads`, then:
```sh
git clone https://github.com/MrCloudy2/altium-wine ~/altium-wine
cd ~/altium-wine
./setup.sh
```
- It may ask for your password to install missing Arch packages.
- Small windows appear and close by themselves while .NET is installed. Leave them alone.
- When the Altium installer opens, sign in (this opens your browser) and keep the default folder.
- On the last page untick **Run Altium Designer**, close the installer, then press Enter in the terminal.

If something stops halfway, run `./setup.sh` again. It continues where it left off.

**4. Start Altium**
```sh
./altium.sh
```

**5. Try these** on a copy of a project:
- [ ] The Home page shows text and pictures
- [ ] Menus open, stay readable and close without flicker
- [ ] Schematic: scroll and zoom; is it smooth, is the text sharp?
- [ ] PCB in 2D (key `2`): scroll and zoom
- [ ] PCB in 3D (key `3`): rotate with Shift + right mouse button
- [ ] Move a panel, open Preferences, close and reopen Altium
- [ ] If you have two monitors: drag the window to the other one

**6. Report back.** Open an [issue](https://github.com/MrCloudy2/altium-wine/issues) with what worked, what did not,
and the output of:
```sh
./setup.sh --report
```
For a crash or a graphics fault, add a screenshot and the newest file in `logs/`. Issues are public, so remove
personal paths and names from the log, and do not attach Altium files, licence files or your projects.

**Update to the newest fixes.** Close Altium, then:
```sh
cd ~/altium-wine
git pull
./setup.sh
```
This only applies what is new. Altium, your licence and your projects stay as they are.

**Remove everything**
```sh
cd ~/altium-wine && ./wine-runtime/bin/wineserver -k; cd ~
rm -rf ~/altium-wine ~/.local/share/applications/altium-wine.desktop
```
This also deletes the Altium installation inside it. Move any projects you saved in that folder first.

## Testing on Fedora
Tested so far: Fedora 45 in a container, up to the Altium installer. Altium itself has not been run on a real Fedora
desktop yet, so your report helps. You need about 15 GB of free space and an Altium account with a licence.

**1. Update, then restart if the kernel or Mesa was updated**
```sh
sudo dnf upgrade --refresh
sudo dnf install git vulkan-tools
```
AMD and Intel cards need nothing else. For NVIDIA, install the driver from
[RPM Fusion](https://rpmfusion.org/Howto/NVIDIA) first.

**2. Install.** Put the Altium installer in `Downloads`, then:
```sh
git clone https://github.com/MrCloudy2/altium-wine ~/altium-wine
cd ~/altium-wine
./setup.sh
```
Answer `y` when `dnf` asks to install the missing packages. Fedora's own Wine is not needed and not installed.
On Silverblue, Kinoite or Bazzite the script prints an `rpm-ostree` command to run first.

**3.** Continue with steps 3 (the notes) to 6 of the Arch section above: they are the same on Fedora, also updating
and removing. If something is blocked by SELinux, add the output of `sudo ausearch -m avc -ts recent` to your report.

## What the setup does
- Downloads the patched Wine from this repository's [releases](https://github.com/MrCloudy2/altium-wine/releases)
  and checks its SHA-256. It is separate from any Wine you have installed; do not mix the two.
- Creates a Wine prefix in `prefix/` with .NET 4.8, fonts, the Visual C++ runtime and DXVK 3.2.
- Replaces Wine's `start.exe`, which crashes on the long sign-in URL ([start.cs](tools/startfix/start.cs)).
- Gives the Home page (WebView2) Wine's own Direct3D, while Altium itself uses DXVK.
- Runs the Altium installer in a virtual desktop, because its sign-in window does not draw without one.

Other distributions: install the dependencies of Wine, `cabextract`, `unzip`, `zstd` and a Vulkan
driver yourself, then run the same script. This is untested.

## What the patches fix
| Patch | Fixes |
|---|---|
| `0001` user32 | Crash when opening menus (missing `InheritWindowMonitor`) |
| `0002` win32u, winex11 | Crash when closing Messages, heads-up display, tooltip shadows, maximised offset, slow GDI+ text |
| `0003` dcomp, dxgi | Garbled Home page, WebView2 using ~90% CPU |
| `0004` d2d1 | Schematic at 1-2 fps with unreadable text; panning now runs at about 80-90 fps |

Causes and measurements: [notes/2026-12-21-rendering-and-fps.md](notes/2026-12-21-rendering-and-fps.md).

## Known limits
- Fedora: tested in a container only, not on a desktop.
- Not tested: Intel GPUs, several monitors, output jobs.
- Routing in 2D can lag on boards with large polygons. Hiding the polygons helps.
- The heads-up display has an opaque background.
- After clicking inside the Home page, Escape does not close an open menu. A click elsewhere in Altium does.

## Building Wine yourself
You need clang, lld, the usual Wine build dependencies, and the two source archives attached to the release.
Unpack Wine to `build/wine-11.23` and apply all wine-staging patches to it with staging's `patchinstall.py`. Then:
```sh
cd build/wine-11.23
for p in ../../patches/000*.patch; do patch -p1 < "$p"; done
mkdir -p ../obj && cd ../obj
../wine-11.23/configure --enable-archs=x86_64 --disable-tests
make -j"$(nproc)" dlls/{user32,win32u,winex11.drv,dcomp,dxgi,d2d1}/all
```
`tools/deploy.sh` installs the result into `wine-runtime/`. `tools/make-runtime.sh` makes the release archive from
Arch's generic `wine-staging` package and these modules.

## Ground rules
- Fixes go into Wine or the prefix configuration, never into Altium's files.
- Nothing here patches, skips or fakes sign-in or licensing, and such contributions are not accepted.

## Layout
- `setup.sh`: setup; `altium.sh`, `env.sh`: launcher and environment
- `patches/`: Wine patches
- `tools/`: runtime build, the `start.exe` stub, an isolated test display, UI automation
- `tests/test-launchers.sh`: launcher tests, no Wine needed
- `notes/`: findings by date

## Licence
Everything in this repository is under the GNU LGPL, version 2.1 or later, like Wine itself. See [LICENSE](LICENSE).
