#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Build the changed Wine modules for the downloadable runtime, inside a plain Arch Linux container.
# Never take them from a tuned system (CachyOS, Gentoo -march=native): its start-up files mark programs as
# needing a newer processor, and Wine then does not start on older ones.
# Usage: tools/build-modules.sh        source: build/wine-11.23 (patched), result: build/generic
set -euo pipefail
W="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; mkdir -p "$W/build/generic"
IMG=altium-wine-build
docker build -q -t "$IMG" - >/dev/null <<'DOCKER'
FROM archlinux:base
RUN pacman -Syu --noconfirm --needed base-devel clang lld llvm python libx11 libxext libxcursor libxi libxrandr libxrender \
    libxfixes libxinerama libxcomposite libxdamage libxxf86vm libxkbcommon wayland freetype2 fontconfig gnutls vulkan-headers \
    vulkan-icd-loader mesa alsa-lib libpulse dbus systemd-libs libunwind && pacman -Scc --noconfirm
DOCKER
docker run --rm --user "$(id -u):$(id -g)" --cpu-shares 256 -e HOME=/tmp -v "$W/build/wine-11.23:/wine/src:ro" -v "$W/build/generic:/wine/obj" \
    -v "$W/tools/vkcheck.c:/wine/vkcheck.c:ro" \
    -w /wine/obj "$IMG" bash -euc '
    [ -f Makefile ] || ../src/configure --enable-archs=x86_64 --disable-tests x86_64_CC=clang >configure.log 2>&1 || { tail -20 configure.log; exit 1; }
    gcc -O2 -s -o vkcheck /wine/vkcheck.c -ldl
    make -j$(nproc) server/wineserver dlls/{ntdll/ntdll,win32u/win32u,winex11.drv/winex11}.so \
        $(for m in user32 dcomp dxgi d2d1; do echo dlls/$m/x86_64-windows/$m.dll; done) 2>make.err >make.log || { tail -20 make.err; exit 1; }'
