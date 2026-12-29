#!/usr/bin/env bash
# Plays the real game with random real clicks for a while, four games at a time, each with its own saves.
# Usage: tools/godot/play_by_hand.sh [first seed] [seconds] [chapter ...]
# With chapters (beach eryxA eryxB halycus lily landing tunis byrsa forks luceria vesuvius rome) it plays the story from each of those, four at a time.
# With powers instead (mac car rom syr) it plays War as each of them, through the landing, the tablet, the pursuit and the table.
# Fails if a button can't be reached, the game gets stuck or a script fails.
# An "Aborted" after DONE is the open crash on closing in docs/plan.md, R18; it is shown but does not fail the run.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd); cd "$here/../../game"
export GODOT=${GODOT:-godot}; seed=${1:-1}; secs=${2:-50}
out=${KEEP:-$(mktemp -d)}; mkdir -p "$out"; [ -n "${KEEP:-}" ] || trap 'rm -rf "$out"' EXIT   # KEEP=dir leaves the logs there
one() { # mode seed width height chapter
	XDG_DATA_HOME="$out/$1$2" MODE=$1 SEED=$2 SECS=$secs W=$3 H=$4 CH=${5:-} LOUD=1 BODY="$here/play_by_hand.gd" timeout $((secs + 40)) \
		"$GODOT" --headless --path . -s "$here/play_by_hand_run.gd" > "$out/$1$2.log" 2>&1
	grep -E "^DONE" "$out/$1$2.log" || echo "$1 $2 never finished" | tee -a "$out/bad"
	grep -E -A3 "^PROBLEM|SCRIPT ERROR|never ended" "$out/$1$2.log" | tee -a "$out/bad"
}
if [ $# -gt 2 ]; then
	n=$seed
	for ch in "${@:3}"; do
		case $ch in mac|car|rom|syr) kind=war;; *) kind=story;; esac
		one $kind $n 1366 768 "$ch" & n=$((n + 1))
		[ $(((n - seed) % 4)) -ne 0 ] || wait
	done
	wait
	[ ! -s "$out/bad" ]; exit
fi
one war "$seed" 1920 1031 & one war $((seed + 1)) 1366 640 & one story "$seed" 1366 768 & one field "$seed" 1536 730 & wait
[ ! -s "$out/bad" ]
