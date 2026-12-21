#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Run winput.exe inside the Altium prefix (input stays inside the Wine desktop).
# Fails instead of falling back to system Wine if the private runtime is unusable.
W="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$W/env.sh" || exit 1
WINEDEBUG=-all exec "$WINE" "$W/tools/winput/winput.exe" "$@" 2>/dev/null
