// ===== interaction: taps, orders, duels, camera controls =====
const UI = { mode: 'idle', info: null, range: null, atkSet: null, origin: null, moved: false, plan: null, danger: false, opts: null, townHex: null, hover: null };
function pickHex(sx, sy) {
  const ndc = new THREE.Vector2(sx / innerWidth * 2 - 1, -(sy / innerHeight) * 2 + 1), ray = new THREE.Raycaster(); ray.setFromCamera(ndc, camera);
  const o = ray.ray.origin, d = ray.ray.direction; if (d.y > -0.02) return null;
  let prev = 0, t = Math.max(0, (o.y - 12) / -d.y);
  for (let i = 0; i < 400; i++) { const x = o.x + d.x * t, z = o.z + d.z * t; if (o.y + d.y * t <= GY(x, z)) { let a = prev, b = t; for (let j = 0; j < 8; j++) { const m = (a + b) / 2; if (o.y + d.y * m <= GY(o.x + d.x * m, o.z + d.z * m)) b = m; else a = m; } const px = o.x + d.x * b, pz = o.z + d.z * b; const [q, r] = wAx(px, pz); return hexAt(q, r); } prev = t; t += 0.8; }
  return null;
}
function pickUnit(sx, sy) { let best = null, bd = (COARSE ? 34 : 24) ** 2; for (const u of GS.units) { if (!alive(u)) continue; const s = toScreen(u.vx, u.hy + 1.2, u.vz); if (!s) continue; const dd = (s[0] - sx) ** 2 + (s[1] - sy) ** 2; if (dd < bd) { bd = dd; best = u; } } return best; }
function deselect() { GS.sel = null; UI.mode = 'idle'; UI.range = null; UI.atkSet = null; UI.plan = null; UI.info = null; UI.opts = null; UI.moved = false; hideForecast(); refreshFlags(); uiDirty = true; }
function canOrder(u) { return u && u.side === 'A' && alive(u) && !u.acted && !u.routed && GS.phase === 'player' && !GS.busy; }
function selectUnit(u) {
  if (GS.sel && UI.moved && GS.sel !== u) { GS.sel.acted = true; }
  deselect(); GS.sel = u; UI.info = null; UI.mode = 'move'; UI.origin = hexOf(u); UI.moved = false;
  UI.range = u.cls === 'siege' && false ? null : moveRange(u); UI.atkSet = new Set();
  const spots = u.cls === 'siege' ? [hexOf(u)] : [...UI.range.values()].map(v => v.h);
  for (const p of spots) { const [mn, mx] = rangeOf(u, p); for (const h of MAP.hex) { const d = hdist(p, h); if (d >= mn && d <= mx) UI.atkSet.add(h.i); } }
  const th = hexOf(u); UI.townHex = GS.war && th.t === 'town' && th.side === 'A' ? th : null;
  sfx('select'); refreshFlags(); uiDirty = true;
}
function cost(u) { return u.hero ? 0 : inRadius(u) ? 1 : 2; }
function pay(u) {
  if (u.paid != null) return true; const c = cost(u);
  if (GS.cp < c) { bigBanner(`Not enough command (${c} needed)`, 'red'); sfx('click'); return false; }
  GS.cp -= c; u.paid = c; uiDirty = true; return true;
}
async function commitMove(u, h) {
  if (!pay(u)) return; GS.busy = true; hideForecast(); UI.plan = null; clearFlags(0); flagTex.needsUpdate = true;
  await moveUnit(u, h, UI.range); UI.moved = true; GS.busy = false; UI.mode = 'act'; refreshFlags(); uiDirty = true;
  const h2 = hexOf(u); if (!targetsFrom(u, h2).length && !structTargets(u, h2).length && !(u.hero && neighbors(h2).some(n => { const o = unitAt(n); return o && o.boss; })) && u.d.ab !== 'brace' && !GS.war) { /* keep Wait/Undo visible */ }
}
function planAttack(u, t) {
  let best = null, bs = -1e9; const cur = hexOf(u); const spots = u.cls === 'siege' || UI.moved ? [cur] : [...UI.range.values()].map(v => v.h);
  for (const p of spots) { const [mn, mx] = rangeOf(u, p), d = hdist(p, t); if (d < mn || d > mx) continue; const f = forecast(u, t, p); const s = f.a.dmg - (f.c ? f.c.dmg * 0.8 : 0) + f.a.flank * 6 + terrDef(p, u) * 15 + (p === cur ? 4 : 0) + f.killP * 50; if (s > bs) { bs = s; best = p; } }
  if (!best) return;
  UI.plan = { dest: best, t, path: best !== cur ? pathTo(UI.range, best) : [cur] }; UI.mode = 'target'; refreshFlags();
  const opts = UI.opts || {};
  // the company's special order, when it can strike this target, is one tap away inside the forecast
  const ab = u.d.ab, cur0 = hexOf(u), adj = hdist(cur0, t) === 1, inReach = targetsFrom(u, cur0).includes(t);
  const can = ab && ab !== 'brace' && !u.cd[ab] && !GS.busy && (['rush', 'wedge', 'trample'].includes(ab) ? adj : ['fire', 'volley'].includes(ab) && inReach);
  const plain = !UI.opts || !Object.keys(UI.opts).length;
  const alt = can && plain ? { label: AB_NAME[ab], go: () => { UI.opts = { [ab]: true }; if (ab === 'wedge') u.wedgeNow = true; if (ab === 'trample') u.trampleNow = true; planAttack(u, t); } }
    : !plain && UI.opts[ab] ? { label: 'Plain strike', go: () => { UI.opts = null; u.wedgeNow = u.trampleNow = false; planAttack(u, t); } } : null;
  showForecast(u, t, best, { alt, label: opts.rush ? 'Shield rush' : opts.fire ? 'Loose fire arrows' : opts.wedge ? 'Wedge charge' : opts.volley ? 'Javelin storm' : opts.trample ? 'Trample' : 'Strike', go: async () => {
    if (!pay(u)) return; GS.busy = true; clearFlags(0); flagTex.needsUpdate = true;
    if (best !== hexOf(u)) await moveUnit(u, best, UI.range);
    if (opts.rush) u.cd.rush = 2; if (opts.fire) u.cd.fire = 3; if (opts.wedge) u.cd.wedge = 3; if (opts.volley) u.cd.volley = 3; if (opts.trample) u.cd.trample = 3;
    await doAttack(u, t, opts); await finishUnit(u);
  } });
}
async function finishUnit(u) {
  u.acted = true; GS.busy = true; deselect(); await afterAction(); GS.busy = false; uiDirty = true; refreshFlags();
  if (GS.phase === 'player' && !GS.over && !sideUnits('A').some(x => !x.acted && !x.routed)) bigBanner('All orders given', 'gold');
}
async function afterAction() { await flushLevelUps(); await runBossQueue(); if (GS.battle && GS.battle.afterAction) await GS.battle.afterAction(); checkEnd(); }
async function onTap(h, sx, sy) {
  if (DLG || GS.over) return;
  const pu = pickUnit(sx, sy), o = pu || (h ? unitAt(h) : null); if (pu) h = hexOf(pu);
  const u = GS.sel;
  if (GS.phase !== 'player' || GS.busy) { if (o) { UI.info = o; uiDirty = true; } return; }
  if (u && UI.mode === 'move') {
    if (o === u) { deselect(); return; }
    if (o && o.side !== 'A' && UI.atkSet.has(h.i)) { planAttack(u, o); return; }
    if (h && h.t === 'gate' && h.gate && h.gate.hp > 0 && UI.atkSet.has(h.i)) { const spots = [...UI.range.values()].map(v => v.h).filter(p => { const [mn, mx] = rangeOf(u, p), d = hdist(p, h); return d >= mn && d <= mx && (u.cls !== 'siege' || p === hexOf(u)); }); if (spots.length) { if (!pay(u)) return; GS.busy = true; if (spots[0] !== hexOf(u)) await moveUnit(u, spots[0], UI.range); await attackGate(u, h); await finishUnit(u); } return; }
    if (h && !o && UI.range.has(h.i)) { if (!COARSE || (UI.plan && UI.plan.dest === h && !UI.plan.t)) { await commitMove(u, h); return; } UI.plan = { dest: h, path: pathTo(UI.range, h) }; hideForecast(); refreshFlags(); bigBanner('Tap again to march', ''); return; }
    if (o && canOrder(o)) { selectUnit(o); return; }
    if (o) { UI.info = o; uiDirty = true; return; }
    deselect(); tileInfo(h); return;
  }
  if (u && (UI.mode === 'act' || UI.mode === 'target')) {
    if (o && o.side !== 'A' && targetsFrom(u, hexOf(u)).includes(o)) { planAttack(u, o); return; }
    if (h && h.t === 'gate' && structTargets(u, hexOf(u)).includes(h)) { GS.busy = true; await attackGate(u, h); await finishUnit(u); return; }
    if (o && canOrder(o) && o !== u) { selectUnit(o); return; }
    return;
  }
  if (o) { if (canOrder(o)) selectUnit(o); else { deselect(); UI.info = o; refreshFlags(); uiDirty = true; } return; }
  deselect(); tileInfo(h);
}
function tileInfo(h) { if (!h) return; if (GS.war && h.t === 'town' && h.side === 'A') { UI.townHex = h; openTown(h); } const t = TER[h.t]; const el = $('tip'); el.style.display = 'block'; el.innerHTML = `<b>${esc(h.name || t.n)}</b><br>${t.c >= 99 ? 'Impassable' : 'Move cost ' + t.c / 2}${t.def ? ` · defence ${t.def > 0 ? '+' : ''}${Math.round(t.def * 100)}%` : ''}${t.heal ? ` · heals ${t.heal}` : ''}${h.gate && h.gate.hp > 0 ? ` · gate ${h.gate.hp} left` : ''}${h.fire ? ' · burning' : ''}`; clearTimeout(tileInfo.t); tileInfo.t = setTimeout(() => el.style.display = 'none', 3000); }
async function doAct(k) {
  const u = GS.sel; sfx('click');
  if (k === 'atk') { UI.mode = 'target'; UI.opts = null; refreshFlags(); bigBanner('Choose a target', ''); return; }
  if (k === 'rush') { UI.mode = 'target'; UI.opts = { rush: true }; refreshFlags(); bigBanner('Choose who to rush', ''); return; }
  if (k === 'wedge') { UI.mode = 'target'; UI.opts = { wedge: true }; u.wedgeNow = true; refreshFlags(); bigBanner('Choose who to charge', ''); return; }
  if (k === 'volley') { UI.mode = 'target'; UI.opts = { volley: true }; refreshFlags(); bigBanner('Choose where the javelins fall', ''); return; }
  if (k === 'trample') { UI.mode = 'target'; UI.opts = { trample: true }; u.trampleNow = true; refreshFlags(); bigBanner('Choose who to trample', ''); return; }
  if (k === 'fire') { UI.mode = 'target'; UI.opts = { fire: true }; refreshFlags(); bigBanner('Choose a target to burn', ''); return; }
  if (k === 'brace') { if (!pay(u)) return; u.braced = true; floatTxt(u.vx, u.hy + 3, u.vz, 'Braced', 'warn'); cheer(u); await finishUnit(u); return; }
  if (k === 'wait') { await finishUnit(u); return; }
  if (k === 'undo') { const o = UI.origin; placeUnit(u, o); u.vx = o.x; u.vz = o.z; u.hy = o.y; for (const f of u.figs) { f.x = u.vx + f.ox; f.z = u.vz + f.oz; } GS.cp += u.paid || 0; u.paid = null; u.movedNow = false; u.charged = false; selectUnit(u); return; }
  if (k === 'duel') { const boss = neighbors(hexOf(u)).map(unitAt).find(o => o && o.boss && o.side !== 'A'); if (boss) await startDuel(u, boss); return; }
  if (k === 'town') { openTown(UI.townHex); return; }
  if (k === 'skills') { await warSkills(); uiDirty = true; return; }
  if (k === 'found') { if (foundCity('A', hexOf(u))) { u.acted = true; UI.townHex = hexOf(u); await finishUnit(u); } return; }
  if (k.startsWith('sk:')) { const s = k.slice(3), S = SKILLS[s]; if (GS.mom < S.cost) return; GS.mom -= S.cost; const R = cmdRadius(), hero = heroOf('A'); const list = sideUnits('A').filter(o => hdist(o, hero) <= R);
    if (s === 'c2') { for (const o of list) { o.buffAtk = 1.25; cheer(o); } bigBanner('Paean!', 'gold'); sfx('horn'); }
    if (s === 'c3') { for (const o of list) { o.mor = Math.min(o.morMax, o.mor + 40); if (o.routed) { o.routed = false; o.acted = true; } cheer(o); } bigBanner('Rally to me!', 'gold'); sfx('horn'); }
    if (s === 's5') { for (const o of list) if (!o.hero) { o.acted = false; o.paid = null; } bigBanner('Feigned retreat', 'gold'); sfx('horn'); }
    fxBurst(hero.vx, hero.hy + 2, hero.vz, 40, 0xeabd45, 'gold', R * HW * 0.5); uiDirty = true; refreshFlags(); return; }
}
// ---- duels ----
async function startDuel(h, b) {
  GS.busy = true; GS.duelUsed[b.id + ':' + (b.ph || 0)] = true; const B = BOSS[b.boss], el = $('duel'); deselect(); h.facing = dirTo(hexOf(h), hexOf(b)); h.vrot = DIRANG[h.facing]; b.facing = dirTo(hexOf(b), hexOf(h)); b.vrot = DIRANG[b.facing];
  CAM.cine = { tx: (h.vx + b.vx) / 2, tz: (h.vz + b.vz) / 2, yaw: cineYaw(h, b, 13), pitch: CINE.pitch, dist: 13 + (b.mounted || b.cls === 'ele' || b.cls === 'chariot' ? 3 : 0), k: 0, dir: 1, dur: 0.7, ly: 1.3 }; document.body.classList.add('cine'); music('duel');
  await say([{ c: heroPort(), t: pick(['{H} steps out of the line. \u201cYou and me. Here.\u201d', '\u201cLet the armies watch, general.\u201d', '\u201cNo more hiding behind your men.\u201d']) }, { c: B.port, t: '\u201c' + (meetLine(b.boss) || 'Come, then.') + '\u201d' }]);
  el.style.display = 'flex'; const upd = () => { $('duA').textContent = `${GS.heroName || 'Menon'} ${Math.ceil(h.hp)}`; $('duB').textContent = `${b.name} ${Math.ceil(b.hp)}`; }; upd();
  const beats = DBEATS, keys = DSTANCE, H = DHABIT[b.boss], rd = $('duRead');
  $('duHab').textContent = !H ? '' : duelKnown(b.boss) ? H[1] : `Every general has his habits. Fight ${b.name} once and you will know his.`; // a general you have fought before has no secrets
  const m = { round: 0, last: null, held: false, hurt: false, you: null, low: false, ahead: false }; let streak = 0;
  for (let round = 0; round < 3 && alive(b) && h.hp > 1; round++) {
    m.round = round; m.low = b.hp / b.maxhp < 0.5; m.ahead = b.hp / b.maxhp > h.hp / h.maxhp;
    const stance = duelStance(b, m);
    const acc = hasSkill('v4') ? 0.9 : 0.72 - B.deceive * 0.4, shown = Math.random() < acc ? stance : pick(keys.filter(k => k !== stance));
    $('duRes').textContent = `Round ${round + 1}`; $('duTell').textContent = B.tells[shown];
    // Momentum buys one sure read a round: the tell becomes the truth
    const canRead = () => GS.mom >= 1 && $('duTell').textContent !== B.tells[stance] + ' You are sure of it.';
    rd.hidden = !canRead(); rd.textContent = `Read him \u00b7 1 of ${GS.mom} momentum`; rd.title = "Spend 1 momentum to see his true stance this round";
    rd.onclick = () => { if (!canRead()) return; GS.mom -= 1; uiDirty = true; sfx('click'); $('duTell').textContent = B.tells[stance] + ' You are sure of it.'; rd.hidden = true; };
    const pickS = await new Promise(res => { el.querySelectorAll('[data-s]').forEach(x => x.onclick = () => res(x.dataset.s)); });
    el.querySelectorAll('[data-s]').forEach(x => x.onclick = null); rd.onclick = null; rd.hidden = true;
    m.last = stance; m.you = pickS; m.held = beats[pickS] !== stance; m.hurt = beats[pickS] === stance;
    figAttack(h, h.a, 0.05, 0.55); figAttack(b, b.a, 0.05, 0.55); await wait(0.32); sfx('duel'); fxBurst((h.vx + b.vx) / 2, h.hy + 1.6, (h.vz + b.vz) / 2, 20, 0xffd28a, 'spark'); CAM.shake = 0.5;
    if (beats[pickS] === stance) { streak++; const d = Math.round(h.atk * 1.5 * (hasSkill('v4') ? 1.3 : 1) * (streak > 1 ? 1.25 : 1)); $('duRes').textContent = streak > 1 ? 'Pressing the attack!' : pickS === 'guard' ? 'Parried and struck!' : pickS === 'feint' ? 'Feint, then the blade!' : 'Clean hit!'; figHit(b, 1.4); floatTxt(b.vx, b.hy + 3.5, b.vz, '-' + d, 'crit'); POST.comp.uniforms.uFlash.value = 0.2; setSlow(0.25, 0.5); applyDamage(b, d, h); gainXP(h, 20); }
    else if (pickS === stance) { streak = 0; $('duRes').textContent = 'Steel on steel'; figHit(b, 0.6); figHit(h, 0.6); applyDamage(b, 10, h); h.hp = Math.max(1, h.hp - 10); floatTxt(b.vx, b.hy + 3.5, b.vz, '-10', 'hurt'); floatTxt(h.vx, h.hy + 3, h.vz, '-10', 'hurtA'); }
    else { streak = 0; const d = Math.round(b.atk * 1.1 * (0.6 + 0.4 * (GS.diff || 1))); $('duRes').textContent = 'You are wounded'; figHit(h, 1.4); h.hp = Math.max(1, h.hp - d); syncFigs(h); floatTxt(h.vx, h.hy + 3, h.vz, '-' + d, 'hurtA'); }
    upd(); await wait(1.0);
  }
  if (H && duelLearn(b.boss)) { $('duRes').textContent = `You know ${b.name} now`; $('duTell').textContent = ''; $('duHab').textContent = H[1]; chron(`${b.name}\u2019s habit, learned in the duel: ${H[1]}`, 'good'); await wait(GS.auto ? 0.3 : 2.4); }
  el.style.display = 'none'; $('duTell').textContent = ''; $('duHab').textContent = ''; await cineOut(); if (alive(b)) music('battle');
  if (alive(b) && alive(h)) { // both fighters fall back to their lines
    let back = null, bs = -1e9; for (const n of neighbors(hexOf(h))) { if (unitAt(n) || stepCost(h, n) >= 99 || hdist(n, b) <= 1) continue; const s = hdist(n, b) * 2 + sideUnits('A').filter(o => hdist(o, n) <= 1).length; if (s > bs) { bs = s; back = n; } }
    if (back) { floatTxt(h.vx, h.hy + 3, h.vz, 'Falls back', 'warn'); await moveUnit(h, back, new Map([[hexOf(h).i, { c: 0, prev: null, h: hexOf(h) }], [back.i, { c: 1, prev: hexOf(h), h: back }]])); h.facing = dirTo(hexOf(h), hexOf(b)); h.vrot = DIRANG[h.facing]; }
  }
  h.acted = true; await finishUnit(h);
}
// ---- pointer & keys ----
const PTR = new Map(); let gest = null;
function bindInput() {
  const cv = $('gl');
  cv.addEventListener('contextmenu', e => e.preventDefault());
  cv.addEventListener('pointerdown', e => { audioInit(); cv.setPointerCapture(e.pointerId); PTR.set(e.pointerId, { x: e.clientX, y: e.clientY, sx: e.clientX, sy: e.clientY, b: e.button, type: e.pointerType });
    if (PTR.size === 2) { const [a, b] = [...PTR.values()]; gest = { mode: 'pinch', d: Math.hypot(a.x - b.x, a.y - b.y), ang: Math.atan2(b.y - a.y, b.x - a.x), mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2, dist: CAM.tdist, yaw: CAM.yaw }; }
    else gest = { mode: 'tap', rot: e.button === 2 }; });
  cv.addEventListener('pointermove', e => {
    const p = PTR.get(e.pointerId);
    if (!p) { if (e.pointerType === 'mouse') hoverAt(e.clientX, e.clientY); return; }
    const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY;
    if (gest && gest.mode === 'pinch' && PTR.size >= 2) { const [a, b] = [...PTR.values()], d = Math.hypot(a.x - b.x, a.y - b.y), ang = Math.atan2(b.y - a.y, b.x - a.x), mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2; CAM.tdist = CAM.dist = clamp(gest.dist * gest.d / Math.max(20, d), 9, 90); let da = ang - gest.ang; while (da > Math.PI) da -= TAU; while (da < -Math.PI) da += TAU; CAM.yaw = gest.yaw + da; const k = 2 * CAM.dist * Math.tan(camera.fov * Math.PI / 360) / innerHeight; panCam(-(mx - gest.mx) * k, -(my - gest.my) * k / Math.sin(CAM.pitch)); gest.mx = mx; gest.my = my; return; }
    if (!gest) return;
    if (gest.mode === 'tap' && Math.hypot(e.clientX - p.sx, e.clientY - p.sy) > (p.type === 'touch' ? 11 : 6)) gest.mode = gest.rot || p.b === 2 ? 'rot' : 'pan';
    if (gest.mode === 'pan') { const k = 2 * CAM.dist * Math.tan(camera.fov * Math.PI / 360) / innerHeight; panCam(-dx * k, -dy * k / Math.sin(CAM.pitch)); }
    if (gest.mode === 'rot') { CAM.yaw -= dx * 0.006; CAM.pitch = clamp(CAM.pitch + dy * 0.004, 0.5, 1.35); }
  });
  const up = e => { const p = PTR.get(e.pointerId); PTR.delete(e.pointerId); if (!p || !gest) return; if (gest.mode === 'tap' && p.b === 0) { const h = pickHex(e.clientX, e.clientY); onTap(h, e.clientX, e.clientY); } if (gest.mode === 'tap' && p.b === 2) { deselect(); } if (PTR.size === 0) gest = null; else if (gest.mode === 'pinch') gest = { mode: 'done' }; };
  cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', e => { PTR.delete(e.pointerId); gest = null; });
  cv.addEventListener('wheel', e => { e.preventDefault(); if (e.ctrlKey) CAM.tdist = clamp(CAM.tdist * Math.exp(e.deltaY * 0.01), 9, 90); else if (Math.abs(e.deltaX) > 0.5 || (Math.abs(e.deltaY) < 40 && e.deltaMode === 0)) { const k = CAM.dist / 700; panCam(e.deltaX * k, e.deltaY * k); } else CAM.tdist = clamp(CAM.tdist * (e.deltaY > 0 ? 1.12 : 0.89), 9, 90); }, { passive: false });
  addEventListener('keydown', e => {
    if (e.target.tagName === 'INPUT') return; const k = e.key.toLowerCase();
    if (DLG && (k === ' ' || k === 'enter')) { e.preventDefault(); DLG.next(); return; }
    if (!GS.battle) return;
    if (k === 'enter') endPlayerTurn(); if (k === 'escape') deselect(); if (k === 'd') toggleDanger();
    if (k === 'tab') { e.preventDefault(); const l = sideUnits('A').filter(canOrder); if (l.length) { const i = (l.indexOf(GS.sel) + 1) % l.length; selectUnit(l[i]); focusOn(l[i].vx, l[i].vz); } }
    if (k === 'q') CAM.yaw += 0.3; if (k === 'e') CAM.yaw -= 0.3;
    const pan = 4; if (k === 'arrowleft') panCam(-pan, 0); if (k === 'arrowright') panCam(pan, 0); if (k === 'arrowup') panCam(0, -pan); if (k === 'arrowdown') panCam(0, pan);
    const map = { a: 'atk', w: 'wait', z: 'undo' }; if (map[k]) { const b = $('actRow').querySelector(`[data-a="${map[k]}"]`); if (b) b.click(); }
  });
  $('actRow').addEventListener('click', e => { const b = e.target.closest('[data-a]'); if (b && !b.disabled) doAct(b.dataset.a); });
  $('card').addEventListener('click', e => { const b = e.target.closest('[data-o]'); if (!b) return; const u = UI.info || GS.sel; if (u && u.side === 'A') { u.order = b.dataset.o; if (u.rec) u.rec.order = u.order; sfx('click'); uiDirty = true; } });
  $('endT').onclick = () => { sfx('order'); endPlayerTurn(); };
  $('bDanger').onclick = toggleDanger;
  $('bMenu').onclick = openMenu;
}
function toggleDanger() { UI.danger = !UI.danger; $('bDanger').setAttribute('aria-pressed', UI.danger); refreshFlags(); }
function hoverAt(x, y) {
  if (!MAP || !GS.battle) return; const h = pickHex(x, y); if (h === UI.hover) return; if (UI.hover) setFlag(UI.hover, 3, 0); UI.hover = h; if (h) setFlag(h, 3, 255);
  const u = GS.sel; if (u && UI.mode === 'move' && h && UI.range && UI.range.has(h.i) && !unitAt(h) && !UI.plan?.t) { UI.plan = { dest: h, path: pathTo(UI.range, h) }; refreshFlags(); } else flagTex.needsUpdate = true;
}
