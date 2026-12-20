#!/usr/bin/env bash
# Runs the Godot game's tests headless (GUT). Usage: tools/godot/test.sh [-gselect=test_rules.gd]
set -euo pipefail
cd "$(dirname "$0")/../../game"
GODOT=${GODOT:-godot}
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -gprefix=test_ -gexit "$@" < /dev/null
