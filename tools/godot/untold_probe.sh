#!/usr/bin/env bash
# Plays story battles and wars with a player who leaves half his companies without an order each turn, and adds up what became
# of those companies and how often the red line about Menon was right (game/tools/untold_probe.gd).
# Usage: tools/godot/untold_probe.sh story|war [games per battle or setup, default 8] [difficulties "1.0 1.25", or setups "mac:car:m:1.0 ..."] [first seed] [share told, 0.5]
# BOLD=1: Menon goes at them himself. KEEP: a folder to keep the armies that come to each story battle in.
# GAME: another copy of game/ to play it with, to compare two versions of the rules.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
kind=${1:-story}; n=${2:-8}; seed=${4:-100}; share=${5:-0.5}
out=${OUT:-$(mktemp)}; : > "$out"
cd "${GAME:-$here/../../game}"
if [ "$kind" = war ]; then
	sets=${3:-"mac:car:m:1.0 mac:rom:m:1.0 mac:syr:m:1.0 mac:car:m:1.25"}
	jobs_() { for s in $sets; do for ((i = 0; i < n; i++)); do echo "war $s 1 $((seed + i)) $share 40"; done; done; }
else
	sets=${3:-"1.0 1.25"}
	jobs_() { for d in $sets; do for k in beach eryxA eryxB halycus lily landing tunis byrsa forks; do for ((i = 0; i < n; i += 4)); do echo "story $k $d $((n - i < 4 ? n - i : 4)) $((seed + i)) $share"; done; done; done; }
fi
jobs_ | xargs -P "${JOBS:-$(nproc)}" -L1 timeout 1800 "${GODOT:-godot}" --headless --path . -s tools/untold_probe.gd -- 2>/dev/null | grep --line-buffered '^UNTOLD' >> "$out"
python3 "$here/probe_sum.py" untold "$out"
