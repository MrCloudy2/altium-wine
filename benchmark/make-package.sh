#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Copies the test projects into projects/ and packs everything for the Windows side.
set -euo pipefail
B="$(dirname "$(readlink -f "$0")")"; T="$(dirname "$B")/test-projects"
rm -rf "${B:?}/projects"; mkdir "$B/projects"
cp -r "$T/odrive-v3" "$B/projects/odrive"
cp -r "$T/ohwr-afcku/circuit_board" "$B/projects/afcku"
cd "$B"; rm -f altbench-windows.zip
python3 -I - <<'P'
import os, zipfile
with zipfile.ZipFile('altbench-windows.zip', 'w', zipfile.ZIP_DEFLATED) as z:
    for f in ['altbench.cs', 'AltBench.pas', 'AltBench.PrjScr', 'run-windows.ps1', '1-trial.cmd', '2-full.cmd', 'README.md', 'LLM-INSTRUCTIONS.md', 'report.py'] + sorted(x for x in os.listdir('.') if x.endswith('.scn')):
        z.write(f)
    for d, _, fs in os.walk('projects'):
        for f in fs: z.write(os.path.join(d, f))
P
ls -lh altbench-windows.zip
