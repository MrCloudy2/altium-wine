# SPDX-License-Identifier: LGPL-2.1-or-later
# source this: sets up the Altium Wine prefix environment
# Uses the private Wine runtime in ./wine-runtime (copy of system wine-staging
# 11.23 with a patched user32.dll — see notes/). Never mix it with the system
# wineserver on this prefix: run `wineserver -k` before switching.
#
# Safe to source from an interactive bash/zsh: on error it prints a message,
# returns 1 and leaves the environment unchanged (no `exit`, no `set -e`).
# Exports WINE / WINESERVER (explicit private paths) besides PATH.
# WINEDEBUG: kept if already set (altium.sh sets its own default first),
# otherwise -all.

__altium_wine_env() {
    # This file's own folder, in bash or zsh, unless ALTIUM_WINE_HOME is set.
    local home="${ALTIUM_WINE_HOME:-$(dirname "$(readlink -f "${BASH_SOURCE[0]:-${(%):-%x}}")")}"
    local rt="$home/wine-runtime/bin" b
    for b in wine wineserver; do
        if [ ! -f "$rt/$b" ] || [ ! -x "$rt/$b" ]; then
            echo "altium-wine: private $b missing or not executable: $rt/$b" >&2
            echo "altium-wine: refusing to fall back to system Wine on this prefix" >&2
            return 1
        fi
    done
    case ":$PATH:" in
        ":$rt:"*) ;;                       # already first
        *) PATH="$rt:$PATH" ;;
    esac
    export PATH
    export WINE="$rt/wine"
    export WINESERVER="$rt/wineserver"
    export WINEPREFIX="$home/prefix"
    export WINEARCH=win64
    export WINEDEBUG="${WINEDEBUG:--all}"
}
if __altium_wine_env; then
    unset -f __altium_wine_env; return 0 2>/dev/null || exit 0
else
    unset -f __altium_wine_env; return 1 2>/dev/null || exit 1
fi
