#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# One-command setup of Altium Designer on Linux through patched Wine. Everything stays inside this folder,
# except one app-menu entry and the winetricks download cache. Safe to run again: finished steps are skipped.
#
#   ./setup.sh [AltiumDesignerSetup.exe]   without a file, the newest Altium installer in Downloads is used
#                                          (only when Altium is not installed yet)
#   ./setup.sh --report                    print system details for a test report
set -euo pipefail
HERE="${ALTIUM_WINE_HOME:-$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")}"   # set by the Flatpak only
export ALTIUM_WINE_HOME="$HERE"

RUNTIME=altium-wine-runtime-11.23-3-x86_64.tar.zst
# Every version is fixed here, so that the setup keeps working without updates. This release also holds copies of
# DXVK and winetricks, used when the original address is gone. Microsoft's files may not be copied there.
RELEASE=https://github.com/MrCloudy2/altium-wine/releases/download/v2.0
RUNTIME_SHA=cb90a74b3b698f339fabf0e39ecb09d3aa0d3f2bd8b0153d025ddfb172764a0e
DXVK_URL=https://github.com/doitsujin/dxvk/releases/download/v3.2/dxvk-3.2.tar.gz
DXVK_SHA=17449ed21602377971289eb2984750699825ac1bac3bbfa2426b2bba0f355692
WINETRICKS_URL=https://raw.githubusercontent.com/Winetricks/winetricks/20260125/src/winetricks
WINETRICKS_SHA=431f82fc74000e6c864409f1d8fb495d696c03928808e3e8acffc45179312a7b
VCREDIST_URL=https://download.visualstudio.microsoft.com/download/pr/ced55bd0-7b56-4221-832d-ba87f2f40e8c
VCREDIST_X86=0c09f2611660441084ce0df425c51c11e147e6447963c3690f97e0b25c55ed64
VCREDIST_X64=cc0ff0eb1dc3f5188ae6300faef32bf5beeba4bdd6e8e445a9184072096b713b

PREFIX="$HERE/prefix"; DONE="$PREFIX/.altium-setup"; LOG="$HERE/logs/setup-$(date +%Y%m%d-%H%M%S).log"
X2="$PREFIX/drive_c/Program Files/Altium/AD26/X2.EXE"
say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33mwarning: %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[31merror: %s\033[0m\n' "$*" >&2; exit 1; }
step_done() { [ -e "$DONE/$1" ]; }
mark()      { : >"$DONE/$1"; }
has_gpu()   { cat /sys/class/drm/card*/device/vendor 2>/dev/null | grep -qi "$1"; }
downloads_dir() { # xdg-user-dir answers $HOME when nothing is configured
    local d cfg="${XDG_CONFIG_HOME:-}"; [ -z "${FLATPAK_ID:-}" ] || cfg="$HOME/.config"
    d="$(XDG_CONFIG_HOME="$cfg" xdg-user-dir DOWNLOAD 2>/dev/null || true)"
    if [ -n "$d" ] && [ "${d%/}" != "${HOME%/}" ]; then echo "$d"; else echo "$HOME/Downloads"; fi
}

find_installer() { # newest Altium installer in Downloads, ./installers or this folder
    find "$(downloads_dir)" "$HOME/Downloads" "$HERE/installers" "$HERE" -maxdepth 1 -type f \
        -iname '*altium*setup*.exe' -printf '%T@ %p\n' 2>/dev/null | sort -rn | sed -n '1s/^[^ ]* //p' || true
}

fetch() { # sha256 file url [second url]
    local sum="$1" file="$2" url; shift 2
    echo "$sum  $file" | sha256sum -c --status 2>/dev/null && return
    for url in "$@"; do
        if curl -fL --retry 3 --progress-bar -o "$file.part" "$url" && echo "$sum  $file.part" | sha256sum -c --status; then
            mv "$file.part" "$file"; return
        fi
        warn "download failed or changed: $url"
    done
    return 1
}

report() {
    local osr=/etc/os-release; [ ! -e /run/host/os-release ] || osr=/run/host/os-release
    echo "altium-wine: $(git -C "$HERE" rev-parse --short HEAD 2>/dev/null || echo unknown)${FLATPAK_ID:+, Flatpak}, $(cat "$HERE/wine-runtime/.runtime" 2>/dev/null || echo "own Wine build")"
    # shellcheck disable=SC1090
    echo "os: $(. "$osr"; echo "$PRETTY_NAME"), kernel $(uname -r)"
    echo "desktop: ${XDG_CURRENT_DESKTOP:-?} (${XDG_SESSION_TYPE:-?})"
    echo "cpu: $(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -1)"
    echo "ram: $(awk '/MemTotal/{printf "%.0f GB", $2/1048576}' /proc/meminfo)"
    echo "ntsync: $([ -e /dev/ntsync ] && echo yes || echo no)"
    if command -v pacman >/dev/null; then
        pacman -Q mesa vulkan-radeon vulkan-intel nvidia-utils vulkan-icd-loader winetricks 2>/dev/null | sed 's/^/package: /' || true
    fi
    if command -v rpm >/dev/null && ! command -v pacman >/dev/null; then
        rpm -q --qf 'package: %{NAME} %{VERSION}-%{RELEASE}.%{ARCH}\n' mesa-vulkan-drivers vulkan-loader akmod-nvidia \
            xorg-x11-server-Xwayland glibc winetricks 2>/dev/null | grep '^package: ' || true
        echo "selinux: $(getenforce 2>/dev/null || echo unknown)"
    fi
    [ ! -s "$PREFIX/.renderer" ] || echo "renderer: $(cut -d' ' -f2 "$PREFIX/.renderer")"
    if command -v vulkaninfo >/dev/null; then
        vulkaninfo --summary 2>/dev/null | grep -E 'deviceName|driverInfo|apiVersion' | sed 's/^[ \t]*/vulkan: /' || true
    else
        echo "vulkan: vulkaninfo missing (package vulkan-tools)"
    fi
    echo "altium: $([ -f "$X2" ] && echo installed || echo not installed)"
}

INSTALLER=
case "${1:-}" in
    --report) report; exit 0 ;;
    --find-installer) INSTALLER="$(find_installer)"; echo "$INSTALLER"; [ -n "$INSTALLER" ]; exit ;;
    -h|--help) sed -n '3,9s/^# \{0,1\}//p' "$0"; exit 0 ;;
    -*) die "unknown option $1 (see --help)" ;;
    ?*) INSTALLER="$(realpath -- "$1")"; [ -f "$INSTALLER" ] || die "no such file: $1" ;;
