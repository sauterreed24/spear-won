// ===== test-only playtest bot =====
const BOT = { results: [], log: [], duels: true, done: false, busy: false, smart: 0.85 };
const realSleep = ms => new Promise(r => setTimeout(r, ms));
const _obe = onBattleEnd;
onBattleEnd = async (win, text) => {
  const hero = GS.units.find(u => u.hero && u.side === 'A');
  BOT.results.push({ ch: GS.battle && GS.battle.ch ? GS.battle.ch.n : '?', key: CAMP && CAMP.flags.eryxPath, win, turns: GS.turn, lost: GS.lost || 0, slain: GS.slain || 0, heroLv: hero ? hero.lvl : null, heroHp: hero ? Math.round(hero.hp) + '/' + hero.maxhp : 'dead', army: sideUnits('A').length, text, diff: GS.diff, duels: BOT.duelLog.splice(0) });
  return _obe(win, text);
};
BOT.duelLog = [];
async function botDuel(h, b) {
  const p = startDuel(h, b); const el = $('duel'); const B = BOSS[b.boss]; const beats = { strike: 'feint', feint: 'guard', guard: 'strike' };
  const hp0 = b.hp, hh0 = h.hp;
  for (let i = 0; i < 400; i++) {
    await realSleep(25); if (el.style.display !== 'flex') { if (i > 40) break; continue; }
    const btns = [...el.querySelectorAll('[data-s]')]; if (!btns[0] || !btns[0].onclick) continue;
    const tell = $('duTell').textContent; const shown = Object.keys(B.tells).find(k => B.tells[k] === tell) || 'strike';
    const pickS = Math.random() < BOT.smart ? Object.keys(beats).find(k => beats[k] === shown) : pick(Object.keys(beats));
    btns.find(x => x.dataset.s === pickS).onclick();
  }
  await p; BOT.duelLog.push(`${b.name}: -${Math.round(hp0 - b.hp)} boss, -${Math.round(hh0 - h.hp)} hero`);
}
function threatMap(h) {
  const M = new Map();
  for (const o of GS.units) { if (!alive(o) || o.side === 'A' || o.routed) continue; const rg = moveRange(o); const seen = new Set();
    for (const [, v] of rg) { const [mn, mx] = rangeOf(o, v.h); for (const x of MAP.hex) { const d = hdist(v.h, x); if (d >= mn && d <= mx && !seen.has(x.i)) { seen.add(x.i); } } }
    const dmg = calc(o, h, null, o.rng[1] > 1, false).dmg * (o.boss ? 1.3 : 1); for (const i of seen) M.set(i, (M.get(i) || 0) + dmg); }
  return M;
}
async function botHero(h) {
  if (h.hp < h.maxhp * 0.45 && supStore().kit > 0 && !h.acted) { GS.sel = h; await useSup(h, 'kit'); if (h.acted) return; }
  const foes = GS.units.filter(o => alive(o) && o.side !== 'A'), TM = threatMap(h), risk = x => TM.get(x.i) || 0, safe = (x, extra = 0) => h.hp - extra - risk(x) > h.maxhp * 0.3;
  const B = foes.find(o => o.boss);
  if (B && BOT.duels && !GS.duelUsed[B.id + ':' + (B.ph || 0)] && h.hp > h.maxhp * 0.7) { const rg0 = moveRange(h); const spot = neighbors(hexOf(B)).find(n => rg0.has(n.i) && safe(n, 35)); if (spot) { await moveUnit(h, spot, rg0); await botDuel(h, B); return; } }
  const rg = moveRange(h); let best = null, bs = 5;
  for (const [, v] of rg) { if (!safe(v.h)) continue; for (const t of targetsFrom(h, v.h, foes)) { const f = forecast(h, t, v.h); if (!safe(v.h, f.c ? f.c.dmg : 0)) continue; const s = f.a.dmg + (f.dHp <= 0 ? 60 : 0) - (f.c ? f.c.dmg : 0) + (t.boss ? 10 : 0) - risk(v.h) * 0.2; if (s > bs) { bs = s; best = { h: v.h, t }; } } }
  if (best) { if (best.h !== hexOf(h)) await moveUnit(h, best.h, rg); await doAttack(h, best.t); h.acted = true; await afterAction(); return; }
  const front = sideUnits('A').filter(o => o !== h); let goal = null, gd = 1e9; for (const o of front) { const d = nearestDist(hexOf(o), foes); if (d < gd) { gd = d; goal = o; } } if (!front.length) { for (const f of foes) { const d = hdist(h, f); if (d < gd) { gd = d; goal = f; } } }
  let bh = hexOf(h), bd = 1e9; for (const [, v] of rg) { const d = (goal ? Math.abs(hdist(v.h, goal) - 1.5) : 0) + risk(v.h) / 12 - terrDef(v.h, h) * 2 - (TER[v.h.t].heal && h.hp < h.maxhp * 0.7 ? 3 : 0); if (d < bd) { bd = d; bh = v.h; } }
  if (bh !== hexOf(h)) await moveUnit(h, bh, rg); h.acted = true; await afterAction();
}
function nearbyThreat(hx, me) { let s = 0; for (const o of GS.units) if (alive(o) && o.side !== me.side && hdist(o, hx) <= 2) s += o.atk * (o.boss ? 1.5 : 1); return s * 0.4; }
async function botTurn() {
  const hero = heroOf('A');
  for (const u of sideUnits('A')) if (!u.hero && u.order === 'follow' && u.name !== 'Temple Guard') u.order = 'advance';
  if (hero && hasSkill('c2') && GS.mom >= 2 && sideUnits('B').some(o => hdist(o, hero) <= 4)) await doAct('sk:c2');
  const list = sideUnits('A').filter(canOrder).sort((a, b) => (a.hero ? 1 : 0) - (b.hero ? 1 : 0) || ((a.cls === 'missile' || a.cls === 'siege' || a.cls === 'skirm') ? -1 : 1));
  for (const u of list) {
    if (GS.over || !alive(u) || u.acted) continue;
    if (u.hero) { await botHero(u); continue; }
    if (u.hp < u.maxhp * 0.35 && supStore().kit > 1 && GS.cp >= cost(u) && u.lvl >= 5) { GS.sel = u; await useSup(u, 'kit'); continue; }
    const rg = moveRange(u); let can = false; for (const [, v] of rg) if (targetsFrom(u, v.h).length || ((u.cls === 'siege' || u.d.struct) && structTargets(u, v.h).length)) { can = true; break; }
    if (!can && u.cls === 'siege' && GS.cp >= cost(u)) { pay(u); await aiUnit(u, 'advance'); await afterAction(); continue; }
    if (!can) continue; if (GS.cp < cost(u)) continue;
    pay(u); await aiUnit(u, 'advance'); await afterAction();
  }
}
function botCamp() {
  const H = CAMP.hero, pri = ['c1', 'v1', 'c2', 'c4', 'v2', 's1', 'c3', 's2', 'v3', 'v4', 'c5', 's3', 'v5', 's4', 's5'];
  while (H.sp > 0) { const k = pri.find(k => !H.skills.includes(k) && SKILLS[k].req.every(q => H.skills.includes(q))); if (!k) break; H.skills.push(k); H.sp--; }
  for (const r of CAMP.roster) { const d = UT[r.t]; if (d.promo && r.lvl >= 5) { const p = d.promo[0], b = UT[p]; r.hp += b.hp - d.hp; r.atk += b.atk - d.atk; r.def += b.def - d.def; r.t = p; } }
  const slots = CHAPTERS[Math.min(CAMP.ch, 3)].slots, want = ['companion', 'hypaspist', 'archer', 'phalanx', 'elymian', 'prodromoi', 'agrianian'];
  for (let g = 0; g < 6; g++) { if (CAMP.roster.length >= slots) break; const k = want.find(k => CAMP.unlocked.includes(k) && UT[k].cost <= CAMP.talents); if (!k) break; const d = UT[k]; CAMP.talents -= d.cost; CAMP.roster.push({ uid: 'b' + Math.random(), t: k, lvl: 1, xp: 0, hp: d.hp, atk: d.atk, def: d.def, kills: 0, dep: true }); }
  CAMP.roster.sort((a, b) => b.lvl - a.lvl); CAMP.roster.forEach((r, i) => r.dep = i < slots);
  const S = supStore(); for (const k of ['kit', 'kit', 'wine', 'kit', 'pitch', 'kit']) { if (supCount() >= SUP_MAX || CAMP.talents < SUP[k].cost + 100) break; CAMP.talents -= SUP[k].cost; S[k] = (S[k] || 0) + 1; }
}
async function botCampaign(diff, pickFn, maxTries = 3) {
  GS.auto = true; GS.autoModal = 0; GS.autoLog = []; GS.autoPick = pickFn; GS.diff = diff; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true; BOT.results = []; BOT.done = false;
  newCampaign(); CAMP.name = 'Menon'; $('title').classList.remove('on');
  let lastCh = -1, tries = 0, t0 = performance.now();
  while (performance.now() - t0 < (BOT.cap || 15 * 60e3)) {
    await realSleep(20);
    if (GS.battle && GS.phase === 'player' && !GS.busy && !GS.over) {
      if (GS.turn > (BOT.maxTurn || 30)) { BOT.results.push({ ch: GS.battle.ch.n, stall: true, turns: GS.turn, units: GS.units.filter(alive).map(u => u.side + ':' + u.name + '@' + hexOf(u).col + ',' + hexOf(u).row + ' ' + Math.round(u.hp) + (u.routed ? 'R' : '') + ' o=' + u.order) }); GS.over = true; GS.battle = null; break; }
      await botTurn(); if (!GS.over && GS.phase === 'player') await endPlayerTurn(); continue;
    }
    if (!GS.battle && !GS.over || (!GS.battle && $('scr').classList.contains('on'))) {
      if (CAMP.ch >= CHAPTERS.length) break;
      if (CAMP.ch === lastCh) { tries++; if (tries >= maxTries) break; } else { tries = 0; lastCh = CAMP.ch; }
      botCamp(); GS.over = false; runChapter(CAMP.ch); await realSleep(200);
    }
  }
  return { results: BOT.results, camp: { ch: CAMP.ch, lvl: CAMP.hero.lvl, skills: CAMP.hero.skills, talents: CAMP.talents, roster: CAMP.roster.map(r => r.t + ':' + r.lvl), flags: CAMP.flags, log: CAMP.log }, secs: Math.round((performance.now() - t0) / 1000) };
}
BOT.trace = [];
const _ad = applyDamage;
applyDamage = (d, dmg, src, flank) => { if (BOT.tracing) BOT.trace.push(`T${GS.turn}${GS.phase[0]} ${src ? src.name + '(' + src.side + src.lvl + ')' : 'fire'} -> ${d.name}(${d.side}) ${dmg} [${Math.round(d.hp)}/${d.maxhp}]${flank ? ' flank' + flank : ''}`); return _ad(d, dmg, src, flank); };
function botWarEconomy() {
  const W = GS.war, fac = W.pfac;
  // spend skill points on statecraft and valor
  for (const k of ['t1', 'v1', 't3', 'c1', 't2', 't4', 'v2', 'c2', 't5']) if (GS.sp > 0 && !GS.skills.includes(k) && SKILLS[k].req.every(q => GS.skills.includes(q))) { GS.skills.push(k); GS.sp--; }
  for (const t of W.towns.filter(t => t.side === 'A')) {
    const b = W.bld[t.i];
    const plan = [['market', 1], ['barracks', 2], ['hall', 2], ['stables', 1], ['market', 2], ['hall', 3], ['barracks', 3], ['stables', 2], ['gymnasion', 1], ['walls', 1]];
    for (const [k, lv] of plan) { if (!bldAllowed(k, fac, t)) continue; if ((b[k] || 0) < lv) { if ((b[k] || 0) >= bldMax(k, b)) continue; const c = bldCost(k, (b[k] || 0) + 1, fac); if (W.gold.A >= c + 120) { W.gold.A -= c; b[k] = (b[k] || 0) + 1; if (k === 'hall') makeStruct(t); } break; } }
    // recruit like a sensible player: the best company it can afford, keeping the army mixed, with no more than a third of the army light or missile troops
    const light = k => ['skirm', 'missile'].includes(UT[k].cls), opts = warCanRecruit(fac, b).map(x => x[0]).filter(k => UT[k].cls !== 'siege');
    for (let made = 0; made < 2; made++) {
      if (sideUnits('A').length >= 16 || netIncome('A') < -10) break; const army = sideUnits('A').filter(u => !u.hero), nl = army.filter(u => light(u.t)).length;
      const ok = opts.filter(k => W.gold.A >= unitCost(k, fac, b) + 60 && (!light(k) || nl < (army.length + 1) / 3));
      const val = k => unitCost(k, fac, b) * Math.max(0.3, 1 - 0.12 * army.filter(u => u.t === k).length); // a mixed army, as a player would raise
      const k = ok.sort((x, y) => val(y) - val(x))[0]; if (!k || !warRecruit('A', t, k)) break;
    }
  }
  { const h = heroOf('A'); if (h && !h.acted) { const t = envoyTowns(h)[0]; if (t && W.gold.A > envoyCost(t) + 150) { W.gold.A -= 0; BOT.env = (BOT.env || 0) + 1; sendEnvoys(h, t); } } }
  const h = heroOf('A'); if (h && !h.acted && canFoundAt(hexOf(h)) && W.gold.A > foundCost('A') + 400 && W.founded < 2) { if (foundCity('A', hexOf(h))) BOT.founded = (BOT.founded || 0) + 1; }
}
{ const _we = warEnd; warEnd = async function (win) { BOT.why = GS.war && GS.war.why; return _we(win); }; }
async function botWar(foe, size, diff, pfac) {
  GS.auto = true; GS.autoModal = 0; GS.autoLog = []; GS.diff = diff; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true; BOT.results = [];
  startWar(foe, size, pfac || 'mac'); await realSleep(1500); const t0 = performance.now(); const hist = [];
  while (performance.now() - t0 < (BOT.cap || 300000)) {
    await realSleep(20); if (!GS.war) break;
    if (GS.phase === 'player' && !GS.busy && !GS.over) {
      if (GS.turn > (BOT.maxTurn || 60)) break;
      botWarEconomy();
      const W = GS.war; for (const u of sideUnits('A')) { if (u.hero) continue; u.order = u.cls === 'missile' ? 'skirmish' : 'advance'; const massed = sideUnits('A').length >= 7 || GS.turn < 5; let bt = null, bd = 1e9; for (const t of W.towns) if (t.side !== 'A' && (massed || t.side === 'N')) { const d = hdist(u, t) + (t.cap ? 2 : 0); if (d < bd) { bd = d; bt = t; } } u.goal = bt; if (!bt) u.order = 'hold'; }
      for (const u of sideUnits('A')) { const h = hexOf(u); if (h.t === 'town' && h.siege && h.siege.side === 'A') { u.order = 'hold'; u.goal = null; } }
      hist.push(`sieges ${W.towns.filter(t => t.siege).map(t => t.name + ':' + t.siege.side + t.siege.left).join(',')} unrest ${W.towns.filter(t => t.unrest).length} oos ${sideUnits('A').filter(u => u.oos).length} env ${BOT.env || 0} fav ${W.towns.filter(t => t.fav).map(t => t.name + ':' + t.fav.A + '/' + t.fav.B).join(',')} joinedLog ${W.log.filter(l => /treaty|revolt/.test(l)).join('; ')}`);
      hist.push(`T${GS.turn} g${Math.round(W.gold.A)}/${Math.round(W.gold.B)} net ${netIncome('A')}/${netIncome('B')} towns ${W.towns.filter(t => t.side === 'A').length}/${W.towns.filter(t => t.side === 'B').length} units ${sideUnits('A').length}/${sideUnits('B').length} hero ${heroOf('A') ? heroOf('A').lvl : 'down'}`);
      await botTurn(); if (!GS.over && GS.phase === 'player') await endPlayerTurn();
    }
  }
  return { results: BOT.results, why: BOT.why, hist: hist.filter((x, i) => i % 3 === 0 || i === hist.length - 1), turn: GS.turn, secs: Math.round((performance.now() - t0) / 1000) };
}
async function adv(sec, step = 1 / 30) { PAUSED = true; const n = Math.ceil(sec / step); for (let i = 0; i < n; i++) { tick(step, false); await realSleep(0); } tick(0.0001, true); return GS.phase; }
async function until(fn, max = 30) { PAUSED = true; for (let i = 0; i < max * 30 && !fn(); i++) { tick(1 / 30, false); await realSleep(0); } tick(0.0001, true); return !!fn(); }
