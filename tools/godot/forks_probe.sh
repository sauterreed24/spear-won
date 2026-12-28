#!/usr/bin/env bash
# The Caudine Forks, fought by armies out of whole stories, JOBS at a time, and added up.
# Usage: tools/godot/forks_probe.sh [ways to play it, default "good loose still hold"] [difficulties, default "0.8 1.0 1.25"] [tries, default 4]
# CAMPS is the folder of armies, forks-<difficulty>-<number>.json, as story_probe.sh leaves them. It is filled if it's empty (that takes
# about an hour). SHIFTS, numbers added to the seeds, give a second look with the same armies.
# ROADS: which roads they come by, "- 0 1" for none, Tarentum and Neapolis.
set -euo pipefail
cd "$(dirname "$0")/../../game"
hows=${1:-good loose still hold}; diffs=${2:-0.8 1.0 1.25}; tries=${3:-4}
export CAMPS=${CAMPS:-$(mktemp -d)}
out=${OUT:-$(mktemp)}; : > "$out"
for d in $diffs; do ls "$CAMPS"/forks-"$d"-*.json > /dev/null 2>&1 || ../tools/godot/story_probe.sh 12 "$d" 100 4 > /dev/null; done
for h in $hows; do for d in $diffs; do for f in "$CAMPS"/forks-"$d"-*.json; do for s in ${SHIFTS:-0}; do for r in ${ROADS:--}; do echo "$h $d $tries $f $s $r"; done; done; done; done; done |
	xargs -P "${JOBS:-3}" -L1 bash -c 'SHIFT=$4 ROAD=$5 timeout 900 "${GODOT:-godot}" --headless --path . -s tools/forks_probe.gd -- "$0" "$1" "$2" "$3"' 2>/dev/null | grep --line-buffered '^FORKS' >> "$out"
python3 ../tools/godot/probe_sum.py forks "$out"
