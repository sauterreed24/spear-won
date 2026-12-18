// Adversarial rule checks. Every line of output must start with PASS.
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  GS.auto = true; GS.autoModal = 0; GS.diff = 1; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true;
  const wait2 = async (f, ms = 60000) => { const t0 = performance.now(); while (!f() && performance.now() - t0 < ms) await realSleep(30); return f(); };
  // ---- 1. hide everyone in the woods: the enemy must still come on ----
  newCampaign(); CAMP.name = 'Menon'; $('title').classList.remove('on'); runChapter(0); await wait2(() => GS.phase === 'player' && !GS.busy);
  { const forests = MAP.hex.filter(h => h.t === 'forest' && !unitAt(h)); const mine = sideUnits('A'); const foes = sideUnits('B');
    forests.sort((a, b) => Math.min(...foes.map(f => hdist(f, b))) - Math.min(...foes.map(f => hdist(f, a))));
    mine.forEach((u, i) => { const h = forests[i]; placeUnit(u, h); u.vx = h.x; u.vz = h.z; u.hy = GY(h.x, h.z); });
    const hidden = mine.filter(u => concealed(u)).length; const before = foes.map(f => f.q + ',' + f.r).join(';');
    await endPlayerTurn(); await wait2(() => GS.phase === 'player' && !GS.busy);
    const after = sideUnits('B').map(f => f.q + ',' + f.r).join(';'); ok('enemy still advances when the army hides', before !== after, `hidden ${hidden}/${mine.length}`); }
  // ---- 2. no supply use without command ----
  { const u = sideUnits('A').find(x => !x.hero && !x.acted); const S = supStore(); S.kit = 2; u.hp = Math.round(u.maxhp / 2); GS.cp = 0; GS.sel = u; const k0 = S.kit, hp0 = u.hp; const r = await useSup(u, 'kit'); ok('no command, no supplies', !r && S.kit === k0 && u.hp === hp0, `r=${r} kit ${k0}->${S.kit}`); GS.cp = GS.cpMax; }
  // ---- 3. kill chance matches the rolls ----
  { let worst = 0, n = 0; const A = sideUnits('A'), B = sideUnits('B');
    for (const a of A) for (const d of B) { const f = forecast(a, d, hexOf(a)); if (f.killP < 0.03 || f.killP > 0.97) continue; const r = calc(a, d, hexOf(a), f.ranged); let k = 0; const N = 4000; for (let i = 0; i < N; i++) { let dm = Math.round(r.dmg * rr(0.92, 1.08)); if (Math.random() * 100 < r.crit) dm = Math.round(dm * 1.6); if (dm >= d.hp) k++; } worst = Math.max(worst, Math.abs(k / N - f.killP)); n++; }
    // force some borderline cases
    for (const a of A) for (const d of B) { const hp0 = d.hp; const f0 = forecast(a, d, hexOf(a)); d.hp = Math.max(1, Math.round(f0.a.dmg * 1.02)); const f = forecast(a, d, hexOf(a)); const r = calc(a, d, hexOf(a), f.ranged); let k = 0; const N = 4000; for (let i = 0; i < N; i++) { let dm = Math.round(r.dmg * rr(0.92, 1.08)); if (Math.random() * 100 < r.crit) dm = Math.round(dm * 1.6); if (dm >= d.hp) k++; } worst = Math.max(worst, Math.abs(k / N - f.killP)); n++; d.hp = hp0; }
    ok('kill chance within 4 points of the dice', worst < 0.04, `${n} pairs, worst error ${(worst * 100).toFixed(1)} pts`); }
  // ---- 4. save and reload keep the new campaign state ----
  { CAMP.sup = { kit: 3, wine: 1, pitch: 2 }; CAMP.fails = { landing: 2 }; CAMP.roster[0].tr = ['drill', 'medic']; saveCamp(); const raw = store.get(SAVEKEY); const back = JSON.parse(JSON.stringify(raw));
    ok('save keeps supplies, defeats and doctrines', back.sup.pitch === 2 && back.fails.landing === 2 && back.roster[0].tr.join() === 'drill,medic'); }
  // ---- 5. old saves without the new fields still load ----
  { const old = JSON.parse(JSON.stringify(CAMP)); delete old.sup; delete old.fails; for (const r of old.roster) delete r.tr; CAMP = old; let e = null; try { supStore(); supCount(); failsHere(); Lv(5); trOf({ rec: old.roster[0] }); openCamp(); campTab = 'stores'; openCamp(); campTab = 'army'; openCamp(); } catch (x) { e = x; } ok('old saves open cleanly', !e, e ? String(e) : ''); showScreen(null); }
  // ---- 6. a War siege runs its course ----
  GS.battle = null; GS.over = false; startWar('car', 's'); await wait2(() => GS.phase === 'player' && !GS.busy);
  { const W = GS.war; const t = W.towns.find(t => t.side === 'N'); t.side = 'B'; t.own = 'car'; W.bld[t.i].walls = 2; const o = unitAt(t); if (o) { removeUnit(o); o.hp = 0; }
    const u = sideUnits('A').find(x => !x.hero); placeUnit(u, t); u.vx = t.x; u.vz = t.z; u.hy = GY(t.x, t.z); warOnMove(u, t);
    const started = !!t.siege && t.side === 'B'; let turns = 0; for (const e of sideUnits('B')) { e.ai = 'hold'; e.guard = 0; }
    while (t.side !== 'A' && turns < 5) { u.hp = u.maxhp; await endPlayerTurn(); await wait2(() => (GS.phase === 'player' && !GS.busy) || GS.over); turns++; if (unitAt(t) !== u) { placeUnit(u, t); } }
    ok('walled town needs holding, then falls', started && t.side === 'A' && turns === 2, `started ${started}, turns ${turns}, side ${t.side}, unrest ${t.unrest}, walls ${W.bld[t.i].walls}`); }
  // ---- 7. envoys win a town ----
  { const W = GS.war; W.gold.A = 9999; const t = W.towns.find(t => t.side === 'N'); const h = heroOf('A'); const spot = neighbors(t).find(n => !unitAt(n) && TER[n.t].c < 99); placeUnit(h, spot); h.vx = spot.x; h.vz = spot.z; h.hy = GY(spot.x, spot.z);
    let n = 0; while (t.side === 'N' && n < 6) { h.acted = false; GS.phase = 'player'; GS.busy = false; GS.sel = h; await sendEnvoys(h, t); n++; }
    const m = unitAt(t); ok('envoys bring a town over with its militia', t.side === 'A' && (!m || m.side === 'A') && occ.get(t.i) === m, `after ${n} missions, militia side ${m && m.side}`); }
  // ---- 8. rain swells rivers ----
  { const r = MAP.hex.find(h => h.t === 'river') || MAP.hex.find(h => h.t === 'ford'); const u = sideUnits('A')[0]; if (r) { wxSet('clear'); const c0 = stepCost(u, r); wxSet('rain'); const c1 = stepCost(u, r); wxSet('clear'); ok('rain makes rivers slower', c1 > c0, `${r.t} ${c0} -> ${c1}`); } else ok('rain makes rivers slower', true, 'no river on this map'); }
  // ---- 9. quit mid enemy phase, then start another battle at once ----
  { GS.auto = true; GS.battle = null; GS.war = null; GS.over = false; newCampaign(); CAMP.name = 'Menon'; runChapter(0); await wait2(() => GS.phase === 'player' && !GS.busy);
    const old = new Set(GS.units); SPEED = 4; endPlayerTurn(); await wait2(() => GS.phase === 'enemy', 20000); await realSleep(400);
    GS.over = true; GS.gen++; GS.busy = false; GS.phase = 'idle'; GS.battle = null; GS.war = null; SPEED = 40;
    GS.over = false; runChapter(1); await wait2(() => GS.phase === 'player' && !GS.busy); const t1 = GS.turn; await realSleep(3000);
    const leak = GS.units.filter(u => old.has(u)).length, occLeak = [...occ.values()].filter(u => old.has(u)).length;
    ok('quitting mid-turn leaves nothing behind', leak === 0 && occLeak === 0 && GS.turn === t1 && GS.phase === 'player', `leaked ${leak}/${occLeak}, turn ${t1}->${GS.turn}, phase ${GS.phase}`); }
  // ---- 10. no undo after a move that takes a town ----
  { GS.battle = null; GS.over = false; startWar('car', 's'); await wait2(() => GS.phase === 'player' && !GS.busy); GS.auto = true;
    const W = GS.war, u = sideUnits('A').find(x => !x.hero); selectUnit(u);
    const free = [...UI.range.values()].map(v => v.h).find(h => !unitAt(h) && h.t !== 'town'); await commitMove(u, free); renderActs(); const plainUndo = !!$('actRow').querySelector('[data-a="undo"]'); await doAct('undo');
    const t = W.towns.find(t => t.side === 'N'); const m = unitAt(t); if (m) { removeUnit(m); m.hp = 0; } W.bld[t.i].walls = 0;
    const spot = neighbors(t).find(n => !unitAt(n) && TER[n.t].c < 99); placeUnit(u, spot); u.vx = spot.x; u.vz = spot.z; u.acted = false; u.paid = null; selectUnit(u);
    const cp0 = GS.cp; await commitMove(u, t); renderActs(); const undoShown = !!$('actRow').querySelector('[data-a="undo"]'); await doAct('undo');
    ok('undo cannot hand back a captured town', plainUndo && !undoShown && hexOf(u) === t && t.side === 'A', `plain undo ${plainUndo}, after capture shown ${undoShown}, unit on town ${hexOf(u) === t}, town ${t.side}, cp ${cp0}->${GS.cp}`); }
  return R.join('\n');
})()
