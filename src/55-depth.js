// ===== depth: kill odds, fatigue, doctrines, supplies, relieving the line, enemy plans, the chronicle =====

const AI_TUNE = { threatB: 8, hunt: 1, withdraw: 1, nofat: 0 };
// ---- honest odds ----
// A strike rolls 92% to 108% of its forecast, and a critical multiplies by 1.6. Kill chance is worked out from those rolls.
function killChance(dmg, crit, hp) {
  const p = D => clamp((1.08 - (hp - 0.5) / Math.max(0.01, D)) / 0.16, 0, 1), c = clamp(crit / 100, 0, 1);
  return (1 - c) * p(dmg) + c * p(dmg * 1.6);
}
const pct = x => x >= 0.995 ? '100%' : x <= 0.005 ? '0%' : x > 0.99 ? '99%' : x < 0.01 ? '1%' : Math.round(x * 100) + '%';

// ---- the chronicle ----
const CHRON = [];
function chron(txt, cls = '') { if (!GS.battle) return; txt = txt.charAt(0).toUpperCase() + txt.slice(1); CHRON.push({ t: GS.turn, side: GS.turnSide, ph: GS.phase, txt, cls }); if (CHRON.length > 400) CHRON.splice(0, CHRON.length - 400); if ($('chron') && $('chron').classList.contains('on')) renderChron(); }
function chronName(u) { return (u.side === 'A' ? '' : u.side === 'N' ? 'the ' : 'the enemy ') + u.name; }
function renderChron() {
  const el = $('chron'); if (!el) return; let html = '', lastT = null, lastPh = null;
  for (const e of CHRON.slice(-160)) { if (e.t !== lastT || (e.ph === 'enemy') !== (lastPh === 'enemy')) { html += `<h5>Turn ${e.t} · ${e.ph === 'enemy' ? 'enemy phase' : e.ph === 'drill' ? 'standing orders' : 'your orders'}</h5>`; lastT = e.t; lastPh = e.ph; } html += `<p class="${e.cls}">${e.txt}</p>`; }
  el.querySelector('.cb').innerHTML = html || '<p class="small">Nothing has happened yet.</p>'; const b = el.querySelector('.cb'); b.scrollTop = b.scrollHeight;
}
function toggleChron(on) { const el = $('chron'); if (!el) return; on = on ?? !el.classList.contains('on'); el.classList.toggle('on', on); $('bChron') && $('bChron').setAttribute('aria-pressed', on); if (on) renderChron(); }
// after the enemy moves, a short report of what they did
let ESUM_T = 0;
function enemySummary(from) {
  const L = CHRON.slice(from).filter(e => e.ph === 'enemy' || e.side !== 'A'); const el = $('esum'); if (!el || !L.length || GS.auto) return;
  const key = L.filter(e => e.cls === 'bad' || e.cls === 'good' || e.cls === 'gold'), show = (key.length ? key : L).slice(-5);
  el.innerHTML = `<b>While you waited</b>${show.map(e => `<p class="${e.cls}">${e.txt}</p>`).join('')}<small>Chronicle has the full account</small>`; el.classList.add('on');
  clearTimeout(ESUM_T); ESUM_T = setTimeout(() => el.classList.remove('on'), 9000);
}

// ---- fatigue ----
// Fighting tires men. Companies out of contact get their breath back; companies left in the line wear down.
function fatState(u) { if (AI_TUNE.nofat) return 0; const f = u.fat || 0; return f >= 80 ? 2 : f >= 50 ? 1 : 0; }
function addFat(u, n) { if (!u || !alive(u)) return; if (hasTr(u, 'iron')) n *= 0.5; if (u.hero || u.boss) n *= 0.55; if (u.cls === 'siege') n *= 0.3; u.fat = clamp((u.fat || 0) + n, 0, 100); }
function inContact(u) { return neighbors(hexOf(u)).some(n => { const o = unitAt(n); return o && alive(o) && o.side !== u.side && !o.routed; }); }

