# 2026-12-21: setup script and downloadable runtime

## Runtime
- The first runtime was copied from CachyOS' `x86_64_v4` package. It contains AVX-512 code and crashes on CPUs without
  it, so it must not be shared. The release uses Arch's generic `wine-staging 11.23-1` (signature checked) plus our
  six modules, which are built for plain x86-64. See `tools/make-runtime.sh`.
- All files in the archive carry the date of the base package's `wine.inf`. Wine updates a prefix when that date
  changes, and the update can put Wine's own `start.exe` back.
- Altium 26.12.2 runs on this build: Home page, schematic, PCB in 3D and menus checked (NVIDIA, test display).

## setup.sh
- Run in an empty home folder with empty caches: about 8 minutes to the Altium installer, which was found in
  Downloads. The result was compared with the working prefix: same DLL overrides, DXVK, .NET 4.8, Visual C++ runtime
  and Windows version.
- DXVK is pinned to 3.2. The winetricks verb installs whatever is newest, now 3.2.1, which is untested here.
- `winemenubuilder.exe` is disabled, otherwise Wine adds about 200 file-type entries to the app menu.
- Also checked: cancelled installer, no installer, wrong file, several installers in Downloads, Altium already
  installed, and an existing prefix (refused, not touched).
- Not checked: sign-in and installation from this script (needs an account), AMD graphics, installing missing packages.
