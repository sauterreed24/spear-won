// ===== ground: what each kind of soldier can and cannot do on each kind of ground =====
// a = attacking from this ground, d = defending on it. Drawn from how these troops actually fought.
const OPEN = new Set(['plain', 'meadow', 'farm', 'road', 'sand', 'camp']);
const GROUND = {
  pike: { forest: [0.7, 0.75, 'Pikes tangled in the trees'], hill: [0.82, 0.85, 'The line breaks on the slope'], marsh: [0.7, 0.75, 'Pikes in the marsh'], river: [0.7, 0.72, 'Pikes in the water'], ford: [0.78, 0.8, 'Pikes in the water'], town: [0.75, 0.8, 'No room for the pikes'], ruin: [0.75, 0.8, 'No room for the pikes'], temple: [0.78, 0.82, 'No room for the pikes'], fort: [0.88, 0.95, 'Cramped behind walls'] },
  spear: { forest: [0.85, 0.9, 'Shield wall broken by trees'], marsh: [0.8, 0.85, 'Bad footing'], river: [0.82, 0.85, 'Fighting in the water'], ford: [0.9, 0.9, 'Fighting in the water'] },
  heavy: { town: [1.1, 1.05, 'Close work suits them'], ruin: [1.1, 1.05, 'Close work suits them'], fort: [1.1, 1, 'Close work suits them'], temple: [1.05, 1.05, 'Close work suits them'], hill: [1.05, 1, 'Sure on rough ground'], marsh: [0.82, 0.85, 'Bad footing'], river: [0.88, 0.88, 'Fighting in the water'] },
  skirm: { forest: [1.2, 1.25, 'At home in the woods'], hill: [1.15, 1.2, 'At home in the hills'], marsh: [1.1, 1.15, 'Light enough for the marsh'], ruin: [1.1, 1.15, 'Cover among the stones'], plain: [1, 0.9, 'Exposed in the open'], meadow: [1, 0.9, 'Exposed in the open'], farm: [1, 0.92, 'Exposed in the open'], sand: [1, 0.9, 'Exposed in the open'] },
  missile: { hill: [1.1, 1.05, 'Shooting from above'], marsh: [0.85, 0.9, 'Poor footing'], river: [0.8, 0.85, 'Wet strings, poor footing'], ford: [0.88, 0.9, 'Poor footing'], town: [1.05, 1.1, 'Roofs and walls to shoot from'] },
  cav: { plain: [1.15, 1, 'Room to ride'], meadow: [1.15, 1, 'Room to ride'], farm: [1.1, 1, 'Room to ride'], road: [1.1, 1, 'Room to ride'], sand: [0.95, 0.95, 'Soft sand'], forest: [0.65, 0.8, 'Horses in the trees'], hill: [0.85, 0.9, 'Riding uphill'], marsh: [0.6, 0.72, 'Horses bogged down'], river: [0.7, 0.78, 'Horses in the water'], ford: [0.8, 0.85, 'Horses in the water'], town: [0.7, 0.8, 'Horses in the streets'], ruin: [0.7, 0.8, 'Horses among the stones'], temple: [0.7, 0.8, 'Horses in the sanctuary'], fort: [0.75, 0.85, 'Horses behind walls'] },
  lcav: { plain: [1.1, 1.05, 'Room to wheel'], meadow: [1.1, 1.05, 'Room to wheel'], farm: [1.05, 1.05, 'Room to wheel'], forest: [0.8, 0.9, 'Horses in the trees'], marsh: [0.75, 0.85, 'Horses bogged down'], river: [0.8, 0.85, 'Horses in the water'], town: [0.75, 0.85, 'Horses in the streets'], ruin: [0.8, 0.85, 'Horses among the stones'] },
  ele: { plain: [1.1, 1, 'Open ground for a charge'], meadow: [1.1, 1, 'Open ground for a charge'], forest: [0.6, 0.8, 'Elephants in the trees'], hill: [0.8, 0.9, 'Elephants on the slope'], marsh: [0.55, 0.7, 'Bogged down'], river: [0.75, 0.85, 'Elephants in the water'], town: [0.7, 0.8, 'Elephants in the streets'], ruin: [0.7, 0.8, 'Elephants among the stones'], sand: [0.9, 1, 'Soft sand'] },
  chariot: { plain: [1.15, 1, 'Level ground'], road: [1.15, 1, 'Level ground'], meadow: [1.1, 1, 'Level ground'], sand: [0.85, 0.9, 'Wheels in the sand'], farm: [0.95, 1, 'Furrows'], town: [0.5, 0.6, 'Chariots in the streets'], ruin: [0.5, 0.6, 'Wheels among the stones'], river: [0.5, 0.6, 'Wheels in the water'], ford: [0.6, 0.7, 'Wheels in the water'], camp: [0.7, 0.8, 'Tents and ropes'] },
  siege: { marsh: [0.85, 0.85, 'Sinking in the marsh'], river: [0.8, 0.8, 'Engines in the water'] },
};
// muddy ground after rain: the horse and the elephant suffer first
const MUD = new Set(['plain', 'meadow', 'farm', 'sand', 'camp']);
function groundClass(u) { if (u.cls === 'hero') return u.mounted ? 'cav' : 'heavy'; return u.cls; }
function groundOf(u, h) {
  const row = GROUND[groundClass(u)] || {}; let a = 1, d = 1; const why = [];
  const e = row[h.t]; if (e) { a *= e[0]; d *= e[1]; why.push(e[2]); }
  if (wxWet() && MUD.has(h.t) && ['cav', 'lcav', 'ele', 'chariot'].includes(groundClass(u))) { const k = WX.k === 'storm' ? 0.85 : 0.9; a *= k; why.push('Mud underfoot'); }
  if (u.cls === 'hero' && e) { a = 1 - (1 - a) * 0.6; d = 1 - (1 - d) * 0.6; } // the officer and his guard cope better than a whole company
  return { a, d, why: why.join(', ') };
}
function formedGround(h) { return OPEN.has(h.t) || h.t === 'fort' || h.t === 'gate'; }
function groundScore(u, h) { const g = groundOf(u, h); return (g.a - 1) + (g.d - 1); }
// hooks into the strike
function groundAtk(a, d, aHex, dHex, ranged, counter, mods) {
  let k = 1; const add = (n, v) => { k *= v; mods.push([n, v]); };
  const g = groundOf(a, aHex); if (Math.abs(g.a - 1) > 0.001) add(g.why, g.a);
  if (!ranged) {
    if (TER[aHex.t].water && !TER[dHex.t].water && a.cls !== 'siege') add('Fighting up the bank', 0.85);
    if (TER[dHex.t].high && !TER[aHex.t].high) add('Attacking uphill', 0.88);
  }
  return k;
}
function groundDef(d, a, dHex, ranged, mods) {
  let k = 1; const g = groundOf(d, dHex); if (Math.abs(g.d - 1) > 0.001) { k *= g.d; mods.push([(d.side === a.side ? '' : 'Defender: ') + g.why.charAt(0).toLowerCase() + g.why.slice(1), 1 / g.d]); }
  return k;
}
// rain swells the rivers
{
  const _sc = stepCost;
  stepCost = function (u, h) { let c = _sc(u, h); if (c < 99 && wxWet()) { if (h.t === 'river') c += WX.k === 'storm' ? 3 : 2; else if (h.t === 'ford' || h.t === 'marsh') c += 1; } return c; };
}
// the forecast and the AI see all of this through calc; movement prefers good ground
function groundPref(u, h) { return groundScore(u, h) * 4; }
// the ground under a company, in words, for the card and the tile tip
function groundLine(u, h) {
  const g = groundOf(u, h); if (Math.abs(g.a - 1) < 0.01 && Math.abs(g.d - 1) < 0.01) return '';
  const p = x => (x >= 1 ? '+' : '\u2212') + Math.round(Math.abs(x - 1) * 100) + '%';
  const good = g.a + g.d > 2.001;
  return `<span style="color:${good ? 'var(--ok)' : '#f0a493'}">${esc(g.why)}: attack ${p(g.a)}, defence ${p(g.d)}</span>`;
}
// a plain-words summary of where each kind of troops is strong or weak, for the info panels
const GROUND_SUM = {
  pike: ['Level open ground.', 'Woods, hills, marsh, rivers, towns and ruins break the line: much weaker there, and the pike wall is lost.'],
  spear: ['Open ground and hills.', 'Woods, marsh and rivers break up the shield wall.'],
  heavy: ['Towns, ruins, forts and broken ground: close work.', 'Marsh and rivers.'],
  skirm: ['Woods, hills, marsh and ruins.', 'Open plains, where horsemen can catch them.'],
  missile: ['Hills, and towns with walls to shoot from.', 'Marsh and rivers.'],
  cav: ['Open plains, meadows and roads.', 'Woods, marsh, rivers, towns and steep hills. Mud after rain.'],
  lcav: ['Open ground, where they can wheel away.', 'Woods, marsh and streets.'],
  ele: ['Open, level ground.', 'Woods, marsh, slopes and streets. Mud after rain.'],
  chariot: ['Flat, level, firm ground.', 'Anything else. Cannot enter woods, hills or marsh at all.'],
  siege: ['Anywhere it can be set up.', 'Marsh and rivers.'],
};
{
  const _info = infoHTML;
  infoHTML = function (key) {
    let html = _info(key); const [kind, k] = key.split(':'); if (kind !== 'u' || !UT[k]) return html;
    const s = GROUND_SUM[UT[k].cls]; if (!s) return html;
    return html.replace(/<\/div>\s*$/, `<p class="ih" style="font-style:normal"><b style="color:var(--cream)">Ground.</b> Strong on ${s[0].charAt(0).toLowerCase() + s[0].slice(1)} Weak in ${s[1].charAt(0).toLowerCase() + s[1].slice(1)}</p></div>`);
  };
  const _card = renderCard;
  renderCard = function () {
    _card(); const el = $('card'), u = UI.info || GS.sel; if (!u || !alive(u) || !el.classList.contains('on')) return;
    const line = groundLine(u, hexOf(u)); if (!line) return;
    const who = [...el.querySelectorAll('.who')].find(w => /cover|order costs|defence|Plain|Meadow|Forest|Hill|River|Ford|Beach|Marsh|Road|Town|Fort|Sanctuary|Camp|Ruins|Wheat/.test(w.textContent));
    (who || el.querySelector('.st')).insertAdjacentHTML('afterend', `<div class="who">${line}</div>`);
  };
}
// ---- on the map: where the selected company would fight well or badly ----
function drawGround() {
  const u = GS.sel; if (!u || GS.phase !== 'player' || CAM.cine || UI.mode !== 'move' || !UI.range || u.side !== 'A') return;
  OX.save(); OX.textAlign = 'center'; OX.font = '900 13px "Alegreya Sans",sans-serif';
  for (const [, v] of UI.range) {
    const h = v.h, sc = groundScore(u, h); if (Math.abs(sc) < 0.04) continue;
    const s = toScreen(h.x, h.y + 0.35, h.z); if (!s) continue;
    const good = sc > 0, big = Math.abs(sc) > 0.3;
    OX.fillStyle = 'rgba(14,9,6,.62)'; OX.beginPath(); OX.arc(s[0], s[1], big ? 8.5 : 7, 0, Math.PI * 2); OX.fill();
    OX.fillStyle = good ? '#a9e07e' : big ? '#ff8d6e' : '#f2b37a'; OX.fillText(good ? '\u25b2' : '\u25bc', s[0], s[1] + 4.5);
  }
  OX.restore();
}
{ const _d = drawOverlay; drawOverlay = function () { _d(); if (GS.battle) drawGround(); }; }
// a charge needs room: no charge bonus on broken ground, and the player is told once why
{
  const _mv = moveUnit;
  moveUnit = async function (u, h, rg) {
    await _mv(u, h, rg);
    if (u.charged && !OPEN.has(hexOf(u).t)) { u.charged = false; if (u.side === 'A' && !GS.auto && !GS.__noChargeTold) { GS.__noChargeTold = 1; floatTxt(u.vx, u.hy + 3.6, u.vz, 'No room to charge here', 'warn'); } }
  };
}
// ---- the look of it: men wade in rivers and marsh; dust, mud or spray where they walk ----
function wadeY(x, z, u) {
  const g = H(x, z); if (g >= -0.25) return GY(x, z);
  const deep = u && (u.cls === 'ele' || u.mounted) ? 0.95 : 0.7; return Math.max(g, -0.25 - deep);
}
function stepFX(x, z, big, u) {
  const q = wAx(x, z), h = hexAt(q[0], q[1]), t = h ? h.t : 'plain', y = GY(x, z) + 0.12;
  if (H(x, z) < -0.2 || t === 'river' || t === 'ford') { fxBurst(x, -0.22, z, big ? 3 : 2, 0xdfeef0, 'splash', 0.45); return; }
  if (t === 'marsh') { fxBurst(x, y, z, 1, 0x5d5238, 'step', 0.25); return; }
  if (wxWet()) { if (Math.random() < 0.5) fxBurst(x, y, z, 1, 0x6e5f45, 'step', 0.18); return; }
  const col = t === 'sand' ? 0xe6d3a4 : t === 'farm' ? 0xcdb46a : t === 'road' ? 0xc2a27a : t === 'forest' ? 0x7a6a45 : t === 'meadow' ? 0xa39a6e : 0xb8a27e;
  const amt = t === 'meadow' || t === 'forest' ? 0.5 : 1; if (Math.random() < amt) fxBurst(x, y, z, 1, col, 'step', t === 'sand' || t === 'road' ? 0.45 : 0.35); // footfalls stir a little dust; a charge's dust comes from its own burst
}
// ---- tips: what a piece of ground favours, and how the selected company would fare on it ----
function groundTip(t) {
  const good = [], bad = [];
  for (const c in GROUND) { const e = GROUND[c][t]; if (!e) continue; const s = e[0] + e[1] - 2; if (s > 0.04) good.push(CLS[c].toLowerCase()); else if (s < -0.04) bad.push(CLS[c].toLowerCase()); }
  const out = []; if (good.length) out.push(`<span style="color:var(--ok)">Suits ${good.join(', ')}</span>`); if (bad.length) out.push(`<span style="color:#f0a493">Bad for ${bad.join(', ')}</span>`);
  if (TER[t].water && wxWet()) out.push('<span style="color:#9fd0ff">Swollen by the rain: slower to cross</span>');
  return out.join('<br>');
}
{
  const _ti = tileInfo;
  tileInfo = function (h) { _ti(h); if (!h) return; const el = $('tip'), g = groundTip(h.t); if (g && el.style.display !== 'none') el.insertAdjacentHTML('beforeend', '<br>' + g); };
  const _hv = hoverAt;
  hoverAt = function (x, y) {
    _hv(x, y); const u = GS.sel, h = UI.hover, el = $('tip'); if (!el) return;
    if (u && u.side === 'A' && UI.mode === 'move' && h && UI.range && UI.range.has(h.i)) { const line = groundLine(u, h); if (line) { el.innerHTML = `<b>${esc(TER[h.t].n)}</b><br>${line}`; el.style.display = 'block'; clearTimeout(tileInfo.t); tileInfo.t = setTimeout(() => el.style.display = 'none', 2200); } }
  };
}
// ---- woods hide foot soldiers: the enemy cannot target what it cannot see ----
const FOOT = new Set(['heavy', 'spear', 'pike', 'skirm', 'missile', 'hero']);
function concealed(u) { if (!u || u.side !== 'A' || u.revealed || !FOOT.has(u.cls) || u.mounted) return false; const h = hexOf(u); if (h.t !== 'forest') return false; return !neighbors(h).some(n => { const o = unitAt(n); return o && o.side !== u.side && alive(o); }); }
{
  const _pick = aiPick;
  aiPick = function (u, beh, mvOv) {
    if (u.side === 'A') return _pick(u, beh, mvOv);
    const hid = GS.units.filter(o => alive(o) && concealed(o) && hdist(o, u) > 2); if (!hid.length) return _pick(u, beh, mvOv);
    // with nothing in sight the enemy still marches on where it last knew the army to be
    if (!GS.units.some(o => alive(o) && o.side !== u.side && !hid.includes(o))) return _pick(u, beh, mvOv);
    // hide them for the length of this decision
    for (const o of hid) o.__hp = o.hp, o.hp = 0; let r; try { r = _pick(u, beh, mvOv); } finally { for (const o of hid) o.hp = o.__hp; }
    if (r && r.foes) r.foes = GS.units.filter(o => alive(o) && o.side !== u.side && !hid.includes(o)); return r;
  };
  const _atk = doAttack;
  doAttack = async function (a, d, opts) { const amb = concealed(a) && !a.ambush; if (amb) { a.ambush = true; chron(`${a.name} struck from hiding in the woods.`, 'good'); } try { return await _atk(a, d, opts); } finally { if (amb) a.ambush = false; a.revealed = true; } };
  const _dt = depthTurn;
  depthTurn = function (u) { _dt(u); if (u.side === 'A') u.revealed = false; };
  const _card = renderCard;
  renderCard = function () { _card(); const el = $('card'), u = UI.info || GS.sel; if (!u || !alive(u) || !el.classList.contains('on') || !concealed(u)) return; const st = el.querySelector('.st'); if (st) st.insertAdjacentHTML('afterend', '<div class="who" style="color:#a9e07e">Hidden in the woods: the enemy cannot see them from more than two hexes away. Their first blow is an ambush.</div>'); };
}
// ---- slow going: companies slog through marsh and rivers ----
{
  const _am = animMove;
  animMove = async function (u, path) {
    if (!path || path.length < 2) return _am(u, path);
    const slow = path.slice(1).some(h => stepCost(u, h) >= 5); if (!slow) return _am(u, path);
    const sp0 = u.mounted ? 10 : u.cls === 'siege' ? 3.5 : 6.5;
    u.mvSpeed = sp0; for (let i = 1; i < path.length; i++) { const c = stepCost(u, path[i]); u.__slog = c >= 5 ? 0.55 : c >= 3 ? 0.8 : 1; await _am(u, [path[i - 1], path[i]]); }
    u.__slog = 1;
  };
}
// ---- undo is for a change of mind, not a free capture: a move that changed the world cannot be taken back ----
function worldSig(except) {
  const parts = [GS.units.length, GS.units.filter(u => u !== except && alive(u)).map(u => u.id + ':' + u.q + ',' + u.r + ':' + Math.round(u.hp) + (u.side)).join(';')];
  if (GS.war) parts.push(GS.war.towns.map(t => t.side + (t.siege ? 's' + t.siege.left : '')).join(''), Math.round(GS.war.gold.A));
  if (GS.battle) { try { parts.push(JSON.stringify(Object.fromEntries(Object.entries(GS.battle).filter(([k, v]) => v == null || typeof v !== 'object' && typeof v !== 'function')))); } catch (e) { } }
  parts.push(CHRON.length); return parts.join('|');
}
{
  const _cm = commitMove;
  commitMove = async function (u, h) { const before = worldSig(u); UI.noUndo = false; await _cm(u, h); if (worldSig(u) !== before) UI.noUndo = true; };
  const _sel = selectUnit;
  selectUnit = function (u) { UI.noUndo = false; return _sel(u); };
  const _ra = renderActs;
  renderActs = function () { _ra(); if (UI.noUndo || (GS.sel && GS.sel.pitch)) { const b = $('actRow').querySelector('[data-a="undo"]'); if (b) b.remove(); } };
  const _da = doAct;
  doAct = async function (k) { if (k === 'undo' && (UI.noUndo || (GS.sel && GS.sel.pitch))) return; return _da(k); };
}
