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
