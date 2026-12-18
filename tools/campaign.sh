#!/bin/bash
# Bot plays the whole story campaign.
# usage: tools/campaign.sh DIFF PICKS LABEL     e.g. tools/campaign.sh 1 0101010 veteran-a
#   DIFF: 0.8 Recruit, 1 Veteran, 1.25 Companion. PICKS: one digit per story choice (0 or 1).
cd "$(dirname "$0")/.."
timeout 600 python3 tools/run.py "(async()=>{ BOT.cap = 500000; BOT.maxTurn=24; const P='$2'; let i=0; const r = await botCampaign($1, (pr,o)=>Math.min(+P[i++]||0,o.length-1), +(window.__TRIES||3)); return '$3 '+JSON.stringify(r.results.map(r=>[r.ch.slice(4,14),r.key,r.win,r.turns,r.lost,r.slain,r.heroLv,r.heroHp,r.army,(r.duels||[]).join('|'),r.stall?r.units:r.text]))+'\n'+JSON.stringify(r.camp)+' '+r.secs+'s'; })()"
