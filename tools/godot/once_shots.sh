#!/usr/bin/env bash
# Pictures at 1366x768 of what each power can do once in a war, in the browser's renderer with software rendering (slow).
# Usage: tools/godot/once_shots.sh <output folder> <save from once_find.gd> [more saves]. EVERY: frames between pictures of a film. ONLY=road or ride for less, ONLY=card for the name of the battle.
# CLIP=1 with FPS=24 keeps every frame, for a film. FWD=1 the desktop's renderer, FPS how many frames a second of the battle gets however long each takes to draw
set -euo pipefail
out=$(realpath -m "${1:?output folder}"); shift; mkdir -p "$out"
here=$(cd "$(dirname "$0")" && pwd)
saves=(); for s in "$@"; do saves+=("$(realpath "$s")"); done
cd "$here/../../game"
how=(--rendering-driver opengl3 --rendering-method gl_compatibility)
[ -z "${FWD:-}" ] || how=(--rendering-method forward_plus)
export OUT="$out" BODY="$here/once_shots.gd"
for s in "${saves[@]}"; do
	log="$out/$(basename "$s" .json).txt"
	SAVE="$s" XDG_DATA_HOME=$(mktemp -d) timeout "${LIMIT:-600}" xvfb-run -a -s "-screen 0 1366x768x24" "${GODOT:-godot}" --path . "${how[@]}" --audio-driver Dummy \
		--fixed-fps "${FPS:-8}" --resolution 1366x768 -s "$here/play_by_hand_run.gd" < /dev/null > "$log" 2>&1 || true
	grep -E "ERROR|never|DONE|^no:" "$log" | sort | uniq -c | head -20
done
