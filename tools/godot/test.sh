#!/usr/bin/env bash
# Runs the Godot game's tests headless (GUT), each test file in its own process, JOBS at a time.
# Every process gets its own user:// folder, so files that write saves can't trip over each other.
# Usage: tools/godot/test.sh [test_rules.gd test_war.gd ...]   (default: all of them)
# Fails if any test fails, any file crashes, or a file runs no tests.
set -euo pipefail
cd "$(dirname "$0")/../../game"
export GODOT=${GODOT:-godot}
JOBS=${JOBS:-$(nproc)}
"$GODOT" --headless --path . --import >/dev/null 2>&1 < /dev/null || true
export OUT; OUT=$(mktemp -d); trap 'rm -rf "$OUT"' EXIT
if [ $# -gt 0 ]; then files=("$@"); else
	# the longest files first, so none is left running alone at the end
	files=(test_plan.gd test_whole_war.gd test_war.gd test_bot.gd test_campaign.gd test_teach.gd)
	for f in tests/test_*.gd; do f=$(basename "$f"); [[ " ${files[*]} " == *" $f "* ]] || files+=("$f"); done
fi
one() {
	local f=$1 log="$OUT/$1.log" t0=$SECONDS rc=0
	mkdir -p "$OUT/$f.home"
	XDG_DATA_HOME="$OUT/$f.home" timeout "${LIMIT:-600}" "$GODOT" --headless --path . -s res://addons/gut/gut_cmdln.gd \
		-gtest="res://tests/$f" -gexit > "$log" 2>&1 < /dev/null || rc=$?
	local plain; plain=$(sed 's/\x1b\[[0-9;]*m//g' "$log")
	local pass; pass=$(grep -oP '^Passing Tests\s+\K\d+' <<<"$plain" || echo 0)
	local all; all=$(grep -oP '^Tests\s+\K\d+' <<<"$plain" || echo 0)
	if [ "$rc" -eq 0 ] && [ "$all" -gt 0 ] && [ "$pass" -eq "$all" ]; then
		echo "ok    $f  $pass/$all  $((SECONDS - t0))s"
	else
		echo "FAIL  $f  $pass/$all  exit $rc  $((SECONDS - t0))s"; touch "$OUT/failed"
		grep -nE -A2 '\[Failed\]|\[ERROR\]|SCRIPT ERROR|Parse Error|at line' <<<"$plain" | head -40 || true
	fi
	echo "$pass $all" >> "$OUT/counts"
}
export -f one
printf '%s\n' "${files[@]}" | xargs -P "$JOBS" -I{} bash -c 'one {}'
awk '{p+=$1; a+=$2} END {printf "Total %d/%d tests passed\n", p, a}' "$OUT/counts"
[ ! -e "$OUT/failed" ]
