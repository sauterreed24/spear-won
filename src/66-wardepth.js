// ===== War mode depth: sieges, supply, envoys to neutral towns, unrest =====
const SUPPLY_R = 6;
function envoyCost(t) { return 50 + 20 * ((t.env && t.env.A) || 0); }
function nearestOwnTown(u) { let m = 99; for (const t of GS.war.towns) if (t.side === u.side) m = Math.min(m, hdist(u, t)); return m; }
function joinTown(t, side) {
  const W = GS.war, fac = side === 'A' ? W.pfac : W.foe, o = unitAt(t);
  if (o && o.side === 'N') { o.side = side; o.ai = side === 'A' ? null : 'hold'; o.guard = side === 'A' ? 0 : 1; o.acted = true; o.order = 'hold'; }
  t.side = side; t.own = fac; t.fav = null; t.unrest = 0; makeStruct(t);
  bigBanner(`${t.name} joins ${FAC[fac].n}`, side === 'A' ? 'gold' : 'red'); sfx('horn'); fxBurst(t.x, t.y + 2, t.z, 40, 0xeabd45, 'gold', 2.4);
  W.log.push(`Turn ${GS.turn}: ${t.name} joined ${FAC[fac].n} by treaty`); chron(`${t.name} sent its oath and its militia to ${FAC[fac].n}.`, side === 'A' ? 'good' : 'bad');
}
function afterCapture(t, prev) {
  const b = GS.war.bld[t.i]; const tk = GS.war.taken || (GS.war.taken = { A: 0, B: 0 }); if ((prev === 'A' || prev === 'B') && t.side !== prev) tk[t.side]++; t.unrest = prev === 'N' ? 2 : 3; t.capT = GS.turn; t.siege = null; t.fav = null;
  if (b && b.walls > 0 && t.__stormed) { b.walls--; } t.__stormed = false;
  chron(`${t.name} fell to ${FAC[t.own].n}. The townspeople will be restless for a while.`, t.side === 'A' ? 'good' : 'bad');
}
{
  const _onMove = warOnMove;
  warOnMove = function (u, h) {
    if (h.t !== 'town' || h.side === u.side || u.side === 'N') return;
    const W = GS.war, walls = (W.bld[h.i] && W.bld[h.i].walls) || 0;
    if (walls > 0) {
      if (h.siege && h.siege.side === u.side) return;
      h.siege = { side: u.side, left: walls }; const n = h.siege.left;
      if (u.side === 'A' && !u.hero) u.order = 'hold';
      bigBanner(`Siege of ${h.name}: hold it ${n} turn${n > 1 ? 's' : ''}`, u.side === 'A' ? 'gold' : 'red'); sfx('horn');
      chron(`${chronName(u)} laid siege to ${h.name}. The walls hold out for ${n} turn${n > 1 ? 's' : ''} unless the besiegers are driven off.`, u.side === 'A' ? 'gold' : 'bad');
      return;
    }
    const prev = h.side; _onMove(u, h); afterCapture(h, prev);
  };
  const _inc = townIncome;
  townIncome = function (t) { let g = _inc(t); if (t.unrest > 0) g *= 0.5; if (t.siege) g *= 0.5; return Math.round(g); };
  const _turn = warTurnStart;
  warTurnStart = function (side) {
    const W = GS.war;
    if (side !== 'N') {
      // sieges run on the besieger's turn; a besieger who has left lifts the siege
      for (const t of W.towns) {
        if (!t.siege) continue; const u = unitAt(t);
        if (!u || u.side !== t.siege.side) { chron(`The siege of ${t.name} was lifted.`, t.side === 'A' ? 'good' : ''); t.siege = null; continue; }
        if (t.siege.side !== side) continue;
        const eng = sideUnits(side).filter(o => o.cls === 'siege' && hdist(o, t) <= 2).length; t.siege.left -= 1 + (eng ? 1 : 0);
        if (t.siege.left <= 0) { const prev = t.side; t.siege = null; t.__stormed = true; _onMove(u, t); afterCapture(t, prev); }
        else floatTxt(t.x, t.y + 5, t.z, `Siege: ${t.siege.left} more turn${t.siege.left > 1 ? 's' : ''}`, 'warn');
      }
      // restless towns may throw out a garrison that is not there
      for (const t of W.towns) if (t.side === side && t.unrest > 0 && t.capT !== GS.turn) {
        t.unrest--; const held = unitAt(t) && unitAt(t).side === side, near = neighbors(t).some(n => { const o = unitAt(n); return o && o.side === side; });
        if (!held && !near && !t.cap && Math.random() < 0.12) { t.side = 'N'; t.own = 'neu'; t.unrest = 0; makeStruct(t); if (!unitAt(t)) mkUnit('militia', 'N', t.q, t.r, { fac: 'neu', guard: 1, ai: 'hold', lvl: 2 }); bigBanner(`${t.name} rises and shuts its gates`, side === 'A' ? 'red' : 'gold'); chron(`${t.name} rose against ${FAC[side === 'A' ? W.pfac : W.foe].n} and declared itself free.`, side === 'A' ? 'bad' : 'good'); W.log.push(`Turn ${GS.turn}: ${t.name} revolted`); }
      }
      // supply: armies far from their own towns go hungry
      let hungry = 0;
      for (const u of sideUnits(side)) { if (u.side === 'N') continue; const d = nearestOwnTown(u); u.oos = d > SUPPLY_R; if (u.oos) { const v = Math.max(3, Math.round(u.maxhp * 0.06)); u.hp = Math.max(1, u.hp - v); u.mor -= 5; syncFigs(u); floatTxt(u.vx, u.hy + 3.2, u.vz, 'Hungry -' + v, 'hurt'); hungry++; } }
      if (hungry && side === 'A') chron(`${hungry} compan${hungry > 1 ? 'ies are' : 'y is'} more than ${SUPPLY_R} hexes from any of your towns and went hungry.`, 'bad');
    }
    return _turn(side);
  };
  const _ai = warAI;
  warAI = function () {
    _ai(); const W = GS.war, P = PERS[W.foe] || PERS.car;
    for (const u of sideUnits('B')) { const h = hexOf(u); if (h.t === 'town' && h.siege && h.siege.side === 'B') { u.ai = 'hold'; u.sieging = true; } else if (u.sieging) { u.ai = null; u.sieging = false; } }
    // the enemy courts the neutral towns too; a merchant city does it most
    const court = { car: 0.55, rom: 0.3, syr: 0.35 }[W.foe] || 0.3, neu = W.towns.filter(t => t.side === 'N');
    if (neu.length && Math.random() < court) { const t = neu.sort((a, b) => hdist(a, W.capB) - hdist(b, W.capB))[0], c = 50 + 20 * ((t.env && t.env.B) || 0); if (W.gold.B > c + warUpkeep('B') * 2 + 80) { W.gold.B -= c; t.fav = t.fav || { A: 0, B: 0 }; t.env = t.env || { A: 0, B: 0 }; t.env.B++; t.fav.B += 30; t.fav.A = Math.max(0, t.fav.A - 10); chron(`Envoys from ${FAC[W.foe].n} brought gifts to ${t.name}.`, 'foe'); if (t.fav.B >= 100) joinTown(t, 'B'); } }
  };
}
// ---- envoys: the hero, near a free town, can send gifts instead of soldiers ----
function envoyTowns(u) { if (!GS.war || !u || !u.hero || u.side !== 'A') return []; return GS.war.towns.filter(t => t.side === 'N' && hdist(u, t) <= 3); }
async function sendEnvoys(u, t) {
  const W = GS.war, c = envoyCost(t); if (W.gold.A < c) return; W.gold.A -= c; t.fav = t.fav || { A: 0, B: 0 }; t.env = t.env || { A: 0, B: 0 }; t.env.A++;
  const gain = 34 + (hdist(u, t) <= 1 ? 8 : 0) + Math.round(Math.max(0, u.lvl - 4) * 1.5); t.fav.A += gain; t.fav.B = Math.max(0, t.fav.B - 12);
  sfx('coin'); floatTxt(t.x, t.y + 4.5, t.z, `Goodwill +${gain}`, 'heal'); chron(`${u.name} sent envoys and silver to ${t.name}. Goodwill ${Math.min(100, t.fav.A)} in 100.`, 'gold');
  u.acted = true; if (t.fav.A >= 100) joinTown(t, 'A'); await finishUnit(u);
}
{
  const _ra = renderActs;
  renderActs = function () {
    _ra(); const u = GS.sel; if (!GS.war || GS.phase !== 'player' || GS.busy || !u || u.acted) return;
    const row = $('actRow'), html = envoyTowns(u).map(t => { const c = envoyCost(t); return `<button class="btn gold" data-a="env:${t.i}" ${GS.war.gold.A < c ? 'disabled' : ''} title="Gifts and promises. At 100 goodwill the town joins you with its militia.">Envoys to ${esc(t.name)} · ${DR(c)}</button>`; }).join('');
    if (html) { const w = row.querySelector('[data-a="wait"]'); if (w) w.insertAdjacentHTML('beforebegin', html); else row.insertAdjacentHTML('beforeend', html); }
  };
  const _da = doAct;
  doAct = async function (k) { if (k.startsWith('env:')) { sfx('click'); const t = MAP.hex[+k.slice(4)]; if (t) await sendEnvoys(GS.sel, t); return; } return _da(k); };
  const _ov = drawOverlay;
  drawOverlay = function () {
    _ov(); if (!GS.war || CAM.cine) return; OX.save(); OX.textAlign = 'center'; OX.font = `800 ${Math.round(11.5 * UISCALE)}px "Alegreya Sans",sans-serif`;
    for (const t of GS.war.towns) {
      const tags = []; if (t.siege) tags.push([`Siege ${t.siege.left}`, '#ffb35c']); if (t.unrest > 0) tags.push([`Unrest ${t.unrest}`, '#e08a6a']);
      if (t.side === 'N' && t.fav && (t.fav.A > 0 || t.fav.B > 0)) tags.push([`Goodwill ${Math.min(100, t.fav.A)}${t.fav.B ? ` · rival ${Math.min(100, t.fav.B)}` : ''}`, '#eabd45']);
      if (!tags.length) continue; const s = toScreen(t.x, t.y + 4.2, t.z); if (!s) continue; const U = UISCALE; let y = s[1] + 16 * U;
      for (const [txt, col] of tags) { const w = OX.measureText(txt).width + 10; OX.fillStyle = 'rgba(15,10,8,.78)'; OX.fillRect(s[0] - w / 2, y - 10 * U, w, 14 * U); OX.fillStyle = col; OX.fillText(txt, s[0], y + 1.5 * U); y += 15 * U; }
    }
    OX.restore();
  };
  // the town screen: its mood, and the quartermaster where there is a market
  const _th = townHTML;
  townHTML = function (h) {
    let html = _th(h); const W = GS.war, b = W.bld[h.i], S = supStore(), n = supCount();
    const notes = []; if (h.unrest > 0) notes.push(`Restless for ${h.unrest} more turn${h.unrest > 1 ? 's' : ''}: income halved, and with no company in or beside the town it may revolt.`); if (h.siege) notes.push(`Under siege: income halved. ${h.siege.left} turn${h.siege.left > 1 ? 's' : ''} until it falls.`);
    const qm = (b.market || 0) > 0 ? `<p class="tl">Quartermaster</p><div class="opts">${Object.entries(SUP).map(([k, d]) => `<button class="opt bld" data-wsup="${k}" ${W.gold.A < d.cost || n >= SUP_MAX ? 'aria-disabled="true"' : ''}><b>${d.n}</b><small>${COIN}${DR(d.cost)} · carried ${S[k] || 0}</small></button>`).join('')}</div>` : `<p class="small" style="margin-top:10px">Build a market here to buy supplies for the army.</p>`;
    html = html.replace('<div class="tgrid">', `${notes.length ? `<p class="dn" style="margin:4px 0 8px">${notes.join(' ')}</p>` : ''}<div class="tgrid">`);
    const i = html.lastIndexOf('<p class="tl">Build</p>'); if (i >= 0) html = html.slice(0, i) + qm + html.slice(i);
    return html;
  };
  document.addEventListener('click', e => {
    const b = e.target.closest('#modalIn [data-wsup]'); if (!b || !GS.war || !UI.townHex || b.getAttribute('aria-disabled') === 'true') return;
    const k = b.dataset.wsup, S = supStore(); if (GS.war.gold.A < SUP[k].cost || supCount() >= SUP_MAX) return; GS.war.gold.A -= SUP[k].cost; S[k] = (S[k] || 0) + 1; sfx('coin'); uiDirty = true; redrawTown();
  });
}
// gifts in one hand and a sword in the other: attacking a free town's militia ruins the goodwill bought there
{
  const _atk = doAttack;
  doAttack = async function (a, d, opts) {
    if (GS.war && d.side === 'N' && a.side !== 'N') { const t = GS.war.towns.find(t => t.side === 'N' && hdist(t, d) <= 1); if (t && t.fav && t.fav[a.side] > 0) { t.fav[a.side] = Math.max(0, t.fav[a.side] - 60); chron(`${t.name} will not forget that ${FAC[a.side === 'A' ? GS.war.pfac : GS.war.foe].n} attacked it. Goodwill falls to ${t.fav[a.side]}.`, a.side === 'A' ? 'bad' : ''); } }
    return _atk(a, d, opts);
  };
}
// ---- how a war ends: the capital falls, the island is mostly yours, or their army is gone and they sue for peace ----
const WAR_SHARE = 0.66;
function warShare(side) { const T = GS.war.towns; return T.filter(t => t.side === side).length / T.length; }
function fieldArmy(side) { return sideUnits(side).filter(u => !u.hero && u.t !== 'militia' && hexOf(u).t !== 'town'); }
function warVerdict() {
  const W = GS.war; if (!W) return null;
  if (W.capB.side === 'A') { W.endWhy = 'capital'; return 'win'; }
  if (W.capA.side === 'B') { W.endWhy = 'capital'; return 'lose'; }
  const tk = W.taken || { A: 0, B: 0 };
  if (warShare('A') >= WAR_SHARE && (tk.A >= 2 && GS.turn >= 18 || GS.turn >= 22)) { W.endWhy = 'share'; return 'win'; }
  if (warShare('B') >= WAR_SHARE && (tk.B >= 2 && GS.turn >= 18 || GS.turn >= 22)) { W.endWhy = 'share'; return 'lose'; }
  if (GS.turn >= 6 && GS.turnSide === 'A' && warShare('A') >= 0.5 && !fieldArmy('B').length && sideUnits('B').filter(u => u.t !== 'militia').length <= W.towns.filter(t => t.side === 'B').length) { W.endWhy = 'army'; return 'win'; }
  if (GS.turn >= 6 && GS.turnSide === 'B' && warShare('B') >= 0.5 && !fieldArmy('A').length && !heroOf('A') && sideUnits('A').filter(u => u.t !== 'militia').length <= W.towns.filter(t => t.side === 'A').length) { W.endWhy = 'army'; return 'lose'; }
  return null;
}
{
  const _sw = startWar;
  startWar = function (foe, size) {
    const r = _sw(foe, size), W = GS.war;
    if (GS.battle && W) { GS.battle.check = warVerdict; GS.battle.obj = () => `Take ${W.capB.name}, hold two towns in three after taking two of theirs (you have ${GS.war.towns.filter(t => t.side === 'A').length} of ${GS.war.towns.length}, taken ${(GS.war.taken || { A: 0 }).A}), or destroy their army. Hold ${W.capA.name}.`; }
    return r;
  };
}