esac

# ---- checks -----------------------------------------------------------------
[ "$(id -u)" != 0 ] || die "run this as your normal user, not as root"
[ "$(uname -m)" = x86_64 ] || die "only x86-64 is supported"
[ -n "${DISPLAY:-}" ] || die "no X display; on Wayland, Xwayland must be running"
[[ "$HERE" != *[[:space:]]* ]] || die "winetricks cannot handle spaces in the folder path: $HERE"
if [ -e "$PREFIX" ] && [ ! -d "$DONE" ]; then
    die "$PREFIX exists but was not created by this script; it was left untouched. Move it away to set up a new one."
fi
RUN_INSTALLER=   # when Altium is missing, or when a file was given (repair, update)
if [ ! -f "$X2" ] || [ -n "$INSTALLER" ]; then
    RUN_INSTALLER=1
    [ -n "$INSTALLER" ] || INSTALLER="$(find_installer)"
    if [ -n "$INSTALLER" ]; then
        [ "$(head -c2 -- "$INSTALLER")" = MZ ] || die "not a Windows program: $INSTALLER"
        say "Altium installer: $INSTALLER"
        [[ "$(basename "$INSTALLER")" == *26_12* ]] || warn "only Altium Designer 26.12 has been tested"
    else
        warn "no Altium installer in $(downloads_dir); Wine will be prepared, Altium can be installed after that"
    fi
fi
[ "$(df --output=avail -k "$HERE" | tail -1)" -gt $((15 * 1024 * 1024)) ] || warn "less than 15 GB free; Altium needs about 10 GB"

