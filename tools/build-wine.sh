#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Build the patched Wine from source into wine-runtime/, for any x86-64 distribution. No root needed.
# Afterwards ./setup.sh uses this build and leaves it alone. After an update (git pull) run this script again.
#
#   tools/build-wine.sh --deps     print the command that installs the build packages on this system
#   tools/build-wine.sh [-jN]      build with N parallel jobs (default: all processor threads)
#
# Needs about 6 GB of free space in build/ and takes 10 to 40 minutes, depending on the processor.
set -euo pipefail
W="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; B="$W/build/full"; DL="$W/build/dl"; JOBS="-j$(nproc)"
V=11.23; URL=https://github.com/MrCloudy2/altium-wine/releases/download/v1.0
WINE_SHA=b3eeee8837383b3eefb65e5b95851a2568d1dc54702cb100207dd0082b1a227f
STAGING_SHA=f63aad71782cf882e50a027540049641324d789b13491b2f3191c418891d463f
die() { printf '\033[31merror: %s\033[0m\n' "$*" >&2; exit 1; }
say() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }

deps() {
    if command -v apt-get >/dev/null; then
        echo "sudo apt install build-essential clang lld llvm flex bison gettext autoconf automake perl python3 gawk bsdextrautils pkg-config curl xz-utils zstd" \
            "libx11-dev libxext-dev libxcursor-dev libxi-dev libxrandr-dev libxrender-dev libxfixes-dev libxinerama-dev" \
            "libxcomposite-dev libxdamage-dev libxxf86vm-dev libxkbcommon-dev libxkbregistry-dev libwayland-dev libfreetype-dev" \
            "libfontconfig-dev libgnutls28-dev libvulkan-dev libgl-dev libegl-dev libasound2-dev libpulse-dev libdbus-1-dev" \
            "libudev-dev libunwind-dev cabextract unzip xdg-utils desktop-file-utils mesa-vulkan-drivers vulkan-tools"
    elif command -v zypper >/dev/null; then
        echo "sudo zypper install gcc make clang lld llvm flex bison gettext-tools autoconf automake perl python3 gawk util-linux pkgconf curl tar gzip xz zstd patch" \
            "libX11-devel libXext-devel libXcursor-devel libXi-devel libXrandr-devel libXrender-devel libXfixes-devel libXinerama-devel" \
            "libXcomposite-devel libXdamage-devel libXxf86vm-devel libxkbcommon-devel libxkbregistry-devel wayland-devel freetype2-devel" \
            "fontconfig-devel libgnutls-devel vulkan-devel Mesa-libGL-devel Mesa-libEGL-devel alsa-devel libpulse-devel dbus-1-devel" \
            "libudev-devel libunwind-devel cabextract unzip xdg-utils desktop-file-utils libvulkan_radeon libvulkan_intel vulkan-tools"
    elif command -v dnf >/dev/null; then
        echo "sudo dnf install gcc make clang lld llvm flex bison gettext autoconf automake perl python3 gawk util-linux pkgconf curl tar xz zstd patch" \
            "libX11-devel libXext-devel libXcursor-devel libXi-devel libXrandr-devel libXrender-devel libXfixes-devel libXinerama-devel" \
            "libXcomposite-devel libXdamage-devel libXxf86vm-devel libxkbcommon-devel wayland-devel freetype-devel fontconfig-devel" \
            "gnutls-devel vulkan-loader-devel vulkan-headers mesa-libGL-devel mesa-libEGL-devel alsa-lib-devel pulseaudio-libs-devel" \
            "dbus-devel systemd-devel libunwind-devel"
    elif command -v pacman >/dev/null; then
        echo "sudo pacman -S --needed base-devel clang lld llvm python gawk libx11 libxext libxcursor libxi libxrandr libxrender libxfixes" \
            "libxinerama libxcomposite libxdamage libxxf86vm libxkbcommon wayland freetype2 fontconfig gnutls vulkan-headers" \
            "vulkan-icd-loader mesa alsa-lib libpulse dbus systemd-libs libunwind"
    else
        echo "Unknown system. Install a C compiler, make, clang, lld, llvm, flex, bison, gettext, autoconf, perl, python3, gawk, hexdump, pkg-config," \
            "curl, xz, zstd and patch, and the development files of: X11, Xext, Xcursor, Xi, Xrandr, Xrender, Xfixes, Xinerama, Xcomposite," \
            "Xdamage, Xxf86vm, xkbcommon, xkbregistry, wayland, freetype, fontconfig, gnutls, vulkan, OpenGL, EGL, alsa, pulseaudio," \
            "dbus, udev and libunwind."
    fi
}
case "${1:-}" in
    --deps) deps; exit 0 ;;
    -j[0-9]*) JOBS="$1" ;;
    '') ;;
    *) sed -n '3,9s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac

