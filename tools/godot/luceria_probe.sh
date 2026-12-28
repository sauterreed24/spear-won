#!/usr/bin/env bash
# Luceria, fought by armies out of whole stories, JOBS at a time, and added up.
# Usage: tools/godot/luceria_probe.sh [ways to play it, default "good blind stubborn"] [difficulties, default "0.8 1.0 1.25"] [tries, default 4]
# CAMPS is the folder of armies, luceria-<difficulty>-<number>-<free|kill|yoke>.json. If there are none they are made from the ones that came to
# the Forks (forks_probe.sh has how those are made), in FORKS.
# SHIFTS, numbers added to the seeds, give a second look with the same armies. ARMY=equites,hippeis makes a one-habit army of everyone.
set -euo pipefail
cd "$(dirname "$0")/../../game"
hows=${1:-good blind stubborn}; diffs=${2:-0.8 1.0 1.25}; tries=${3:-4}
CAMPS=${CAMPS:-$(mktemp -d)}
g=${GODOT:-godot}
ls "$CAMPS"/luceria-*.json > /dev/null 2>&1 || ls "${FORKS:?a folder of forks-*.json}"/forks-*.json | xargs -P "${JOBS:-3}" -L1 "$g" --headless --path . -s tools/luceria_probe.gd -- make "$CAMPS" > /dev/null 2>&1
out=${OUT:-$(mktemp)}; : > "$out"
for h in $hows; do for s in ${SHIFTS:-0}; do for d in $diffs; do for f in "$CAMPS"/luceria-"$d"-*.json; do echo "$s $h $d $tries $f"; done; done; done; done |
	xargs -P "${JOBS:-3}" -L1 bash -c 'SHIFT=$0 timeout 900 "${GODOT:-godot}" --headless --path . -s tools/luceria_probe.gd -- "$@"' 2>/dev/null | grep --line-buffered '^LUCERIA' >> "$out"
python3 ../tools/godot/probe_sum.py luceria "$out"
