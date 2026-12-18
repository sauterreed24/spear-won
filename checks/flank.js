// Flank and rear attacks deal what the forecast promised. Run after control arrives in a battle:
//   python3 tools/shot.py 1600 900 mouse "js:@checks/firstrun.js" "js:@checks/flank.js"
// Stages each attack by turning the defender's back or side to a company of yours, then attacks through doAttack
// (the real order of events, which checks/adv.js check 3 does not exercise) and compares the damage dealt with the
// forecast range, allowing for a critical hit (x1.6).
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  const sl = ms => new Promise(r => setTimeout(r, ms)); const mode = GS.cineMode; GS.cineMode = 'off'; const sp = SPEED; SPEED = 8;
  const res = { flank: [], rear: [], front: [] };
  for (let trial = 0; trial < 9; trial++) {
    const kind = ['flank', 'rear', 'front'][trial % 3], turn = { flank: 2, rear: 3, front: 0 }[kind];
    const u = sideUnits('A').find(x => alive(x) && !x.hero && x.cls !== 'missile' && x.cls !== 'skirm'); if (!u) break;
    const ds = GS.units.filter(o => alive(o) && o.side === 'B' && !o.boss).sort((p, q) => hdist(p, u) - hdist(q, u));
    for (const d of ds) {
      const free = neighbors(hexOf(d)).find(n => !unitAt(n) && TER[n.t].c < 99); if (!free) continue;
      placeUnit(u, free); u.vx = free.x; u.vz = free.z; for (const f of u.figs) { f.x = free.x + f.ox; f.z = free.z + f.oz; }
      d.facing = (dirTo(hexOf(d), free) + turn) % 6; d.hp = d.maxhp; d.mor = d.morMax || 100; d.routed = false; u.hp = u.maxhp;
      const f = forecast(u, d), hp0 = d.hp; await doAttack(u, d); const dealt = Math.round(hp0 - d.hp);
      const fit = (dealt >= f.lo - 1 && dealt <= f.hi + 1) || (dealt >= Math.round(f.lo * 1.6) - 2 && dealt <= Math.round(f.hi * 1.6) + 2);
      res[kind].push(`${f.lo}-${f.hi} dealt ${dealt}${fit ? '' : ' (off)'}`); res[kind].bad = (res[kind].bad || 0) + (fit ? 0 : 1);
      break;
    }
  }
  for (const k of ['front', 'flank', 'rear']) ok(`${k} attacks deal the forecast damage`, res[k].length && !res[k].bad, res[k].join(', ') || 'no attack staged');
  GS.cineMode = mode; SPEED = sp;
  return R.join('\n');
})()
