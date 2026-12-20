// Random-action fuzzer with invariant checks. Set window.__FZ = { kind: "story"|"war", ch, steps, seed, diff, foe, pfac, size } first to change the run.
(async()=>{
  const MODE = window.__FZ || { kind: 'story', ch: 0, steps: 400, seed: 1 };
  let seed = MODE.seed || 1; const rnd = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; }; const pk = a => a[Math.floor(rnd() * a.length)];
  const errs = []; const bad = m => { if (errs.length < 40) errs.push(`T${GS.turn} ${GS.phase}: ${m}`); };
  addEventListener('error', e => bad('ERROR ' + e.message)); addEventListener('unhandledrejection', e => bad('REJECT ' + (e.reason && e.reason.stack || e.reason)));
  GS.auto = true; GS.autoModal = 0; GS.autoLog = []; GS.diff = MODE.diff || 1; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true;
  const settle = async (max = 40000) => { const t0 = performance.now(); await realSleep(30); while ((GS.busy || GS.phase === 'enemy' || GS.phase === 'drill') && !GS.over && performance.now() - t0 < max) await realSleep(25); if (GS.busy && !GS.over) bad('stuck busy after ' + max + 'ms'); };
  const check = (tag) => {
    const seen = new Map();
    for (const u of GS.units) {
      if (!alive(u)) continue; const h = hexOf(u);
      if (!h) { bad(`${tag}: ${u.name} off map ${u.q},${u.r}`); continue; }
      if (occ.get(h.i) !== u) bad(`${tag}: occ mismatch at ${h.q},${h.r} for ${u.name} (has ${occ.get(h.i) && occ.get(h.i).name})`);
      if (seen.has(h.i)) bad(`${tag}: two units on ${h.q},${h.r}: ${u.name} + ${seen.get(h.i).name}`); seen.set(h.i, u);
      for (const k of ['hp', 'maxhp', 'mor', 'atk', 'def']) if (!Number.isFinite(u[k])) bad(`${tag}: ${u.name}.${k}=${u[k]}`);
      if (u.hp > u.maxhp + 0.01) bad(`${tag}: ${u.name} hp ${u.hp}>${u.maxhp}`);
      if (u.fat != null && (!Number.isFinite(u.fat) || u.fat < 0 || u.fat > 100)) bad(`${tag}: ${u.name} fat ${u.fat}`);
      if (TER[h.t].c >= 99 && h.t !== 'gate' && h.t !== 'wall') bad(`${tag}: ${u.name} on impassable ${h.t}`);
    }
    for (const [i, u] of occ) if (!alive(u)) bad(`${tag}: dead ${u.name} still in occ at ${i}`);
    if (GS.cp < 0 || !Number.isFinite(GS.cp)) bad(`${tag}: cp ${GS.cp}`);
    if (GS.war) { for (const s of ['A', 'B']) if (!Number.isFinite(GS.war.gold[s])) bad(`${tag}: gold ${s} ${GS.war.gold[s]}`); for (const t of GS.war.towns) { if (!['A', 'B', 'N'].includes(t.side)) bad(`${tag}: town ${t.name} side ${t.side}`); if (t.siege && !(t.siege.left > 0)) bad(`${tag}: siege left ${t.siege.left} at ${t.name}`); } }
    const S = supStore(); for (const k in S) if (!(S[k] >= 0)) bad(`${tag}: supply ${k}=${S[k]}`);
    if (!Number.isFinite(GS.mom) || GS.mom < 0) bad(`${tag}: mom ${GS.mom}`);
  };
  const counts = {};
  const did = k => counts[k] = (counts[k] || 0) + 1;
  if (MODE.kind === 'story') {
    newCampaign(); CAMP.name = 'Menon'; $('title').classList.remove('on'); CAMP.ch = MODE.ch; CAMP.unlocked.push('companion', 'prodromoi', 'lithobolos', 'elephantM', 'elymian'); CAMP.talents = 3000;
    for (const k of ['companion', 'lithobolos', 'prodromoi', 'elephantM', 'elymian']) { const d = UT[k]; CAMP.roster.push({ uid: 'f' + k, t: k, lvl: 2 + MODE.ch, xp: 0, hp: d.hp + MODE.ch * 8, atk: d.atk + MODE.ch, def: d.def + MODE.ch, kills: 0, dep: true }); }
    for (const r of CAMP.roster) { r.lvl = Math.max(r.lvl, 1 + MODE.ch); } CAMP.hero.lvl = 1 + MODE.ch * 2; CAMP.sup = { kit: 3, wine: 2, pitch: 2 };
    const slots = CHAPTERS[MODE.ch].slots; CAMP.roster.forEach((r, i) => r.dep = i < slots);
    runChapter(MODE.ch);
  } else { startWar(MODE.foe || 'car', MODE.size || 's', MODE.pfac || 'mac'); }
  { const t0 = performance.now(); while (!(GS.battle && GS.phase === 'player' && !GS.busy) && performance.now() - t0 < 30000) await realSleep(50); }
  if (MODE.tank) { const h = heroOf('A'); if (h) { h.maxhp = h.hp = 5000; h.def += 30; } }
  check('start');
  // a duel waits for the player to choose a stance; choose one at random, as a player would
  let duelWatch = true;
  (async () => { while (duelWatch) { await realSleep(40); const el = $('duel'); if (el.style.display !== 'flex') continue; const bs = [...el.querySelectorAll('[data-s]')].filter(b => b.onclick); if (bs.length) { bs[Math.floor(Math.random() * bs.length)].click(); did('duel round'); } } })();
  for (let step = 0; step < MODE.steps && !GS.over; step++) {
    if (GS.phase !== 'player' || GS.busy) { await settle(); if (GS.over) break; continue; }
    const r = rnd(); let tag = '';
    try {
      const mine = sideUnits('A').filter(u => canOrder(u) && !u.ally);
      if (r < 0.06 || !mine.length) { tag = 'end'; GS.auto = true; await endPlayerTurn(); await settle(60000); }
      else if (r < 0.085 && typeof PACE !== 'undefined') { // end the turn and press Hurry while the enemy moves, as a player would (button or Space)
        tag = 'end+hurry'; GS.auto = true; const go = endPlayerTurn(); const t0 = performance.now();
        while (GS.phase !== 'enemy' && GS.phase !== 'drill' && !GS.over && performance.now() - t0 < 20000) await realSleep(10);
        GS.auto = false; uiDirty = true; await realSleep(40);
        const space = rnd() >= 0.5, talking = !!DLG || $('modal').style.display === 'flex' || $('duel').style.display === 'flex'; // Space advances talk instead, by design
        const pre = PACE.on; // Hurry sticks for the battle, so it may already be on; then the button turns it off and Space leaves it on
        const moving = canHurry(); // at test speed the enemy turn can finish inside the pause above; then the tap ends the next turn, as it should
        if (space) dispatchEvent(new KeyboardEvent('keydown', { key: ' ' })); else $('endT').click();
        if (!moving) { /* nothing to judge */ }
        else if (pre && !space) { if ((GS.phase === 'enemy' || GS.phase === 'drill') && !GS.over && PACE.on) bad(`Hurrying did not go back to normal speed (button "${$('endT').textContent}")`); }
        else if ((GS.phase === 'enemy' || GS.phase === 'drill') && !GS.over && !PACE.on && !(space && talking)) bad(`Hurry did not switch on (${space ? 'Space' : 'button'}, talking ${talking}, button "${$('endT').textContent}" disabled ${$('endT').disabled})`);
        while ((GS.busy || GS.phase === 'enemy' || GS.phase === 'drill') && !GS.over && performance.now() - t0 < 60000) { await realSleep(25); if ($('modal').style.display === 'flex') $('modalIn').querySelector('.mbtn').click(); else if ($('dlg').style.display === 'flex') $('dlg').click(); }
        GS.auto = true; let done = false; go.then(() => done = true, () => done = true); // a message left open while we watched gets the tap a player would give it
        while (!done && !GS.over && performance.now() - t0 < 90000) { await realSleep(25); if ($('modal').style.display === 'flex') $('modalIn').querySelector('.mbtn').click(); else if ($('dlg').style.display === 'flex') $('dlg').click(); }
        if (!done && !GS.over) bad('turn never finished after Hurry: phase ' + GS.phase + ', busy ' + GS.busy + ', modal ' + $('modal').style.display + ' ' + ($('modalIn').textContent || '').slice(0, 80));
        await settle(60000); if (PACE.on) bad('Hurry still on in the player turn');
      }
      else if (r < 0.115) { tag = 'toggles'; toggleChron(); toggleIntent(); toggleDanger(); toggleChron(false); computeIntent(true); renderCard(); renderActs(); }
      else {
        const u = pk(mine); selectUnit(u); tag = 'sel';
        const p = rnd();
        if (p < 0.35) { // move somewhere, maybe act after
          const hs = [...UI.range.values()].map(v => v.h).filter(h => !unitAt(h)); if (hs.length) { tag = 'move'; await commitMove(u, pk(hs)); await settle(); }
          if (GS.sel === u && !u.acted && rnd() < 0.6) { renderActs(); const btns = [...document.querySelectorAll('#actRow [data-a]')].filter(b => !b.disabled).map(b => b.dataset.a).filter(k => k !== 'skills' && k !== 'town'); if (btns.length) { const k = pk(btns); tag = 'act:' + k.split(':')[0]; await doAct(k); await settle(); if (UI.mode === 'target' && GS.sel) { const ts = targetsFrom(GS.sel, hexOf(GS.sel)); if (ts.length) { planAttack(GS.sel, pk(ts)); if (UI.plan) { tag += '+fire'; $('fcGo').click(); await settle(); } } else deselect(); } } }
        } else if (p < 0.75) { // attack from wherever the planner likes
          const ts = GS.units.filter(o => alive(o) && o.side !== 'A' && UI.atkSet && UI.atkSet.has(hexOf(o).i)); if (ts.length) { tag = 'attack'; const opts = [null, { rush: true }, { wedge: true }, { volley: true }, { trample: true }, { fire: true }][Math.floor(rnd() * 6)]; UI.opts = opts && u.d.ab === Object.keys(opts)[0] && !u.cd[u.d.ab] ? opts : null; planAttack(u, pk(ts)); if (UI.plan) { $('fcGo').click(); await settle(); } else deselect(); }
        } else { // whatever buttons the bar offers, straight away
          renderActs(); const btns = [...document.querySelectorAll('#actRow [data-a]')].filter(b => !b.disabled).map(b => b.dataset.a).filter(k => k !== 'skills' && k !== 'town');
          if (btns.length) { const k = pk(btns); tag = 'act:' + k.split(':')[0]; await doAct(k); await settle(); if (UI.mode === 'target' && GS.sel) { const ts = targetsFrom(GS.sel, hexOf(GS.sel)); if (ts.length) { planAttack(GS.sel, pk(ts)); if (UI.plan) { $('fcGo').click(); await settle(); } } else deselect(); } }
        }
      }
      if (GS.war && rnd() < 0.08 && GS.phase === 'player' && !GS.busy) { // the economy
        const W = GS.war, mineT = W.towns.filter(t => t.side === 'A'); if (mineT.length) { const t = pk(mineT), b = W.bld[t.i]; const k = pk(Object.keys(BLD).filter(k => bldAllowed(k, W.pfac, t))); const lv = b[k] || 0; if (lv < bldMax(k, b)) { const c = bldCost(k, lv + 1, W.pfac); if (W.gold.A >= c) { W.gold.A -= c; b[k] = lv + 1; did('build'); } } const rec = warCanRecruit(W.pfac, b); if (rec.length) { warRecruit('A', t, pk(rec)[0]); did('recruit'); } }
      }
    } catch (e) { bad(`exception in ${tag}: ${e && e.stack ? e.stack.split('\n').slice(0, 3).join(' | ') : e}`); }
    did(tag || 'none'); check(tag);
  }
  duelWatch = false;
  return JSON.stringify({ mode: MODE, turn: GS.turn, over: GS.over, units: sideUnits('A').length + '/' + sideUnits('B').length, counts, errs });
})()
