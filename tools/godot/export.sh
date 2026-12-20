#!/usr/bin/env bash
# Exports the Godot game. Usage: tools/godot/export.sh [web|windows|all]
#   web:     single-threaded Compatibility build into dist/new/ (what Vercel serves at /new/)
#   windows: build/windows/SpearWon.exe (not committed; attached to the milestone's GitHub Release)
set -euo pipefail
cd "$(dirname "$0")/../../game"
GODOT=${GODOT:-godot}
what=${1:-web}
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
if [[ $what == web || $what == all ]]; then
  mkdir -p ../dist/new
  "$GODOT" --headless --path . --export-release "Web" ../dist/new/index.html < /dev/null
fi
if [[ $what == windows || $what == all ]]; then
  mkdir -p ../build/windows
  "$GODOT" --headless --path . --export-release "Windows" ../build/windows/SpearWon.exe < /dev/null
fi
