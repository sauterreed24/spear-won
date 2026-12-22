#!/usr/bin/env bash
# Plays the real game with random real clicks for a while, four games at a time, each with its own saves.
# Usage: tools/godot/play_by_hand.sh [first seed] [seconds]
# Fails if a button can't be reached, the game gets stuck or a script fails.
# An "Aborted" after DONE is the open crash on closing in docs/plan.md, R18; it is shown but does not fail the run.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); cd "$here/../../game"
export GODOT=${GODOT:-godot}; seed=${1:-1}; secs=${2:-50}
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
one() { # mode seed width height
	XDG_DATA_HOME="$out/$1$2" MODE=$1 SEED=$2 SECS=$secs W=$3 H=$4 LOUD=1 BODY="$here/play_by_hand.gd" timeout $((secs + 40)) \
		"$GODOT" --headless --path . -s "$here/play_by_hand_run.gd" > "$out/$1$2.log" 2>&1
	grep -E "^DONE" "$out/$1$2.log" || echo "$1 $2 never finished" | tee -a "$out/bad"
	grep -E -A3 "^PROBLEM|SCRIPT ERROR|never ended" "$out/$1$2.log" | tee -a "$out/bad"
}
one war "$seed" 1920 1031 & one war $((seed + 1)) 1366 640 & one story "$seed" 1366 768 & one field "$seed" 1536 730 & wait
[ ! -s "$out/bad" ]
