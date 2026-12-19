#!/bin/bash
# Bot plays one War mode game.
# usage: tools/war.sh FOE SIZE DIFF [YOU]     e.g. tools/war.sh car m 1, or tools/war.sh mac l 1 rom to play Rome against Macedon
# powers: mac car rom syr; sizes: s m l
cd "$(dirname "$0")/.."
timeout 600 python3 tools/run.py "(async()=>{ BOT.cap = 420000; BOT.maxTurn = 45; const r = await botWar('$1', '$2', $3, '${4:-mac}'); return '${4:-mac} v $1 $2 $3 => ' + JSON.stringify(r.results.map(x => [x.win, x.turns, x.lost, x.slain])) + ' ' + (r.why || '') + ' turn ' + r.turn + ' ' + r.secs + 's founded ' + GS.war?.founded + '\n' + r.hist.join('\n'); })()"