// ---- doctrines: what a company has learned to do well ----
const INF = ['heavy', 'spear', 'pike'], FOOTALL = ['heavy', 'spear', 'pike', 'skirm', 'missile'], ALLC = ['heavy', 'spear', 'pike', 'skirm', 'missile', 'cav', 'lcav', 'ele', 'chariot', 'siege'];
const TRAITS = {
  drill: { n: 'Shield drill', d: 'Defence +12% while a friendly company stands beside them.', for: INF },
  bulwark: { n: 'Bulwark', d: 'Their counter-attacks hit 25% harder.', for: ['spear', 'pike', 'heavy', 'ele'] },
  hunters: { n: 'Blood in the water', d: '+20% damage against companies below half strength.', for: ALLC.filter(c => c !== 'siege') },
  pursuit: { n: 'Pursuers', d: '+35% damage against routed or wavering enemies.', for: ['cav', 'lcav', 'skirm', 'chariot'] },
  flankers: { n: 'Flankers', d: 'Flank and rear attacks hit a further 15% harder.', for: ['cav', 'lcav', 'heavy', 'chariot'] },
  thunder: { n: 'Thunder of hooves', d: 'Their charge hits a further 20% harder.', for: ['cav', 'ele', 'chariot'] },
  marksmen: { n: 'Marksmen', d: 'Missiles hit 15% harder and ignore cover.', for: ['missile', 'skirm', 'siege'] },
  loose: { n: 'Open order', d: 'Take 20% less from arrows, stones and javelins.', for: ['skirm', 'missile', 'lcav', 'heavy', 'spear'] },
  steady: { n: 'Veterans\u2019 calm', d: 'Lose a third less morale from blows, flanking and fear.', for: ALLC },
  iron: { n: 'Iron lungs', d: 'Tire half as fast.', for: ['heavy', 'spear', 'pike', 'ele', 'cav'] },
  surefoot: { n: 'Hill men', d: 'Woods and hills cost one less to enter.', for: FOOTALL },
  scouts: { n: 'Pathfinders', d: 'Move one hex further.', for: ['lcav', 'skirm', 'missile'] },
  medic: { n: 'Own surgeon', d: 'Recover 8 strength at the start of every turn.', for: ALLC },
  rally: { n: 'Stubborn', d: 'Rally from a rout sooner and regain morale faster.', for: ALLC },
  sappers: { n: 'Sappers', d: 'Half again as much damage to gates and walls.', for: ['heavy', 'spear', 'siege', 'pike'] },
};
const TRAIT_LV = [3, 6, 9];
function trOf(u) { return (u && ((u.rec && u.rec.tr) || u.tr)) || []; }
function hasTr(u, k) { return !!u && trOf(u).includes(k); }
function trChoices(u) { const pool = Object.keys(TRAITS).filter(k => !hasTr(u, k) && TRAITS[k].for.includes(u.cls)); for (let i = pool.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [pool[i], pool[j]] = [pool[j], pool[i]]; } return pool.slice(0, 2); }
function giveTr(u, k) { if (u.rec) { u.rec.tr = u.rec.tr || []; if (!u.rec.tr.includes(k)) u.rec.tr.push(k); } else { u.tr = u.tr || []; if (!u.tr.includes(k)) u.tr.push(k); } chron(`${u.name} learned ${TRAITS[k].n}`, 'gold'); }

// ---- combat hooks (called from calc) ----
function depthAtk(a, d, aHex, dHex, ranged, counter, flank, mods) {
  let k = groundAtk(a, d, aHex, dHex, ranged, counter, mods); const add = (n, v) => { k *= v; mods.push([n, v]); };
  const fs = fatState(a); if (fs) add(fs === 2 ? 'Exhausted' : 'Tired', fs === 2 ? 0.78 : 0.9);
  if (a.pitch && !counter) add('Pitch and tow', 1.2);
  if (hasTr(a, 'hunters') && d.hp < d.maxhp * 0.5) add('Blood in the water', 1.2);
  if (hasTr(a, 'pursuit') && (d.routed || d.mor < 30)) add('Pursuers', 1.35);
  if (hasTr(a, 'flankers') && flank) add('Flankers', 1.15);
  if (hasTr(a, 'thunder') && a.charged && !counter) add('Thunder of hooves', 1.2);
  if (hasTr(a, 'marksmen') && ranged) add('Marksmen', 1.15);
  if (hasTr(a, 'bulwark') && counter) add('Bulwark', 1.25);
  return k;
}
function depthDef(d, a, dHex, ranged, mods) {
  let k = groundDef(d, a, dHex, ranged, mods); const add = (n, v) => { k *= v; mods.push([n, 1 / v]); };
  const fs = fatState(d); if (fs) add(fs === 2 ? 'Defender exhausted' : 'Defender tired', fs === 2 ? 0.86 : 0.93);
  if (hasTr(d, 'drill') && neighbors(dHex).some(n => { const o = unitAt(n); return o && o !== d && o.side === d.side && !o.routed; })) add('Shield drill', 1.12);
  if (hasTr(d, 'loose') && ranged) add('Open order', 1.25);
  if (hasTr(a, 'marksmen') && ranged) { const t = terrDef(dHex, d); if (t > 0) add('Cover ignored', 1 / (1 + t)); }
  return k;
}
// ---- turn start, per company ----
function depthTurn(u) {
  const c = inContact(u); u.fat = Math.max(0, (u.fat || 0) - (c ? 8 : 24) - (TER[hexOf(u).t].heal ? 10 : 0));
  if (fatState(u) === 2) u.mor -= 4;
  if (hasTr(u, 'medic') && u.hp < u.maxhp) { const v = Math.min(8, u.maxhp - u.hp); u.hp += v; floatTxt(u.vx, u.hy + 3.4, u.vz, '+' + v, 'heal'); syncFigs(u); }
  if (hasTr(u, 'rally')) u.mor = Math.min(u.morMax, u.mor + 6);
}

