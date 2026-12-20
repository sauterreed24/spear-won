#!/bin/bash
# Every pre-merge check in one go. Output goes to OUT (default /tmp/premerge); prints a summary at the end.
# usage: tools/premerge.sh [OUT] [quick]    quick skips the long bot runs (campaigns and War games)
cd "$(dirname "$0")/.."; OUT=${1:-/tmp/premerge}; mkdir -p "$OUT"; export CHROME=${CHROME:-/opt/pw-browsers/chromium}
tools/build.sh > "$OUT/build.txt" 2>&1 || { cat "$OUT/build.txt"; exit 1; }
run() { timeout 900 python3 tools/run.py "$2" > "$OUT/$1.txt" 2>&1; }
run adv @checks/adv.js &
run fuzz-story @checks/fuzz.js &
wait
run fuzz-war "window.__FZ={kind:'war',steps:400,seed:3,foe:'syr',size:'m'}; $(cat checks/fuzz.js)" &
run oldsave "window.__SAVE = $(cat checks/fixtures/save-b229860.json); $(cat checks/oldsave.js)" &
wait
[ -f checks/voice.js ] && node checks/voice.js > "$OUT/voice.txt" 2>&1; true
if [ "$2" != quick ]; then
  (tools/campaign.sh 1 0000000 vet-a > "$OUT/vet-a.txt" 2>&1; tools/campaign.sh 1.25 0000000 comp-a > "$OUT/comp-a.txt" 2>&1) &
  (tools/campaign.sh 1 1111111 vet-b > "$OUT/vet-b.txt" 2>&1; tools/campaign.sh 1.25 1111111 comp-b > "$OUT/comp-b.txt" 2>&1) &
  (for f in car rom syr; do tools/war.sh $f m 1 > "$OUT/war-$f.txt" 2>&1; done) &
  wait
fi
echo "== build: $(tail -1 "$OUT/build.txt")"
echo "== adv: $(grep -c '^PASS' "$OUT/adv.txt") pass, $(grep -c '^FAIL' "$OUT/adv.txt") fail"; grep '^FAIL' "$OUT/adv.txt"
for f in fuzz-story fuzz-war; do echo "== $f: $(grep -o '"errs":\[[^]]*\]' "$OUT/$f.txt" | head -c 400)"; done
echo "== oldsave:"; grep -E '^(PASS|FAIL)' "$OUT/oldsave.txt"
[ -f "$OUT/voice.txt" ] && echo "== voice: $(tail -1 "$OUT/voice.txt")"
for f in vet-a vet-b comp-a comp-b; do [ -f "$OUT/$f.txt" ] && python3 - "$OUT/$f.txt" <<'PY'
import sys, json, re
t = open(sys.argv[1]).read(); m = re.search(r'^(\S+) (\[.*\])\n', t, re.M)
if not m: print('==', sys.argv[1], 'NO RESULT', t[:300].replace('\n', ' '))
else: print('==', m.group(1).ljust(7), ' '.join(f"{x[0][:10].replace(' ', '_')}:{'W' if x[2] else ('STALL' if x[2] is None else 'L')}{x[3]}" for x in json.loads(m.group(2))))
PY
done
for f in car rom syr; do [ -f "$OUT/war-$f.txt" ] && echo "== war: $(head -1 "$OUT/war-$f.txt" | cut -c1-120)"; done
true
