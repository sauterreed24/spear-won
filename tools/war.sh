#!/bin/bash
# Bot plays one War mode game.
# usage: tools/war.sh FOE SIZE DIFF     e.g. tools/war.sh carthage normal 1
cd "$(dirname "$0")/.."
timeout 600 python3 tools/run.py "(async()=>{ BOT.cap = 420000; BOT.maxTurn = 45; const r = await botWar('$1', '$2', $3); return '$1 $2 $3 => ' + JSON.stringify(r.results.map(x => [x.win, x.turns, x.lost, x.slain])) + ' turn ' + r.turn + ' ' + r.secs + 's founded ' + GS.war?.founded + '\n' + r.hist.join('\n'); })()"
