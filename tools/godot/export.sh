#!/usr/bin/env bash
# Exports the Godot game. Usage: tools/godot/export.sh [web|windows|all]
#   web:     the page people play, into WEB_OUT (build/web when it isn't set). It runs on the engine in engine/web
#   windows: build/windows/SpearWon.exe (not committed; attached to the milestone's GitHub Release)
set -euo pipefail
cd "$(dirname "$0")/../../game"
GODOT=${GODOT:-godot}
what=${1:-web}
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
if [[ $what == web || $what == all ]]; then
  out=${WEB_OUT:-../build/web}
  mkdir -p "$out"
  "$GODOT" --headless --path . --export-release "Web" "$out/index.html" < /dev/null
  python3 ../tools/godot/webpack.py "$out"
fi
if [[ $what == windows || $what == all ]]; then
  mkdir -p ../build/windows
  "$GODOT" --headless --path . --export-release "Windows" ../build/windows/SpearWon.exe < /dev/null
fi
