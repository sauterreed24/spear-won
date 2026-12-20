// ===== phone in portrait: give the map back =====
// Reed's December recordings (iPhone, Safari, War mode) showed the battlefield squeezed to a strip
// between the top panels, a field prompt and a tall unit card. On a portrait phone:
//  - the unit card folds to its essentials (name, health, stats, standing orders). Tap its name to unfold;
//    the choice is remembered (sw-cardmini). The order cost and supply sit in the header so they show folded.
//  - field prompts are shorter, with Got it beside the title, and they step aside once you give an order.
//  - the War boss bar is a thin strip.
//  - "Tap again to march" stops appearing once you have seen it a few times.
const PORTRAIT = matchMedia('(max-width:600px) and (orientation:portrait)'), PHONE = matchMedia('(max-width:600px) and (orientation:portrait), (max-height:540px)'); // folds by default here
const cardMini = () => { const v = store.get('sw-cardmini'); return v == null ? PHONE.matches : !!v; };
// appended to the body so it comes after the page's own styles in the body and wins ties
document.body.insertAdjacentHTML('beforeend', `<style>
#card h2 .ccost{margin-left:auto;font:700 12px var(--bd);font-style:normal;color:var(--gold);border:1px solid #6b5240;border-radius:999px;padding:2px 8px;white-space:nowrap}
#card h2 .ccost.short{color:#ffb0a0;border-color:#a0503c}
#card h2 .nosup{font:700 12px var(--bd);font-style:normal;color:var(--bad);white-space:nowrap}
#card h2 .fold{flex:none;width:34px;height:30px;margin:-4px -4px -4px 0;border:0;background:none;color:var(--dim);font-size:16px;line-height:1;cursor:pointer;border-radius:4px}
#card h2 .ccost~.fold,#card h2 .nosup~.fold{margin-left:0}#card h2 .fold:only-of-type{margin-left:auto}
#card h2 .fold span{display:inline-block;transition:transform .2s}#card.mini h2 .fold span{transform:rotate(-90deg)}
#card.mini .who:not(.lead):not(.warn),#card.mini .trs,#card.mini .desc{display:none}
@media (max-width:600px) and (orientation:portrait){
 #hint{padding:9px 10px 8px}#hint b{font-size:14px;padding-right:76px;line-height:30px}#hint p{font-size:12.5px;line-height:1.32;margin:3px 0 0}
 #hint .btn{position:absolute;top:7px;right:7px;min-height:30px;padding:2px 12px;font-size:13px}
 body.inwar #boss{padding:7px 9px 6px;align-items:center;gap:9px}body.inwar.bossup #boss{display:flex!important}
 body.inwar #boss::before{display:none}body.inwar #boss .nm b{font-size:13px}body.inwar #boss .bar{flex:1;height:7px;margin:0}
 body.inwar.bossup #hint,body.inwar.bossup #esum{top:calc(170px + var(--st))}
 body.inwar #tip{top:calc(170px + var(--st))}
 #banner b{font-size:28px;padding:8px 28px}
 .town .opts{grid-template-columns:repeat(2,minmax(0,1fr));gap:5px}.town .opt{padding:6px 7px 6px 30px;min-height:44px}.town .opt b{font-size:13.5px;line-height:1.2;display:block}
 .town .opt small{font-size:11.5px;line-height:1.25;display:block}.town .opt .oi{left:6px}
}
@media (max-width:760px){
 .town.sel .tinfo{position:sticky;bottom:0;top:auto;order:2;max-height:42vh;overflow:auto;z-index:2;box-shadow:0 -10px 24px rgba(0,0,0,.6);border-color:#8a6a46}
 .town.sel .tgrid{display:flex;flex-direction:column}
}
</style>`);
{
  const _rc = renderCard;
  renderCard = function () {
    _rc(); const el = $('card'), u = UI.info || GS.sel;
    if (!u || !alive(u) || !el.classList.contains('on')) return;
    const h2 = el.querySelector('h2'); if (!h2) return;
    const lead = el.querySelector('.who'); if (lead) lead.classList.add('lead');
    for (const w of el.querySelectorAll('.who')) if (/means to strike here|^Means to/.test(w.textContent)) w.classList.add('warn');
    let tags = '';
    if (u.side === 'A' && !u.ally && !u.hero && GS.phase === 'player' && u.paid == null && !u.acted && !u.routed) { const c = cost(u); tags += `<em class="ccost${GS.cp < c ? ' short' : ''}" title="Command this order costs">${c} command</em>`; }
    if (u.oos) tags += '<em class="nosup">No supply</em>';
    const mini = cardMini();
    h2.insertAdjacentHTML('beforeend', `${tags}<button class="fold" aria-expanded="${!mini}" aria-label="${mini ? 'Show' : 'Hide'} details" title="${mini ? 'Show' : 'Hide'} details"><span>\u25be</span></button>`);
    el.classList.toggle('mini', mini);
  };
}
function toggleCardMini() { store.set('sw-cardmini', !cardMini()); sfx('click'); renderCard(); }
{
  const _bind = bindInput;
  bindInput = function () {
    const r = _bind();
    $('card').addEventListener('click', e => { if (e.target.closest('h2')) { e.stopPropagation(); toggleCardMini(); } });
    PHONE.addEventListener && PHONE.addEventListener('change', () => { uiDirty = true; });
    return r;
  };
}
// a field prompt has done its job once you act: it steps aside after your next order (it stays in the Field manual)
{
  const _pay = pay;
  pay = function (u) {
    const shownFor = HINTS.cur ? performance.now() - (HINTS.at || 0) : 0, r = _pay(u);
    if (r && HINTS.cur && shownFor > 2500) hintClose();
    return r;
  };
  const _hn = hintNext;
  hintNext = function () { const was = HINTS.cur, r = _hn(); if (HINTS.cur && HINTS.cur !== was) HINTS.at = performance.now(); return r; };
  // the whole prompt is a button on a phone: a tap anywhere on it dismisses it
  const _bind = bindInput;
  bindInput = function () { const r = _bind(); $('hint').addEventListener('click', e => { if (!HINTS.cur || e.target.closest('#hintOk')) return; e.stopPropagation(); sfx('click'); hintClose(); }); return r; };
}
// "Tap again to march" is for learning the two-tap march; after a few times the drawn path says it
{
  const _bb = bigBanner;
  bigBanner = function (t, cls) {
    if (t === 'Tap again to march') { const n = store.get('sw-tapagain') || 0; if (n >= 4) return; store.set('sw-tapagain', n + 1); }
    return _bb(t, cls);
  };
}
// town screen on a phone: the first tap on a company or building used to fill the details box at the top of the
// screen, out of sight of whatever you tapped near the bottom. Now the details sit at the foot of the screen,
// right by your thumb, with the buy button in reach.
{ const _th = townHTML; townHTML = function (h) { const r = _th(h); return TSEL.k ? r.replace('<div class="town">', '<div class="town sel">') : r; }; }
// Menon's action row: with two or more free towns in reach, one Envoys button opens the list instead of a button
// per town. In the recordings the row ran to three lines and covered his card.
{
  const _ra = renderActs;
  renderActs = function () {
    _ra(); const row = $('actRow'), env = [...row.querySelectorAll('[data-a^="env:"]')];
    if (env.length >= 2) {
      const can = env.some(b => !b.disabled);
      env[0].insertAdjacentHTML('beforebegin', `<button class="btn gold" data-a="envs" ${can ? '' : 'disabled'} title="Send gifts to a free town nearby">Envoys (${env.length} towns)</button>`);
      for (const b of env) b.remove();
    }
    fitCard();
  };
  const _da = doAct;
  doAct = async function (k) {
    if (k !== 'envs') return _da(k);
    const u = GS.sel, ts = envoyTowns(u); if (!ts.length) return; sfx('click');
    const btns = ts.map(t => ({ t: `${t.name} · ${DR(envoyCost(t))}`, c: GS.war.gold.A >= envoyCost(t) ? 'gold' : '' })).concat([{ t: 'Back' }]);
    const list = ts.map(t => `<p><b style="color:var(--cream)">${esc(t.name)}</b> · goodwill ${Math.min(100, (t.fav && t.fav.A) || 0)} of 100${t.fav && t.fav.B ? `, rival ${Math.min(100, t.fav.B)}` : ''}</p>`).join('');
    const i = await modal(`<h3>Send envoys</h3><p>Send gifts to win a town over. At 100 goodwill it joins you with its militia. You have ${DR(GS.war.gold.A)} drachmae.</p>${list}`, btns);
    const t = ts[i]; if (!t || GS.sel !== u || GS.phase !== 'player') { uiDirty = true; return; }
    if (GS.war.gold.A < envoyCost(t)) { bigBanner('Not enough drachmae', 'red'); uiDirty = true; return; }
    return _da('env:' + t.i);
  };
}
// On a portrait phone the card spans the screen above the action buttons. Its foot follows the top of the
// buttons, however many rows they take, so the two never overlap.
function fitCard() {
  const c = $('card'), a = $('acts'); if (!c || !a) return;
  if (!matchMedia('(max-width:600px) and (orientation:portrait)').matches) { if (c.style.bottom) c.style.bottom = ''; return; }
  const top = a.getBoundingClientRect().top; if (!(top > 0)) return;
  const b = Math.max(70, Math.round(innerHeight - top + 8)) + 'px'; if (c.style.bottom !== b) c.style.bottom = b;
}
{ const _rc = renderCard; renderCard = function () { _rc(); fitCard(); }; addEventListener('resize', () => requestAnimationFrame(fitCard)); }
// the turn title gives way to the buttons beside it, and never wraps: first "Your orders" goes (End turn says whose turn it is),
// then "Enemy phase" shortens to "Enemy"
{
  const _rt = renderTop; let TLX = 0;
  renderTop = function () {
    _rt(); const L = $('topL'), R = $('topR'), t = $('turnT'); if (!L || !R || !t || !PHONE.matches) return;
    const clash = () => L.getBoundingClientRect().right > R.getBoundingClientRect().left - 4 || t.offsetHeight > 1.7 * parseFloat(getComputedStyle(t).fontSize); // hits the buttons, or wraps
    if (clash()) t.textContent = t.textContent.replace(' · Your orders', '');
    if (clash()) t.textContent = t.textContent.replace('Enemy phase', 'Enemy');
    // beside the buttons the objective has to wrap: the panels stacked under it on the left move down to make room
    const ex = PORTRAIT.matches ? Math.max(0, Math.round(L.getBoundingClientRect().bottom - R.getBoundingClientRect().bottom - 22)) : 0;
    if (ex !== TLX) { TLX = ex; document.documentElement.style.setProperty('--tlx', ex + 'px'); }
  };
}
