// ===== the first battle teaches itself: one short tip at a time, each at the moment it matters =====
// Tips never block play. Each is shown once (remembered in storage), and the full rules live in Menu > How to play.
const COACH = {
  select: ['Your companies', `Select a company, then a blue hex to march there.${COARSE ? ' On a phone, tap the hex twice.' : ''}`],
  command: ['Command', 'Each order costs the gold diamonds at the top: 1 inside the purple circle around {H}, 2 outside it. {H} himself orders for free.'],
  attack: ['Attack', 'Enemies you can reach are marked red. Pick one to see the forecast: the damage range and the chance of a kill.'],
  orders: ['Standing orders', 'Companies you don\u2019t order act on their own when you end the turn. Set Follow, Advance, Hold or Skirmish on the company\u2019s card.'],
  plans: ['Enemy plans', 'Red arrows show what each enemy company means to do next turn. Move out of a blow, or bait one. You\u2019ll be warned if {H} can be killed.'],
  facing: ['Flanks', 'A blow to the flank does 25% more, to the rear 50% more. A phalanx is a wall from the front and helpless from the side. Keep your own line closed.'],
  ground: ['Ground', 'The green and red arrows on the hexes a company can reach mark ground that suits it or hurts it. A phalanx in the woods is a shadow of itself.'],
  fatigue: ['Fatigue', 'Every fight tires a company. A fresh company standing beside a tired one can Relieve it: they swap places.'],
  supplies: ['Supplies', 'Surgeon\u2019s kits, wine and pitch are used in place of an attack, after moving. Buy more in camp.'],
  chronicle: ['Chronicle', 'Everything that happened is written in the Chronicle, top right, or press L.'],
  ability: ['Special orders', 'This company has a special order on its card. It recharges over a few turns.'],
  weather: ['Weather', 'Mist and rain weaken arrows and slings, rain swells the rivers, and nothing burns while it is wet.'],
  momentum: ['Momentum', 'Command you don\u2019t spend becomes momentum, which {H}\u2019s skills use.'],
};
const COACH_ORDER = ['select', 'command', 'attack', 'orders', 'plans', 'facing', 'ground', 'fatigue', 'supplies', 'chronicle', 'ability', 'weather', 'momentum'];
const CO = { seen: null, cur: null, queue: [], t: 0 };
function coachSeen() { return CO.seen || (CO.seen = store.get(STORAGE_KEYS.onboard) || {}); }
function coachOn() { return GS.mode === 'story' && !GS.auto && GS.battle && !coachSeen().all; }
function coach(k) {
  if (!coachOn() || coachSeen()[k] || CO.cur === k || CO.queue.includes(k)) return;
  CO.queue.push(k); coachPump();
}
// a tip stays up at least 2.5 s, then gives way to the next; nothing appears during the enemy's turn
function coachPump() {
  clearTimeout(CO.pt); if (!CO.queue.length || !coachOn()) return;
  if (GS.phase !== 'player' || GS.busy || DLG || CAM.cine) { CO.pt = setTimeout(coachPump, 500); return; }
  const shownFor = performance.now() - (CO.at || 0);
  if (CO.cur && shownFor < 2500) { CO.pt = setTimeout(coachPump, 2500 - shownFor + 30); return; }
  coachShow(CO.queue.shift());
}
function coachShow(k) {
  const el = $('coach'); if (!el || !k) return; const [t, d] = COACH[k]; CO.cur = k; coachSeen()[k] = 1; store.set(STORAGE_KEYS.onboard, coachSeen());
  el.innerHTML = `<b>${t}</b><p>${d.replace(/\{H\}/g, esc(GS.heroName))}</p><div class="row"><button class="btn" data-coach="ok">Got it</button><button class="btn ghost" data-coach="off">No more tips</button></div>`;
  el.classList.add('on'); CO.at = performance.now(); clearTimeout(CO.t); CO.t = setTimeout(coachNext, 16000); if (CO.queue.length) coachPump();
}
function coachNext() { const el = $('coach'); if (el) el.classList.remove('on'); CO.cur = null; clearTimeout(CO.t); if (CO.queue.length) CO.pt = setTimeout(coachPump, 350); }
document.addEventListener('click', e => { const b = e.target.closest('[data-coach]'); if (!b) return; if (b.dataset.coach === 'off') { coachSeen().all = 1; store.set(STORAGE_KEYS.onboard, coachSeen()); CO.queue.length = 0; } coachNext(); });
function coachReset() { CO.seen = {}; store.set(STORAGE_KEYS.onboard, {}); }
// ---- when each tip comes up ----
{
  const _st = startTurn;
  startTurn = async function (side) {
    const r = await _st(side);
    if (side === 'A' && GS.phase === 'player' && coachOn()) {
      if (GS.turn === 1) { coach('select'); if (WX.k !== 'clear') coach('weather'); }
      if (GS.turn === 2) { coach('plans'); coach('chronicle'); }
      if (GS.turn === 3) { coach('fatigue'); if (supCount()) coach('supplies'); }
      if (GS.turn >= 2 && GS.mom > 0) coach('momentum');
    }
    return r;
  };
  const _sel = selectUnit;
  selectUnit = function (u) {
    const r = _sel(u);
    if (u && u.side === 'A' && coachOn()) {
      if (!u.hero) coach('command');
      if (GS.turn >= 3 && UI.range && [...UI.range.values()].some(v => Math.abs(groundScore(u, v.h)) > 0.04)) coach('ground');
      if (u.d.ab && !u.cd[u.d.ab] && GS.turn >= 2) coach('ability');
    }
    return r;
  };
  const _cm = commitMove;
  commitMove = async function (u, h) { await _cm(u, h); if (coachOn()) { if (UI.atkSet && UI.atkSet.size) coach('attack'); if (GS.turn === 1) coach('orders'); } };
  const _fc = showForecast;
  showForecast = function (...a) { const r = _fc(...a); if (coachOn() && GS.turn >= 2) coach('facing'); return r; };
}
document.head.insertAdjacentHTML('beforeend', `<style>
#coach{position:fixed;right:calc(8px + var(--sr));top:calc(64px + var(--st));width:min(330px,calc(100vw - 16px));z-index:26;padding:10px 13px 11px;background:linear-gradient(#2c2017,#1d150f);border:1px solid #b8893c;border-radius:8px;box-shadow:0 6px 24px #0008;opacity:0;transform:translateY(-6px);transition:opacity .25s,transform .25s;pointer-events:none}
#coach.on{opacity:1;transform:none;pointer-events:auto}#coach b{display:block;font:400 17px var(--hd);color:var(--gold);margin-bottom:3px}#coach p{margin:0 0 8px;font-size:14.5px;line-height:1.4;color:#eadbbf}#coach .row{display:flex;gap:8px;flex-wrap:wrap}#coach .btn{font-size:13px;padding:5px 11px}#coach .ghost{background:transparent;border-color:#5b4433;color:#bfae92}
body.talking #coach{opacity:0;pointer-events:none}
@media (max-width:640px){#coach{top:auto;bottom:calc(150px + var(--sb));right:8px;left:8px;width:auto}}
</style>`);
setTimeout(() => { if (!$('coach')) document.body.insertAdjacentHTML('beforeend', '<div id="coach" role="status" aria-live="polite"></div>'); if (typeof UISCALE_IDS !== 'undefined' && !UISCALE_IDS.includes('coach')) UISCALE_IDS.push('coach'); }, 0);
// the full rules, for anyone who wants them in one place
const MANUAL = [
  ['Marching and fighting', `Select a company, then a blue hex to march${COARSE ? ' (tap the hex twice on a phone)' : ''}. Enemies you can reach are marked red; pick one for the forecast, which shows the damage range, the chance of a kill and the counter-attack, then Strike.`],
  ['Command', 'Orders cost command points, the gold diamonds at the top. An order costs 1 inside the purple circle around your officer, and 2 outside it; he orders himself for free. Command you don\u2019t spend becomes momentum for his skills.'],
  ['Standing orders', 'Companies you don\u2019t order act on their own when you end the turn: Follow, Advance, Hold or Skirmish. Set them on each company\u2019s card. A company you have moved will not be re-ordered.'],
  ['Facing and the line', 'Flank attacks do 25% more and rear attacks 50% more. A phalanx is a wall from the front and helpless from the side. Companies with friends beside them defend better. Woods screen missiles unless the shooter stands on high ground.'],
  ['Enemy plans', 'Red arrows show what each enemy company means to do next turn and roughly how hard it will hit. If your officer can be killed, the game warns you before the turn ends.'],
  ['Ground', 'Every kind of company has ground it likes and ground it hates. Select one and the hexes it can reach are marked with green or red arrows. Phalanxes want open level ground; cavalry and elephants want plains; skirmishers love woods and hills; heavy infantry likes close work in towns. Foot soldiers in a forest can\u2019t be seen from more than two hexes away.'],
  ['Fatigue and relief', 'Fighting tires a company and tired men fight worse. Companies out of contact recover. A fresh company beside a tired one can Relieve it: they swap places.'],
  ['Supplies', 'Surgeon\u2019s kits, wine and bread, and pitch and tow are used in place of an attack, after moving. Buy them in camp, or in War at a town with a market.'],
  ['Special orders and weather', 'Many companies have a special order: hypaspists rush, archers loose fire arrows, cavalry charge in a wedge, javelinmen throw a storm of javelins, elephants trample. Mist and rain weaken missiles, rain swells rivers, and nothing burns in the rain.'],
  ['Doctrines', 'At levels 3, 6 and 9 a company learns a doctrine of your choice, and keeps it for the campaign.'],
];
