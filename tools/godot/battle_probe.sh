#!/usr/bin/env bash
# Plays each story battle many times from camps made for it, JOBS at a time, and adds it up.
# Usage: tools/godot/battle_probe.sh [games of each, default 24] [difficulty] [first seed] [both] [battle ...]
# both: once with a bot that goes for the general's hinge and once with one that doesn't, or - for neither
set -euo pipefail
cd "$(dirname "$0")/../../game"
n=${1:-24}; diff=${2:-1.0}; seed=${3:-100}; both=${4:--}; shift $(($# > 4 ? 4 : $#))
keys=("$@"); [ ${#keys[@]} -gt 0 ] || keys=(forks byrsa tunis lily eryxB landing halycus beach eryxA)
out=${OUT:-$(mktemp)}; : > "$out"
export KEEP=${KEEP:-$(mktemp -d)}
for k in "${keys[@]}"; do for ((i = 0; i < n; i += 4)); do echo "$k $diff 4 $((seed + i)) $both"; done; done |
	xargs -P "${JOBS:-$(nproc)}" -L1 timeout 1800 "${GODOT:-godot}" --headless --path . -s tools/battle_probe.gd -- 2>/dev/null | grep --line-buffered '^STORY' >> "$out"
python3 ../tools/godot/probe_sum.py story "$out"
