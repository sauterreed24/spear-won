import { Battle, ROWS } from './sim.js';
import { View, shelfPot } from './view.js';
import { bust, cup } from './bust.js';
import * as D from './data.js';
import * as Au from './audio.js';
const $ = s => document.querySelector(s), el = (t, c, h) => { const e = document.createElement(t); if (c) e.className = c; if (h !== undefined) e.innerHTML = h; return e; };
const pick = a => a[Math.random() * a.length | 0], clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const { S, mood } = Au;

// ---- what is kept ---- its own drawer, so nothing from the older games is touched
const KEY = 'sw-tale', FULL = 12, LIVES = 3;
const fresh = () => ({ v: 1, nights: 0, best: 0, canon: {}, truth: 0, pots: [], holes: {}, mute: 0, run: null });
let save = fresh(); try { const s = JSON.parse(localStorage.getItem(KEY)); if (s && s.v === 1) { save = { ...save, ...s }; if (!Array.isArray(save.pots)) save.pots = []; if (!save.holes || typeof save.holes !== 'object') save.holes = {}; if (!save.canon || typeof save.canon !== 'object') save.canon = {}; if (save.run && !(D.CHAPTERS[save.run.ch] && Array.isArray(save.run.gifts) && save.run.told)) save.run = null; } } catch (e) { }
const keep = () => { try { localStorage.setItem(KEY, JSON.stringify(save)); } catch (e) { } };
Au.mute(save.mute);

const V = new View($('#pot')); let B = null, mode = 'front', run = null, live = {}, paused = false, slow = 1, stop = 0, scene = null, side = 0;
class Gone extends Error { }
const still = (ms, me = live) => new Promise((ok, no) => { let t = 0; const f = () => { if (me !== live) return no(new Gone()); if (!paused) t += 16 * fast; t >= ms ? ok() : setTimeout(f, 16); }; setTimeout(f, 16); });

// ---- faces ----
const DPR = Math.min(2.5, devicePixelRatio || 1); const talking = {}; let seats = [];
function face(cv, who, o) { const c = cv.getContext('2d'); c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, cv.width, cv.height); c.scale(cv.width / 100, cv.width / 100); bust(c, who, o); }
function mkFace(who, px) { const cv = el('canvas'); cv.width = cv.height = Math.round(px * DPR); cv.who = who; face(cv, who, {}); return cv; }
function seat(list, fresh) { const h = $('#heads'); for (const w of list) if (!seats.some(s => s.who === w)) { const d = el('div', 'head on' + (fresh ? ' new' : '')); const cv = mkFace(w, 86); d.append(cv); h.append(d); seats.push({ who: w, d, cv, ex: 0 }); } }
function unseat() { $('#heads').innerHTML = ''; seats = []; }
let faceT = 0; function faces(dt) {
  faceT += dt; if (faceT < .07) return; const t = performance.now() / 1000; faceT = 0; const bad = B && !B.over ? B.gap(0) * 2 : 0, good = B ? B.gap(1) * 2 : 0;
  for (const s of seats) { s.ex = Math.max(0, s.ex - .05); const tk = talking[s.who] > t; s.d.classList.toggle('talk', tk); face(s.cv, s.who, { talk: tk ? .5 + .5 * Math.sin(t * 23) : 0, eye: 1 + s.ex * .8 + Math.max(bad, good) * .6, lean: Math.max(s.ex, good) * .9 - (s.who === 'dexias' ? .25 : 0), blink: Math.sin(t * 1.1 + s.who.length * 2.3) > .985 }); }
  const tf = $('#talk canvas'); if (tf && tf.who) { const tk = talking[tf.who] > t; face(tf, tf.who, { talk: tk ? .5 + .5 * Math.sin(t * 23) : 0, eye: 1.1, blink: Math.sin(t * 1.3) > .985 }); }
  const c = $('#cup canvas').getContext('2d'), cv = c.canvas; shown += ((run ? run.wine : 0) - shown) * .16; c.setTransform(1, 0, 0, 1, 0, 0); c.clearRect(0, 0, cv.width, cv.height); c.scale(cv.width / 100, cv.width / 100); cup(c, clamp(shown / FULL, 0, 1), t); }
let shown = 0, fast = 1;
const speak = (who, text) => { talking[who] = performance.now() / 1000 + Math.min(1.5, text.length * .021 + .15); Au.voice(D.WHO[who].pitch, text); };
const excite = n => { for (const s of seats) s.ex = Math.max(s.ex, n); };