// ---- wrap the strike: fatigue, pitch, chronicle ----
{
  const _doAttack = doAttack;
  doAttack = async function (a, d, opts = {}) {
    const ranged = hdist(a, d) > 1, ahp = a.hp, dhp = d.hp, dmor = d.mor, pitch = a.pitch;
    if (pitch) opts = { ...opts, fire: true };
    await _doAttack(a, d, opts);
    a.pitch = false;
    addFat(a, ranged ? 8 : 16); if (!ranged) { addFat(d, alive(d) && a.hp < ahp ? 10 : 6); }
    const dealt = dhp - Math.max(0, d.hp), took = ahp - Math.max(0, a.hp), ab = opts.wedge ? 'wedge-charged' : opts.trample ? 'trampled' : opts.volley ? 'loosed a javelin storm at' : opts.rush ? 'shield-rushed' : opts.fire || pitch ? (ranged ? 'loosed fire on' : 'set fire to') : ranged ? 'shot at' : 'struck';
    const own = a.side === 'A';
    let t = `${chronName(a)} ${ab} ${chronName(d)}: <b>${dealt}</b>`;
    if (!alive(d)) t += `, and ${d.side === 'A' ? 'they were' : 'they were'} <b>destroyed</b>`;
    if (took > 0) t += `. ${ranged ? 'They shot back' : 'They struck back'} for <b>${took}</b>`; if (!alive(a)) t += `, and ${a.name} were destroyed`;
    chron(t + '.', !alive(d) ? (d.side === 'A' ? 'bad' : 'good') : !alive(a) ? (a.side === 'A' ? 'bad' : 'good') : own ? '' : 'foe');
  };
  const _die = die;
  die = function (d, src) { if (d.hero && d.side === 'A') chron(`${d.name} has fallen.`, 'bad'); else if (d.boss) chron(`${d.name} has fallen.`, 'gold'); return _die(d, src); };
  const _levelUp = levelUp;
  levelUp = function (u) { _levelUp(u); chron(`${u.name} reached level ${u.lvl}.`, 'gold'); if (u.side === 'A' && !u.hero && TRAIT_LV.includes(u.lvl)) QUEUE_LV.push({ u, trait: true }); };
  const _flush = flushLevelUps;
  flushLevelUps = async function () {
    const keep = [];
    for (const q of QUEUE_LV.splice(0)) { if (!q.trait) { keep.push(q); continue; } QUEUE_LV.push(...keep.splice(0)); await _flush(); await pickTrait(q.u); }
    QUEUE_LV.push(...keep); await _flush();
  };
  const _attackGate = attackGate;
  attackGate = async function (a, g) { const hp0 = g.gate.hp; if (hasTr(a, 'sappers')) { const k = Math.round((a.d.struct || 0.6) * a.atk * 1.4 * 0.5); g.gate.hp -= k; } await _attackGate(a, g); addFat(a, 10); chron(`${chronName(a)} battered the gate: ${Math.max(0, hp0 - Math.max(0, g.gate.hp))} damage${g.gate.hp <= 0 ? ', and it gave way' : ''}.`, g.gate.hp <= 0 ? 'gold' : ''); };
}
async function pickTrait(u) {
  const ch = trChoices(u); if (!ch.length) return;
  if (GS.auto || u.side !== 'A') { giveTr(u, GS.autoPick ? ch[0] : ch[Math.floor(Math.random() * ch.length)]); return; }
  const k = await modal(`<h3>${esc(u.name)} · a new doctrine</h3><p>Level ${u.lvl}. The company has fought enough to learn something. Choose what they make their own; it stays with them for the rest of the campaign.</p><div class="trpick">${ch.map(k => `<div><b>${TRAITS[k].n}</b><span>${TRAITS[k].d}</span></div>`).join('')}</div>`, ch.map(k => ({ t: TRAITS[k].n, c: 'gold' })));
  giveTr(u, ch[k]); floatTxt(u.vx, u.hy + 4.5, u.vz, TRAITS[ch[k]].n, 'crit');
}

