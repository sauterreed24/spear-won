// ===== field prompts: each rule is explained once, on the field, when it first matters =====
// They replace the two long rules screens of chapter 1 (How to command, Reading the field) and War's opening screen.
// A prompt never blocks: it sits under the turn panel until you tap Got it, or until your turn ends, and the next one
// waits its turn. Every prompt can be read again from the menu (Field manual). Players who saw the old rules screens
// (sw-tut / sw-wtut2 set by an older build) are not shown them again, and nothing shows while the bot plays.
const HINTS = {
  story: [
    ['select', 'Marching', () => `Tap a blue hex to march${COARSE ? ' (tap it twice on a phone)' : ''}. An enemy marked in red is in reach. Tap it to see the forecast, then Strike.`],
    ['command', 'Command', () => `Every order costs command, the gold diamonds at the top. It's 1 inside the purple circle around ${esc(GS.heroName)} and 2 outside it. ${esc(GS.heroName)} himself is free. Command you don't spend turns into momentum for his skills.`],
    ['forecast', 'The forecast', () => `It shows the damage each side can do and the chance to kill. Damage rolls a little up or down, so a 64% kill fails about a third of the time.`],
    ['flank', 'Flanks', () => `Hit the flank for +25% damage and the rear for +50%. Against a phalanx it's +45% and +80%. Companies with friends beside them defend better, so keep your line closed.`],
    ['standing', 'Standing orders', () => `Companies you don't order still act when the turn ends. Pick Follow, Advance, Hold or Skirmish on each card.`],
    ['ability', 'Special orders', () => `Many companies have a special order on their card. Hypaspists shield-rush, archers shoot fire arrows, cavalry charge in a wedge, javelinmen throw a javelin storm and elephants trample.`],
    ['woods', 'Woods', () => `Archers and javelinmen can't shoot through a forest hex unless they stand on high ground. Foot soldiers in a forest can't be seen from more than 2 hexes away.`],
    ['intent', 'Red arrows', () => `Each red arrow shows who an enemy company will attack next turn, and about how hard. The arrows change as you move, so you can step out of a blow or bait one. If ${esc(GS.heroName)} can be killed, you're warned before the turn ends.`],
    ['ground', 'Ground', () => `Every company has ground it likes and ground it hates. Select one and the hexes it can reach show a green or red arrow. A phalanx falls apart in woods and water. Cavalry want open plains. Skirmishers like woods and hills.`],
    ['fatigue', 'Fatigue', () => `Fighting tires a company, and tired men hit and defend worse. Companies out of contact get their breath back. A fresh company next to a tired one can relieve it. They swap places and the tired men fall back.`],
    ['supplies', 'Supplies', () => `Surgeon's kits, wine and pitch are bought in camp. Using one takes the company's action for the turn.`],
    ['weather', 'Weather', () => `Mist and rain cut missile damage. Nothing burns in the rain.`],
    ['chronicle', 'Chronicle', () => `The Chronicle button, top right, lists everything that has happened this battle.`],
  ],
  war: [
    ['money', 'Money', () => `Every town pays drachmae each turn and every company costs pay. The number beside your treasury is what's left after wages. If the chest runs dry, morale drops.`],
    ['towns', 'Towns', () => `Tap one of your towns to build and recruit. The council house turns a village into a town and a town into a city. It also lets the other buildings go higher.`],
    ['found', 'New cities', () => `Stand ${esc(GS.heroName)} on open ground at least 3 hexes from any town and choose Found a city. A new city also pushes your supply line forward.`],
    ['skills', 'Skills', () => `${esc(GS.heroName)} starts at level 4 with 3 skill points. Tap Skills on his card. Statecraft skills bring in more money.`],
    ['siege', 'Walls and sieges', () => `A town without walls falls when you march in. A walled town has to be held. Keep a company on it 1 turn for each wall level, plus 1 for a capital. Siege engines within 2 hexes make it quicker.`],
    ['supply', 'Supply', () => `A company more than 6 hexes from your nearest town goes hungry and loses strength every turn.`],
    ['envoys', 'Envoys', () => `With ${esc(GS.heroName)} within 3 hexes of a free town you can send gifts instead of soldiers. At 100 goodwill the town joins you with its militia. The enemy sends gifts too.`],
    ['spend', 'Spend the chest', () => `You have ${DR(GS.war.gold.A)} drachmae in the chest. Tap one of your towns to raise companies or put up buildings. ${esc(FAC[GS.war.foe].n)} spends everything it gets.`],
    ['unrest', 'Captured towns', () => `A captured town stays restless for a few turns and pays half. If no company is in it or next to it, it may throw you out.`],
  ],
  cur: null, q: [],
};
HINTS.seen = () => store.get('sw-hints') || {};
HINTS.mode = () => GS.war ? 'war' : 'story';
// an older build already showed the full rules screen for this mode
HINTS.veteran = () => !!store.get(GS.war ? 'sw-wtut2' : 'sw-tut');
HINTS.off = () => GS.auto || !GS.battle || HINTS.veteran();
HINTS.find = k => HINTS[HINTS.mode()].find(h => h[0] === k);
// ask for a prompt; it shows now if nothing else is showing, otherwise it waits
function hint(k) {
  if (HINTS.off() || HINTS.seen()[k] || HINTS.cur === k || HINTS.q.includes(k) || !HINTS.find(k)) return;
  HINTS.q.push(k); hintNext();
}
// the "While you waited" report sits in the same spot, so a prompt waits until it closes
const esumUp = () => { const e = $('esum'); return !!(e && e.classList.contains('on')); };
function hintLater() { if (HINTS.wait) return; HINTS.wait = setTimeout(() => { HINTS.wait = 0; hintNext(); }, 500); }
function hintNext() {
  if (HINTS.cur || !HINTS.q.length || GS.phase !== 'player' && GS.phase !== 'drill') return;
  if (esumUp()) return hintLater();
  const k = HINTS.q.shift(), h = HINTS.find(k); if (!h) return hintNext();
  const s = HINTS.seen(); s[k] = 1; store.set('sw-hints', s); HINTS.cur = k; HINTS.n = (HINTS.n || 0) + 1;
  const el = $('hint'); el.innerHTML = `<b>${h[1]}</b><p>${h[2]()}</p><button class="btn" id="hintOk">Got it</button>`; el.classList.add('on');
  $('hintOk').onclick = e => { e.stopPropagation(); sfx('click'); hintClose(); hintNext(); };
}
function hintClose() { HINTS.cur = null; const el = $('hint'); if (el) el.classList.remove('on'); }
function hintsReset() { hintClose(); HINTS.q.length = 0; clearTimeout(HINTS.wait); HINTS.wait = 0; }
{
  const _es = enemySummary;
  enemySummary = function (from) {
    const r = _es(from);
    if (HINTS.cur && esumUp()) { HINTS.q.unshift(HINTS.cur); hintClose(); hintLater(); }
    return r;
  };
}
// ---- when each one first matters ----
{
  const _sel = selectUnit;
  selectUnit = function (u) {
    const r = _sel(u); if (HINTS.off() || GS.phase !== 'player' || !u || u.side !== 'A') return r;
    if (GS.war) { hint('money'); if (u.hero) hint('found'); if (u.hero && GS.sp > 0) hint('skills'); return r; }
    hint('select');
    if (GS.turn >= 2) hint('ground');
    if (u.cls === 'missile' || u.cls === 'skirm') hint('woods');
    if (u.d.ab && !u.hero) hint('ability');
    if (GS.turn >= 2 && Object.values(supStore()).some(n => n > 0)) hint('supplies');
    return r;
  };
  const _pay = pay;
  pay = function (u) { const r = _pay(u); if (r && u.paid > 0 && !GS.war) hint('command'); return r; };
  const _fc = showForecast;
  showForecast = function (a, d, h, opts) {
    const r = _fc(a, d, h, opts); if (HINTS.off() || a.side !== 'A') return r;
    hint('forecast'); const f = forecast(a, d, h); if (f.a.mods.some(([n]) => n === 'Flank attack' || n === 'Attack from the rear')) hint('flank');
    return r;
  };
  const _end = endPlayerTurn;
  endPlayerTurn = async function () {
    if (!HINTS.off() && GS.phase === 'player' && !GS.busy) {
      hintClose(); // a prompt you didn't dismiss goes away with the turn
      if (sideUnits('A').some(u => !u.acted && !u.hero && !u.routed && u.paid == null)) hint('standing');
    }
    return _end();
  };
  const _start = startTurn;
  startTurn = async function (side) {
    const old = HINTS.cur ? HINTS.n : -1; // the prompt showing before this turn began
    const r = await _start(side);
    if (side === 'A' && !HINTS.off() && GS.phase === 'player') {
      // whatever was showing belonged to the turn that just ended; a prompt shown since
      // (you can select a company before the turn has quite finished starting) stays
      if (HINTS.cur && HINTS.n === old) hintClose();
      if (GS.war) { hint('money'); if (GS.turn >= 2) hint('towns'); if (GS.turn >= 3) hint('siege'); if (GS.turn >= 4) hint('supply'); if (GS.turn >= 5) hint('envoys'); if (GS.turn >= 3 && GS.war.gold.A >= 150) hint('spend'); }
      else {
        if (GS.turn >= 2) hint('intent');
        if (sideUnits('A').some(u => (u.fat || 0) >= 25)) hint('fatigue');
        if (WX.k !== 'clear') hint('weather');
        if (GS.turn >= 3) hint('chronicle');
      }
      hintNext();
    }
    return r;
  };
  const _bb = beginBattle;
  beginBattle = async function (...a) { hintsReset(); return _bb(...a); };
}
// War: a town falling to you is the moment to explain unrest
{ const _ac = afterCapture; afterCapture = function (h, prev) { const r = _ac(h, prev); if (h.side === 'A' && prev !== 'A') hint('unrest'); return r; }; }
// ---- the Field manual: every prompt, any time, from the menu ----
async function fieldManual() {
  const sec = (n, list) => `<h4 style="margin:12px 0 4px;color:var(--terra2)">${n}</h4>` + list.map(h => `<p><b style="color:var(--cream)">${h[1]}.</b> ${h[2]()}</p>`).join('');
  await modal(`<h3>Field manual</h3>${sec('Battle', HINTS.story)}${sec('War', HINTS.war)}`, [{ t: 'Back', c: 'gold' }]);
}
