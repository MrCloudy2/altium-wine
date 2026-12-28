#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Build the downloadable runtime: Arch's generic x86-64 wine-staging package + our patched modules from build/generic
# (tools/build-modules.sh).
# Do not use a CachyOS v3/v4 package or a locally tuned Wine here: it crashes on CPUs without AVX2/AVX-512.
# Usage: tools/make-runtime.sh wine-staging-11.23-1-x86_64.pkg.tar.zst OUTDIR   (the .sig must be next to the package)
set -euo pipefail
W="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; pkg="$(realpath "$1")"; out="$(realpath "$2")"
O="$W/build/generic/dlls"; name=altium-wine-runtime-11.23-3-x86_64
pacman-key --verify "$pkg.sig" "$pkg" >/dev/null 2>&1 || { echo "bad package signature" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
R="$tmp/wine-runtime"; L="$R/lib/wine"; mkdir -p "$tmp/pkg" "$R/lib" "$R/share"
tar --zstd -xf "$pkg" -C "$tmp/pkg"
[ "$(sed -n 's/^arch = //p' "$tmp/pkg/.PKGINFO")" = x86_64 ] || { echo "not a generic x86_64 package" >&2; exit 1; }
cp -a "$tmp/pkg/usr/bin" "$R/"; cp -a "$tmp/pkg/usr/lib/wine" "$R/lib/"; cp -a "$tmp/pkg/usr/share/wine" "$R/share/"
put() { install -m755 "$O/$1" "$L/$2"; strip --strip-debug "$L/$2"; }
install -m755 "$W/build/generic/server/wineserver" "$R/bin/wineserver"; strip --strip-debug "$R/bin/wineserver"
install -m755 "$W/build/generic/vkcheck" "$R/bin/vkcheck"
put user32/x86_64-windows/user32.dll x86_64-windows/user32.dll
put ntdll/ntdll.so                   x86_64-unix/ntdll.so
put win32u/win32u.so                 x86_64-unix/win32u.so
put winex11.drv/winex11.so           x86_64-unix/winex11.so
put dcomp/x86_64-windows/dcomp.dll   x86_64-windows/dcomp.dll
put dxgi/x86_64-windows/dxgi.dll     x86_64-windows/dxgi.dll
put d2d1/x86_64-windows/d2d1.dll     x86_64-windows/d2d1.dll
# Development files are not needed to run programs.
find "$L" -name '*.a' -delete
rm -f "$R"/bin/{function_grep.pl,widl,winebuild,winecpp,winedump,wineg++,winegcc,winemaker,wmc,wrc}
# 11.23-2 did not start on processors below x86-64-v4: wineserver came from a tuned system.
while read -r f; do
    if readelf -n "$f" 2>/dev/null | grep -q 'ISA needed:.*x86-64-v'; then echo "needs a newer processor: $f" >&2; exit 1; fi
done < <(find "$R/bin" "$L" -type f \( -name '*.so' -o -path "$R/bin/*" \))
if grep -rqF "$HOME" "$R"; then echo "personal path inside the runtime" >&2; exit 1; fi
cp "$W/LICENSE" "$R/"; mkdir "$R/patches"; cp "$W"/patches/00*.patch "$R/patches/"
cat >"$R/SOURCE.txt" <<TXT
Wine 11.23 with wine-staging 11.23, LGPL 2.1 or later (see LICENSE).
Base: Arch Linux package $(basename "$pkg") (sha256 $(sha256sum "$pkg" | cut -d' ' -f1)).
Changed by altium-wine (patches/, applied on top of wine-staging): wineserver, ntdll.so, user32.dll, win32u.so, winex11.so, dcomp.dll,
dxgi.dll, d2d1.dll (64-bit only). Development tools and import libraries were removed.
bin/vkcheck is tools/vkcheck.c of altium-wine.
Source: wine-11.23.tar.xz and wine-staging-11.23.tar.gz, attached to the same release as this file.
Build steps: README.md in https://github.com/MrCloudy2/altium-wine
TXT
# Wine updates a prefix when the date of wine.inf changes, which puts its own start.exe back. Use the date from the
# base package, so that a new build on the same Wine version leaves existing prefixes alone.
mtime="$(stat -c %Y "$tmp/pkg/usr/share/wine/wine.inf")"
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@"$mtime" -C "$tmp" -cf - wine-runtime |
    zstd -19 -T0 -q -f -o "$out/$name.tar.zst"
(cd "$out" && sha256sum "$name.tar.zst")
