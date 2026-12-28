#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Build the Flatpak bundle from the released runtime. Nothing is compiled except cabextract (in a container).
# Usage: tools/make-flatpak.sh altium-wine-runtime-11.23-2-x86_64.tar.zst OUTDIR
# Needs flatpak with org.freedesktop.Platform//26.08 installed, and docker.
set -euo pipefail
W="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; rt="$(realpath "$1")"; out="$(realpath "$2")"
ID=io.github.MrCloudy2.AltiumWine; BR=26.08; IMG=debian:12
CAB_SHA=b5546db1155e4c718ff3d4b278573604f30dd64c3c5bfd4657cd089b823a3ac6
var() { sed -n "s/^$1=//p" "$W/setup.sh"; }
[ "$(basename "$rt")" = "$(var RUNTIME)" ] || { echo "setup.sh names another runtime: $(var RUNTIME)" >&2; exit 1; }
echo "$(var RUNTIME_SHA)  $rt" | sha256sum -c --status || { echo "the runtime does not match setup.sh" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
mkdir "$tmp/cab"; curl -fsSL -o "$tmp/cab/c.tar.gz" https://www.cabextract.org.uk/cabextract-1.11.tar.gz
echo "$CAB_SHA  $tmp/cab/c.tar.gz" | sha256sum -c --status
docker run --rm -v "$tmp/cab:/w" -w /w "$IMG" bash -c "(apt-get update && apt-get install -y gcc make) >/dev/null 2>&1
    tar xf c.tar.gz --strip-components=1 && ./configure -q && make -s && strip cabextract && chown -R $(id -u):$(id -g) ." >"$tmp/cab.log" 2>&1 ||
    { cat "$tmp/cab.log" >&2; exit 1; }
curl -fsSL -o "$tmp/winetricks" "$(var WINETRICKS_URL)"; echo "$(var WINETRICKS_SHA)  $tmp/winetricks" | sha256sum -c --status

b="$tmp/app"; f="$b/files"; s="$f/share"
flatpak build-init "$b" "$ID" org.freedesktop.Platform org.freedesktop.Platform "$BR"
mkdir -p "$f/bin" "$f/wine-runtime" "$s/altium-wine/tools" "$s/applications" "$s/icons/hicolor/scalable/apps" "$s/metainfo" "$s/licenses/$ID"
tar --zstd -xf "$rt" -C "$f/wine-runtime" --strip-components=1; basename "$rt" >"$f/wine-runtime/.runtime"
install -m755 "$tmp/cab/cabextract" "$tmp/winetricks" "$W/flatpak/altium-wine" "$f/bin/"
install -m755 "$W/setup.sh" "$W/altium.sh" "$s/altium-wine/"; install -m644 "$W/env.sh" "$s/altium-wine/"
mkdir "$s/altium-wine/tools/startfix"; install -m644 "$W/tools/startfix/start.cs" "$s/altium-wine/tools/startfix/"
install -m644 "$W/flatpak/$ID.desktop" "$s/applications/"; install -m644 "$W/flatpak/$ID.metainfo.xml" "$s/metainfo/"
install -m644 "$W/flatpak/$ID.svg" "$s/icons/hicolor/scalable/apps/"
install -m644 "$W/LICENSE" "$s/licenses/$ID/LGPL-2.1.txt"; install -m644 "$tmp/cab/COPYING" "$s/licenses/$ID/cabextract-GPL-3.0.txt"
# x11: Wine draws through Xwayland. multiarch: 32-bit Windows code (.NET setup). devel: wineserver uses ptrace.
# device=all: graphics, /dev/ntsync, 3D mice. home and drives: Altium must reach your projects.
flatpak build-finish "$b" --command=altium-wine --share=ipc --share=network --socket=x11 --socket=pulseaudio --device=all \
    --allow=multiarch --allow=devel --filesystem=home --filesystem=/mnt --filesystem=/media --filesystem=/run/media
flatpak build-export --no-update-summary "$tmp/repo" "$b" stable
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo "$tmp/repo" "$out/altium-wine-x86_64.flatpak" "$ID" stable
cd "$out"; sha256sum altium-wine-x86_64.flatpak
