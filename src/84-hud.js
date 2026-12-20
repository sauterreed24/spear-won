// ===== the field before the furniture (Reed's December 19 phone playtest) =====
// On a portrait phone the three stacked top panels (turn and objective, command and momentum, the boss) are one
// slim bar; the unit card folds to a single line; the town opens as a sheet from the bottom with the map still
// showing above it; short notices are one-line toasts. Every company carries a badge: a ring in its side's
// colour, an icon for what it is and a thick strength bar, drawn on the 2D overlay so it costs no draw calls.
const PBAR = matchMedia('(max-width:600px) and (orientation:portrait)');
document.body.insertAdjacentHTML('beforeend', `<style>
#tbar{display:none}
#banner.toast{top:calc(90px + var(--st))}
#banner.toast b{font:700 16px/1.25 var(--bd);padding:9px 18px;white-space:nowrap;max-width:calc(100vw - 24px);overflow:hidden;text-overflow:ellipsis;background:rgba(24,17,14,.94);border:1px solid rgba(212,123,63,.6);border-radius:999px;text-shadow:0 1px 0 #000;box-shadow:0 6px 18px rgba(0,0,0,.45)}
#banner.toast.red b{color:#ffc4b4;border-color:#a0503c}#banner.toast.gold b{color:var(--gold)}
#banner.toast.full b{white-space:normal;max-width:min(560px,calc(100vw - 24px));border-radius:14px}
@media (min-width:601px){body.bossup #banner.toast{top:calc(150px + var(--st))}}
@media (max-height:540px){#banner.toast,body.bossup #banner.toast{top:calc(118px + var(--st))}}
.flo,.flo.flank,.flo.kill,.flo.killA,.flo.rout,.flo.crit,.flo.lv,.flo.warn,.flo.big{text-shadow:-2px -2px 0 #000,2px -2px 0 #000,-2px 2px 0 #000,2px 2px 0 #000,0 2px 0 #000,0 -2px 0 #000,2px 0 0 #000,-2px 0 0 #000,0 3px 10px rgba(0,0,0,.8);letter-spacing:.02em}
.flo.quote{text-shadow:0 1px 0 #000}
#card h2 .cstr{font:700 12.5px var(--bd);font-style:normal;color:var(--cream);white-space:nowrap;display:none}
#card h2 .cwarn{font:800 12px var(--bd);font-style:normal;color:#ffb0a0;white-space:nowrap;display:none}
#card.mini{padding:9px 10px 9px;gap:0}
#card.mini h2{font-size:15px;gap:7px;position:relative;padding-bottom:5px}
#card.mini h2 svg{width:28px;height:28px}
#card.mini h2>span:not(.cstr){min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
#card.mini h2 .cstr,#card.mini h2 .cwarn{display:inline}
#card.mini h2::after{content:"";position:absolute;left:35px;right:0;bottom:0;height:3px;border-radius:2px;background:linear-gradient(90deg,var(--hpc,#8fd46a) var(--hp,100%),#3c2d22 var(--hp,100%))}
#card.mini .who,#card.mini .bar2,#card.mini .st,#card.mini .chips,#card.mini .desc{display:none!important}
#card.mini::before{display:none}
@media (max-height:540px){#card.mini{width:min(430px,54vw)}}
#modal.sheet{background:rgba(10,7,5,.12);align-items:flex-end;padding:0}
#modal.sheet #modalIn{width:100%;max-width:none;max-height:none;height:var(--sheet,58vh);max-height:calc(100% - 8px);border-radius:14px 14px 0 0;padding:0 12px calc(10px + var(--sb));transition:height .18s ease-out;box-shadow:0 -14px 34px rgba(0,0,0,.55)}
#modal.sheet.drag #modalIn{transition:none}
#modal.sheet #modalIn::before{display:none}
#modal.sheet .grab{position:sticky;top:0;z-index:3;height:40px;margin:0 -12px 2px;display:flex;align-items:center;justify-content:center;background:rgba(27,20,17,.98);touch-action:none;cursor:grab}
#modal.sheet .grab::after{content:"";width:46px;height:5px;border-radius:3px;background:#8a6a46}
#modal.sheet .town .thead h3{font-size:22px}
#modal.sheet .town:not(.sel) .tinfo{display:none}
#modal.sheet .row:last-child{position:sticky;bottom:calc(-10px - var(--sb));background:rgba(27,20,17,.98);padding:8px 0 4px;margin-top:8px}
@media (max-width:600px) and (orientation:portrait){
 #tbar{display:block;position:absolute;left:0;right:0;top:0;height:calc(76px + var(--st));background:linear-gradient(rgba(24,17,14,.96),rgba(24,17,14,.9));border-bottom:1px solid rgba(212,123,63,.5);box-shadow:0 6px 18px rgba(0,0,0,.35);pointer-events:none}
 body #topL,body #topC,body #boss{background:none;border:0;box-shadow:none;border-radius:0}
 body #topL::before,body #topC::before,body #boss::before{display:none}
 body #topL{left:calc(10px + var(--sl));top:calc(7px + var(--st));padding:0;max-width:calc(100vw - 196px - var(--sl) - var(--sr));pointer-events:auto;cursor:pointer}
 body #topL b{font-size:15.5px;line-height:20px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
 body #topL span{display:block;font-size:12.5px;line-height:17px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;margin:0}
 body #topR{top:calc(6px + var(--st));gap:4px}body #topR .ib{min-width:42px;min-height:40px;padding:2px 6px}
 body #topC{top:calc(49px + var(--st))!important;left:calc(10px + var(--sl));transform:none;padding:0;gap:12px;height:22px}
 body #topC .lab{display:none}body #topC .pips{gap:3px}body #topC .pips i{width:10px;height:10px}body #topC .pips.mom i{width:9px;height:9px}
 body #topC #goldW b{font-size:13.5px}body #topC #goldW small{font-size:11.5px!important}
 body #boss,body.inwar #boss,body.inwar.bossup #boss{display:none!important}
 body.bossup #boss,body.inwar.bossup #boss{display:flex!important;top:calc(49px + var(--st))!important;right:calc(10px + var(--sr));left:auto!important;transform:none;width:auto;max-width:calc(100vw - var(--topcw,240px) - 34px);min-width:96px;padding:0;align-items:center;gap:7px;height:22px}
 body #boss .nm b{font-size:13px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;max-width:110px;display:block}body #boss .nm span{display:none}
 body #boss .bar{flex:1;min-width:44px;height:7px;margin:0}body #boss .bar s{display:none}
 body #hint,body #esum,body.inwar #hint,body.inwar #esum,body.bossup #hint,body.bossup #esum,body.inwar.bossup #hint,body.inwar.bossup #esum{top:calc(84px + var(--st))!important}
 body #tip,body.inwar #tip{top:calc(84px + var(--st))}
 body.cine #tbar{opacity:0}
 #banner.toast{top:calc(88px + var(--st))}#banner.toast b{font-size:15px}
 .flo.big{font-size:22px}.flo.kill,.flo.killA{font-size:25px}.flo.crit{font-size:27px}
}
</style>`);
$('hud').insertAdjacentHTML('afterbegin', '<div id="tbar"></div>');

