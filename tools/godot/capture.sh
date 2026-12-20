#!/usr/bin/env bash
# Screenshots of the Godot game for the milestone notes, with software rendering (no GPU needed).
# Usage: tools/godot/capture.sh docs/captures/<milestone>
set -euo pipefail
out=$(realpath "${1:?output folder}")
mkdir -p "$out"
cd "$(dirname "$0")/../../game"
GODOT=${GODOT:-godot}
for what in title battle; do
  xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path . --resolution 1600x900 -- --capture "$out" "$what" < /dev/null
done