// ---- supplies ----
const SUP = {
  kit: { n: 'Surgeon\u2019s kit', d: 'Restores 40% of a company\u2019s strength.', cost: 45 },
  wine: { n: 'Wine and bread', d: 'Morale +40, fatigue gone, and a routed company rallies.', cost: 30 },
  pitch: { n: 'Pitch and tow', d: 'Their next attack hits 20% harder and sets the target\u2019s ground alight.', cost: 35 },
};
const SUP_MAX = 8;
function supStore() { if (GS.war) return GS.war.sup || (GS.war.sup = { kit: 1, wine: 1, pitch: 0 }); if (typeof CAMP !== 'undefined' && CAMP) return CAMP.sup || (CAMP.sup = { kit: 2, wine: 1, pitch: 0 }); return {}; }
function supCount() { const s = supStore(); return Object.values(s).reduce((a, b) => a + b, 0); }
async function useSup(u, k) {
  const S = supStore(); if (!S[k]) return false; if (!pay(u)) return false; S[k]--; GS.busy = true;
  if (k === 'kit') { const v = Math.min(u.maxhp - u.hp, Math.round(u.maxhp * 0.4)); u.hp += v; syncFigs(u); floatTxt(u.vx, u.hy + 3.5, u.vz, '+' + v, 'heal'); fxBurst(u.vx, u.hy + 1.5, u.vz, 18, 0x9be07a, 'gold', 1.2); chron(`${u.name} were patched up: +${v} strength.`, 'good'); }
  if (k === 'wine') { u.mor = Math.min(u.morMax, u.mor + 40); u.fat = 0; if (u.routed) { u.routed = false; floatTxt(u.vx, u.hy + 3, u.vz, 'Rallied', 'heal'); } cheer(u); floatTxt(u.vx, u.hy + 3.5, u.vz, 'Wine and bread', 'heal'); chron(`${u.name} ate, drank and found their nerve again.`, 'good'); }
  if (k === 'pitch') { u.pitch = true; floatTxt(u.vx, u.hy + 3.5, u.vz, 'Pitch and tow', 'warn'); chron(`${u.name} dipped their weapons in pitch.`); }
  sfx('order'); await wait(0.4); GS.busy = false;
  if (k === 'pitch' && targetsFrom(u, hexOf(u)).length) { u.paid = u.paid || 1; UI.mode = 'target'; UI.opts = null; refreshFlags(); bigBanner('Choose a target', ''); uiDirty = true; return true; }
  await finishUnit(u); return true;
}

// ---- relieving the line: a fresh company steps into a tired one's place ----
function reliefTargets(u) { if (!u || u.hero || u.cls === 'siege' || u.routed) return []; return neighbors(hexOf(u)).map(unitAt).filter(o => o && o.side === u.side && !o.hero && !o.boss && alive(o) && o.cls !== 'siege' && inContact(o) && stepCost(u, hexOf(o)) < 99 && stepCost(o, hexOf(u)) < 99); }
async function relieve(u, o) {
  if (!pay(u)) return; GS.busy = true; clearFlags(0); flagTex.needsUpdate = true;
  const ha = hexOf(u), hb = hexOf(o); occ.delete(ha.i); occ.delete(hb.i); u.q = hb.q; u.r = hb.r; o.q = ha.q; o.r = ha.r; occ.set(hb.i, u); occ.set(ha.i, o);
  const f = o.facing; await Promise.all([animMove(u, [ha, hb]), animMove(o, [hb, ha])]); u.facing = f; u.vrot = DIRANG[f]; o.facing = f; o.vrot = DIRANG[f];
  o.mor = Math.min(o.morMax, o.mor + 12); o.fat = Math.max(0, (o.fat || 0) - 12); o.acted = true; u.acted = true; u.movedNow = true;
  floatTxt(o.vx, o.hy + 3.5, o.vz, 'Relieved', 'heal'); floatTxt(u.vx, u.hy + 3.5, u.vz, 'Into the line', 'warn'); sfx('horn'); cheer(u);
  chron(`${u.name} took the place of ${o.name} in the line.`, 'good'); GS.busy = false; await finishUnit(u);
}

// ---- action row: supplies and relief ----
{
  const _renderActs = renderActs;
  renderActs = function () {
    _renderActs(); const u = GS.sel, row = $('actRow');
    if (!(GS.phase === 'player' && !GS.busy && u && u.side === 'A' && !u.acted && !u.ally && (UI.mode === 'act' || UI.mode === 'move'))) return;
    const extra = []; const S = supStore();
    for (const o of reliefTargets(u)) extra.push(['rel:' + o.id, 'Relieve ' + o.name]);
    for (const k in SUP) if (S[k] > 0 && !(k === 'kit' && u.hp >= u.maxhp) && !(k === 'wine' && u.mor >= u.morMax * 0.9 && !(u.fat > 30) && !u.routed) && !(k === 'pitch' && u.pitch)) extra.push(['sup:' + k, `${SUP[k].n} (${S[k]})`]);
    const html = extra.map(([k, t]) => `<button class="btn sup" data-a="${k}" title="${esc(k.startsWith('sup:') ? SUP[k.slice(4)].d : 'Swap places. The tired company falls back, rested a little; this one takes the blows.')}">${esc(t)}</button>`).join('');
    const w = row.querySelector('[data-a="wait"]'); if (w) w.insertAdjacentHTML('beforebegin', html); else row.insertAdjacentHTML('beforeend', html);
  };
  const _doAct = doAct;
  doAct = async function (k) {
    const u = GS.sel;
    if (k.startsWith('sup:')) { sfx('click'); await useSup(u, k.slice(4)); return; }
    if (k.startsWith('rel:')) { sfx('click'); const o = GS.units.find(x => x.id === +k.slice(4)); if (o) await relieve(u, o); return; }
    return _doAct(k);
  };
}

