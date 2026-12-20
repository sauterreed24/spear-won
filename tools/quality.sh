#!/bin/sh
# The quality gate: build, then every scripted check in checks/. Exits non-zero on the first failure.
# usage: npm run quality        (about 10 to 15 minutes; set QUICK=1 to skip the two fuzz runs)
cd "$(dirname "$0")/.." || exit 1
[ -z "$CHROME" ] && [ -x /opt/pw-browsers/chromium ] && export CHROME=/opt/pw-browsers/chromium # a preinstalled browser, when Playwright has none of its own
sh tools/build.sh || exit 1
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
run() { # name, script file
  printf '%-14s' "$1"
  out=$(python3 tools/run.py "@$2" 2>&1)
  if [ $? -ne 0 ] || printf '%s' "$out" | grep -q 'FAIL\|\[pageerror\]\|Traceback'; then echo "FAIL"; printf '%s\n' "$out" | grep 'FAIL\|pageerror\|Error' | head -8; fail=1; else echo "ok"; fi
}
fuzz() { # name, settings
  printf '%-14s' "$1"
  { echo "window.__FZ = $2;"; cat checks/fuzz.js; } > "$T/fz.js"
  out=$(python3 tools/run.py "@$T/fz.js" 2>&1)
  if printf '%s' "$out" | grep -q '"errs":\[\]' && ! printf '%s' "$out" | grep -q '\[pageerror\]'; then echo "ok"; else echo "FAIL"; printf '%s\n' "$out" | head -8; fail=1; fi
}
for c in adv deeds duels firstrun pace warwin; do run "$c" "checks/$c.js"; done
printf '%-14s' "flank"
out=$(python3 tools/shot.py 1600 900 mouse "js:@checks/firstrun.js" "js:@checks/flank.js" 2>&1)
if printf '%s' "$out" | grep -q 'FAIL\|\[pageerror\]\|Traceback'; then echo "FAIL"; printf '%s\n' "$out" | grep 'FAIL\|pageerror' | head -8; fail=1; else echo "ok"; fi
if [ -z "$QUICK" ]; then
  fuzz "fuzz story" "{ kind: 'story', ch: 0, steps: 400, seed: 1 }"
  fuzz "fuzz war" "{ kind: 'war', steps: 400, seed: 2 }"
fi
if [ $fail -ne 0 ]; then echo "quality: FAILED"; exit 1; fi
echo "quality: all checks passed"