// ---- talk ----
let hush; function bubble(who, text, ms = 1900) { const b = $('#bubble'), i = seats.findIndex(s => s.who === who); clearTimeout(hush); b.innerHTML = ''; const p = el('p', '', text); if (who === 'menon') p.style.borderColor = 'var(--white)'; if (text.length < 30) p.style.whiteSpace = 'nowrap'; b.append(p); if (i >= 0) { const r = seats[i].d.getBoundingClientRect(), q = b.getBoundingClientRect(), pw = p.getBoundingClientRect().width, mid = r.left + r.width / 2 - q.left, l = clamp(mid - pw / 2, 0, Math.max(0, q.width - pw)); p.style.marginLeft = l + 'px'; p.style.setProperty('--at', clamp(mid - l - 8, 8, pw - 24) + 'px'); } speak(who, text); hush = setTimeout(() => b.innerHTML = '', ms); }
let chat = [], chatT = 0; const said = {}; function heckle(k) { if (['meet', 'bad', 'good', 'giantDown'].includes(k)) { if (performance.now() < (said[k] || 0)) return; said[k] = performance.now() + 14000; } const h = D.HECKLES[k]; if (!h) return; const ok = h.filter(l => l[0] === 'menon' || seats.some(s => s.who === l[0])); if (!ok.length) return; const i = h.length > 1 && h[1][0] === 'menon' ? h.filter(l => ok.includes(l)) : [pick(ok)]; if (i[0][0] === 'menon' && h[0][0] !== 'menon') return; if (chat.length < 2) chat.push(...i); }
const lineHTML = who => `<small>${D.WHO[who].n}${D.WHO[who].sub ? ` <i>${D.WHO[who].sub}</i>` : ''}</small>`;
function panel(who, text) { const t = $('#talk'); t.hidden = false; t.innerHTML = ''; t.style.animation = 'none'; const l = el('div', 'line'), cv = mkFace(who, 104); l.append(cv, el('div', '', lineHTML(who) + text)); t.append(l); speak(who, text); $('#bubble').innerHTML = ''; return t; }
const closeTalk = () => { $('#talk').hidden = true; $('#talk').innerHTML = ''; };
async function say(lines) { const me = live; for (const [who, text] of lines) { if (who !== 'menon' && !seats.some(s => s.who === who)) continue; const t = panel(who, text); t.firstChild.classList.add('next'); await tapped(t, me); S.tap(); } closeTalk(); }
const tapped = (t, me) => new Promise((ok, no) => { const at = performance.now(); const f = e => { if (e.target.closest && e.target.closest('#menu,.over')) return; if (performance.now() - at < 220) return; done(); ok(); }, k = e => { if (e.key === ' ' || e.key === 'Enter') { e.preventDefault(); f(e); } }; const iv = setInterval(() => { if (me !== live) { done(); no(new Gone()); } }, 100); const done = () => { clearInterval(iv); removeEventListener('pointerup', f); removeEventListener('keydown', k); }; addEventListener('pointerup', f); addEventListener('keydown', k); });
// opts: [{t, em, w, dis, plain}]. Resolves to the index.
function ask(who, q, opts) { const me = live, t = panel(who, q), o = el('div', 'opts'); t.append(o); return new Promise((ok, no) => { const at = performance.now(), iv = setInterval(() => { if (me !== live) { clearInterval(iv); no(new Gone()); } }, 100); opts.forEach((p, i) => { const b = el('button', 'opt' + (p.plain ? ' plain' : ''), `<span>${p.t}${p.em ? `<em>${p.em}</em>` : ''}</span>${p.w ? `<span class="w">${p.w}</span>` : ''}`); b.disabled = !!p.dis; b.onclick = () => { if (performance.now() - at < 350) return; clearInterval(iv); S.tap(); closeTalk(); ok(i); }; o.append(b); }); }); }
let hintT = 0; function hint(h, ms = 3600) { const e = $('#hint'); e.innerHTML = `<span>${h}</span>`; e.classList.add('on'); clearTimeout(hintT); hintT = setTimeout(() => e.classList.remove('on'), ms); }
function caption(t) { const e = $('#cap'); e.classList.remove('go'); e.innerHTML = `<span>${t}</span>`; void e.offsetWidth; e.classList.add('go'); }

// Two lies that can't both be so.
function holes(b, quiet) { for (const k in D.HOLES) { const h = D.HOLES[k]; if (b.holes?.[k] || !h.at(b)) continue; (b.holes ||= {})[k] = 1; h.go(b); if (k === 'dinner') b.holes.chase = 1; const first = !save.holes[k]; save.holes[k] = 1; keep(); const me = live; setTimeout(() => { if (me !== live) return; caption(h.cap); S.laugh(); excite(1); pour(1); chat = h.talk.filter(l => l[0] === 'menon' || seats.some(s => s.who === l[0])); if (first) setTimeout(() => me === live && hint(`A hole in the story. That\u2019s ${Object.keys(save.holes).length} of ${Object.keys(D.HOLES).length}`, 4200), 2300); }, quiet ? 1700 : 1500); return; } }
function pour(n) { if (n <= 0) return; run.wine = Math.min(FULL, run.wine + n); run.poured += n; S.pour(n); cupUI(); }
function cupUI() { const b = $('#cup'); $('#cup b').textContent = run ? run.wine : ''; const can = mode === 'fight' && B && !B.over && run.wine >= 2; b.disabled = !can; b.classList.toggle('can', !!can && (B.gap(0) > .08 || run.wine >= 6)); }