PKG_FAILED=
if [ -n "${FLATPAK_ID:-}" ]; then :   # everything is inside the Flatpak
elif command -v pacman >/dev/null; then
    pkgs=(attr desktop-file-utils fontconfig freetype2 gettext libpcap libunwind libxcursor libxkbcommon libxi libxrandr
          libxxf86vm libxinerama libxcomposite libxdamage wayland gnutls alsa-lib libpulse mesa vulkan-icd-loader vulkan-driver
          cabextract unzip curl zstd xdg-utils)
    ! has_gpu 0x1002 || pkgs+=(vulkan-radeon)
    ! has_gpu 0x8086 || pkgs+=(vulkan-intel)
    missing=(); while read -r p; do [ -z "$p" ] || missing+=("$p"); done < <(pacman -T "${pkgs[@]}" || true)
    if [ ${#missing[@]} -gt 0 ]; then
        say "Missing packages: ${missing[*]}"
        sudo pacman -S --needed "${missing[@]}" || PKG_FAILED=1
    fi
elif command -v dnf >/dev/null && command -v rpm >/dev/null; then
    # No winetricks here: Fedora's package pulls in a complete second Wine. It is downloaded below instead.
    # mesa-vulkan-drivers covers AMD, Intel and nouveau.
    pkgs=(alsa-lib cabextract curl desktop-file-utils fontconfig freetype gnutls libX11 libXcomposite libXcursor libXdamage libXext
          libXfixes libXi libXinerama libXrandr libXrender libXxf86vm libglvnd-egl libglvnd-glx libwayland-client
          libxkbcommon mesa-dri-drivers mesa-vulkan-drivers ntsync-autoload pulseaudio-libs tar unzip vulkan-loader xdg-utils zstd)
    missing=(); for p in "${pkgs[@]}"; do rpm -q --whatprovides "$p" >/dev/null 2>&1 || missing+=("$p"); done
    if [ ${#missing[@]} -gt 0 ]; then
        say "Missing packages: ${missing[*]}"
        if [ -e /run/ostree-booted ]; then   # Silverblue, Kinoite, Bazzite: read-only system
            die "run: rpm-ostree install ${missing[*]}   then restart the computer and run this script again"
        fi
        sudo dnf install "${missing[@]}" || PKG_FAILED=1
    fi
    if has_gpu 0x10de && [ ! -e /proc/driver/nvidia/version ]; then
        warn "NVIDIA card without NVIDIA's driver; install akmod-nvidia from RPM Fusion for usable speed"
    fi
else
    warn "neither Arch nor Fedora: install the Wine dependencies and a Vulkan driver yourself (see README.md)"
fi
glibc="$(getconf GNU_LIBC_VERSION | cut -d' ' -f2)"
if [ ! -x "$HERE/wine-runtime/bin/wine" ] && [ "$(printf '2.38\n%s\n' "$glibc" | sort -V | head -1)" != 2.38 ]; then
    die "the ready-made Wine needs glibc 2.38 and this system has $glibc; build it here first: tools/build-wine.sh"
fi
missing=()
# Package names change over the years. What counts is that these programs and libraries are really there.
for c in cabextract unzip curl zstd xdg-open; do command -v "$c" >/dev/null || die "missing command: $c"; done
if [ -z "${FLATPAK_ID:-}" ]; then
libs="$(PATH="$PATH:/sbin:/usr/sbin" ldconfig -p | grep x86-64 || true)"
for l in libX11.so.6 libXext.so.6 libXcursor.so.1 libXi.so.6 libXrandr.so.2 libXrender.so.1 libXfixes.so.3 libXinerama.so.1 \
         libXcomposite.so.1 libXdamage.so.1 libfreetype.so.6 libfontconfig.so.1 libgnutls.so.30 libvulkan.so.1 libGL.so.1 libEGL.so.1; do
    [[ "$libs" == *"$l "* ]] || missing+=("$l")
done
fi
[ ${#missing[@]} = 0 ] || die "missing libraries: ${missing[*]}; install the packages that contain them, then run this script again"
[ -z "$PKG_FAILED" ] || warn "not all packages could be installed, but everything important is there; continuing"

mkdir -p "$HERE/logs" "$HERE/downloads"
echo "Log: $LOG"
# Always this version, also when the system has another one.
if [ -z "${FLATPAK_ID:-}" ]; then
mkdir -p "$HERE/downloads/bin"
fetch "$WINETRICKS_SHA" "$HERE/downloads/bin/winetricks" "$WINETRICKS_URL" "$RELEASE/winetricks" || die "could not get winetricks"
chmod +x "$HERE/downloads/bin/winetricks"; PATH="$HERE/downloads/bin:$PATH"
fi

# ---- patched Wine -----------------------------------------------------------
# Replaced when this script names a newer one. A self-built runtime has no SOURCE.txt and is left alone.
if [ ! -x "$HERE/wine-runtime/bin/wine" ] ||
   { [ -f "$HERE/wine-runtime/SOURCE.txt" ] && [ "$(cat "$HERE/wine-runtime/.runtime" 2>/dev/null)" != "$RUNTIME" ]; }; then
    ! pgrep -x X2.EXE >/dev/null || die "close Altium first, then run this script again"
    [ ! -x "$HERE/wine-runtime/bin/wineserver" ] || WINEPREFIX="$HERE/prefix" "$HERE/wine-runtime/bin/wineserver" -k || true
    say "Downloading the patched Wine (70 MB)"
    fetch "$RUNTIME_SHA" "$HERE/downloads/$RUNTIME" "$RELEASE/$RUNTIME" || die "could not get the patched Wine"
    rm -rf "$HERE/wine-runtime.new"; mkdir "$HERE/wine-runtime.new"
    tar --zstd -xf "$HERE/downloads/$RUNTIME" -C "$HERE/wine-runtime.new" --strip-components=1
    echo "$RUNTIME" >"$HERE/wine-runtime.new/.runtime"
    rm -rf "$HERE/wine-runtime"; mv "$HERE/wine-runtime.new" "$HERE/wine-runtime"
fi
source "$HERE/env.sh" || exit 1
export WINEDEBUG=-all
quiet() { "$@" >>"$LOG" 2>&1 || die "failed: $* (see $LOG)"; }
reg_add() { quiet wine reg add "$@" /f; }

# ---- prefix -----------------------------------------------------------------
if ! step_done prefix; then
    say "Creating the Wine prefix"
    mkdir -p "$DONE"
    WINEDLLOVERRIDES="mscoree,mshtml,winemenubuilder.exe=" quiet wineboot -i
    # Without this, Wine adds about 200 file-type entries to the app menu.
    reg_add 'HKCU\Software\Wine\DllOverrides' /v winemenubuilder.exe /d ''
    quiet wineserver -w
    mark prefix
fi
# Wine updates an existing prefix when its own files have another date. Do that here: on its own, .NET would stop it with
# the window "This application could not be started".
if [ "$(cat "$PREFIX/.update-timestamp" 2>/dev/null)" != "$(stat -Lc %Y "$HERE/wine-runtime/share/wine/wine.inf")" ]; then
    say "Updating the Wine prefix"
    WINEDLLOVERRIDES="mscoree,mshtml,winemenubuilder.exe=" quiet wineboot -u
    quiet wineserver -w
fi
if ! step_done winetricks; then
    say "Installing .NET 4.8, fonts and Visual C++ libraries (10-20 minutes, windows may flash by)"
    # winetricks gets these from an address that always has the newest version; put the known one into its cache first.
    vc="${XDG_CACHE_HOME:-$HOME/.cache}/winetricks/vcrun2022"; mkdir -p "$vc"
    fetch "$VCREDIST_X86" "$vc/vc_redist.x86.exe" "$VCREDIST_URL/${VCREDIST_X86^^}/VC_redist.x86.exe" || true
    fetch "$VCREDIST_X64" "$vc/vc_redist.x64.exe" "$VCREDIST_URL/${VCREDIST_X64^^}/VC_redist.x64.exe" || true
    quiet winetricks -q --force win10 corefonts vcrun2022 d3dcompiler_47 msxml6 dotnet48
    quiet winetricks -q win10          # dotnet48 leaves the prefix on an older Windows version
    quiet wineserver -w
    mark winetricks
fi
if ! step_done dxvk; then
    say "Installing DXVK 3.2"
    fetch "$DXVK_SHA" "$HERE/downloads/dxvk-3.2.tar.gz" "$DXVK_URL" "$RELEASE/dxvk-3.2.tar.gz" || die "could not get DXVK"
    tar -xzf "$HERE/downloads/dxvk-3.2.tar.gz" -C "$HERE/downloads"
    for d in dxgi d3d8 d3d9 d3d10core d3d11; do
        install -m644 "$HERE/downloads/dxvk-3.2/x64/$d.dll" "$PREFIX/drive_c/windows/system32/$d.dll"
        install -m644 "$HERE/downloads/dxvk-3.2/x32/$d.dll" "$PREFIX/drive_c/windows/syswow64/$d.dll"
        reg_add 'HKCU\Software\Wine\DllOverrides' /v "*$d" /d native
    done
    mark dxvk
fi
if ! step_done config; then
    say "Configuring the prefix"
    # start.exe overflows on Altium's long sign-in URL; replace it (tools/startfix/start.cs).
    cp "$HERE/tools/startfix/start.cs" "$PREFIX/drive_c/start.cs"
    quiet wine 'C:\windows\Microsoft.NET\Framework\v4.0.30319\csc.exe' /nologo '/out:C:\start.new.exe' 'C:\start.cs'
    for d in system32 syswow64; do install -m755 "$PREFIX/drive_c/start.new.exe" "$PREFIX/drive_c/windows/$d/start.exe"; done
    rm -f "$PREFIX/drive_c/start.cs" "$PREFIX/drive_c/start.new.exe"
    reg_add 'HKCU\Software\Wine\DllOverrides' /v start.exe /d native
    # The Home page (WebView2) needs Wine's own Direct3D; Altium itself uses DXVK.
    for d in dxgi d3d11 d3d10core d3d9; do
        reg_add 'HKCU\Software\Wine\AppDefaults\msedgewebview2.exe\DllOverrides' /v $d /d builtin
    done
    reg_add 'HKLM\SOFTWARE\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments' \
        /v X2.EXE /d '--disable-gpu --disable-software-rasterizer'
    quiet wineserver -w
    mark config
fi

if ! step_done ui-fixes; then
    say "Applying display fixes"
    # Altium's WPF dialogs want Segoe UI. Without it, single characters come from a Chinese font ("Don't Save").
    reg_add 'HKCU\Software\Wine\Fonts\Replacements' /v 'Segoe UI' /d Arial
    # WPF menus drawn through Direct3D 9 come out black; schematic and PCB views do not use WPF.
    reg_add 'HKCU\Software\Microsoft\Avalon.Graphics' /v DisableHWAcceleration /t REG_DWORD /d 1
    quiet wineserver -w
    mark ui-fixes
fi

# ---- Altium -----------------------------------------------------------------
# The installer's sign-in window only draws inside a virtual desktop. Altium itself must run without one.
vdesk_off() { wine reg delete 'HKCU\Software\Wine\Explorer' /v Desktop /f >>"$LOG" 2>&1 || true; }
if [ -n "$RUN_INSTALLER" ]; then
    if [ -z "$INSTALLER" ]; then
        say "Wine is ready. Now download the Altium Designer installer from altium.com with your own account,"
        echo "    leave it in $(downloads_dir) and run ./setup.sh again."
        exit 0
    fi
    say "Starting the Altium installer"
    echo "    Sign in with your own Altium account and keep the default folder (...\\Altium\\AD26)."
    echo "    On the last page, untick \"Run Altium Designer\"."
    trap vdesk_off EXIT
    reg_add 'HKCU\Software\Wine\Explorer' /v Desktop /d Default
    reg_add 'HKCU\Software\Wine\Explorer\Desktops' /v Default /d 1600x1000
    wineserver -k || true; wineserver -w || true
    wine "Z:${INSTALLER//\//\\}" >>"$LOG" 2>&1 || true
    if [ -n "${FLATPAK_ID:-}" ] && [ ! -t 0 ]; then
        zenity --info --title="Altium installer" --text="Click OK when the Altium installer has finished and is closed." || true
    elif [ -t 0 ]; then read -rp "    Press Enter when the installer has finished and is closed. " _; fi
    vdesk_off; trap - EXIT   # also done below, in case an earlier run was interrupted
    wineserver -k || true; wineserver -w || true
    [ -f "$X2" ] || die "Altium is not installed in the default folder yet; run ./setup.sh again (log: $LOG)"
fi

vdesk_off
[ -z "${FLATPAK_ID:-}" ] || { say "Done."; exit 0; }
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"; mkdir -p "$apps"
exec_path="$HERE/altium.sh"; exec_path="${exec_path//\\/\\\\\\\\}"; exec_path="${exec_path//%/%%}"
cat >"$apps/altium-wine.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Altium Designer (Wine)
Comment=PCB design
Exec="$exec_path" %f
Icon=applications-engineering
Categories=Development;Electronics;
StartupWMClass=x2.exe
DESKTOP
say "Done. Start Altium with ./altium.sh or \"Altium Designer (Wine)\" in the app menu."
