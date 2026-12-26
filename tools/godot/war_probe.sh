#!/usr/bin/env bash
# Plays many whole wars with the bot, JOBS at a time, and adds them up. Run it after every change to the rules of War.
# Usage: tools/godot/war_probe.sh [wars per setup, default 6] [first seed] [setups, e.g. "mac:car:m:1.0 mac:rom:m:1.25"]
# With BLIND=1 every war is played a second time by a bot that ignores his schemes, and the end says what answering them is worth.
set -euo pipefail
cd "$(dirname "$0")/../../game"
n=${1:-6}; seed=${2:-100}
set_=${3:-"mac:car:s:1.0 mac:car:m:1.0 mac:rom:m:1.0 mac:syr:m:1.0 mac:car:m:1.25 mac:rom:m:1.25 car:rom:m:1.0 rom:syr:m:1.0 syr:mac:m:1.0 mac:car:l:1.0 mac:rom:l:1.0 mac:rom:s:1.0 rom:car:m:1.0 mac:syr:m:1.25 car:mac:m:1.0 rom:mac:s:1.0"}
out=${OUT:-$(mktemp)}; : > "$out"
for s in $set_; do for ((i = 0; i < n; i++)); do echo "${s//:/ } $((seed + i)) 1 40${WORDS:+ $WORDS}"; [ -z "${BLIND:-}" ] || echo "${s//:/ } $((seed + i)) 1 40 blind"; done; done |
	xargs -P "${JOBS:-$(nproc)}" -L1 timeout 900 "${GODOT:-godot}" --headless --path . -s tools/war_probe.gd -- 2>> "$out.err" | grep --line-buffered '^WAR' >> "$out"
python3 ../tools/godot/probe_sum.py war "$out"