// ---- top bar: the objective is one line; tap it to read the whole thing ----
{
  const _rt = renderTop;
  renderTop = function () {
    const r = _rt(); if (!PBAR.matches) return r;
    const c = $('topC'); if (c) { const w = Math.round(c.getBoundingClientRect().width); if (w && w !== renderTop.cw) { renderTop.cw = w; document.documentElement.style.setProperty('--topcw', w + 'px'); } }
    return r;
  };
  const _bind = bindInput;
  bindInput = function () {
    const r = _bind();
    $('topL').addEventListener('click', e => { if (!PBAR.matches || !GS.battle) return; e.stopPropagation(); const t = $('objT').textContent; if (t) { sfx('click'); toast(t, ''); } });
    return r;
  };
}

// ---- toasts: a notice is one short line under the top bar; big moments keep the big banner ----
function isToast(t, cls) { return !/^(Victory|Defeat)$/.test(t) && (cls !== 'gold' || t.length > 22); }
function toast(t, cls) {
  const b = $('banner'); b.className = 'on toast ' + (cls || '') + (t.length > 40 ? ' full' : ''); b.querySelector('b').textContent = t; b.querySelector('span').textContent = '';
  clearTimeout(bannerT); bannerT = setTimeout(() => b.className = '', 2200);
}
{
  const _bb = bigBanner;
  bigBanner = function (t, cls) {
    const r = _bb(t, cls); const b = $('banner');
    if (b.classList.contains('on') && b.querySelector('b').textContent === t && isToast(t, cls)) { b.classList.add('toast'); if (t.length > 40) b.classList.add('full'); clearTimeout(bannerT); bannerT = setTimeout(() => b.className = '', 2200); }
    return r;
  };
}