// ---- reading the enemy: who will strike whom next turn ----
const INTENT = { on: true, sig: '', list: [], lethal: false, heroDmg: 0 };
function intentSig() { return GS.turn + '|' + GS.phase + '|' + GS.units.filter(alive).map(u => u.id + ':' + u.q + ',' + u.r + ':' + Math.round(u.hp) + (u.routed ? 'R' : '')).join(';'); }
function computeIntent(force) {
  if (!GS.battle || GS.phase !== 'player' || GS.over) { INTENT.list = []; INTENT.lethal = false; return; }
  const sig = intentSig(); if (!force && sig === INTENT.sig) return; INTENT.sig = sig;
  const out = [], hits = new Map();
  for (const e of GS.units) {
    if (!alive(e) || e.side === 'A' || e.routed || e.ally) continue;
    const beh = e.ai || (e.guard ? 'guard' : e.cls === 'missile' || e.cls === 'skirm' ? 'skirmish' : 'advance');
    let P = null; try { P = aiPick(e, beh); } catch (x) { P = null; }
    if (!P || !P.best || !P.best.t) continue;
    const t = P.best.t, fc = forecast(e, t, P.best.h), hi = Math.round(fc.a.dmg * 1.08);
    out.push({ e, t, h: P.best.h, dmg: fc.a.dmg, hi, ranged: fc.ranged });
    hits.set(t.id, (hits.get(t.id) || 0) + hi);
  }
  INTENT.list = out; const hero = heroOf('A'); INTENT.heroDmg = hero ? hits.get(hero.id) || 0 : 0; INTENT.lethal = !!hero && INTENT.heroDmg >= hero.hp && !GS.war;
  INTENT.hits = hits;
}
function drawIntent() {
  if (!INTENT.on || GS.phase !== 'player' || CAM.cine || !INTENT.list.length) return;
  const T = performance.now() / 1000;
  OX.save(); OX.lineCap = 'round';
  for (const it of INTENT.list) {
    if (!alive(it.e) || !alive(it.t)) continue;
    const a = toScreen(it.e.vx, it.e.hy + 1.4, it.e.vz), b = toScreen(it.t.vx, it.t.hy + 1.4, it.t.vz); if (!a || !b) continue;
    const dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy); if (L < 8) continue;
    const nx = -dy / L, ny = dx / L, bend = Math.min(60, L * 0.22), cx = (a[0] + b[0]) / 2 + nx * bend, cy = (a[1] + b[1]) / 2 + ny * bend - 10;
    const hero = it.t.hero, col = hero ? (INTENT.lethal ? '255,90,70' : '255,190,90') : '235,80,80', al = 0.5 + 0.18 * Math.sin(T * 3 + it.e.id);
    OX.setLineDash(it.ranged ? [7, 6] : []); OX.lineDashOffset = -T * 18;
    OX.strokeStyle = 'rgba(12,6,4,.55)'; OX.lineWidth = hero ? 6.5 : 5; OX.beginPath(); OX.moveTo(a[0], a[1]); OX.quadraticCurveTo(cx, cy, b[0], b[1]); OX.stroke();
    OX.strokeStyle = `rgba(${col},${Math.min(1, al + 0.25)})`; OX.lineWidth = hero ? 3.2 : 2.4; OX.beginPath(); OX.moveTo(a[0], a[1]); OX.quadraticCurveTo(cx, cy, b[0], b[1]); OX.stroke(); OX.setLineDash([]);
    const tx = b[0] - (b[0] - cx) * 0.001, ang = Math.atan2(b[1] - cy, b[0] - cx); OX.fillStyle = `rgba(${col},${Math.min(1, al + 0.3)})`; OX.beginPath(); OX.moveTo(b[0], b[1]); OX.lineTo(b[0] - 11 * Math.cos(ang - 0.42), b[1] - 11 * Math.sin(ang - 0.42)); OX.lineTo(b[0] - 11 * Math.cos(ang + 0.42), b[1] - 11 * Math.sin(ang + 0.42)); OX.closePath(); OX.fill();
    const mx = (a[0] + 2 * cx + b[0]) / 4, my = (a[1] + 2 * cy + b[1]) / 4; const lab = '~' + it.dmg; OX.font = '800 12px "Alegreya Sans",sans-serif'; OX.textAlign = 'center'; const w = OX.measureText(lab).width + 8;
    OX.fillStyle = 'rgba(18,10,8,.82)'; OX.fillRect(mx - w / 2, my - 9, w, 15); OX.fillStyle = `rgb(${col})`; OX.fillText(lab, mx, my + 2);
  }
  const hero = heroOf('A');
  if (hero && INTENT.lethal) { const s = toScreen(hero.vx, hero.hy + 0.2, hero.vz); if (s) { const r = 26 + 4 * Math.sin(T * 5); OX.strokeStyle = 'rgba(255,80,60,.9)'; OX.lineWidth = 3; OX.beginPath(); OX.ellipse(s[0], s[1], r * 1.3, r * 0.6, 0, 0, Math.PI * 2); OX.stroke(); OX.font = '800 13px "Alegreya Sans",sans-serif'; OX.textAlign = 'center'; OX.fillStyle = '#ffb0a0'; OX.fillText('Can be killed', s[0], s[1] + r * 0.6 + 16); } }
  OX.restore();
}
function toggleIntent() { INTENT.on = !INTENT.on; store.set('sw-intent', INTENT.on ? 1 : 0); $('bPlans') && $('bPlans').setAttribute('aria-pressed', INTENT.on); }
{
  const _draw = drawOverlay;
  drawOverlay = function () { _draw(); if (GS.battle) { if (GS.phase === 'player' && !GS.busy) computeIntent(); drawIntent(); const w = $('lethal'); if (w) w.classList.toggle('on', !!(INTENT.lethal && INTENT.on && GS.phase === 'player' && !CAM.cine)); } };
  // a last word before the turn ends with Menon in reach of death
  const _end = endPlayerTurn;
  endPlayerTurn = async function () {
    if (GS.phase !== 'player' || GS.busy) return;
    computeIntent(true);
    if (INTENT.lethal && !GS.auto) { const hero = heroOf('A'); const k = await modal(`<h3>${esc(hero.name)} can die this turn</h3><p>The enemy can reach him with about <b style="color:var(--bad)">${INTENT.heroDmg}</b> damage, and he has <b>${Math.ceil(hero.hp)}</b> left. If he falls, the battle is lost.</p>`, [{ t: 'End the turn anyway' }, { t: 'Go back', c: 'gold' }]); if (k === 1) return; }
    return _end();
  };
  const _start = startTurn;
  startTurn = async function (side) {
    if (side === 'A' && GS.turn === 2 && GS.mode === 'story' && !GS.auto && !store.get('sw-tut3')) { store.set('sw-tut3', 1); GS.__tut3 = true; }
    if (side !== 'B') { const r = await _start(side); if (GS.__tut3 && GS.phase === 'player') { GS.__tut3 = false; await modal(`<h3>Reading the field</h3><p><b style="color:var(--cream)">Red arrows</b> show what each enemy company means to do next turn and roughly how hard it will hit. They change as you move, so you can step out of a blow or bait one. If ${esc(GS.heroName)} can be killed, the game tells you before you end the turn.</p><p><b style="color:var(--cream)">The forecast is honest.</b> Damage rolls a little either way, so it shows a range and the chance of a kill. A strike that says 64% will sometimes fail.</p><p><b style="color:var(--cream)">Fatigue.</b> Every fight tires a company; tired men hit and defend worse. Companies out of contact get their breath back. A fresh company can <b style="color:var(--cream)">relieve</b> a tired one beside it: they swap places, the tired men fall back to the second line.</p><p><b style="color:var(--cream)">Ground.</b> Every company has ground it likes and ground it hates. Select one and the hexes it can reach are marked with a green or red arrow. A phalanx in woods or water is a shadow of itself; cavalry want open plains; skirmishers love woods and hills, and foot soldiers hidden in a forest can't be seen from more than two hexes away.</p><p><b style="color:var(--cream)">Supplies.</b> Surgeon's kits, wine and pitch are bought in camp and used in place of an attack. <b style="color:var(--cream)">Chronicle</b>, top right, keeps a full account of the battle.</p>`, [{ t: 'Understood', c: 'gold' }]); } return r; }
    const mark = CHRON.length; const r = await _start(side);
    if (!GS.over) enemySummary(mark);
    return r;
  };
}
// skirmishers on standing orders keep out of reach
{
  const _ai = aiUnit;
  aiUnit = function (u, beh, mvOv) { if (GS.phase === 'drill' && u.side === 'A' && !u.ally && (u.cls === 'missile' || u.cls === 'skirm') && beh === 'advance') beh = 'skirmish'; return _ai(u, beh, mvOv); };
}

