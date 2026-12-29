#!/usr/bin/env bash
# Vesuvius, fought by armies out of whole stories, JOBS at a time, and added up.
# Usage: tools/godot/vesuvius_probe.sh [ways to play it, default "good spare blind spear"] [difficulties, default "0.8 1.0 1.25"] [tries, default 4]
# CAMPS is the folder of armies, vesuvius-<difficulty>-<number>-<fate>-<fate>.json. If there are none they are made from the ones that came to
# Luceria (luceria_probe.sh has how those are made), in LUCERIA.
# SHIFTS, numbers added to the seeds, give a second look with the same armies.
set -euo pipefail
cd "$(dirname "$0")/../../game"
hows=${1:-good spare blind spear}; diffs=${2:-0.8 1.0 1.25}; tries=${3:-4}
CAMPS=${CAMPS:-$(mktemp -d)}; mkdir -p "$CAMPS"
g=${GODOT:-godot}
ls "$CAMPS"/vesuvius-*.json > /dev/null 2>&1 || ls "${LUCERIA:?a folder of luceria-*.json}"/luceria-*.json | xargs -P "${JOBS:-3}" -L1 "$g" --headless --path . -s tools/vesuvius_probe.gd -- make "$CAMPS" > /dev/null 2>&1
out=${OUT:-$(mktemp)}; : > "$out"
for h in $hows; do for s in ${SHIFTS:-0}; do for d in $diffs; do for f in "$CAMPS"/vesuvius-"$d"-*.json; do echo "$s $h $d $tries $f"; done; done; done; done |
	xargs -P "${JOBS:-3}" -L1 bash -c 'SHIFT=$0 timeout 900 "${GODOT:-godot}" --headless --path . -s tools/vesuvius_probe.gd -- "$@"' 2>/dev/null | grep --line-buffered '^VESUVIUS' >> "$out"
python3 ../tools/godot/probe_sum.py vesuvius "$out"
