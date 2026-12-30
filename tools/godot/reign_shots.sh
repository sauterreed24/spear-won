#!/usr/bin/env bash
# Pictures at 1366x768 of keeping the island after a war is won, in the browser's renderer with software rendering (slow).
# Usage: [ME=mac] [FOE=car] [SEED=5] tools/godot/reign_shots.sh <output folder>. FWD=1 the desktop's renderer
set -euo pipefail
out=$(realpath -m "${1:?output folder}"); mkdir -p "$out"
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../../game"
how=(--rendering-driver opengl3 --rendering-method gl_compatibility)
[ -z "${FWD:-}" ] || how=(--rendering-method forward_plus)
export OUT="$out" BODY="$here/reign_shots.gd"
XDG_DATA_HOME=$(mktemp -d) timeout "${LIMIT:-600}" xvfb-run -a -s "-screen 0 1366x768x24" "${GODOT:-godot}" --path . "${how[@]}" --audio-driver Dummy \
	--fixed-fps "${FPS:-8}" --resolution 1366x768 -s "$here/play_by_hand_run.gd" < /dev/null > "$out/log.txt" 2>&1 || true
grep -E "ERROR|never|DONE|^no:" "$out/log.txt" | sort | uniq -c | head -20