// ---- threat: how many enemy companies could strike a hex next turn ----
const THREAT = { key: '', side: '', map: null };
function threatAt(u, h) {
  const foes = GS.units.filter(o => alive(o) && o.side !== u.side && !o.routed && !(o.side === 'N' && u.side !== 'N' && o.ai === 'hold'));
  const key = u.side + '|' + foes.map(o => o.id + ':' + o.q + ',' + o.r).join(';');
  if (THREAT.key !== key) {
    const m = new Map();
    for (const f of foes) {
      const seen = new Set(), rg = f.cls === 'siege' ? new Map([[hexOf(f).i, { h: hexOf(f) }]]) : moveRange(f), mx = f.rng[1] + (f.rng[1] > 1 ? 1 : 0);
      for (const [, v] of rg) { if (mx <= 1) { for (const n of neighbors(v.h)) seen.add(n.i); } else for (const x of MAP.hex) if (hdist(v.h, x) <= mx) seen.add(x.i); }
      for (const i of seen) m.set(i, (m.get(i) || 0) + 1);
    }
    THREAT.key = key; THREAT.map = m;
  }
  return THREAT.map.get(h.i) || 0;
}
// ---- smarter enemy: fight together, finish the wounded, do not stand alone ----
function aiExtra(u, h, t, fc, beh, foes) {
  let s = 0; if (u.boss || u.hero) return s;
  let nE = 0, nF = 0; for (const n of neighbors(h)) { const o = unitAt(n); if (!o || o === u) continue; if (o.side !== u.side && !o.routed) nE++; else if (o.side === u.side) nF++; }
  if (!fc.ranged) { if (nE >= 2 && nF === 0) s -= 9 * (nE - 1); if (nE >= 3) s -= 6; }
  if (fc.dieP) s -= fc.dieP * 60;
  // the commander's head is worth a great deal
  if (t.hero && t.side === 'A' && !GS.war) { const hits = (INTENT.hits && INTENT.hits.get(t.id)) || 0; if (t.hp <= fc.a.dmg * 1.08 + hits * 0.5) s += clamp(30 * (GS.diff || 1) - 14, 4, 24) * AI_TUNE.hunt; }
  if (fatState(u) === 2 && !fc.ranged) s -= 8;
  return s;
}
async function aiWithdraw(u, P) {
  if (u.boss || u.hero || u.guard || u.cls === 'siege' || (u.side === 'A' && !u.ally)) return false;
  if (!AI_TUNE.withdraw || u.hp > u.maxhp * 0.28 || P.rg.size < 2) return false;
  if (P.best && P.best.t) { const f = forecast(u, P.best.t, P.best.h); if (f.killP > 0.5) return false; }
  if (Math.random() < 0.35) return false;
  let bh = P.myHex, bs = -1e9;
  for (const [, v] of P.rg) { const d = nearestDist(v.h, P.foes); const s = Math.min(d, 5) * 3 + (TER[v.h.t].heal ? 6 : 0) + terrDef(v.h, u) * 10 + neighbors(v.h).filter(n => { const o = unitAt(n); return o && o.side === u.side && o !== u; }).length * 1.5; if (s > bs) { bs = s; bh = v.h; } }
  if (bh === P.myHex) return false;
  await moveUnit(u, bh, P.rg); floatTxt(u.vx, u.hy + 3.2, u.vz, 'Falls back', 'warn'); chron(`${chronName(u)} fell back to lick their wounds.`, 'foe'); return true;
}