// ---- the fight ----
function build(ch) {
  const C = D.CHAPTERS[ch]; const b = new Battle({ seed: (Math.random() * 1e9) | 0, theirs: C.theirs, depth: 5, foeDepth: 5 }); if (C.sea) b.sea = C.sea;
  for (const g of run.gifts) D.GIFTS[g].go(b); for (const l of C.base) D.LIES[l].go(b); for (const l of run.told[C.id] || []) D.LIES[l].go(b); V.foe = C.foe; V.scene = C.scene; V.gk = C.gk; V.cap = C.cap; V.captain = { x: 420, y: 12 }; V.menon = { x: 36, y: 8.5 }; b.drawUp(); V.captain = { x: 330, y: 8.5 }; return b;
}
function questions(ch) {
  const C = D.CHAPTERS[ch], told = run.told[C.id] || [], n = Math.max(0, C.asks - Math.max(0, told.length - (run.kept[C.id] || 0))); if (!n) return Object.assign([], { n: 0 });
  const has = q => q.a.some(a => a[1] && told.includes(a[1])); let pool = D.ASKS.filter(q => (q.from || 0) <= ch && seats.some(s => s.who === q.who) && !has(q) && !(q.not || []).some(x => C.base.includes(x)) && !(q.id === 'sling' && C.base.includes('sling')));
  if (ch === 0 && !save.nights && !run.staples) { const l = ['many', 'eleph'].map(i => pool.find(q => q.id === i)).filter(Boolean).slice(0, n); return Object.assign(l, { n: l.length }); }
  pool = pool.map(q => [q, Math.random() + (run.asked.filter(x => x === q.id).length) * 1.2]).sort((a, b) => a[1] - b[1]).map(x => x[0]); return Object.assign(pool, { n });
}
async function fight(ch) {
  const C = D.CHAPTERS[ch], me = live, first = ch === 0 && !save.nights; let Q = questions(ch), left = Q.n; const when = ch === 0 && !save.nights ? [5.5, 15] : [4, 14, 25], drunkOnce = new Set(); let qi = 0, wait = 0, up = [], ecl = 0, lastBad = 0, lastGood = 0; const teach = !save.nights && ch === 0, seen = {};
  const tell = (k, h, ms) => { if (!seen[k] && (teach || (k === 'cup' && !save.nights && ch < 3))) { seen[k] = 1; hint(h, ms); } };
  mode = 'fight'; mood.fight = 1; slow = 1; cupUI(); hands([]); holes(B, 1);
  if (B.pig && B.beasts.some(q => q.kind === 'elephant')) setTimeout(() => heckle('pig'), 2500); if (B.mule) setTimeout(() => me === live && heckle('mule'), 1600);
  for (const q of B.beasts) if (q.kind === 'elephant') { setTimeout(S.trumpet, 900); break; }
  while (true) {
    await still(50, me); const b = B; cupUI();
    if (teach) { if (b.t > .9 && !b.held && b.wind > .99) tell('hold', 'Put your thumb on our line and hold', 9000); if (b.held && b.press > .9 && seen.hold) tell('slide', 'Slide up or down to push somewhere else'); if (b.held && b.wind < .33) tell('wind', 'Let go and get your breath back'); if (b.cap.state === 'gather' && b.t > 7) tell('meet', 'They\u2019re bunching up. Press there when the ring closes', 4200); }
    if (qi >= 1 && run.wine >= 3 && b.t > 21 && !run.drank) tell('cup', 'You\u2019ve got wine. Drink it, and change the story', 5000);
    if (b.over) { if (b.over.t > 2.7) break; continue; }
    if (C.eclipse && !ecl && b.t > 13) { ecl = 1; caption('Then the sun went out'); b.dread = .2; V.eclipse = 1; S.gasp(); S.roar(); setTimeout(() => { if (me === live) bubble('dexias', 'That\u2019s true. I was there. It did that.', 3000); }, 1500); }
    if (ecl === 1 && b.t > 21) { ecl = 2; b.dread = 0; V.eclipse = 0; }
    if (b.gap(0) > .15 && b.t - lastBad > 9) { lastBad = b.t; heckle('bad'); } if (b.gap(1) > .15 && b.t - lastGood > 11) { lastGood = b.t; heckle('good'); }
    // Hands go up. He takes whichever question suits him, or lets them wait.
    if (left > 0 && !up.length && Q.length && b.t > when[qi]) { up = first ? [Q[qi]] : [Q[0], Q.find(q => q.who !== Q[0].who)].filter(Boolean); if (up[0]) { hands(up); S.gasp(); if (!save.nights && ch < 2 && qi) hint('Somebody\u2019s got a question. Tap their face', 5000); } }
    if (first && qi === 0 && up.length) { wait += .05; if ((!b.held && b.cap.state !== 'shove') || wait > 2) wantAsk = up[0].who; }
    if (wantAsk) { const q = up.find(x => x.who === wantAsk); wantAsk = null; if (q) { qi++; left--; up = []; hands([]); if (!first) Q = Q.filter(x => x !== q); freeze(); run.asked.push(q.id); const i = await ask(q.who, q.q, q.a.map(a => ({ t: a[0], em: a[1] ? D.LIES[a[1]].does : 'The truth', w: a[2] ? '+' + a[2] : '', plain: !a[1] }))); const [text, id, w] = q.a[i]; pour(w); if (id) { (run.told[C.id] ||= []).push(id); keep(); D.LIES[id].go(b); caption(text.replace(/\.$/, '')); excite(1); S.gasp(); heckle(id === 'lion' && ch > 3 ? 'lionAfrica' : id); if (id.startsWith('eleph')) S.trumpet(); if (id === 'lion') S.roar(); if (id === 'chariot') S.wheels(); holes(b); const has = run.told[C.id]; Q = Q.filter(x => !x.a.some(a => has.includes(a[1]))); } else S.laugh(); thaw(); } }
    if (wantCup) { wantCup = false; const ok = Object.keys(D.TURNS).filter(k => D.TURNS[k].ok(b) && !drunkOnce.has(k)); const must = ok.filter(k => k === 'oxen' || k === 'shrink'), rest = ok.filter(k => !must.includes(k)).sort(() => Math.random() - .5); let L = [...must, ...rest].slice(0, 3); if (!L.some(k => D.TURNS[k].w <= run.wine)) { const c = ok.filter(k => D.TURNS[k].w <= run.wine)[0]; if (c) L[L.length - 1] = c; } L.sort((x, y) => D.TURNS[x].w - D.TURNS[y].w); freeze(); S.drink(); const i = await ask('menon', 'Hold on, I haven\u2019t finished.', [...L.map(k => ({ t: D.TURNS[k].say, em: D.TURNS[k].does, w: D.TURNS[k].w, dis: D.TURNS[k].w > run.wine })), { t: 'No, go on as it was.', plain: 1 }]); if (i < L.length) { const k = L[i], t = D.TURNS[k]; drunkOnce.add(k); run.drank = 1; run.wine -= t.w; t.go(b); caption(t.say.replace(/\.$/, '')); excite(.8); heckle(k); holes(b); ({ king: S.king, sing: S.sing, sun: S.sun, horse: S.hooves, late: S.whoosh, slip: S.shove, rise: S.gasp, oxen: S.laugh, shrink: S.laugh })[k](); } thaw(); }
    if (chat.length && performance.now() > chatT) { const [w, t] = chat.shift(); const ms = 1000 + t.length * 45; bubble(w, t, ms); chatT = performance.now() + ms + 150; }
  }
  mode = 'still'; mood.fight = 0; V.eclipse = 0; chat = []; hands([]); cupUI(); return B.over.win === 0;
}
let wantCup = false, wantAsk = null; function hands(list) { for (const s of seats) { const on = list.some(q => q.who === s.who); s.d.classList.toggle('hand', on); s.d.tabIndex = on ? 0 : -1; } wantAsk = null; }
$('#heads').addEventListener('click', e => { const h = e.target.closest('.hand'), s = h && seats.find(x => x.d === h); if (s && mode === 'fight' && !paused && B && !B.over) wantAsk = s.who; });
 const freeze = () => { if (B) B.let(); mode = 'still'; mood.still = 1; cupUI(); }, thaw = () => { mode = 'fight'; mood.still = 0; cupUI(); };
