#!/bin/bash
# Install freshly built patched modules from build/obj into wine-runtime/
# (originals are kept once in tools/runtime-orig/). Altium must be closed.
# SPDX-License-Identifier: LGPL-2.1-or-later
set -e
W="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; R="$W/wine-runtime/lib/wine"; O="$W/build/obj/dlls"; K="$W/tools/runtime-orig"; mkdir -p "$K"
put() { [ -f "$K/$(basename "$2")" ] || cp -p "$R/$2" "$K/"; install -m755 "$O/$1" "$R/$2.new"; strip --strip-debug "$R/$2.new"; mv "$R/$2.new" "$R/$2"; echo "deployed $2"; }
put user32/x86_64-windows/user32.dll x86_64-windows/user32.dll
put win32u/win32u.so x86_64-unix/win32u.so
put winex11.drv/winex11.so x86_64-unix/winex11.so
put dcomp/x86_64-windows/dcomp.dll x86_64-windows/dcomp.dll
put dxgi/x86_64-windows/dxgi.dll x86_64-windows/dxgi.dll
put d2d1/x86_64-windows/d2d1.dll x86_64-windows/d2d1.dll