// ---- hud pieces ----
document.head.insertAdjacentHTML('beforeend', `<style>
#chron{position:fixed;right:calc(8px + var(--sr));top:calc(60px + var(--st));width:min(400px,calc(100vw - 16px));max-height:min(62vh,560px);display:none;flex-direction:column;z-index:30;padding:10px 12px}
#chron.on{display:flex}#chron .ch{display:flex;align-items:center;gap:8px;margin-bottom:6px}#chron .ch b{font:400 19px var(--hd);color:var(--gold);flex:1}
#chron .cb{overflow:auto;min-height:0;padding-right:4px}#chron h5{margin:10px 0 3px;font:700 11.5px var(--bd);letter-spacing:.12em;text-transform:uppercase;color:var(--terra2)}#chron h5:first-child{margin-top:0}
#chron p,#esum p{margin:2px 0;font-size:13.5px;line-height:1.38;color:#d9c7a8}#chron p b,#esum p b{color:#fff0d2}
#chron p.good,#esum p.good{color:#bfe39a}#chron p.bad,#esum p.bad{color:#f0a493}#chron p.gold,#esum p.gold{color:var(--gold)}#chron p.foe,#esum p.foe{color:#e6c2b2}
#esum{position:fixed;left:calc(8px + var(--sl));top:calc(74px + var(--st));max-width:min(360px,calc(100vw - 16px));z-index:25;padding:9px 12px;opacity:0;transform:translateY(-6px);transition:opacity .3s,transform .3s;pointer-events:none}
#esum.on{opacity:1;transform:none;pointer-events:auto;cursor:pointer}#esum>b{display:block;font:400 15px var(--hd);color:var(--gold);margin-bottom:3px}#esum small{display:block;color:var(--dim);margin-top:4px;font-size:12px}
#lethal{position:fixed;left:50%;transform:translateX(-50%);top:calc(64px + var(--st));z-index:24;padding:6px 14px;border:1px solid #b5402f;background:rgba(60,14,10,.9);color:#ffc7b8;border-radius:6px;font-weight:800;font-size:14px;display:none}
#lethal.on{display:block;animation:lpulse 1.4s ease-in-out infinite}@keyframes lpulse{50%{box-shadow:0 0 18px #ff5a3c80}}
.btn.sup{border-color:#6f8a4a}
.trpick{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:8px}.trpick div{border:1px solid #6b5240;border-radius:8px;padding:9px 11px;background:#21180f}.trpick b{display:block;font:400 18px var(--hd);color:var(--cream)}.trpick span{font-size:13.5px;color:#cbb895}
@media (max-width:560px){.trpick{grid-template-columns:1fr}}
.trs{display:flex;flex-wrap:wrap;gap:4px;margin:5px 0 2px}.trs span{font-size:12px;border:1px solid #6b5240;border-radius:999px;padding:2px 8px;color:#e9d9b8;background:#2a2016}
.fat{display:inline-block;width:46px;height:5px;background:#3a2c20;border-radius:3px;vertical-align:middle;margin-left:4px;overflow:hidden}.fat i{display:block;height:100%;background:#d98a3a}
</style>`);
function depthHud() {
  if ($('bChron')) return;
  $('topR').insertAdjacentHTML('afterbegin', `<button class="ib" id="bPlans" aria-pressed="true" title="Show what the enemy means to do (I)"><svg viewBox="0 0 24 24"><path d="M4 18C8 6 16 6 20 14" fill="none" stroke="currentColor" stroke-width="2"/><path d="M20 14l-5-1 3-4z" fill="currentColor"/></svg><span class="lbl">Plans</span></button><button class="ib" id="bChron" aria-pressed="false" title="Chronicle of the battle (L)"><svg viewBox="0 0 24 24"><path d="M6 4h11a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H6zM6 4a2 2 0 0 0-2 2v1h2M9 9h7M9 12h7M9 15h5" fill="none" stroke="currentColor" stroke-width="2"/></svg><span class="lbl">Chronicle</span></button>`);
  document.body.insertAdjacentHTML('beforeend', `<section id="chron" class="panel" aria-label="Chronicle"><div class="ch"><b>Chronicle</b><button class="btn" id="chronX">Close</button></div><div class="cb"></div></section><div id="esum" class="panel"></div><div id="lethal">Menon can be killed this turn</div>`);
  $('bChron').onclick = () => toggleChron(); $('chronX').onclick = () => toggleChron(false); $('esum').onclick = () => { $('esum').classList.remove('on'); toggleChron(true); };
  $('bPlans').onclick = toggleIntent; INTENT.on = store.get('sw-intent') !== 0; $('bPlans').setAttribute('aria-pressed', INTENT.on);
  addEventListener('keydown', e => { if (e.target && /INPUT|TEXTAREA/.test(e.target.tagName)) return; if (e.key === 'l' || e.key === 'L') toggleChron(); if (e.key === 'i' || e.key === 'I') toggleIntent(); });
}
// clear the chronicle when a new battle is set up
{ const _bb = beginBattle; beginBattle = async function () { CHRON.length = 0; GS.__chronMark = null; INTENT.sig = ''; INTENT.list = []; return _bb(); }; }
// unit card: fatigue, doctrines, supply
{
  const _card = renderCard;
  renderCard = function () {
    _card(); const el = $('card'), u = UI.info || GS.sel; if (!u || !alive(u) || !el.classList.contains('on')) return;
    const fs = fatState(u), tr = trOf(u), parts = [];
    parts.push(`<span>Fatigue <span class="fat"><i style="width:${Math.round(u.fat || 0)}%"></i></span>${fs ? ` <b style="color:#e8a060">${fs === 2 ? 'Exhausted' : 'Tired'}</b>` : ''}</span>`);
    if (u.pitch) parts.push('<span style="color:var(--gold)">Pitch ready</span>');
    if (u.oos) parts.push('<span style="color:var(--bad)">Out of supply</span>');
    const st = el.querySelector('.st'); if (st) st.insertAdjacentHTML('afterend', `<div class="who">${parts.join(' · ')}</div>${tr.length ? `<div class="trs">${tr.map(k => `<span title="${esc(TRAITS[k].d)}">${TRAITS[k].n}</span>`).join('')}</div>` : ''}`);
    const it = INTENT.list.filter(x => x.t === u); if (u.side === 'A' && it.length && GS.phase === 'player') st.insertAdjacentHTML('afterend', `<div class="who" style="color:#f0a493">${it.length} enemy compan${it.length > 1 ? 'ies mean' : 'y means'} to strike here, about ${it.reduce((a, x) => a + x.dmg, 0)} damage</div>`);
    const mine = INTENT.list.find(x => x.e === u); if (mine && GS.phase === 'player') st.insertAdjacentHTML('afterend', `<div class="who" style="color:#f0a493">Means to ${mine.ranged ? 'shoot at' : 'attack'} ${esc(mine.t.name)} next turn, about ${mine.dmg} damage</div>`);
  };
}

// enemy veterans have doctrines of their own
{
  const _mk = mkUnit;
  mkUnit = function (t, side, q, r, o = {}) { const u = _mk(t, side, q, r, o); if (side !== 'A' && !u.boss && !u.hero && u.lvl >= 5) { const n = clamp(Math.floor((u.lvl - 1) / 4) + (GS.diff > 1.1 ? 1 : 0) - (GS.diff < 0.9 ? 1 : 0) - (GS.mode === 'story' ? 1 : 0), 0, 2); for (let i = 0; i < n; i++) { const c = trChoices(u); if (c.length) (u.tr = u.tr || []).push(c[0]); } } return u; };
}
setTimeout(depthHud, 0);
