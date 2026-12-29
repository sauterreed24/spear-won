#!/usr/bin/env bash
# Pictures of the battle under Vesuvius at 1366x768 in the browser's renderer, with software rendering (slow).
# Usage: tools/godot/vesuvius_shots.sh <output folder> [field open vow line lanes beside taken dead spear clip ...]
# FPS=8: how many frames a second of the battle gets, however long each takes to draw. LEVEL=0..2 the graphics setting, TEACH=1 with the prompts, FWD=1 the desktop's renderer
set -euo pipefail
out=$(realpath -m "${1:?output folder}"); shift; mkdir -p "$out"
here=$(cd "$(dirname "$0")" && pwd); cd "$here/../../game"
GODOT=${GODOT:-godot}
how=(--rendering-driver opengl3 --rendering-method gl_compatibility)
[ -z "${FWD:-}" ] || how=(--rendering-method forward_plus)
export OUT="$out" WANT="${*:-open line beside spear}" BODY="$here/vesuvius_shots.gd"
XDG_DATA_HOME=$(mktemp -d) timeout "${LIMIT:-900}" xvfb-run -a -s "-screen 0 1366x768x24" "$GODOT" --path . "${how[@]}" --audio-driver Dummy --fixed-fps ${FPS:-8} \
	--resolution 1366x768 -s "$here/play_by_hand_run.gd" < /dev/null > "$out/log.txt" 2>&1 || true
grep -E "^shot|ERROR|never|DONE" "$out/log.txt"
