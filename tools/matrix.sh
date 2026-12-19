#!/bin/bash
# Bot plays every War pairing (each power as the player against each other power) and prints a table.
# usage: tools/matrix.sh OUTDIR [REPS] [SIZE] [DIFF] [JOBS]     e.g. tools/matrix.sh /tmp/mx 3 m 1 3
# Logs go to OUTDIR/YOU-v-FOE-N.log; run it again with the same OUTDIR to just reprint the table.
cd "$(dirname "$0")/.."
OUT=${1:?usage: tools/matrix.sh OUTDIR [REPS] [SIZE] [DIFF] [JOBS]}; N=${2:-3}; SZ=${3:-m}; DF=${4:-1}; J=${5:-3}
mkdir -p "$OUT"; P="mac car rom syr"
for r in $(seq 1 "$N"); do for y in $P; do for f in $P; do
  [ "$y" = "$f" ] && continue; L="$OUT/$y-v-$f-$r.log"
  grep -q '=> \[' "$L" 2>/dev/null && continue
  timeout 700 tools/war.sh "$f" "$SZ" "$DF" "$y" > "$L" 2>&1 &
  while [ "$(jobs -r | wc -l)" -ge "$J" ]; do sleep 5; done
done; done; done; wait
python3 - "$OUT" <<'EOF'
import sys, glob, re, os, collections
out = sys.argv[1]; P = ['mac', 'car', 'rom', 'syr']
R = collections.defaultdict(list)  # (you, foe) -> [(result, turn)]
for f in glob.glob(os.path.join(out, '*-v-*-*.log')):
    you, foe = re.match(r'(\w+)-v-(\w+)-\d+\.log', os.path.basename(f)).groups()
    s = open(f, errors='ignore').read(); m = re.search(r'=> \[\[(true|false),(\d+)', s); t = re.search(r' turn (\d+) ', s)
    if m: R[(you, foe)].append(('W' if m.group(1) == 'true' else 'L', int(m.group(2))))
    else: R[(you, foe)].append(('-' if t else '?', int(t.group(1)) if t else 0))  # '-' ran out of turns, '?' crashed or timed out
def tally(L): return sum(r == 'W' for r, _ in L), sum(r == 'L' for r, _ in L), sum(r in '-?' for r, _ in L)
print('player (rows) against computer (columns): wins-losses-unfinished, average turns of decided games')
print('        ' + ''.join(f'{f:>14}' for f in P) + f'{"as player":>14}')
for y in P:
    row, tot = '', []
    for f in P:
        if y == f: row += f'{"":>14}'; continue
        L = R[(y, f)]; tot += L; w, l, u = tally(L); d = [t for r, t in L if r in 'WL']
        row += f'{f"{w}-{l}-{u} ({sum(d)/len(d):.0f}t)" if d else f"{w}-{l}-{u}":>14}'
    w, l, u = tally(tot); print(f'{y:<8}{row}{f"{w}-{l}-{u}":>14}')
row = ''
for f in P:
    L = [x for y in P if y != f for x in R[(y, f)]]; w, l, u = tally(L); row += f'{f"{w}-{l}-{u}":>14}'
print(f'{"vs AI":<8}{row}   (player record against that computer power)')
EOF