$('#cup').onclick = () => { if (mode === 'fight' && run.wine >= 2 && !B.over) wantCup = true; };

function events(b) { for (const e of b.events) { V.event(e, b); switch (e.type) { case 'press': S.press(); break; case 'fall': S.fall(); break; case 'gather': S.gather(); break; case 'shove': S.shove(); break; case 'meet': S.meet(); stop = .11; excite(.7); if (Math.random() < .5) heckle('meet'); break; case 'crack': S.crack(e.s); break; case 'spent': S.spent(); break; case 'mad': S.mad(); stop = .08; heckle('mad'); break; case 'roar': S.roar(); break; case 'volley': S.whoosh(); break; case 'arrows': S.stones(); break; case 'chariot': S.wheels(); break; case 'ride': S.hooves(); break; case 'giantDown': S.shove(); heckle('giantDown'); break; case 'end': e.win === 0 ? S.win() : S.gasp(); slow = .45; break; } } b.events.length = 0; }

// ---- the evening ----
async function turnTo(make) { const a = V.snap(); make(); V.night = B && B.night ? 1 : 0; const T0 = V.t; V.draw(B, 0); V.t = T0; const b = V.snap(); mode = 'turn'; S.turn(); scene = { a, b, k: 0 }; const me = live; while (scene.k < 1) await still(16, me); scene = null; mode = 'still'; }
async function evening() {
  const me = live; unseat(); $('#front').hidden = true; $('#front').innerHTML = ''; $('#room').hidden = $('#menu').hidden = false; seat(['korax', 'philinna']); if (save.nights || run.ch > 2) seat(['dexias']); if (save.nights || run.ch > 4) seat(['arishat']); V.staples = Array.from({ length: run.staples }, (_, i) => V.makeCracks(i + 1)); shown = 0; cupUI();
  for (; run.ch < D.CHAPTERS.length; run.ch++) {
    const ch = run.ch, C = D.CHAPTERS[ch]; keep(); chat = [];
    // The regulars hold him to what he said last time.
    if (run.regulars && !run.told[C.id]) { const c = (save.canon[C.id] || []).filter(x => D.LIES[x]).slice(0, 3); if (c.length) { run.told[C.id] = [...c]; run.kept[C.id] = c.length; } }
    await turnTo(() => { B = build(ch); }); if (C.joins && !seats.some(s => s.who === C.joins)) seat([C.joins], 1);
    if (!run.again) { await say(ch === 0 && save.truth ? D.AFTER : (save.nights && (C.again || C.back)) || C.intro); if (run.kept[C.id]) { const k = run.told[C.id].slice(0, run.kept[C.id]); await say([['korax', k.length > 1 ? 'And ' + D.LIES[k[0]].told + ', and ' + D.LIES[k[1]].told + '!' : 'And ' + D.LIES[k[0]].told + '!'], ['menon', 'If you know it, you tell it.']]); pour(k.length + 1); } }
    caption(C.name); let won;
    while (!(won = await fight(ch))) {
      mode = 'shatter'; V.startShatter(); S.break(); scene = { k: 0, dir: 1 }; while (scene.k < 1) await still(16, me); await still(350, me);
      if (run.staples >= LIVES) { await say(D.HOME); return finish(0); }
      await say(D.BREAKS[Math.min(run.staples, 2)]); run.staples++; run.again = 1; keep(); V.staples = []; B = build(ch); scene = { k: 1, dir: 0 }; mode = 'black'; V.night = B.night ? 1 : 0; V.staples = Array.from({ length: run.staples }, (_, i) => V.makeCracks(i + 1)); V.draw(B, 0); V.startShatter(); mode = 'shatter'; scene = { k: 1, dir: -1 }; S.mend(); while (scene.k > 0) await still(16, me); scene = null; mode = 'still'; pour(2);
      bubble('philinna', 'Start that bit again, love.', 2400);
    }
    run.again = 0; save.canon[C.id] = [...new Set(run.told[C.id] || [])].sort((x, y) => D.LIES[y].big - D.LIES[x].big).slice(0, 3); run.won = ch + 1; pour(2); await say(C.outro);
    if (!C.last) { const pool = Object.keys(D.GIFTS).filter(g => !run.gifts.includes(g)).sort(() => Math.random() - .5).slice(0, 3); const i = await ask(pick(seats).who, pick(['What did he give you for that?', 'And did the king thank you?', 'What did you get out of it?']), pool.map(g => ({ t: D.GIFTS[g].say, em: D.GIFTS[g].does }))); const g = pool[i]; run.gifts.push(g); if (D.GIFTS[g].now) pour(D.GIFTS[g].now); }
  }
  const i = await ask(...D.END.q, D.END.a.map(a => ({ t: a[0], plain: a[1] === 'true' }))); const k = D.END.a[i][1]; if (k === 'true') { await babylon(); run.truth = 1; save.truth = 1; } else await say(D.END[k]); return finish(1);
}
async function babylon() {
  const me = live; $('#room').hidden = $('#menu').hidden = true; mood.sad = 1; const quiet = el('div'); quiet.id = 'quiet'; $('#stage').append(quiet); const seatText = setInterval(() => { if (V.floor) quiet.style.top = V.floor + 26 + 'px'; }, 100); const q = { men: [], lift: 0, eye: .5, fade: 1, t: 0, me: null, held: 0 }; scene = q; mode = 'babylon'; const put = t => { quiet.style.opacity = 0; setTimeout(() => { quiet.textContent = t; quiet.style.opacity = 1; }, 420); };
  try { while (q.fade > 0) { q.fade = Math.max(0, q.fade - .012); await still(16, me); } for (const l of D.BABYLON.lines) { put(l); await still(2000 + l.length * 48, me); } q.call = 1; while (!q.arrived) await still(50, me); put(D.BABYLON.hold); let w = 0; while (!q.holding && w < 14000) { await still(50, me); w += 50; } let n = 0; while (q.holding) { await still(50, me); q.held += .05; if (q.held > 2.5 && n === 0) { n = 1; put(D.BABYLON.wait[0]); } if (q.held > 7 && n === 1) { n = 2; put(D.BABYLON.wait[1]); } } if (n < 2) put(D.BABYLON.wait[1]); q.leave = 1; await still(4200, me); while (q.fade < 1) { q.fade = Math.min(1, q.fade + .011); await still(16, me); } await still(700, me); } finally { clearInterval(seatText); quiet.remove(); mood.sad = 0; }
  mode = 'black'; $('#room').hidden = false; await say([['dexias', 'How long did they give you?'], ['menon', q.held < 2 ? 'No time at all.' : q.held < 9 ? 'A breath or two.' : 'Longer than they wanted.'], ...D.BABYLON.after]);
}
function walkers(q, dt) { q.t += dt; if (!q.men.length) for (let i = 0; i < 4; i++) q.men.push({ x: .42 - i * .17, k: i * .27 % 1, w: 0 }); const last = q.men[q.men.length - 1]; if (last.x > -.06 && !(q.me && !q.leave && q.men.length > 5)) { const m = { x: last.x - .17, k: Math.random(), w: 0 }; if (q.call && !q.me) { m.me = 1; q.me = m; } q.men.push(m); }
  for (let i = 0; i < q.men.length; i++) { const m = q.men[i], a = q.men[i - 1]; m.mv = 0; m.look = m.x > .3 && m.x < .55; if (m.x >= .42 && !m.done) { m.w += dt; if (m.me) { q.arrived = 1; if (q.leave) m.done = 1; } else if (m.w > 1.15) m.done = 1; continue; } if (a && a.x - m.x < .165) continue; m.x += dt * .15; m.mv = 1; } q.men = q.men.filter(m => m.x < 1.12); const at = q.men.find(m => m.x >= .42 && !m.done), h = q.holding ? 1 : 0; q.eye += ((at ? 1 + h * .5 : .45) - q.eye) * dt * 3; q.lift += ((h ? 1 : at && !at.me ? .22 : 0) - q.lift) * dt * 1.3; }

