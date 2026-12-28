#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Publish the Flatpak repository made by tools/make-flatpak.sh. Installed copies update from it.
# It has its own GitHub repository, so that cloning altium-wine stays small, and only one commit, so that it does not grow.
# Usage: tools/publish-flatpak.sh OUTDIR/site
set -euo pipefail
site="$(realpath "$1")"; to="${2:-https://github.com/MrCloudy2/altium-wine-flatpak.git}"
[ -f "$site/repo/summary.sig" ] && [ -f "$site/altium-wine.flatpakref" ] || { echo "no signed repository in $site" >&2; exit 1; }
[ "$(du -sm "$site" | cut -f1)" -lt 900 ] || { echo "larger than GitHub Pages allows (1 GB)" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
name="$(git -C "$(dirname "$0")" config user.name)"; mail="$(git -C "$(dirname "$0")" config user.email)"
export GIT_DIR="$tmp/git" GIT_WORK_TREE="$site"
git init -q -b main; git config user.name "$name"; git config user.email "$mail"; git config http.postBuffer 524288000
git add -A -f .; git commit -q -m "Flatpak repository, $(date +%F)"; git push -f "$to" main
