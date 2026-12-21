#!/bin/bash
# Run winput.exe inside the Altium prefix (input stays inside the Wine desktop).
# Fails instead of falling back to system Wine if the private runtime is unusable.
source "${ALTIUM_WINE_HOME:-$HOME/Documents/altium-wine}/env.sh" || exit 1
WINEDEBUG=-all exec "$WINE" "${ALTIUM_WINE_HOME:-$HOME/Documents/altium-wine}/tools/winput/winput.exe" "$@" 2>/dev/null