function taleText(r) { const out = []; for (let i = 0; i < (r.won || 0); i++) { const C = D.CHAPTERS[i], t = (r.told[C.id] || []).map(k => D.LIES[k] && D.LIES[k].told).filter(Boolean); let s = t.length ? t.join(', and ') : 'there were about as many of them as there were of us'; out.push([C.name, s[0].toUpperCase() + s.slice(1) + '.']); } return out; }
function finish(done) { const pot = { staples: run.staples, poured: run.poured, won: run.won || 0, truth: run.truth || 0, done, told: run.told, beasts: [...new Set(Object.values(run.told).flat().map(k => k.startsWith('eleph') ? 'elephant' : k === 'lion' ? 'lion' : k === 'chariot' ? 'chariot' : 0).filter(Boolean))] }; const best = run.poured > save.best && save.nights > 0; save.best = Math.max(save.best, run.poured); save.nights++; save.pots.unshift(pot); save.pots.length = Math.min(save.pots.length, 24); save.run = null; keep(); run = null; showPot(pot, best); }
function showPot(p, best) { live = {}; mode = 'black'; B = null; mood.fight = mood.still = 0; const f = $('#front'); f.className = 'over'; f.hidden = false; $('#room').hidden = $('#menu').hidden = true; closeTalk(); const T0 = taleText(p); f.innerHTML = ''; const cv = el('canvas', 'big'); cv.width = cv.height = 400; const c = cv.getContext('2d'); shelfPot(c, p, 400); f.append(cv, el('h2', '', p.won === 7 ? 'All the way to Carthage' : p.won ? 'As far as ' + D.CHAPTERS[Math.min(6, p.won)].name.replace(/^The/, 'the') : 'He never got off the beach'), el('p', 'tag', `${p.poured} measures of wine${p.staples ? `, killed ${p.staples + (p.done ? 0 : 1)} ${p.staples + (p.done ? 0 : 1) === 1 ? 'time' : 'times'}` : ', and never killed once'}.${best ? ' Nobody\u2019s ever poured him more.' : ''}`)); f.querySelector('.tag').style.color = 'var(--white)'; const t = el('div', 'tale', T0.map(([n, s]) => `<p><b>${n}.</b> ${s}</p>`).join('')); t.style.marginTop = '14px'; f.append(t); const o = el('div', 'opts'); const sh = el('button', 'opt plain', '<span>Send somebody the story</span>'); sh.onclick = async () => { const text = 'Menon told it like this.\n' + T0.map(([n, s]) => n + '. ' + s).join('\n'); try { if (navigator.share) await navigator.share({ text, title: 'Spear-Won' }); else { await navigator.clipboard.writeText(text); sh.innerHTML = '<span>Copied</span>'; } } catch (e) { } }; const bk = el('button', 'opt', '<span>Put it on the shelf</span>'); bk.onclick = () => { S.tap(); front(); }; if (T0.length) o.append(sh); o.append(bk); f.append(o); f.scrollTop = 0; }

