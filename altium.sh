#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Launch Altium Designer from the Wine prefix in this folder (or in $ALTIUM_WINE_HOME).
# Logs go to logs/run-<timestamp>.log.
set -e
export ALTIUM_WINE_HOME="${ALTIUM_WINE_HOME:-$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")}"
W="$ALTIUM_WINE_HOME"

# Launcher default: log errors. Set before env.sh, whose own default is -all;
# an explicit WINEDEBUG from the caller wins over both.
export WINEDEBUG="${WINEDEBUG:-err+all,fixme-all}"

# Wine comes from ./wine-runtime via env.sh (patched user32: InheritWindowMonitor).
# env.sh fails (and we stop) if the private wine/wineserver are not usable, so
# this prefix never runs under the system Wine.
source "$W/env.sh" || exit 1

# Altium draws through DXVK, which needs Vulkan 1.3. Graphics cards that are too old for it get Wine's own Direct3D on
# OpenGL instead: a bit slower, and the 3D view of boards has small errors (no 3D cursor, some holes are drawn closed).
# ALTIUM_RENDERER=vulkan or ALTIUM_RENDERER=opengl skips the detection.
has_vulkan() {
    [ -x "$W/wine-runtime/bin/vkcheck" ] || return 0        # can't tell, DXVK is the normal case
    local ret=0; timeout 10 "$W/wine-runtime/bin/vkcheck" >/dev/null 2>&1 || ret=$?
    [ "$ret" != 1 ]
}
if [ -z "${ALTIUM_RENDERER:-}" ]; then
    # The check wakes sleeping graphics cards, once per boot is enough.
    boot="$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || date +%F)"; { read -r was ALTIUM_RENDERER <"$W/prefix/.renderer"; } 2>/dev/null || true
    if [ "${was:-}" != "$boot" ] || [ -z "${ALTIUM_RENDERER:-}" ]; then
        if has_vulkan; then ALTIUM_RENDERER=vulkan; else ALTIUM_RENDERER=opengl; fi
        echo "$boot $ALTIUM_RENDERER" >"$W/prefix/.renderer" || true
    fi
fi
if [ "${ALTIUM_RENDERER:-}" = opengl ]; then
    echo "Using OpenGL, because no graphics card with Vulkan 1.3 was found (or ALTIUM_RENDERER=opengl is set)."
    export WINEDLLOVERRIDES="dxgi,d3d8,d3d9,d3d10core,d3d11=b${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"
fi

# Wine keeps page-aligned copies of Altium's libraries here (up to 1.5 GB) and maps them, which saves about as much memory
# as that and lets programs share it. The folder can be deleted at any time; without it everything works as before.
if [ -d "$W/prefix/image-cache" ] || [ "$(df --output=avail -k "$W/prefix" 2>/dev/null | tail -1)" -gt $((4 * 1024 * 1024)) ]; then
    mkdir -p "$W/prefix/image-cache" || true
    find "$W/prefix/image-cache" -name '*.tmp' -mmin +60 -delete 2>/dev/null || true     # left by a power cut
fi

# WebView2: Altium ignores WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS; flags are set
# in the prefix via policy HKLM\SOFTWARE\Policies\Microsoft\Edge\WebView2\
# AdditionalBrowserArguments "X2.EXE" =
# "--disable-gpu --disable-software-rasterizer", and msedgewebview2.exe
# uses wined3d (AppDefaults DllOverrides). See notes/2026-12-07-installer.md.

# Files are given as Linux paths, Altium needs Windows paths to find the documents of a project.
args=()
for a in "$@"; do
    if [[ $a != -* && -e $a ]]; then a="Z:$(realpath -s -- "$a")"; a="${a//\//\\}"; fi
    args+=("$a")
done

mkdir -p "$W/logs"
LOG="$W/logs/run-$(date +%Y%m%d-%H%M%S).log"
cd "$W/prefix/drive_c/Program Files/Altium/AD26"
echo "Altium starting, log: $LOG"
exec "$WINE" X2.EXE "${args[@]}" >"$LOG" 2>&1