// ---- unit card: folded, it is one line with the strength and the order's cost ----
{
  const _rc = renderCard;
  renderCard = function () {
    _rc(); const el = $('card'), u = UI.info || GS.sel;
    if (!u || !alive(u) || !el.classList.contains('on')) return;
    const h2 = el.querySelector('h2'); if (!h2) return;
    const f = u.hp / u.maxhp; el.style.setProperty('--hp', Math.round(f * 100) + '%');
    el.style.setProperty('--hpc', f < 0.35 ? '#e0475a' : u.side === 'A' ? '#8fd46a' : '#ff6a55');
    const warn = [...el.querySelectorAll('.who')].find(w => /means to strike here|mean to strike here|^Means to/.test(w.textContent));
    const n = warn && (warn.textContent.match(/about (\d+)/) || [])[1];
    const fold = h2.querySelector('.fold');
    const tags = `<em class="cstr">${Math.ceil(u.hp)}/${u.maxhp}</em>${n ? `<em class="cwarn" title="${esc(warn.textContent)}">\u26a0 ${n}</em>` : ''}`;
    if (fold) fold.insertAdjacentHTML('beforebegin', tags); else h2.insertAdjacentHTML('beforeend', tags);
    const cost = h2.querySelector('.ccost'); if (cost && el.classList.contains('mini')) cost.textContent = cost.textContent.replace(' command', ' cmd');
  };
}

// ---- town: a sheet from the bottom on a phone, with the map above it ----
const SHEET = { h: 58, y0: 0, h0: 0, on: false };
function sheetGrab() { const m = $('modalIn'); if (!m || !$('modal').classList.contains('sheet') || m.querySelector('.grab')) return; m.insertAdjacentHTML('afterbegin', '<div class="grab" role="button" aria-label="Drag up or down to resize, down to close"></div>'); }
function sheetClose() { const b = $('modalIn').querySelector('.mbtn.gold') || $('modalIn').querySelector('.mbtn'); if (b) b.click(); }
// heights are a share of the window as it is now, in px: on iPhone Safari 100vh is taller than the visible page
function sheetSet(vh) { SHEET.h = vh; $('modal').style.setProperty('--sheet', Math.round(innerHeight * vh / 100) + 'px'); }
{
  const _ot = openTown;
  openTown = async function (h, ...rest) {
    const use = PBAR.matches || (COARSE && innerWidth <= 760); const m = $('modal');
    if (use) { m.classList.add('sheet'); sheetSet(58); SHEET.on = true; }
    try { const p = _ot(h, ...rest); sheetGrab(); return await p; }
    finally { if (use) { m.classList.remove('sheet', 'drag'); SHEET.on = false; } }
  };
  const _rd = redrawTown;
  redrawTown = function (...a) { const r = _rd(...a); sheetGrab(); return r; };
  const _bind = bindInput;
  bindInput = function () {
    const r = _bind(), m = $('modal');
    // a tap on the map above the sheet closes it
    m.addEventListener('click', e => { if (SHEET.on && e.target === m && performance.now() - (SHEET.upAt || 0) > 350) sheetClose(); });
    m.addEventListener('pointerdown', e => {
      if (!SHEET.on || !e.target.closest('.grab')) return; e.preventDefault();
      SHEET.drag = true; SHEET.moved = false; SHEET.y0 = e.clientY; SHEET.h0 = SHEET.h; m.classList.add('drag');
      try { e.target.setPointerCapture(e.pointerId); } catch (x) {}
    });
    m.addEventListener('pointermove', e => {
      if (!SHEET.drag) return; const dy = e.clientY - SHEET.y0; if (Math.abs(dy) > 6) SHEET.moved = true;
      sheetSet(clamp(SHEET.h0 - dy / innerHeight * 100, 18, 94));
    });
    const up = () => {
      if (!SHEET.drag) return; SHEET.drag = false; SHEET.upAt = performance.now(); m.classList.remove('drag');
      if (!SHEET.moved) { sheetSet(SHEET.h0 < 80 ? 92 : 58); return; } // a tap on the handle opens it fully, or back to half
      if (SHEET.h < 34) { sheetClose(); return; }
      sheetSet(SHEET.h > 75 ? 92 : 58);
    };
    m.addEventListener('pointerup', up); m.addEventListener('pointercancel', up);
    return r;
  };
}