function start(regulars) { Au.wake(); live = {}; run = save.run = { ch: 0, regulars, wine: 3, poured: 0, staples: 0, gifts: [], told: {}, kept: {}, asked: [], won: 0 }; keep(); go(); }
function go() { live = {}; evening().catch(e => { if (!(e instanceof Gone)) throw e; }); }
function front() {
  live = {}; B = null; run = null; scene = null; paused = false; mood.fight = mood.still = mood.sad = 0; mode = 'front'; V.staples = []; V.eclipse = 0; $('#quiet')?.remove(); hands([]); closeTalk(); $('#bubble').innerHTML = ''; $('#hint').classList.remove('on'); $('#room').hidden = $('#menu').hidden = true; const f = $('#front'); f.hidden = false; f.className = save.truth ? 'night' : ''; f.innerHTML = '<h1>Spear-Won</h1><p class="tag">as told by Menon, who was there, or near it</p>'; const low = el('div', 'low'), o = el('div', 'opts'); const btn = (t, em, fn, plain) => { const b = el('button', 'opt' + (plain ? ' plain' : ''), `<span>${t}${em ? `<em>${em}</em>` : ''}</span>`); b.onclick = () => { Au.wake(); S.tap(); fn(); }; o.append(b); };
  const known = Object.values(save.canon).some(a => a.length); if (save.run) btn('Where was I?', D.CHAPTERS[save.run.ch].name, () => { run = save.run; go(); }); if (known && save.nights) btn('Tell the regulars', 'They remember every lie, and hold you to it', () => start(1), save.run); if (!save.run || save.nights) btn(save.nights ? 'Tell some strangers' : 'Sit down and listen', save.nights ? 'They\u2019ll believe anything. A clean start' : '', () => start(0), save.run || known); else btn('Start again', '', () => start(0), 1); low.append(o);
  if (save.pots.length) { const sh = el('div', 'shelf'); for (const p of save.pots) { const b = el('button'); b.setAttribute('aria-label', 'A finished story'); const cv = el('canvas'); cv.width = cv.height = 54 * DPR | 0; shelfPot(cv.getContext('2d'), p, cv.width); b.append(cv); b.onclick = () => { S.tap(); showPot(p); }; sh.append(b); } low.append(sh); } const ft = el('div', 'foot'); const snd = el('button', '', save.mute ? 'Sound off' : 'Sound on'); snd.onclick = () => { save.mute = save.mute ? 0 : 1; Au.wake(); Au.mute(save.mute); snd.textContent = save.mute ? 'Sound off' : 'Sound on'; keep(); }; ft.append(snd, el('span', '', save.best ? `Most wine ${save.best} \u00b7 Holes ${Object.keys(save.holes).length} of ${Object.keys(D.HOLES).length}` : '')); ft.lastChild.style.padding = '9px 0'; ft.append(el('a', '', 'The old battles')); ft.lastChild.href = 'classic/'; low.append(ft); f.append(low);
}
function pause(v) { if (v && (mode === 'front' || mode === 'black' || !run || paused || mode === 'babylon')) return; paused = v; if (B) B.let(); const old = $('#pause'); if (old) old.remove(); if (!v) return; const p = el('div', 'over'); p.id = 'pause'; p.style.cssText = 'position:absolute;pointer-events:auto;display:flex;flex-direction:column;align-items:center;text-align:center;padding:16px'; p.append(el('h2', '', 'Menon has gone outside for a minute')); if (run.gifts.length) p.append(el('div', 'tale', '<p><b>From the king, tonight</b></p>' + run.gifts.map(g => `<p>${D.GIFTS[g].say} ${D.GIFTS[g].does}</p>`).join(''))); const o = el('div', 'opts'); const add = (t, em, fn, pl) => { const b = el('button', 'opt' + (pl ? ' plain' : ''), `<span>${t}${em ? `<em>${em}</em>` : ''}</span>`); b.onclick = e => { e.stopPropagation(); S.tap(); fn(b); }; o.append(b); }; add('Here he comes', '', () => pause(false)); add(save.mute ? 'Turn the sound on' : 'Turn the sound off', '', b => { save.mute = save.mute ? 0 : 1; Au.mute(save.mute); keep(); b.innerHTML = `<span>${save.mute ? 'Turn the sound on' : 'Turn the sound off'}</span>`; }, 1); add('Leave the wine shop', 'You can come back to this battle', () => { keep(); pause(false); front(); }, 1); p.append(o); $('#stage').append(p); }
$('#menu').onclick = e => { e.stopPropagation(); pause(true); };

