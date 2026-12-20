// ===== pace: Hurry during the enemy's turn, and quicker marches =====
// While the enemy (or your own companies on standing orders) move, End turn becomes Hurry. Pressing it runs the
// game clock three times faster, skips the battle-scene close-ups, and stays on for later enemy turns of that battle. Only the show
// speeds up: every roll, move and blow is the same, and the chronicle records all of it.
// PACE.classic (tests only) turns all of this off, to prove the new pacing ends every turn exactly as the old one did
// Hurry sticks: once pressed it carries into every later enemy turn of the same battle, until you tap Hurrying to
// watch at normal speed again. A new battle starts at normal speed.
const PACE = { on: false, stick: false, gen: -1, K: 3, classic: false, k() { return this.on ? this.K : 1; } };
const canHurry = () => !GS.auto && !!GS.battle && !GS.over && (GS.phase === 'enemy' || GS.phase === 'drill');
PACE.hurry = function () { if (PACE.on || !canHurry()) return; PACE.on = true; PACE.stick = true; PACE.gen = GS.gen; uiDirty = true; };
PACE.normal = function () { PACE.on = false; PACE.stick = false; uiDirty = true; };
// the clock: one multiply per frame. Hurry pauses on your turn and picks up again on the next enemy turn; a new battle or quitting ends it.
{
  const _tick = tick;
  tick = function (dt, render) {
    if (PACE.stick && GS.gen !== PACE.gen) PACE.stick = false;
    if (PACE.on && (GS.gen !== PACE.gen || !canHurry())) { PACE.on = false; uiDirty = true; }
    else if (!PACE.on && PACE.stick && canHurry()) { PACE.on = true; uiDirty = true; }
    return _tick(PACE.on ? dt * PACE.K : dt, render);
  };
}
// End turn and Enter press Hurry while the enemy moves; Space too, unless someone is talking
{
  const _e = endPlayerTurn;
  endPlayerTurn = async function () { if (canHurry()) { if (PACE.on) PACE.normal(); else PACE.hurry(); return; } return _e(); };
  addEventListener('keydown', e => {
    if (e.key !== ' ' || DLG || !canHurry() || (e.target && /INPUT|TEXTAREA/.test(e.target.tagName))) return;
    e.preventDefault(); if (!PACE.on) sfx('order'); PACE.hurry();
  });
}
// no close-ups once you have asked to hurry
{ const _ci = cineIn; cineIn = async function (a, b, ...rest) { if (PACE.on) return false; return _ci(a, b, ...rest); }; }
// the button says what it will do
{
  const _rt = renderTop;
  renderTop = function () {
    _rt(); const b = $('endT'), h = canHurry(), t = h ? (PACE.on ? 'Hurrying' : 'Hurry') : 'End turn';
    if (h) { b.disabled = false; b.title = PACE.on ? 'Tap to watch at normal speed' : 'Speed up enemy turns for the rest of this battle'; } if (b.textContent !== t) b.textContent = t; if (b.classList.contains('hurry') !== h) b.classList.toggle('hurry', h);
  };
}
// While the computer moves (the enemy's turn, or your companies on standing orders) companies walk quicker: 1.4x
// to close with someone, 2x on a plain march. A plain march (nobody to strike at the end of it) also does not hold
// up the next company: its hex is taken the moment it is chosen, as before, so every later decision sees the same
// board, and only the walking overlaps. Everyone has arrived before the next phase begins. The camera does not
// chase overlapping marches. To keep the rules exactly as before: a marching company faces its new way the moment
// its march is chosen (flanks read facing), anyone who fights it waits until it has arrived, and a march that ends
// on a town or meets a battle's own move trigger never overlaps.
PACE.walking = new Set();
const computerMoving = () => !PACE.classic && (GS.phase === 'enemy' || GS.phase === 'drill');
async function joinWalks() { while (PACE.walking.size) await Promise.allSettled([...PACE.walking]); }
{
  const _pick = aiPick;
  aiPick = function (u, beh, mvOv) {
    const P = _pick(u, beh, mvOv);
    if (computerMoving()) u.__march = !(P && P.best);
    return P;
  };
  const _mv = moveUnit;
  moveUnit = async function (u, h, rg) {
    const comp = computerMoving(), march = comp && !!u.__march && !(GS.war && h.t === 'town') && !(GS.battle && GS.battle.onMove); u.__march = false;
    u.__pace = march ? 2 : comp ? 1.4 : 1; u.__still = march;
    if (march) { rg = rg || moveRange(u); const p = pathTo(rg, h); if (p && p.length > 1) u.facing = dirTo(p[p.length - 2], p[p.length - 1]); }
    const go = _mv(u, h, rg).finally(() => { u.__pace = 1; u.__still = false; u.__walk = null; });
    if (!march) return go;
    u.__walk = go; PACE.walking.add(go); go.finally(() => PACE.walking.delete(go)).catch(() => {});
  };
  const _atk = doAttack;
  doAttack = async function (a, d, opts) { if (a && a.__walk) await a.__walk; if (d && d.__walk) await d.__walk; return _atk(a, d, opts); };
  const _start = startTurn;
  startTurn = async function (side) { await joinWalks(); return _start(side); };
  const _end = onBattleEnd;
  onBattleEnd = async function (win, text) { await joinWalks(); return _end(win, text); };
}
