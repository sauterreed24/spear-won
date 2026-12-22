#!/usr/bin/env bash
# Plays the whole story many times with the bot, JOBS at a time, and adds it up.
# Usage: tools/godot/story_probe.sh [stories, default 8] [difficulty 0.8|1.0|1.25] [first seed] [tries at each battle]
set -euo pipefail
cd "$(dirname "$0")/../../game"
n=${1:-8}; diff=${2:-1.0}; seed=${3:-10}; tries=${4:-4}
out=${OUT:-$(mktemp)}; : > "$out"
picks=(00000000 11111111 01010101 10101010)
for ((i = 0; i < n; i++)); do echo "$diff $((seed + i)) 1 $tries ${picks[$((i % 4))]}"; done |
	xargs -P "${JOBS:-$(nproc)}" -L1 timeout 1800 "${GODOT:-godot}" --headless --path . -s tools/story_probe.gd -- 2>/dev/null | grep --line-buffered '^STORY' >> "$out"
python3 ../tools/godot/probe_sum.py story "$out"