// ---- unit badges ----
// Each icon is drawn once into a small canvas and stamped every frame.
const BADGE = { ic: {}, S: 64 };
function badgeIcon(k) {
  if (BADGE.ic[k]) return BADGE.ic[k];
  const S = BADGE.S, c = document.createElement('canvas'); c.width = c.height = S; const g = c.getContext('2d');
  g.translate(S / 2, S / 2); g.strokeStyle = g.fillStyle = '#f6ecd6'; g.lineCap = 'round'; g.lineJoin = 'round';
  const line = (x0, y0, x1, y1, w) => { g.lineWidth = w; g.beginPath(); g.moveTo(x0, y0); g.lineTo(x1, y1); g.stroke(); };
  const tip = (x, y, a, l, w) => { g.beginPath(); g.moveTo(x + Math.cos(a) * l, y + Math.sin(a) * l); g.lineTo(x + Math.cos(a + 2.5) * w, y + Math.sin(a + 2.5) * w); g.lineTo(x + Math.cos(a - 2.5) * w, y + Math.sin(a - 2.5) * w); g.closePath(); g.fill(); };
  const horse = (s, flip) => { g.save(); g.scale(flip ? -s : s, s); g.beginPath(); g.moveTo(-10, 22); g.lineTo(-12, 4); g.quadraticCurveTo(-13, -10, -4, -18); g.lineTo(-3, -25); g.lineTo(2, -19); g.quadraticCurveTo(10, -16, 17, -3); g.quadraticCurveTo(19, 2, 15, 4); g.quadraticCurveTo(10, 4, 4, -2); g.quadraticCurveTo(2, 8, 10, 22); g.closePath(); g.fill(); g.fillStyle = '#1b1411'; g.beginPath(); g.arc(3, -11, 2.2, 0, TAU); g.fill(); g.restore(); };
  if (k === 'pike') { for (const dx of [-10, 0, 10]) { line(dx - 8, 24, dx + 8, -20, 3.6); tip(dx + 9, -23, Math.atan2(-44, 16), 7, 4.5); } }
  else if (k === 'heavy') { g.lineWidth = 4; g.beginPath(); g.arc(-3, 4, 16, 0, TAU); g.stroke(); g.beginPath(); g.arc(-3, 4, 5, 0, TAU); g.fill(); line(14, 26, 14, -18, 3.6); tip(14, -22, -Math.PI / 2, 8, 5); }
  else if (k === 'spear') { line(0, 26, 0, -16, 4); tip(0, -20, -Math.PI / 2, 10, 6); g.lineWidth = 3.4; g.beginPath(); g.moveTo(-15, -2); g.lineTo(15, -2); g.lineTo(11, 18); g.quadraticCurveTo(0, 26, -11, 18); g.closePath(); g.stroke(); }
  else if (k === 'skirm') { line(-18, 20, 14, -16, 3.4); tip(16, -18, -0.85, 8, 5); line(18, 20, -14, -16, 3.4); tip(-16, -18, Math.PI + 0.85, 8, 5); }
  else if (k === 'missile') { g.lineWidth = 4; g.beginPath(); g.arc(-22, 0, 30, -0.95, 0.95); g.stroke(); g.lineWidth = 1.6; g.beginPath(); g.moveTo(-22 + 30 * Math.cos(-0.95), 30 * Math.sin(-0.95)); g.lineTo(-22 + 30 * Math.cos(0.95), 30 * Math.sin(0.95)); g.stroke(); line(-14, 0, 20, 0, 3); tip(22, 0, 0, 7, 5); }
  else if (k === 'sling') { g.lineWidth = 3; g.beginPath(); g.moveTo(-18, -18); g.quadraticCurveTo(-6, 18, 6, 8); g.quadraticCurveTo(10, 4, 18, -18); g.stroke(); g.beginPath(); g.arc(5, 9, 6, 0, TAU); g.fill(); }
  else if (k === 'cav') horse(1, false);
  else if (k === 'lcav') { horse(0.82, false); line(-20, 22, 20, -20, 2.6); tip(21, -21, -0.8, 6, 4); }
  else if (k === 'chariot') { g.lineWidth = 4; g.beginPath(); g.arc(0, 0, 20, 0, TAU); g.stroke(); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; line(Math.cos(a) * 4, Math.sin(a) * 4, Math.cos(a) * 19, Math.sin(a) * 19, 2.6); } g.beginPath(); g.arc(0, 0, 5, 0, TAU); g.fill(); }
  else if (k === 'ele') { g.beginPath(); g.ellipse(0, -6, 17, 14, 0, 0, TAU); g.fill(); g.beginPath(); g.moveTo(-6, 4); g.quadraticCurveTo(-8, 20, -1, 26); g.quadraticCurveTo(4, 28, 4, 22); g.quadraticCurveTo(0, 18, 4, 4); g.fill(); g.fillStyle = '#1b1411'; g.beginPath(); g.ellipse(-13, -8, 6, 9, 0.3, 0, TAU); g.fill(); g.beginPath(); g.ellipse(13, -8, 6, 9, -0.3, 0, TAU); g.fill(); g.fillStyle = '#f6ecd6'; line(-8, 6, -16, 14, 3); line(8, 6, 16, 14, 3); }
  else if (k === 'siege') { g.lineWidth = 4; g.beginPath(); g.moveTo(-20, 20); g.lineTo(0, -4); g.lineTo(20, 20); g.stroke(); line(-22, 20, 22, 20, 4); line(-12, 6, 18, -20, 4); g.beginPath(); g.arc(19, -23, 6, 0, TAU); g.fill(); }
  else if (k === 'hero') { g.beginPath(); for (let i = 0; i < 16; i++) { const a = i / 16 * TAU - Math.PI / 2, r = i % 2 ? 9 : 24; g.lineTo(Math.cos(a) * r, Math.sin(a) * r); } g.closePath(); g.fillStyle = '#ffd56a'; g.fill(); g.fillStyle = '#fff4c8'; g.beginPath(); g.arc(0, 0, 5, 0, TAU); g.fill(); }
  else if (k === 'boss') { g.beginPath(); g.moveTo(-20, 14); g.lineTo(-20, -10); g.lineTo(-10, 2); g.lineTo(0, -18); g.lineTo(10, 2); g.lineTo(20, -10); g.lineTo(20, 14); g.closePath(); g.fillStyle = '#ffd56a'; g.fill(); g.fillRect(-20, 17, 40, 6); }
  else { g.beginPath(); g.arc(0, 0, 10, 0, TAU); g.fill(); }
  return (BADGE.ic[k] = c);
}
const badgeKind = u => u._bk || (u._bk = u.boss ? 'boss' : u.hero ? 'hero' : u.cls === 'missile' && /sling|balear/i.test(u.t + ' ' + u.name) ? 'sling' : u.cls);
const BFONT = {}; const bfont = n => BFONT[n] || (BFONT[n] = `800 ${n}px "Alegreya Sans",sans-serif`);
const SIDEC = { A: '#4aa8ff', ally: '#46c8e6', B: '#ff4f40', N: '#cbb68c', hero: '#f2c14e' };
function unitMarkers(zk) {
  const phone = COARSE || innerWidth < 700, k = clamp(zk, phone ? 0.92 : 0.8, 1.25), T = performance.now() / 1000;
  OX.lineJoin = 'round';
  for (const u of GS.units) {
    if (!alive(u)) continue;
    const s = toScreen(u.vx, u.hy + (FIGM[u.m] ? FIGM[u.m].h : 2.5) * (u.boss ? 1.25 : 1) + 0.7, u.vz); if (!s) continue;
    const big = u.hero || u.boss, R = (big ? 13.5 : phone ? 11.5 : 10.5) * k, x = s[0], y = s[1] - R;
    const ring = u.hero && u.side === 'A' ? SIDEC.hero : u.side === 'A' ? (u.ally ? SIDEC.ally : SIDEC.A) : u.side === 'N' ? SIDEC.N : SIDEC.B;
    const done = u.side === 'A' && !u.ally && GS.phase === 'player' && u.acted && !u.hero;
    OX.globalAlpha = done ? 0.6 : 1;
    // badge: dark disc, side ring, type icon
    if (u.hero && u.side === 'A') { const p = 0.5 + 0.5 * Math.sin(T * 2.4); OX.strokeStyle = `rgba(255,214,110,${0.25 + 0.3 * p})`; OX.lineWidth = 3; OX.beginPath(); OX.arc(x, y, R + 4 + p * 2, 0, TAU); OX.stroke(); }
    OX.fillStyle = u.side === 'A' ? 'rgba(14,22,34,.9)' : 'rgba(34,12,10,.9)'; OX.beginPath(); OX.arc(x, y, R, 0, TAU); OX.fill();
    OX.strokeStyle = ring; OX.lineWidth = big ? 3.2 : 2.6; OX.stroke();
    const ic = badgeIcon(badgeKind(u)), isz = R * 1.45; OX.drawImage(ic, x - isz / 2, y - isz / 2, isz, isz);
    // strength bar, thick, with morale under it
    const w = (big ? 46 : 36) * k, bh = Math.max(5, 5.5 * k), bx = x - w / 2, by = y + R + 3, f = clamp(u.hp / u.maxhp, 0, 1);
    OX.fillStyle = 'rgba(12,8,6,.88)'; OX.fillRect(bx - 1.5, by - 1.5, w + 3, bh + 5);
    OX.fillStyle = f < 0.35 ? '#ff7a3c' : u.side === 'A' ? (u.ally ? '#6fd6ee' : '#8fd46a') : u.side === 'N' ? '#d8c69c' : '#ff5a48'; OX.fillRect(bx, by, w * f, bh);
    OX.fillStyle = '#eabd45'; OX.fillRect(bx, by + bh + 0.8, w * clamp(u.mor / u.morMax, 0, 1), 1.6);
    // level, or the standing order of a company still waiting for orders
    if (!big) { const fs = Math.max(11, Math.round(10 * k)); OX.font = bfont(fs); OX.textAlign = 'center'; OX.textBaseline = 'middle'; const lx = x + R * 1.02, ly = y + R * 0.62;
      OX.fillStyle = '#1b1411'; OX.beginPath(); OX.arc(lx, ly, fs * 0.62, 0, TAU); OX.fill(); OX.strokeStyle = ring; OX.lineWidth = 1.4; OX.stroke(); OX.fillStyle = '#f6ead0'; OX.fillText(u.lvl, lx, ly + 0.5); }
    if (u.side === 'A' && GS.phase === 'player' && !u.acted && !u.hero && !u.ally && ORDERS[u.order]) { const fs = Math.max(11, Math.round(10 * k)); OX.font = bfont(fs); OX.textAlign = 'left'; OX.textBaseline = 'middle'; OX.strokeStyle = 'rgba(10,6,4,.95)'; OX.lineWidth = 3; OX.strokeText(ORDERS[u.order].n[0], bx + w + 4, by + bh / 2 + 1); OX.fillStyle = '#d8c6a6'; OX.fillText(ORDERS[u.order].n[0], bx + w + 4, by + bh / 2 + 1); }
    OX.globalAlpha = 1;
    // names: Menon always, a general always, a routed company says so
    const lab = u.routed ? 'Routed' : big ? u.name : null;
    if (lab) { const fs = Math.max(12, Math.round(12.5 * k)); OX.font = bfont(fs); OX.textAlign = 'center'; OX.textBaseline = 'middle'; const ly = u.routed ? y - R - fs * 0.7 : by + bh + 5 + fs * 0.6;
      OX.strokeStyle = 'rgba(10,6,4,.95)'; OX.lineWidth = 3.5; OX.strokeText(lab, x, ly); OX.fillStyle = u.routed ? '#ffb35c' : u.hero && u.side === 'A' ? '#ffd56a' : '#ffb0a0'; OX.fillText(lab, x, ly); }
  }
  OX.textBaseline = 'alphabetic'; OX.globalAlpha = 1;
}