// ---- thumb ----
let pid = null; const cv = $('#pot'); const pos = e => { V.thumb = { x: e.clientX, y: e.clientY }; return V.rowAt(e.clientY); };
cv.addEventListener('pointerdown', e => { Au.wake(); if (mode === 'babylon') { if (scene.arrived && !scene.leave) scene.holding = 1; return; } if (mode !== 'fight' || paused || pid !== null) return; pid = e.pointerId; try { cv.setPointerCapture(pid); } catch (x) { } B.hold(pos(e)); });
cv.addEventListener('pointermove', e => { if (e.pointerId === pid && mode === 'fight' && !paused && B.held) B.hold(pos(e)); });
const up = e => { if (scene && scene.holding) scene.holding = 0; if (e.pointerId !== undefined && e.pointerId !== pid) return; pid = null; if (B) B.let(); }; for (const n of ['pointerup', 'pointercancel', 'lostpointercapture']) cv.addEventListener(n, up);
addEventListener('contextmenu', e => e.preventDefault()); document.addEventListener('touchmove', e => { if (!e.target.closest('.over,.shelf,#talk')) e.preventDefault(); }, { passive: false });
let keyRow = 8; addEventListener('keydown', e => { if (e.key === 'Escape') return pause(!paused); if (mode === 'babylon' && e.key === ' ') { if (scene.arrived && !scene.leave) scene.holding = 1; return; } if (mode !== 'fight' || paused) return; if (e.key === 'ArrowUp' || e.key === 'ArrowDown') keyRow = clamp(keyRow + (e.key === 'ArrowUp' ? -1 : 1), 0, ROWS - 1); else if (e.key === 'd') { $('#cup').click(); return; } else if (e.key !== ' ') return; e.preventDefault(); if (e.key === ' ' || B.held) { V.thumb = { x: V.X(60), y: V.Y(keyRow + .5) }; B.hold(keyRow); } }); addEventListener('keyup', e => { if (e.key === ' ') { if (scene && scene.holding) scene.holding = 0; if (B) B.let(); } });
document.addEventListener('visibilitychange', () => { if (document.hidden) { pid = null; if (scene && scene.holding) scene.holding = 0; pause(true); keep(); } Au.sleep(document.hidden); }); addEventListener('blur', () => { pid = null; if (B) B.let(); if (scene && scene.holding) scene.holding = 0; }); addEventListener('pagehide', keep);

