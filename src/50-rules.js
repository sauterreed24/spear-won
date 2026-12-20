// ===== rules: units, movement, combat, morale, xp, AI, turns =====
const GS = { diff: 1, units: [], turn: 1, turnSide: 'A', phase: 'idle', sel: null, cp: 0, cpMax: 3, mom: 0, quick: false, cineMode: 'big', follow: true, battle: null, mode: 'story', over: false, busy: false, war: null };
let nextUid = 1;
const occ = new Map();
const hexOf = u => hexAt(u.q, u.r);
const unitAt = h => h ? occ.get(h.i) : null;
const enemies = (a, b) => a.side !== b.side;
const alive = u => u.hp > 0 && !u.gone;
const sideUnits = s => GS.units.filter(u => u.side === s && alive(u));
const RULES = { line: 1, los: 1 };
function heroOf(side) { return GS.units.find(u => u.side === side && u.hero && alive(u)); }
function heroRank(lvl) { let r = RANKS[0]; for (const k of RANKS) if (lvl >= k.lvl) r = k; return r; }
function hasSkill(k) { return GS.skills && GS.skills.includes(k); }
function cmdRadius() { const h = heroOf('A'); if (!h) return 0; return heroRank(h.lvl).rad + (hasSkill('c1') ? 1 : 0); }
function cpMaxNow() { const h = heroOf('A'); if (!h) return 2; return heroRank(h.lvl).cp + (hasSkill('c4') ? 1 : 0); }
function inRadius(u) { const h = heroOf(u.side); if (!h) return false; return hdist(u, h) <= (u.side === 'A' ? cmdRadius() : 3); }
function mkUnit(t, side, q, r, o = {}) {
  const B = o.boss ? BOSS[o.boss] : null, d = UT[B ? B.base : t], rec = o.rec;
  const u = { id: nextUid++, t: B ? B.base : t, d, side, fac: o.fac || (B ? B.fac : d.f), name: o.name || (B ? B.n : d.n), title: B ? B.title : null, cls: d.cls, m: o.m || (B ? B.m : d.m), a: d.a, N: o.N || (B ? B.N : d.N), boss: o.boss || null, hero: !!o.hero, rec, lvl: rec ? rec.lvl : (o.lvl || 1), xp: rec ? rec.xp : 0, q, r, acted: false, mor: d.mor, morMax: d.mor, facing: o.facing ?? (side === 'A' ? 2 : 5), order: o.order || (rec && rec.order) || defOrder(d), cd: {}, kills: rec ? rec.kills || 0 : 0, tint: o.tint || null, guard: o.guard || 0, home: [q, r], ai: o.ai || null };
  if (rec) { u.maxhp = rec.hp; u.atk = rec.atk; u.def = rec.def; }
  else if (B) { u.maxhp = Math.round(B.hp * (0.6 + 0.4 * (GS.diff || 1))); u.atk = B.atk; u.def = B.def; }
  else { const L = u.lvl - 1; u.maxhp = Math.round(d.hp + L * (4 + d.gr[0] / 25)); u.atk = Math.round(d.atk + L * (0.6 + d.gr[1] / 100)); u.def = Math.round(d.def + L * (0.4 + d.gr[2] / 120)); }
  if (o.scale) { u.maxhp = Math.round(u.maxhp * o.scale); u.atk = Math.round(u.atk * (0.5 + o.scale / 2)); }
  u.hp = o.hp ? Math.min(o.hp, u.maxhp) : u.maxhp; u.mv = B ? B.mv : d.mv; u.rng = (B && B.r) || d.r;
  if (u.hero && side === 'A') { const rk = heroRank(u.lvl); if (rk.mounted && !(GS.war && GS.war.lead)) { u.m = 'heroM'; u.mv = 12; } if (hasSkill('v1')) u.def += 3; }
  u.mounted = !!FIGM[u.m] && FIGM[u.m].mounted;
  const h = hexAt(q, r); u.vx = h.x; u.vz = h.z; u.hy = h.y; u.vrot = DIRANG[u.facing];
  makeFigs(u); GS.units.push(u); occ.set(h.i, u); return u;
}
function placeUnit(u, h) { occ.delete(hexOf(u).i); u.q = h.q; u.r = h.r; occ.set(h.i, u); }
function removeUnit(u) { u.gone = true; const h = hexOf(u); if (h && occ.get(h.i) === u) occ.delete(h.i); }
// ---- movement ----
function stepCost(u, h) {
  let c = TER[h.t].c; if (h.t === 'gate' && h.gate && h.gate.hp <= 0) c = 2;
  if (c >= 99) return 99;
  if (u.d.forest && h.t === 'forest') c = 2;
  if (u.cls === 'chariot' && (h.t === 'forest' || h.t === 'hill' || h.t === 'marsh')) c = 99;
  if ((u.cls === 'ele' || u.cls === 'siege') && h.t === 'marsh') c = 99;
  if (h.fire > 0) c += 2;
  if (c > 1 && c < 99 && (h.t === 'forest' || h.t === 'hill') && hasTr(u, 'surefoot')) c -= 1;
  return c;
}
function inZOC(u, h) { if (u.cls === 'lcav') return false; for (const n of neighbors(h)) { const o = unitAt(n); if (o && enemies(o, u) && !o.routed) return true; } return false; }
function moveRange(u, mvOverride) {
  const start = hexOf(u), mv = (mvOverride ?? u.mv) + (u.side === 'A' && hasSkill('s1') && u.startInRad ? 2 : 0) + (u.mvBuff || 0) + (hasTr(u, 'scouts') ? 2 : 0);
  const best = new Map([[start.i, { c: 0, prev: null, h: start }]]), open = [start];
  while (open.length) {
    open.sort((a, b) => best.get(a.i).c - best.get(b.i).c); const cur = open.shift(), cc = best.get(cur.i).c;
    if (cur !== start && inZOC(u, cur)) continue;
    for (const n of neighbors(cur)) {
      if (n.edge) continue; const o = unitAt(n); if (o && enemies(o, u)) continue;
      const sc = stepCost(u, n); if (sc >= 99) continue; const nc = cc + sc; if (nc > mv) continue;
      const b = best.get(n.i); if (!b || nc < b.c) { best.set(n.i, { c: nc, prev: cur, h: n }); open.push(n); }
    }
  }
  for (const [k, v] of best) { const o = occ.get(k); if (o && o !== u) best.delete(k); }
  return best;
}
function pathTo(range, h) { const out = []; let cur = range.get(h.i); if (!cur) return null; let x = h; while (x) { out.unshift(x); const e = range.get(x.i); x = e ? e.prev : null; } return out; }
function rangeOf(u, fromHex) { const h = fromHex || hexOf(u); let mx = u.rng[1]; if (mx > 1 && TER[h.t].high) mx++; if (u.cls === 'siege' && u.side === 'A' && hasSkill('s3')) mx++; return [u.rng[0], mx]; }
function hexRound(q, r) { let x = q, z = r, y = -q - r; let rx = Math.round(x), ry = Math.round(y), rz = Math.round(z); const dx = Math.abs(rx - x), dy = Math.abs(ry - y), dz = Math.abs(rz - z); if (dx > dy && dx > dz) rx = -ry - rz; else if (dy <= dz) rz = -rx - ry; return hexAt(rx, rz); }
// woods screen missile fire: a shot longer than one hex cannot pass through a forest hex unless loosed from high ground
function losBlocked(a, b, u) { const n = hdist(a, b); if (!RULES.los || n <= 1 || (u && u.cls === 'siege') || TER[a.t].high) return false; for (let i = 1; i < n; i++) { const t = i / n, h = hexRound(a.q + (b.q - a.q) * t + 1e-6, a.r + (b.r - a.r) * t + 1e-6); if (h && h !== a && h !== b && h.t === 'forest') return true; } return false; }
function targetsFrom(u, h, list) { const [mn, mx] = rangeOf(u, h); return (list || GS.units).filter(o => alive(o) && enemies(o, u) && !(u.cls === 'siege' && u.movedNow && u.side) && hdist(h, o) >= mn && hdist(h, o) <= mx && !losBlocked(h, hexOf(o), u)); }
function structTargets(u, h) { const [mn, mx] = rangeOf(u, h); return MAP.hex.filter(g => g.t === 'gate' && g.gate && g.gate.hp > 0 && g.gate.side !== u.side && hdist(h, g) >= mn && hdist(h, g) <= mx); }
// ---- combat math ----
function dirDiff(a, b) { const d = Math.abs(a - b) % 6; return Math.min(d, 6 - d); }
function terrDef(h, u) { let t = TER[h.t].def; if (u.cls === 'chariot' || u.cls === 'ele') t = Math.min(t, 0.05); if (h.t === 'town' && GS.war && h.side === u.side && GS.war.bld[h.i]) t += 0.12 * (GS.war.bld[h.i].walls || 0); return t; }
function calc(a, d, aHex, ranged, counter) {
  aHex = aHex || hexOf(a); const dHex = hexOf(d), mods = []; let mult = 1;
  const tri = (TRI[a.cls] || {})[d.cls]; if (tri && tri !== 1) { mult *= tri; mods.push([tri > 1 ? CLS[a.cls] + ' beats ' + CLS[d.cls].toLowerCase() : 'Bad match-up', tri]); }
  if (ranged && wxMiss() < 1) { mult *= wxMiss(); mods.push([WXDEF[WX.k].n, wxMiss()]); }
  let flank = 0; const fd = dirDiff(dirTo(dHex, aHex), d.facing);
  if (!ranged && !counter) { if (fd === 2) { const k = d.d.front ? 1.45 : 1.25; mult *= k; mods.push(['Flank attack', k]); flank = 1; } else if (fd === 3) { const k = d.d.front ? 1.8 : 1.5; mult *= k; mods.push(['Attack from the rear', k]); flank = 2; } }
  if (a.d.charge && a.charged && !counter && !(d.d.front && fd <= 1)) { mult *= 1.3; mods.push(['Charge', 1.3]); }
  if (TER[aHex.t].high && !TER[dHex.t].high) { mult *= 1.1; mods.push(['High ground', 1.1]); }
  if (a.mor < 30) { mult *= 0.8; mods.push(['Wavering', 0.8]); }
  if (a.buffAtk) { mult *= a.buffAtk; mods.push(['Paean', a.buffAtk]); }
  if (a.ambush) { mult *= 1.3; mods.push(['Ambush', 1.3]); }
  if (a.rushNow) { mult *= 1.2; mods.push(['Shield rush', 1.2]); }
  if (a.wedgeNow && !counter) { mult *= 1.35; mods.push(['Wedge charge, no counter', 1.35]); }
  if (a.trampleNow && !counter) { mult *= 1.15; mods.push(['Trample', 1.15]); }
  if (a.side === 'A' && (a.cls === 'cav' || a.cls === 'lcav') && hasSkill('c5') && neighbors(dHex).some(n => { const o = unitAt(n); return o && o.side === 'A' && o !== a && ['heavy', 'spear', 'pike'].includes(o.cls); })) { mult *= 1.4; mods.push(['Hammer and anvil', 1.4]); }
  if (d.routed) { mult *= 1.5; mods.push(['Routed enemy', 1.5]); }
  mult *= depthAtk(a, d, aHex, dHex, ranged, counter, flank, mods);
  if (ranged && d.hero && d.side === 'A') { mult *= 0.75; mods.push(['Shield-bearers', 0.75]); }
  let def = d.def * (1 + terrDef(dHex, d)); if (terrDef(dHex, d)) mods.push([TER[dHex.t].n + ' cover', 1 / (1 + terrDef(dHex, d))]);
  if (d.d.front && fd <= 1 && !ranged && formedGround(dHex)) { def *= 1.3; mods.push(['Sarissa wall', 1 / 1.3]); }
  if (!ranged && !d.routed && RULES.line) { let sup = 0; for (const n of neighbors(dHex)) { const o = unitAt(n); if (o && o !== d && o.side === d.side && !o.routed) sup++; } if (sup) { const k = 1 + 0.06 * Math.min(2, sup); def *= k; mods.push([sup > 1 ? 'Shoulder to shoulder' : 'Supported', 1 / k]); } }
  if (d.braced && fd <= 1 && (d.cls !== 'pike' || formedGround(dHex))) { def *= 1.3; }
  def *= depthDef(d, a, dHex, ranged, mods);
  if (d.defBuff) def *= d.defBuff;
  if (a.hero && a.side === 'A' && hasSkill('v5')) def *= 0.5;
  const hf = 0.55 + 0.45 * a.hp / a.maxhp;
  let dmg = a.atk * 2.2 * hf * mult * 30 / (30 + def * 1.4);
  if (a.side === 'B') dmg *= (0.2 + 0.6 * (GS.diff || 1)) * (GS.mode === 'story' && CAMP && CAMP.ch === 0 ? 0.9 : 1); // the first battle teaches, so it bites a little less
  if (d.cls === 'siege' && a.cls !== 'siege') dmg *= 1.2;
  if (ranged && d.fac === 'rom' && typeof LEVY !== 'undefined' && LEVY.has(d.t)) { dmg *= 0.85; mods.push(['Scutum', 0.85]); }
  const crit = clamp(Math.round(4 + a.lvl * 1.5 + (a.hero ? 6 : 0) + (a.boss ? 4 : 0) + flank * 5), 0, 40);
  return { dmg: Math.max(1, Math.round(dmg)), crit, mods, flank };
}
function canCounter(d, a, aHex) { if (!alive(d) || d.routed || d.d.noCounter || a.wedgeNow) return false; const dist = hdist(aHex, hexOf(d)), [mn, mx] = rangeOf(d); return dist >= mn && dist <= mx; }
function forecast(a, d, aHex) {
  aHex = aHex || hexOf(a); const ranged = hdist(aHex, hexOf(d)) > 1;
  const f = calc(a, d, aHex, ranged); const dHp = Math.max(0, d.hp - f.dmg);
  let c = null; if (dHp > 0 && canCounter(d, a, aHex)) { const tmp = d.hp; d.hp = dHp; c = calc(d, a, hexOf(d), ranged, true); d.hp = tmp; }
  const first = d.side !== 'A' ? null : null;
  const vantage = (d.hero && d.side === 'A' && hasSkill('v2') && !ranged) || (d.braced && (a.cls === 'cav' || a.cls === 'lcav' || a.cls === 'chariot') && !ranged);
  if (vantage && canCounter(d, a, aHex)) c = calc(d, a, hexOf(d), ranged, true);
  const killP = killChance(f.dmg, f.crit, d.hp), dieP = c ? (1 - killP) * killChance(c.dmg, c.crit, a.hp) : 0;
  return { a: f, c, ranged, vantage, dHp, first, killP, dieP, lo: Math.round(f.dmg * 0.92), hi: Math.round(f.dmg * 1.08) };
}
// ---- damage, morale, death ----
function applyDamage(d, dmg, src, flank) {
  d.hp = Math.max(0, d.hp - dmg);
  d.mor -= (dmg * 0.45 + (flank === 1 ? 8 : flank === 2 ? 16 : 0) + (src && src.d.shock && !src.shocked ? 15 : 0)) * (hasTr(d, 'steady') ? 0.65 : 1);
  if (src && src.d.shock) src.shocked = true;
  if (d.hp <= 0) return die(d, src);
  if (d.mor <= 0 && !d.routed && !d.boss && !d.hero) { d.routed = true; d.mor = 0; floatTxt(d.vx, d.hy + 3.2, d.vz, 'ROUTED', 'rout'); chron(`${d.name} broke and ran`, d.side === 'A' ? 'bad' : 'good'); for (const n of neighbors(hexOf(d))) { const o = unitAt(n); if (o && o.side === d.side && !o.routed) o.mor -= 12; } }
  syncFigs(d);
}
function die(d, src) {
  syncFigs(d); removeUnit(d); fxBurst(d.vx, d.hy + 1, d.vz, 14, 0x9b8366, 'dust', 1.6);
  for (const o of GS.units) if (alive(o) && o.side === d.side && hdist(o, d) <= 2) o.mor -= 10;
  if (d.boss) { for (const o of GS.units) if (alive(o) && o.side === d.side) { o.mor -= 35; } bigBanner(d.name + ' has fallen', 'gold'); music('victoryStab'); }
  if (src && alive(src) && src.rec && !src.hero && d.boss && !src.rec.epi) { src.rec.epi = 'Bane of ' + BOSS[d.boss].n; src.rec.name = (src.rec.name || src.d.n) + ', ' + src.rec.epi; src.name = src.rec.name; floatTxt(src.vx, src.hy + 4.5, src.vz, src.rec.epi, 'crit'); }
  if (src && alive(src)) { src.kills = (src.kills || 0) + 1; if (src.rec && !src.hero && src.kills >= 6 && !src.rec.vet && !src.rec.epi) { src.rec.vet = 1; const e = pick(['the Unbroken', 'the Hammer', 'the Old Shields', 'the Grey Wolves', 'the Bronze Wall', 'the Hydaspes Men']); src.rec.name = (src.rec.name || src.d.n) + ', ' + e; src.name = src.rec.name; floatTxt(src.vx, src.hy + 4.5, src.vz, 'Now called ' + e, 'crit'); } gainXP(src, d.boss ? 100 : 30); src.mor = Math.min(src.morMax, src.mor + 10); if (src.side === 'A') { GS.mom = Math.min(6, GS.mom + 1); if (src.hero && hasSkill('v5')) for (const o of GS.units) if (alive(o) && o.side === 'A' && hdist(o, src) <= 2) o.mor = Math.min(o.morMax, o.mor + 20); } }
  if (d.side === 'A' && !d.hero) GS.lost = (GS.lost || 0) + 1; if (d.side === 'A' && d.rec && !d.hero) GS.lostOwn = (GS.lostOwn || 0) + 1; if (d.side === 'B') GS.slain = (GS.slain || 0) + 1;
  GS.battle && GS.battle.onDeath && GS.battle.onDeath(d);
  if (GS.war) warOnDeath(d);
}
function gainXP(u, n) {
  if (u.side === 'A' && !u.hero && hasSkill('t4') && !GS.war) n *= 1.15;
  if (u.side !== 'A' || u.lvl >= 15) return; u.xp += Math.round(n);
  while (u.xp >= 100 && u.lvl < 15) { u.xp -= 100; levelUp(u); }
}
function levelUp(u) {
  const g = u.d.gr || [50, 50, 40], R = Math.random, gains = { hp: 4 + (R() * 100 < g[0] ? 4 : 0), atk: (R() * 100 < g[1] ? 1 : 0) + (u.lvl % 2 ? 1 : 0), def: (R() * 100 < g[2] ? 1 : 0) + (u.lvl % 3 === 2 ? 1 : 0) };
  if (u.hero) { gains.hp += 3; gains.atk += 1; }
  u.lvl++; u.maxhp += gains.hp; u.hp += gains.hp; u.atk += gains.atk; u.def += gains.def; u.morMax = Math.min(110, u.morMax + 2);
  fxBurst(u.vx, u.hy + 0.5, u.vz, 40, 0xe9b93c, 'gold', 1.6); sfx('level');
  const promo = u.d.promo && u.lvl >= 5;
  QUEUE_LV.push({ u, gains, promo });
  if (u.hero) { GS.sp = (GS.sp || 0) + 1; const rk = heroRank(u.lvl), pr = heroRank(u.lvl - 1); if (rk !== pr) QUEUE_LV.push({ u, rank: rk }); }
}
const QUEUE_LV = [];
// ---- strike resolution (animated) ----
async function doAttack(a, d, opts = {}) {
  const aHex = hexOf(a), ranged = hdist(aHex, hexOf(d)) > 1; a.facing = dirTo(aHex, hexOf(d)); a.vrot = DIRANG[a.facing];
  // the defender turns to meet the attacker only once the attacker's blow has landed, so a flank or rear
  // attack gets the bonus the forecast promised (turning first used to cancel it)
  const dTurn = ranged ? null : dirTo(hexOf(d), aHex);
  const fc = forecast(a, d);
  if (opts.rush) a.rushNow = true; if (opts.wedge) a.wedgeNow = true; if (opts.trample) a.trampleNow = true;
  // The dice for the first blow (and, when it matters, the second) are thrown now, before the camera moves, so a
  // big moment (a kill, a critical, a blow by or on an enemy general) can have its scene. Each blow still uses one roll of each, as before.
  const vant = !!(fc.vantage && canCounter(d, a, aHex)), x1 = vant ? d : a, y1 = vant ? a : d;
  const dice = [{ v: rr(0.92, 1.08), c: Math.random() * 100 }], roll = (r, k) => { let dm = Math.round(r.dmg * dice[k].v); const cr = dice[k].c < r.crit; if (cr) dm = Math.round(dm * 1.6); return [dm, cr]; };
  const r1 = calc(x1, y1, hexOf(x1), ranged, vant), [dm1, cr1] = roll(r1, 0), gen = !!(a.boss || d.boss); let kill2 = false;
  if (!(cr1 || dm1 >= y1.hp || gen) && GS.cineMode !== 'full' && GS.cineMode !== 'off' && (vant || canCounter(d, a, aHex))) { // the reply could still lose a company
    dice.push({ v: rr(0.92, 1.08), c: Math.random() * 100 }); const hp0 = y1.hp; y1.hp = Math.max(0, hp0 - dm1);
    kill2 = roll(calc(y1, x1, hexOf(y1), ranged, !vant), 1)[0] >= x1.hp; y1.hp = hp0;
  }
  const big = cr1 || dm1 >= y1.hp || gen || kill2; CINE.why = dm1 >= y1.hp ? 'kill' : cr1 ? 'crit' : gen ? 'general' : kill2 ? 'reply kills' : '';
  const cine = await cineIn(a, d, big); await bossMeet(a, d);
  // a line from the company that strikes, on most scenes: before the blow, or after it when the blow is the news
  const bk = cine && !GS.auto && Math.random() < (dm1 >= y1.hp || kill2 ? 0.85 : 0.55) ? (cr1 || dm1 >= y1.hp ? 'post' : 'pre') : null;
  if (bk === 'pre') barkSay(x1, vant ? 'counter' : y1.boss || (y1.hero && y1.side === 'A') ? 'gen' : x1.hp < x1.maxhp * 0.4 ? 'hurt' : 'first');
  let blow = 0;
  const strikeOnce = async (x, y, isCounter) => {
    if (!alive(x) || !alive(y)) return;
    const r = calc(x, y, hexOf(x), ranged, isCounter), k = blow++, rt = y.routed; let dmg, crit;
    if (dice[k]) [dmg, crit] = roll(r, k); else { dmg = Math.round(r.dmg * rr(0.92, 1.08)); crit = Math.random() * 100 < r.crit; if (crit) dmg = Math.round(dmg * 1.6); }
    await animStrike(x, y, ranged, crit, dmg);
    if (x === a && !isCounter) { a.lastDmg = dmg; if (dTurn != null) d.facing = dTurn; } applyDamage(y, dmg, x, r.flank); gainXP(x, dmg * 0.45 * clamp(1 + (y.lvl - x.lvl) * 0.15, 0.5, 2) + (x.side === 'A' && y.boss ? 10 : 0));
    if (bk === 'post' && k === 0) barkSay(x, !alive(y) ? 'kill' : y.routed && !rt ? 'rout' : crit ? 'crit' : 'first');
    figHit(y, crit ? 1.4 : 1); floatTxt(y.vx, y.hy + (FIGM[y.m] ? FIGM[y.m].h : 2.5) + 0.5, y.vz, (crit ? 'CRIT ' : '') + '-' + dmg, crit ? 'crit' : y.side === 'A' ? 'hurtA' : 'hurt');
    // a blow to the side or back lands harder, and should feel it: a label, a deeper drum and a jolt of the camera
    if (r.flank) { floatTxt(y.vx, y.hy + (FIGM[y.m] ? FIGM[y.m].h : 2.5) + 1.7, y.vz, r.flank === 2 ? 'REAR' : 'FLANK', 'flank'); sfx(r.flank === 2 ? 'rear' : 'flank', y.vx, y.vz); CAM.shake = Math.max(CAM.shake || 0, r.flank === 2 ? 0.38 : 0.22); }
    if (crit) { POST.comp.uniforms.uFlash.value = 0.25; }
    if (!alive(y)) { floatTxt(y.vx, y.hy + 3.6, y.vz, 'DESTROYED', y.side === 'A' ? 'killA' : 'kill'); CAM.shake = Math.max(CAM.shake || 0, y.boss || y.hero ? 0.7 : 0.4); setSlow(0.3, y.boss ? 0.9 : 0.45); fxBurst(y.vx, y.hy + 0.4, y.vz, y.boss ? 30 : 18, 0x9b8a6c, 'dust', 2.2); if (x.side === 'A') cheer(x); }
    if (opts.fire && x === a) igniteHex(hexOf(y));
    await wait((crit ? 0.55 : 0.35) * (GS.phase === 'player' || PACE.classic ? 1 : 0.6));
  };
  if (vant) { await strikeOnce(d, a, true); await strikeOnce(a, d, false); }
  else { await strikeOnce(a, d, false); if (alive(d) && canCounter(d, a, aHex)) await strikeOnce(d, a, true); }
  if (dTurn != null && alive(d)) d.facing = dTurn; // facing the attacker afterwards, as before
  a.rushNow = false; a.wedgeNow = false; a.trampleNow = false; if (opts.rush) d.mor -= 10; if (opts.wedge) d.mor -= 15;
  // splash abilities: the javelin storm falls around the target, the elephant tramples everything beside it
  if ((opts.volley || opts.trample) && alive(a)) {
    const c0 = opts.volley ? hexOf(d) : hexOf(a), k = opts.volley ? 0.4 : 0.3, hit = neighbors(c0).map(unitAt).filter(o => o && alive(o) && o.side !== a.side && o !== d);
    if (opts.trample) { CAM.shake = Math.max(CAM.shake || 0, 0.5); sfx('gallop', a.vx, a.vz); fxBurst(a.vx, a.hy + 0.4, a.vz, 22, 0xa8936f, 'dust', 2.4); }
    for (const o of hit) { const dm = Math.max(4, Math.round((a.lastDmg || 10) * k)); applyDamage(o, dm, a); figHit(o); floatTxt(o.vx, o.hy + 3, o.vz, '-' + dm, o.side === 'A' ? 'hurtA' : 'hurt'); await wait(0.12); }
    if (hit.length) floatTxt(a.vx, a.hy + 4, a.vz, opts.volley ? 'Javelin storm' : 'Trample', 'warn');
  }
  if (a.d.charge) a.charged = false;
  if (a.boss && a.abilSet && a.abilSet.includes('scythe') && alive(a)) for (const n of neighbors(hexOf(a))) { const o = unitAt(n); if (o && o.side !== a.side && o !== d) { applyDamage(o, 9, a); figHit(o); floatTxt(o.vx, o.hy + 3, o.vz, '-9', 'hurt'); } }
  if (cine) { await wait(0.25); await barkHold(); await cineOut(); }
  checkBossPhases();
}
// How each kind of company strikes: contact time, end of the recovery, reach (in hex widths), weapon swing length,
// the knock it gives and how hard it lands (tier). Contact is where the blow, the sound and the hit-stop all meet.
const STK = {
  pike: { C: 0.52, D: 0.98, R: 0.27, dur: 0.55, kb: 0.55, tier: 0.7 }, heavy: { C: 0.5, D: 1.0, R: 0.3, dur: 0.72, kb: 0.45, tier: 0.8, bash: 1 },
  spear: { C: 0.5, D: 0.95, R: 0.3, dur: 0.55, kb: 0.42, tier: 0.6 }, foot: { C: 0.46, D: 0.85, R: 0.3, dur: 0.55, kb: 0.3, tier: 0.4 },
  cav: { C: 0.58, D: 1.35, R: 0.48, dur: 0.6, kb: 1.0, tier: 1.5 }, lcav: { C: 0.5, D: 1.2, R: 0.42, dur: 0.55, kb: 0.6, tier: 1 },
  ele: { C: 0.66, D: 1.35, R: 0.38, dur: 0.62, kb: 1.4, tier: 2 }, chariot: { C: 0.56, D: 1.25, R: 0.55, dur: 0.6, kb: 1.25, tier: 2 },
};
function strikeKind(x, ranged) {
  if (ranged) return x.cls === 'siege' ? 'siege' : x.cls === 'lcav' ? 'lcavR' : 'shoot';
  const c = x.cls; if (c === 'pike' || c === 'ele' || c === 'chariot' || c === 'lcav') return c;
  if (x.mounted) return 'cav'; if (c === 'heavy' || c === 'hero') return 'heavy'; if (c === 'spear') return 'spear'; return 'foot';
}
async function animStrike(x, y, ranged, crit, dmg = 10) {
  const vr = (a, b) => a + (b - a) * Math.random(), kind = strikeKind(x, ranged), S = STK[kind], frac = clamp(dmg / Math.max(1, y.maxhp), 0, 1), kill = dmg >= y.hp, gen = GS.gen, R = Math.random;
  const ang = Math.atan2(y.vx - x.vx, y.vz - x.vz), heavy = kind === 'cav' || kind === 'ele' || kind === 'chariot';
  // what the blow was, for the men it lands on: how they react (figHit) and which way the dead fall (killFigs)
  y._blow = { ang, tier: S ? S.tier : kind === 'siege' ? 1.2 : 0.4, frac, crit, kill };
  // the tell before a critical: a glint on the blade, a war cry, the world holds its breath
  if (crit) { sfx('crit', x.vx, x.vz); battleCry(x); fxBurst(x.vx, x.hy + 2.3, x.vz, 12, 0xfff0b0, 'gold', 0.7); POST.comp.uniforms.uFlash.value = Math.max(POST.comp.uniforms.uFlash.value, 0.12); setSlow(0.4, 0.3); await wait(0.22); }
  else if ((x.hero || x.boss) && R() < 0.2) battleCry(x);
  if (GS.gen !== gen) return;
  if (!ranged) {
    const C = S.C, dur = S.dur, P = HW * S.R;
    x.stk = { k: kind, t: 0, C, D: S.D, P, ang, ph: R() * TAU, W: 0 };
    sfx(heavy || kind === 'lcav' ? 'gallop' : 'charge', x.vx, x.vz);
    if (kind === 'ele') for (const f of x.figs) if (f.alive) f.cheer = 0.9; // trunk up
    if (CAM.cine) { const c0 = CAM.cine, d0 = c0.dist; tween(0.7, k => { c0.dist = d0 * (1 - 0.16 * Math.sin(Math.min(1, k * 1.4) * Math.PI / 2)); }); }
    // the blow is timed so it lands at contact: a shield bash lands at C and the blade a beat after; a plain blow lands at C
    const tA = Math.max(0, C - (S.bash ? 0.32 : IMPACT_AT) * dur);
    await wait(tA); if (GS.gen !== gen) return;
    figAttack(x, x.a, kind === 'pike' ? 0.06 : 0.1, dur, S.bash ? 1 : 0);
    await wait(C - tA); if (GS.gen !== gen) return;
    // contact
    const dx = y.vx - x.vx, dz = y.vz - x.vz, D = Math.hypot(dx, dz) || 1, px = -dz / D, pz = dx / D, cf = heavy ? 0.6 : 0.52, mx = lerp(x.vx, y.vx, cf), mz = lerp(x.vz, y.vz, cf);
    const crash = kind === 'ele' || kind === 'chariot';
    if (S.bash) { sfx('shield', y.vx, y.vz); sfx('thud', y.vx, y.vz); }
    else { sfx(crit ? 'critHit' : 'clash', y.vx, y.vz); if (R() < 0.65) sfx('shield', y.vx, y.vz); sfx('body', y.vx, y.vz); }
    if (heavy || kind === 'lcav') { sfx('thud', y.vx, y.vz); fxBurst(mx, GY(mx, mz) + 0.3, mz, crash ? 26 : 16, 0xa8936f, 'dust', crash ? 2.8 : 2.1); }
    else fxBurst(mx, GY(mx, mz) + 0.25, mz, kind === 'pike' ? 9 : 5, 0xa8936f, 'dust', 1.6);
    const nI = kind === 'pike' ? 4 : 3, wd = kind === 'pike' ? 1.1 : 0.9;
    for (let k = 0; k < nI; k++) { const o = (k - (nI - 1) / 2) * wd; impactFX(mx + px * o, GY(mx, mz) + (kind === 'pike' ? vr(1.2, 1.6) : vr(0.9, 1.45)), mz + pz * o, (crit ? 1 : 0.4 + frac) * (S.bash ? 0.6 : 1), dmg > 0 && !S.bash); }
    // weapon streaks on the leading men (none for pikes: the levelled shafts show the thrust themselves)
    const yaw = Math.atan2(dx, dz), sw = x.a === 1 || x.a === 6 ? 'swing' : 'thrust', trail = () => { for (const f of x.figs.filter(f => f.alive && !f.crew).sort((p, q) => p.rank - q.rank).slice(0, kind === 'pike' ? 0 : crit ? 6 : 3)) { const fx = f.x + (f.sx || 0), fz = f.z + (f.sz || 0); spawnTrail(fx + Math.sin(yaw) * 0.35, GY(fx, fz) + (FIGM[x.m] && FIGM[x.m].mounted ? 2.3 : kind === 'pike' ? 1.5 : 1.35), fz + Math.cos(yaw) * 0.35, yaw, sw === 'swing' ? vr(-0.8, 0.8) : 0, sw, crit ? 0xfff0a0 : 0xffe8cc); } };
    // hit-stop scaled by the blow: a chip barely catches, a heavy blow holds, a kill holds longest
    const hs = kill ? (heavy ? 0.2 : 0.17) : crit ? 0.16 : frac < 0.08 ? 0.03 : clamp(0.045 + frac * 0.3, 0.045, 0.12) + (heavy ? 0.03 : 0);
    hitStop(hs, kill ? null : crit ? [0.3, 0.5] : heavy ? [0.55, 0.25] : null);
    camKick(dx, dz, (crit ? 0.45 : 0.14) + (heavy ? 0.22 : 0) + (kill ? 0.1 : 0), crit ? 1 : heavy ? 0.6 : kill ? 0.4 : 0.2);
    if (crit || heavy) CAM.shake = Math.max(CAM.shake || 0, crit ? 0.55 : crash ? 0.45 : 0.32);
    knock(y, x.vx, x.vz, S.kb + (crit ? 0.45 : 0) + frac * 0.8);
    // a crash throws the nearest men off their feet
    const nT = kind === 'ele' ? 3 : kind === 'chariot' ? 2 : kind === 'cav' && (crit || frac > 0.18) ? 1 : 0;
    if (nT) { const near = y.figs.filter(f => f.alive && !f.crew && !f.lead).sort((p, q) => Math.hypot(p.x - x.vx, p.z - x.vz) - Math.hypot(q.x - x.vx, q.z - x.vz)).slice(0, nT); for (const f of near) { f.tt = 0.55; f.ta = 0.45 + R() * 0.45; f.kbx = (f.kbx || 0) + Math.sin(ang) * (1 + R()); f.kbz = (f.kbz || 0) + Math.cos(ang) * (1 + R()); } }
    if (S.bash) { // the shield first, the blade after it
      tween(0.18, () => {}).then(() => { if (GS.gen !== gen) return; sfx(crit ? 'critHit' : 'clash', y.vx, y.vz); sfx('body', y.vx, y.vz); for (let k = -1; k <= 1; k++) impactFX(mx + px * k * 0.9, GY(mx, mz) + vr(0.9, 1.45), mz + pz * k * 0.9, crit ? 1 : 0.4 + frac, dmg > 0); trail(); });
    } else trail();
    if (!S.bash) for (const f of y.figs) if (f.alive && f.rank < 0.34 && R() < 0.35) f.guard = 1; // some front men catch it on the shield
  } else {
    // a volley: shooters draw or whirl, loose one after another, and the missiles arc down among the defenders
    const pk = kind === 'siege' ? 'stone' : x.a === 2 ? 'arrow' : x.d.m === 'slinger' || x.m === 'slinger' ? 'sling' : 'jav';
    const shooters = x.figs.filter(f => f.alive && !f.crew), n = kind === 'siege' ? 1 : shooters.length;
    const dur = pk === 'arrow' ? 0.75 : pk === 'sling' ? 0.8 : pk === 'stone' ? 0.7 : 0.6, stag = pk === 'arrow' ? 0.055 : pk === 'stone' ? 0 : 0.07;
    const W = kind === 'lcavR' ? 0.42 : 0, rel = []; // horsemen ride in before they throw
    x.atkDur = dur;
    for (let i = 0; i < shooters.length; i++) { const f = shooters[i]; f.atOn = true; f.at = 0; f.sty = 0; f.delay = Math.max(0, W - 0.52 * dur) + i * stag + R() * 0.04; f.rel = f.delay + 0.52 * dur; rel.push(f); }
    if (kind === 'siege') { figAttack(x, x.a, 0.1, dur); for (const f of x.figs) f.rel = 0.42; }
    rel.sort((p, q) => p.rel - q.rel);
    const last = n ? (kind === 'siege' ? 0.42 : rel[n - 1].rel) : 0;
    x.stk = { k: kind === 'lcavR' ? 'lcavR' : 'shoot', sub: pk, t: 0, C: last, D: kind === 'lcavR' ? W + 0.95 : last + 0.6, P: HW * (kind === 'lcavR' ? 0.36 : 0), ang, ph: 0, W };
    const tf = y.figs.filter(f => f.alive && !f.crew); let done = 0, fired = 0, shields = false;
    const hitFig = t => { // each missile that lands: a man ducks behind his shield, flinches, or staggers
      if (!t.alive || GS.gen !== gen) return; const r = R();
      if (r < 0.4) { t.guard = 1; if (pk !== 'stone' && R() < 0.5) fxBurst(t.x, GY(t.x, t.z) + 1.3, t.z, 2, 0xffd28a, 'spark'); }
      else if (y.mounted || y.cls === 'ele' || y.cls === 'chariot') t.hit = Math.max(t.hit, 0.5);
      else { t.hk = r < 0.62 ? 1 : 0; t.hit = Math.max(t.hit, 0.5 + R() * 0.4); impactFX(t.x, GY(t.x, t.z) + 1.2, t.z, 0.15, true); }
    };
    await new Promise(res => {
      if (!n) return res();
      const fire = i => {
        const f = kind === 'siege' ? x.figs[0] : rel[i], t = tf.length ? tf[(i * 3 + (R() * 2 | 0)) % tf.length] : null, fx = f.x + (f.sx || 0), fz = f.z + (f.sz || 0);
        const tx = (t ? t.x : y.vx) + (R() - 0.5) * (pk === 'stone' ? 0.4 : 0.9), tz = (t ? t.z : y.vz) + (R() - 0.5) * (pk === 'stone' ? 0.4 : 0.9), up = x.mounted ? 2.5 : pk === 'stone' ? 2.4 : 1.6;
        if (i === 0) sfx(pk === 'arrow' ? 'bow' : 'throw', x.vx, x.vz); else if (R() < 0.3) sfx(pk === 'arrow' ? 'bow' : 'throw', x.vx, x.vz);
        const fl = (Math.hypot(tx - fx, tz - fz) / (pk === 'stone' ? 16 : pk === 'sling' ? 34 : 26) + (pk === 'sling' ? 0.15 : 0.25)) / SPEED;
        shoot(pk, [fx, GY(fx, fz) + up, fz], [tx, GY(tx, tz) + (t ? 0.9 : 0.6), tz], fl, () => {
          if (pk === 'stone') { fxBurst(tx, GY(tx, tz) + 0.5, tz, 12, 0xa08c70, 'dust', 1.4); sfx('thud', tx, tz); for (const o of tf) if (o.alive && Math.hypot(o.x - tx, o.z - tz) < 1.6) { o.tt = 0.5; o.ta = 0.4; } }
          else { if (R() < 0.5) fxBurst(tx, GY(tx, tz) + 0.15, tz, 1, 0xa8936f, 'dust', 0.3); if (pk === 'sling' && R() < 0.4) sfx('thud', tx, tz); }
          if (t) hitFig(t);
          if (++done >= n) res();
        });
      };
      // releases follow the game clock (and so hit-stop, Fast and Hurry); shields come up as the volley rises
      tween(last + 0.001, k => { const T = k * (last + 0.001); while (fired < n && (kind === 'siege' ? 0.42 : rel[fired].rel) <= T) fire(fired++); if (!shields && fired && T > (kind === 'siege' ? 0.42 : rel[0].rel) + 0.12) { shields = true; for (const o of tf) if (o.alive && R() < 0.6) o.guard = 1; } });
    });
  }
}
let SLOW = null;
// a slow-motion asked for during a hit-stop freeze waits until the freeze ends, so a kill still holds on the blow
function setSlow(k, dur) { if (SLOW && SLOW.k < 0.1 && SLOW.t > 0) { SLOWQ = [[k, dur]]; return; } SLOW = { k, t: dur }; }
// ---- structures, fire ----
async function attackGate(a, g) {
  a.facing = dirTo(hexOf(a), g); a.vrot = DIRANG[a.facing];
  const k = (a.d.struct || 0.6) * (a.side === 'A' && hasSkill('s3') ? 2 : 1); const dmg = Math.round(a.atk * 1.4 * k);
  if (hdist(hexOf(a), g) > 1) { figAttack(a, a.a, 0.1, 0.7); await wait(0.4); await new Promise(res => shoot(a.cls === 'siege' ? 'stone' : 'arrow', [a.vx, a.hy + 2, a.vz], [g.x, g.y + 1.5, g.z], 0.9 / SPEED, res)); }
  else { a.lungeA = Math.atan2(g.x - a.vx, g.z - a.vz); await tween(0.2, k2 => { a.lunge = HW * 0.3 * k2; }); figAttack(a, 0, 0.2, 0.5); await wait(0.3); tween(0.3, k2 => { a.lunge = HW * 0.3 * (1 - k2); }); }
  g.gate.hp -= dmg; fxBurst(g.x, g.y + 1.5, g.z, 16, 0xa08c70, 'dust', 1.5); sfx('thud', g.x, g.z); CAM.shake = 0.3;
  floatTxt(g.x, g.y + 4, g.z, g.gate.hp > 0 ? `Gate -${dmg} (${Math.max(0, g.gate.hp)} left)` : 'GATE BROKEN', g.gate.hp > 0 ? 'hurt' : 'big');
  if (g.gate.hp <= 0) { makeStruct(g); sfx('collapse'); GS.battle && GS.battle.onGate && GS.battle.onGate(g); }
  gainXP(a, 15); await wait(0.4);
}
function igniteHex(h) { if (!h || TER[h.t].water || h.t === 'sand' || h.t === 'mount') return; if (wxWet()) { floatTxt(h.x, h.y + 2, h.z, 'Too wet to burn', 'warn'); return; } h.fire = 3; floatTxt(h.x, h.y + 2, h.z, 'Fire!', 'warn'); }
function fireTick(side) {
  if (side !== 'A') return;
  for (const h of MAP.hex) if (h.fire > 0) { h.fire--; const u = unitAt(h); if (u) { applyDamage(u, 12, null); floatTxt(u.vx, u.hy + 3, u.vz, 'Burning -12', 'hurt'); } if (h.fire > 0) for (const n of neighbors(h)) if ((n.t === 'forest' || n.t === 'farm' || n.t === 'meadow') && !n.fire && Math.random() < 0.3) n.fire = 3; }
}
// ---- turn flow ----
async function beginBattle() {
  GS.gen = (GS.gen || 0) + 1; GS.phase = 'idle'; GS.busy = false; GS.sel = null; GS.turnSide = 'A'; QUEUE_LV.length = 0; BOSS_QUEUE.length = 0;
  occ.clear(); GS.units.length = 0; GS.turn = 1; GS.over = false; GS.lost = 0; GS.lostOwn = 0; GS.slain = 0; GS.mom = 1; GS.duelUsed = {};
}
async function startTurn(side) {
  const gen = GS.gen;
  GS.turnSide = side; const hero = heroOf(side), rad = side === 'A' ? cmdRadius() : 3;
  for (const u of sideUnits(side)) {
    u.acted = false; u.paid = null; u.movedNow = false; u.charged = false; u.braced = false; u.buffAtk = 0; u.mvBuff = 0; u.ambush = side === 'A' && hasSkill('s4') && hexOf(u).t === 'forest'; u.startInRad = hero && hdist(u, hero) <= rad;
    for (const k in u.cd) if (u.cd[k] > 0) u.cd[k]--;
    if (u.defBuffT > 0) { u.defBuffT--; if (!u.defBuffT) u.defBuff = 0; }
    u.mor = Math.min(u.morMax, u.mor + 8 + (u.startInRad && !u.hero ? 10 : 0));
    const h = hexOf(u), heal = (TER[h.t].heal || 0) * (!GS.war || h.side === side || !h.side ? 1 : 0) + (side === 'A' && hasSkill('s2') && u.startInRad ? 10 : 0);
    depthTurn(u);
    if (heal && u.hp < u.maxhp) { const v = Math.min(heal, u.maxhp - u.hp); u.hp += v; syncFigs(u); floatTxt(u.vx, u.hy + 3, u.vz, '+' + v, 'heal'); }
    if (u.routed && u.mor >= (hasTr(u, 'rally') ? 25 : 40)) { u.routed = false; floatTxt(u.vx, u.hy + 3, u.vz, 'Rallied', 'heal'); }
    if (u.boss && BOSS[u.boss].abil.includes('favor') && h.t === 'temple' && u.hp < u.maxhp) { const v = Math.min(15, u.maxhp - u.hp); u.hp += v; floatTxt(u.vx, u.hy + 3.5, u.vz, 'Aphrodite\u2019s favour +' + v, 'heal'); }
  }
  fireTick(side);
  if (GS.war) warTurnStart(side);
  if (side === 'A') {
    GS.cpMax = cpMaxNow(); GS.cp = GS.cpMax; GS.phase = 'player'; GS.sel = null;
    if (GS.battle && GS.battle.onTurn) await GS.battle.onTurn(GS.turn, 'A');
    if (GS.gen !== gen || checkEnd()) return;
    await turnBanner(`Turn ${GS.turn}`, 'Your orders'); if (GS.war) await warEvent(); routedFlee('A').then(() => {}); uiDirty = true; refreshFlags();
  } else {
    GS.phase = 'enemy'; GS.sel = null; refreshFlags(); uiDirty = true;
    if (GS.battle && GS.battle.onTurn) await GS.battle.onTurn(GS.turn, 'B');
    await turnBanner('Enemy phase', GS.battle ? GS.battle.enemyName || 'Carthage moves' : 'The enemy moves'); if (GS.gen !== gen) return;
    await runAI('B'); if (GS.gen !== gen || checkEnd()) return;
    GS.turn++; await startTurn('A');
  }
}
async function routedFlee(side) {
  for (const u of sideUnits(side).filter(u => u.routed)) {
    const rg = moveRange(u); let best = null, bs = -1e9; const foes = GS.units.filter(o => alive(o) && o.side !== side);
    for (const [, v] of rg) { let m = 99; for (const f of foes) m = Math.min(m, hdist(v.h, f)); if (m > bs) { bs = m; best = v.h; } }
    if (best && best !== hexOf(u)) { const p = pathTo(rg, best); placeUnit(u, best); await animMove(u, p); }
    u.acted = true;
  }
}
async function endPlayerTurn() {
  if (GS.phase !== 'player' || GS.busy) return; const gen = GS.gen; GS.busy = true; GS.sel = null; clearFlags(0); flagTex.needsUpdate = true;
  const pend = sideUnits('A').filter(u => !u.acted && !u.hero && !u.routed && u.paid == null); for (const u of sideUnits('A')) if (u.paid != null) u.acted = true;
  if (pend.length) { GS.phase = 'drill'; await turnBanner('Standing orders', `${pend.length} compan${pend.length > 1 ? 'ies' : 'y'} on standing orders`); for (const u of pend) { if (GS.over || GS.gen !== gen) break; if (!alive(u)) continue; await aiUnit(u, u.order); } }
  GS.mom = Math.min(6, GS.mom + GS.cp); GS.cp = 0;
  if (GS.gen !== gen) return; GS.busy = false; if (checkEnd()) return; await startTurn('B');
}
async function runAI(side) {
  const gen = GS.gen; await routedFlee(side);
  const list = sideUnits(side).filter(u => !u.routed).sort((a, b) => (a.boss ? 1 : 0) - (b.boss ? 1 : 0) || (a.cls === 'missile' || a.cls === 'siege' ? -1 : 1));
  for (const u of list) {
    if (GS.over || GS.gen !== gen) return; if (!alive(u)) continue;
    if (u.boss) await bossTurn(u);
    const beh = u.ai || (u.guard ? 'guard' : u.cls === 'missile' || u.cls === 'skirm' ? 'skirmish' : 'advance');
    await aiUnit(u, beh);
    if (u.boss && alive(u) && BOSS[u.boss].abil.includes('twice') && !GS.over) { u.acted = false; await aiUnit(u, 'advance', Math.floor(u.mv / 2)); }
    if (checkEnd()) return;
  }
}
// ---- the brain shared by enemy AI and standing orders ----
function aiPick(u, beh, mvOv) {
  const myHex = hexOf(u), siege = u.cls === 'siege', here = new Map([[myHex.i, { c: 0, prev: null, h: myHex }]]);
  const rg = beh === 'hold' || siege ? here : moveRange(u, mvOv);
  const hero = heroOf(u.side), foes = GS.units.filter(o => alive(o) && o.side !== u.side);
  if (!foes.length) return null;
  let nearest = 99; for (const f of foes) nearest = Math.min(nearest, hdist(myHex, f));
  if (beh === 'guard' && nearest > (u.guard || 4)) return null;
  let best = null, bs = -1e9;
  for (const [, v] of rg) {
    const h = v.h; if (beh === 'follow' && hero && hdist(h, hero) > cmdRadius() + 1 && h !== myHex) continue;
    let danger = 0; if (beh === 'skirmish' || u.cls === 'missile' || siege) { for (const f of foes) if (hdist(h, f) <= 1) danger += 40; if (!siege) danger += threatAt(u, h) * (u.side === 'A' ? 13 : u.boss || GS.turn > 14 || sideUnits(u.side).length <= 4 ? 0 : AI_TUNE.threatB); }
    const tdef = terrDef(h, u) * 25 + (groundOf(u, h).d - 1) * 40;
    for (const t of targetsFrom(u, h, foes)) {
      const fc = forecast(u, t, h);
      let s = fc.a.dmg * (t.boss ? (u.side === 'A' ? 1.15 : 0.7) : 1) + fc.killP * 70 + (t.hero ? (fc.ranged ? 6 : 14) : 0) + (t.cls === 'siege' || t.cls === 'missile' ? 8 : 0) - (fc.c ? fc.c.dmg * 0.8 : 0) + tdef - danger + fc.a.flank * 8 + (1 - t.hp / t.maxhp) * 12 + (fc.ranged ? 0 : neighbors(h).filter(n => { const o = unitAt(n); return o && o !== u && o.side === u.side; }).length * 3);;
      s += aiExtra(u, h, t, fc, beh, foes);
      if (u.hero && u.side === 'A' && u.hp < u.maxhp * 0.35) s -= 60;
      if (s > bs) { bs = s; best = { h, t, path: v }; }
    }
    if (siege || u.cls === 'missile' || u.d.struct) for (const g of structTargets(u, h)) { const s = (siege ? 60 : 30) + tdef - danger; if (s > bs) { bs = s; best = { h, gate: g, path: v }; } }
  }
  return { best, rg, myHex, siege, hero, foes };
}
async function aiUnit(u, beh, mvOv) {
  if (!alive(u) || u.routed) return; u.acted = true;
  const P = aiPick(u, beh, mvOv); if (!P) return; let { best, rg, myHex, siege, hero, foes } = P;
  if (await aiWithdraw(u, P)) return;
  if (!best) {
    if (beh === 'hold') return;
    let goal = null; if (beh === 'follow' && hero) goal = hero; else { let md = 1e9; for (const f of foes) { const dd = hdist(myHex, f) + (f.hero ? -2 : 0); if (dd < md) { md = dd; goal = f; } } if (u.goal) goal = u.goal; }
    if (siege && beh !== 'follow') { let gd = 1e9; for (const g of MAP.hex) if (g.t === 'gate' && g.gate && g.gate.hp > 0 && g.gate.side !== u.side && hdist(myHex, g) < gd) { gd = hdist(myHex, g); goal = g; } }
    if (!goal) return;
    const rg2 = siege ? moveRange(u, mvOv) : rg, want = siege && beh !== 'follow' ? rangeOf(u)[1] : 0;
    let bh = myHex, bd = 1e9; for (const [, v] of rg2) { const h = v.h; let dd = Math.abs(hdist(h, goal) - want) - terrDef(h, u) * 1.5 - groundPref(u, h); if (beh === 'follow' && hdist(h, goal) < 1) dd += 3; if (beh === 'skirmish' || siege) { for (const f of foes) if (hdist(h, f) <= 1) dd += 4; if (u.side === 'A' || !(u.boss || GS.turn > 14 || sideUnits(u.side).length <= 4)) dd += threatAt(u, h) * (siege ? 0.3 : 1.6); } if (siege) for (const f of foes) if (hdist(h, f) <= 2) dd += 1.5; if (dd < bd) { bd = dd; bh = h; } }
    if (bh !== myHex) await moveUnit(u, bh, rg2);
    return;
  }
  if (best.h !== myHex) await moveUnit(u, best.h, rg);
  if (!alive(u) || GS.over) return;
  if (best.gate) await attackGate(u, best.gate); else if (alive(best.t)) { const ab = u.d.ab, adj = hdist(u, best.t) === 1, use = k => ab === k && !u.cd[k] && (u.side !== 'A' || u.ally) && Math.random() < (k === 'fire' ? 0.3 : GS.war ? 0.25 : 0.4); const o = {}; for (const k of ['fire', 'volley']) if (use(k)) o[k] = true; for (const k of ['wedge', 'trample']) if (adj && use(k)) o[k] = true; for (const k in o) u.cd[k] = 3; if (o.wedge) u.wedgeNow = true; if (o.trample) u.trampleNow = true; await doAttack(u, best.t, o); }
}
function nearestDist(h, list) { let m = 99; for (const f of list) m = Math.min(m, hdist(h, f)); return m; }
async function moveUnit(u, h, rg) {
  rg = rg || moveRange(u); const p = pathTo(rg, h); if (!p) return; const start = hexOf(u); placeUnit(u, h);
  u.movedNow = p.length > 1; if (u.d.charge && p.length >= 4) u.charged = true;
  if (GS.follow && !u.__still && (u.side !== 'A' || GS.phase === 'drill')) { CAM.tx = lerp(CAM.tx, u.vx, 0.6); CAM.tz = lerp(CAM.tz, u.vz, 0.6); }
  await animMove(u, p); u.facing = p.length > 1 ? dirTo(p[p.length - 2], p[p.length - 1]) : u.facing; u.vrot = DIRANG[u.facing];
  if (GS.war) warOnMove(u, h);
  if (GS.battle && GS.battle.onMove) await GS.battle.onMove(u, h);
}
// ---- boss phases & abilities ----
function checkBossPhases() {
  for (const b of GS.units) {
    if (!b.boss || !alive(b)) continue; const B = BOSS[b.boss], fr = b.hp / b.maxhp; b.ph = b.ph || 0;
    if (b.ph === 0 && fr < 0.6) { b.ph = 1; BOSS_QUEUE.push(b); }
    else if (b.ph === 1 && fr < 0.35) { b.ph = 2; BOSS_QUEUE.push(b); }
  }
}
const BOSS_QUEUE = [];
async function runBossQueue() {
  while (BOSS_QUEUE.length) {
    const b = BOSS_QUEUE.shift(); if (!alive(b)) continue; const B = BOSS[b.boss];
    if (GS.battle && GS.battle.onBossPhase) await GS.battle.onBossPhase(b, b.ph);
    const ab = B.abil;
    if (b.ph === 1 && ab.includes('oath')) { for (const o of GS.units) if (alive(o) && o.side === b.side && hdist(o, b) <= 2) { o.defBuff = 1.3; o.defBuffT = 2; floatTxt(o.vx, o.hy + 3, o.vz, 'Shield oath', 'warn'); } }
    if (b.ph === 1 && ab.includes('fire')) { const foes = sideUnits('A'); for (const f of foes.slice(0, 4)) for (const n of neighbors(hexOf(f))) if ((n.t === 'forest' || n.t === 'farm' || n.t === 'meadow' || n.t === 'plain') && Math.random() < 0.35) igniteHex(n); }
    if (b.ph === 2 && (ab.includes('reserves') || ab.includes('ships'))) { if (GS.battle && GS.battle.reserves) await GS.battle.reserves(b); }
    if (b.ph >= 1 && ab.includes('whip')) for (const o of GS.units) if (alive(o) && o.side === b.side && o.cls === 'chariot') o.mvBuff = 4;
    music('boss2');
  }
}
async function bossTurn(b) {
  await runBossQueue(); const B = BOSS[b.boss]; b.bt = (b.bt || 0) + 1;
  if (B.abil.includes('storm') && b.bt % 2 === 0) {
    const hits = GS.units.filter(o => alive(o) && o.side !== b.side && hdist(o, b) <= 2); if (hits.length) {
      bigBanner('Javelin storm', 'red'); figAttack(b, 3, 0.2, 0.7); await wait(0.4);
      await Promise.all(hits.map(h => new Promise(res => { for (let i = 0; i < 4; i++) setTimeout(() => shoot('jav', [b.vx, b.hy + 2.5, b.vz], [h.vx + rr(-1, 1), h.hy + 0.8, h.vz + rr(-1, 1)], 0.6 / SPEED, i === 3 ? res : null), i * 80); })));
      for (const h of hits) { const d = 11 + Math.floor(Math.random() * 5); applyDamage(h, d, b); figHit(h); floatTxt(h.vx, h.hy + 3, h.vz, '-' + d, h.side === 'A' ? 'hurtA' : 'hurt'); }
      await wait(0.5);
    }
  }
  if (B.abil.includes('rocks') && b.bt % 2 === 1) {
    const hits = GS.units.filter(o => alive(o) && o.side !== b.side && hdist(o, b) <= 3).slice(0, 3); if (hits.length) { bigBanner('Stones from the walls', 'red'); for (const h of hits) { shoot('stone', [b.vx, b.hy + 4, b.vz], [h.vx, h.hy + 0.5, h.vz], 0.8 / SPEED, () => { fxBurst(h.vx, h.hy + 0.5, h.vz, 10, 0xa08c70, 'dust', 1.2); sfx('thud'); }); } await wait(0.9); for (const h of hits) { applyDamage(h, 12, b); figHit(h); floatTxt(h.vx, h.hy + 3, h.vz, '-12', 'hurtA'); } }
  }
  if (B.abil.includes('stampede') && b.ph >= 1 && !b.stamped) { b.stamped = true; bigBanner('Stampede!', 'red'); for (const o of GS.units) if (alive(o) && o.side === b.side && o.cls === 'ele') { o.buffAtk = 1.5; o.mvBuff = 4; } }
}
function checkEnd() {
  if (GS.over || !GS.battle) return GS.over;
  const hero = heroOf('A');
  if (!hero && !GS.war) { GS.over = true; onBattleEnd(false, `${GS.heroName || 'Menon'} is dead.`); return true; }
  const r = GS.battle.check ? GS.battle.check() : null;
  if (r === 'win') { GS.over = true; onBattleEnd(true); return true; }
  if (r === 'lose') { GS.over = true; onBattleEnd(false, GS.battle.loseText || 'The army is broken.'); return true; }
  return false;
}
// ---- danger zone ----
function dangerHexes() { const set = new Set(); for (const u of GS.units) { if (!alive(u) || u.side === 'A' || u.routed) continue; const rg = moveRange(u); for (const [, v] of rg) { const [mn, mx] = rangeOf(u, v.h); for (const h of MAP.hex) { const d = hdist(v.h, h); if (d >= mn && d <= mx) set.add(h.i); } } } return set; }