[ "$(uname -m)" = x86_64 ] || die "only x86-64 is supported"
for c in gcc make gawk hexdump clang ld.lld llvm-ar flex bison msgfmt autoreconf perl python3 pkg-config curl xz patch; do
    command -v "$c" >/dev/null || die "missing command: $c. Install the build packages first: $(deps)"
done
[ "$(id -u)" != 0 ] || [ -e /.dockerenv ] || die "run this as your normal user, not as root"
mkdir -p "$DL" "$B"
[ "$(df --output=avail -k "$B" | tail -1)" -gt $((6 * 1024 * 1024)) ] || die "less than 6 GB free in $B"

fetch() { # sha256 name
    echo "$1  $DL/$2" | sha256sum -c --status 2>/dev/null && return
    curl -fL --retry 3 --progress-bar -o "$DL/$2.part" "$URL/$2" || die "download failed: $URL/$2"
    echo "$1  $DL/$2.part" | sha256sum -c --status || die "wrong checksum: $2"
    mv "$DL/$2.part" "$DL/$2"
}
quiet() { local log="$B/$1.log"; shift; "$@" >"$log" 2>&1 || { tail -25 "$log" >&2; die "this step failed; full log: $log"; }; }

# The source is unpacked again only when the patches have changed.
key="$(cat "$W"/patches/00*.patch | sha256sum | cut -d' ' -f1)"
if [ "$(cat "$B/patched" 2>/dev/null)" != "$key" ]; then
    say "Getting the source (56 MB)"
    fetch "$WINE_SHA" "wine-$V.tar.xz"; fetch "$STAGING_SHA" "wine-staging-$V.tar.gz"
    rm -rf "$B/src" "$B/staging" "$B/obj" "$B/patched"; mkdir "$B/src" "$B/staging"
    tar -xf "$DL/wine-$V.tar.xz" -C "$B/src" --strip-components=1
    tar -xf "$DL/wine-staging-$V.tar.gz" -C "$B/staging" --strip-components=1
    say "Applying wine-staging and the Altium patches"
    quiet staging python3 "$B/staging/staging/patchinstall.py" DESTDIR="$B/src" --all
    for p in "$W"/patches/00*.patch; do quiet "patch-$(basename "$p" .patch)" patch -d "$B/src" -p1 -N -i "$p"; done
    echo "$key" >"$B/patched"
fi
if [ ! -f "$B/obj/Makefile" ]; then
    say "Configuring"
    mkdir -p "$B/obj"; cd "$B/obj"
    # Each --with makes a missing library an error here, instead of a missing feature in Altium later.
    quiet configure "$B/src/configure" --prefix="$B/usr" --libdir="$B/usr/lib" --enable-archs=x86_64,i386 --disable-tests \
        x86_64_CC=clang i386_CC=clang \
        --with-x --with-freetype --with-fontconfig --with-gnutls --with-vulkan --with-opengl --with-pulse --with-alsa \
        --with-xcursor --with-xinput2 --with-xrandr --with-xrender --with-xfixes --with-xinerama --with-xcomposite --with-dbus
fi
say "Building ($JOBS); progress: $B/make.log"
cd "$B/obj"; quiet make make "$JOBS"
quiet install make install
"$B/usr/bin/wine" --version

say "Installing into $W/wine-runtime"
! pgrep -x X2.EXE >/dev/null || die "Altium is running. Close it and run this script again; the finished build is kept."
R="$W/wine-runtime"
[ ! -x "$R/bin/wineserver" ] || WINEPREFIX="$W/prefix" "$R/bin/wineserver" -k || true
rm -rf "$R.new"; mkdir -p "$R.new/lib" "$R.new/share"
cp -a "$B/usr/bin" "$R.new/"; cp -a "$B/usr/lib/wine" "$R.new/lib/"; cp -a "$B/usr/share/wine" "$R.new/share/"
find "$R.new/lib/wine" -name '*.a' -delete
find "$R.new/bin" "$R.new/lib/wine" -type f \( -name '*.so' -o -name wineserver -o -name wine -o -name '*.dll' -o -name '*.exe' -o -name '*.drv' \) \
    -exec llvm-strip --strip-debug {} + 2>/dev/null || true
gcc -O2 -s -o "$R.new/bin/vkcheck" "$W/tools/vkcheck.c" -ldl    # finds graphics cards that are too old for DXVK
# Same date as in the released runtime: Wine updates the whole prefix whenever this date changes.
touch -d @1795881196 "$R.new/share/wine/wine.inf"
if [ -d "$R" ]; then rm -rf "$R.previous"; mv "$R" "$R.previous"; echo "The old one is kept in wine-runtime.previous"; fi
mv "$R.new" "$R"
say "Done. Next: ./setup.sh   (build/full can be deleted to free space)"