function layout() { const w = innerWidth, h = innerHeight; side = w > h && h < 560 ? Math.round(Math.min(400, w * .46)) : 0; document.body.classList.toggle('side', !!side); document.body.style.setProperty('--side', side + 'px'); const room = side ? 0 : (h <= 640 ? 96 : 118); V.layout(w, h, mode === 'front' ? (side ? 0 : Math.min(230, h * .27)) : room, side && mode !== 'front' ? side : 0); document.body.style.setProperty('--head', V.head + 'px'); if (run) V.staples = Array.from({ length: run.staples }, (_, i) => V.makeCracks(i + 1)); const c = $('#cup canvas'); c.width = Math.round(92 * DPR); c.height = Math.round(80 * DPR); wasFront = mode === 'front'; }
let wasFront = null, rz; addEventListener('resize', () => { if (B) B.let(); pid = null; layout(); clearTimeout(rz); rz = setTimeout(layout, 250); });

let last = performance.now(); function frame(n) {
  requestAnimationFrame(frame); const dt = Math.min(.05, (n - last) / 1000); last = n; if (paused || document.hidden) return; if ((mode === 'front') !== wasFront) layout();
  try {
    if (mode === 'front') V.title(dt, save.truth);
    else if (mode === 'fight' || mode === 'still') { if (B) { let d = dt * (mode === 'still' ? 0 : B.over ? slow : 1); if (stop > 0) { stop -= dt; d *= .06; } if (d) for (let i = 0; i < fast && mode === 'fight'; i++) { B.step(d); events(B); } mood.press = B.held && !B.spent ? 1 : 0; mood.wind = B.wind; mood.fear = clamp(B.gap(0) * 2, 0, 1); V.draw(B, dt * (mode === 'still' ? .12 : 1), { eclipse: V.eclipse }); } }
    else if (mode === 'turn' && scene) { scene.k = Math.min(1, scene.k + dt / .95); V.drawTurn(scene.a, scene.b, scene.k); }
    else if (mode === 'shatter' && scene) { scene.k = clamp(scene.k + dt / (scene.dir > 0 ? 1.1 : -.75), 0, 1); V.drawShards(scene.k); }
    else if (mode === 'babylon' && scene) { walkers(scene, dt); V.babylon(scene, dt); }
    else if (mode === 'black') { V.c.setTransform(1, 0, 0, 1, 0, 0); V.c.fillStyle = '#17100d'; V.c.fillRect(0, 0, cv.width, cv.height); }
    if (!$('#room').hidden || !$('#talk').hidden) faces(dt);
  } catch (e) { console.error(e); }
}
layout(); front(); requestAnimationFrame(frame);
if (location.hash === '#test') window.__T = { set fast(v) { fast = v; }, get paused() { return paused; }, get B() { return B; }, get mode() { return mode; }, get run() { return run; }, get scene() { return scene; }, V, D, save, go(r) { run = save.run = r; go(); }, front };
