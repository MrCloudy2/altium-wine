#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Usage: run-linux.sh [SCENARIO.scn] [RUNS]      result: results/linux-<time>.csv
# Takes over the Altium window: do not touch mouse and keyboard while it runs.
# To stop early: touch <prefix>/drive_c/altbench/stop
set -euo pipefail
B="$(dirname "$(readlink -f "$0")")"; W="$(dirname "$B")"
SCN="${1:-full.scn}"; RUNS="${2:-5}"
[ -f "$B/$SCN" ] || { echo "no scenario $B/$SCN" >&2; exit 2; }
[ -d "$B/projects" ] || { echo "run make-package.sh first: the test projects are missing" >&2; exit 2; }
if pgrep -x X2.EXE >/dev/null; then echo "Altium is running. Save your work and close it first." >&2; exit 1; fi
# Screens that go to sleep would stop the test: keep them on while this script runs, and only then.
if [ -z "${ALTBENCH_AWAKE:-}" ] && command -v kde-inhibit >/dev/null; then ALTBENCH_AWAKE=1 exec kde-inhibit --power --screenSaver "$0" "$@"
elif [ -z "${ALTBENCH_AWAKE:-}" ] && command -v gnome-session-inhibit >/dev/null; then ALTBENCH_AWAKE=1 exec gnome-session-inhibit --inhibit idle "$0" "$@"; fi
export WINEDEBUG=-all
source "$W/env.sh"
C="$WINEPREFIX/drive_c/altbench"; mkdir -p "$C" "$B/results"; rm -f "$C/stop"
cp "$B"/{altbench.cs,AltBench.pas,AltBench.PrjScr,"$SCN"} "$C/"
(cd "$C" && "$WINE" 'C:\windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe' /nologo /platform:x64 /optimize+ /r:System.Drawing.dll '/out:C:\altbench\altbench.exe' 'C:\altbench\altbench.cs' >"$C/csc.log" 2>&1 </dev/null) || { cat "$C/csc.log"; exit 1; }
OUT="$B/results/linux-$(date +%Y%m%d-%H%M%S).csv"
echo "system,run,test,metric,value,unit,note" >"$OUT"
info() { printf 'linux,0,info.%s,text,0,,%s\n' "$1" "$(tr ',\n' '; ' <<<"$2")" >>"$OUT"; }
info cpu "$(sed -n 's/^model name.*: //p' /proc/cpuinfo | head -1)"
info memory "$(awk '/MemTotal/{printf "%.0f GB", $2/1048576}' /proc/meminfo)"
info gpu "$( (nvidia-smi --query-gpu=name,driver_version --format=csv,noheader || lspci | sed -n 's/.*VGA[^:]*: //p') 2>/dev/null | head -2)"
info os "$(. /etc/os-release; echo "$PRETTY_NAME, kernel $(uname -r), ${XDG_CURRENT_DESKTOP:-?} ${XDG_SESSION_TYPE:-?}")"
info governor "$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || true)"
info power "$(powerprofilesctl get 2>/dev/null || true) $(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null || true)"
info screens "$(cat /sys/class/drm/card*-*/enabled 2>/dev/null | grep -cx enabled || true) on"
info load_before "$(cut -d' ' -f1-3 /proc/loadavg)"
info wine "$("$WINE" --version) $(sha256sum "$W/wine-runtime/lib/wine/x86_64-unix/winex11.so" | cut -c1-12)"
info altium "$(python3 -I - "$WINEPREFIX/drive_c/Program Files/Altium" <<'P'
import glob, re, sys
for f in sorted(glob.glob(sys.argv[1] + '/*/X2.EXE')):
    d = open(f, 'rb').read(); k = 'ProductVersion'.encode('utf-16-le'); i = d.rfind(k)
    m = re.search(r'\d+\.\d+\.\d+[\d.]*', d[i + len(k):i + 120].decode('utf-16-le', 'ignore')) if i >= 0 else None
    print(m.group(0) if m else 'unknown', end=' ')
P
)"
for r in $(seq "$RUNS"); do
    echo "=== run $r of $RUNS"
    rm -rf "${C:?}/work"; cp -r "$B/projects" "$C/work"
    "$WINE" 'C:\altbench\altbench.exe' "C:\\altbench\\$SCN" 'C:\altbench\part.csv' linux "$r" >"$C/run.log" 2>&1 </dev/null || echo "run $r ended early"
    [ ! -f "$C/part.csv" ] || { tail -n +2 "$C/part.csv" | tr -d '\r' >>"$OUT"; rm -f "$C/part.csv"; }
    # Is anything of this Wine still alive although Altium is closed?
    sleep 5; info "left_after_run_$r" "$(for p in $(pgrep -f '\.exe|\.EXE' || true); do tr '\0' '\n' 2>/dev/null <"/proc/$p/environ" | grep -qxF "WINEPREFIX=$WINEPREFIX" && cat "/proc/$p/comm" || true; done | sort | uniq -c | tr -s ' ')"
    "$WINESERVER" -k || true   # same clean start for every run; Altium is closed by now
    [ ! -f "$C/stop" ] || { echo "stopped"; break; }
done
echo "Result: $OUT"
