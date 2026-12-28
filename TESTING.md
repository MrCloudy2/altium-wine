# Testing and reporting

## Get the newest state (`main`)
The branch `main` has the newest fixes. If you installed with the commands in the [README](README.md), you are already on
it. Close Altium, then:
```sh
cd ~/altium-wine
git switch main
git pull
./setup.sh
```
Problems with the newest state? Go back to the last release with `git checkout v2.0`, then `./setup.sh`.
For the way back to the newest state use the commands above.

## Before you start
- Check the graphics driver: `vulkaninfo --summary | grep -E 'deviceName|driverName'` (package `vulkan-tools`).
  AMD should show `radv`, NVIDIA `NVIDIA`, Intel `Intel open-source Mesa driver`. Only `llvmpipe` means that no
  Vulkan driver is installed: on Arch `vulkan-radeon`, `vulkan-intel` or `nvidia-utils`, on Fedora `mesa-vulkan-drivers`.
- Use a **copy** of a project.

## What to try
- [ ] The Home page shows text and pictures
- [ ] Menus open, stay readable and close without flicker
- [ ] Schematic: scroll and zoom; is it smooth, is the text sharp?
- [ ] PCB in 2D (key `2`): scroll, zoom, route near a large polygon
- [ ] PCB in 3D (key `3`): rotate with Shift + right mouse button; does the orange cursor follow the mouse?
- [ ] Move and resize panels; does anything stay black or show an old picture?
- [ ] Drag the maximized window down by its title bar, double-click the title bar
- [ ] Open and close two boards, then close Altium with X; is it gone after a few seconds?
- [ ] Preferences, right-click menus, Manufacturer Part Search
- [ ] Outputs: Gerber, drill, PDF, STEP; compare with files made on Windows
- [ ] Two monitors: drag the window to the other one

## Where are the logs?
In the folder `logs/` inside `~/altium-wine`. With the Flatpak:
`~/.var/app/io.github.MrCloudy2.AltiumWine/data/altium-wine/logs/`.

| File | What |
|---|---|
| `logs/run-<date>-<time>.log` | one for every start of Altium, from the app menu too |
| `logs/setup-<date>-<time>.log` | one for every run of `setup.sh` |

The newest one: `ls -t ~/altium-wine/logs/run-*.log | head -1`

- **Altium hangs:** leave it hanging and run `top -b -n1 | head -20`, that shows if it is still working. Then end it with
  `cd ~/altium-wine && ./wine-runtime/bin/wineserver -k`, with the Flatpak `flatpak kill io.github.MrCloudy2.AltiumWine`.
- **Wine build failed:** the message names the log, it is in `build/full/`.
- **Fedora:** if SELinux blocks something, add the output of `sudo ausearch -m avc -ts recent`.

## Report
Open an [issue](https://github.com/MrCloudy2/altium-wine/issues) with what you did, what happened, what you expected, and:
1. the output of `./setup.sh --report`, with the Flatpak `flatpak run io.github.MrCloudy2.AltiumWine --report`
2. the newest log from `logs/`
3. a screenshot or short video, if something looks wrong

Issues are public. Remove names and personal paths from logs and pictures, and do not attach Altium files, licence files
or your projects.

## What has been tested
| System | Graphics | State |
|---|---|---|
| CachyOS, KDE Wayland | NVIDIA RTX 3060 | daily development, most points above; not yet: outputs, two monitors |
| Arch | AMD RX 9070 | installs and runs, 2D and 3D editing smooth; closing with X could hang (before 1.0) |
| Fedora 45 | container | whole setup up to the Altium installer |
| Flatpak on CachyOS | NVIDIA RTX 3060 | first start, Altium in 2D and 3D, speed |
| CachyOS on a 2012 laptop | AMD Radeon HD 7550M (OpenGL) | Wine and its drawing tests; not Altium itself |
| CachyOS | Intel UHD (i9-11900) | schematic and 3D, Vulkan and OpenGL |
| Ubuntu 26.04, openSUSE Tumbleweed | container | building Wine |

Speed compared with Windows on the same PC: see the [README](README.md#speed-compared-with-windows).
