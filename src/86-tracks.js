// ===== recorded score: seamless looping tracks with crossfades; the generative score is the fallback =====
// Orchestral score: sampled strings, brass, winds, choir and percussion (VSCO-2 CE, Sonatina Symphonic Orchestra), plucked lyre.
// Loop lengths in seconds (each file is mastered circularly so its end flows into its start).
const TRK = { len: { theme: 106.66667, camp: 85.71429, orders: 83.07692, carthage: 83.24324, boss: 77.83784, war: 87.27273 }, raw: new Map(), buf: new Map(), pend: new Map(), use: new Map(), lay: {}, cur: null, failed: false, ready: false, out: null, stingT: 0 };
function trkFail() { if (TRK.failed) return; TRK.failed = true; for (const k in TRK.lay) trkStop(k, 0.3); if (AU.mood && MOODS[AU.mood === 'duel' ? 'boss' : AU.mood]) { const m = AU.mood; AU.mood = null; music(m); } }
function trkFetch(name) {
  if (TRK.raw.has(name)) return Promise.resolve(TRK.raw.get(name));
  if (TRK.pend.has('f' + name)) return TRK.pend.get('f' + name);
  const p = fetch('music/' + name + '.mp3').then(r => { if (!r.ok) throw new Error('missing ' + name); return r.arrayBuffer(); }).then(a => { TRK.raw.set(name, a); return a; });
  TRK.pend.set('f' + name, p); return p;
}
function trkDecode(name) {
  if (TRK.buf.has(name)) { TRK.use.set(name, performance.now()); return Promise.resolve(TRK.buf.get(name)); }
  if (TRK.pend.has('d' + name)) return TRK.pend.get('d' + name);
  const p = trkFetch(name).then(a => new Promise((res, rej) => AU.ctx.decodeAudioData(a.slice(0), res, rej))).then(b => {
    // skip any encoder padding at the head so the loop points land on the music
    const d = b.getChannelData(0); let i = 0; const lim = Math.min(d.length, 6000); while (i < lim && Math.abs(d[i]) < 0.0004) i++;
    const e = { b, off: i < lim ? i / b.sampleRate : 0 }; TRK.buf.set(name, e); TRK.use.set(name, performance.now()); TRK.pend.delete('d' + name); trkEvict(); return e;
  });
  TRK.pend.set('d' + name, p); return p;
}
function trkEvict() { const loops = [...TRK.buf.keys()].filter(k => TRK.len[k]); let n = loops.length; const idle = loops.filter(k => !TRK.lay[k]).sort((a, b) => TRK.use.get(a) - TRK.use.get(b)); while (n > 3 && idle.length) { TRK.buf.delete(idle.shift()); n--; } }
function trkInit() {
  if (TRK.out || !AU.ctx) return; const c = AU.ctx;
  TRK.out = c.createGain(); TRK.out.gain.value = 0.68; TRK.out.connect(AU.master);
  // warm the cache: the title theme first, then the rest in the order a player meets them
  trkDecode('theme').then(() => { TRK.ready = true; return ['orders', 'carthage', 'camp', 'boss', 'victory', 'defeat'].reduce((p, n) => p.then(() => trkFetch(n)), Promise.resolve()); }).catch(trkFail);
}
function trkStart(name, fade) {
  const c = AU.ctx, e = TRK.buf.get(name); if (!e) return;
  const g = c.createGain(); g.gain.value = 0.0001; g.connect(TRK.out);
  const s = c.createBufferSource(); s.buffer = e.b; s.loop = true; s.loopStart = e.off; s.loopEnd = Math.min(e.b.duration, e.off + TRK.len[name]); s.connect(g); s.start(c.currentTime + 0.02, e.off);
  TRK.lay[name] = { s, g, on: false }; trkFade(name, 1, fade);
}
function trkFade(name, to, fade) { const L = TRK.lay[name]; if (!L) return; const c = AU.ctx, t = c.currentTime; L.on = to > 0.01; L.g.gain.cancelScheduledValues(t); L.g.gain.setValueAtTime(Math.max(0.0001, L.g.gain.value), t); L.g.gain.exponentialRampToValueAtTime(Math.max(0.0001, to), t + fade); }
function trkStop(name, fade) { const L = TRK.lay[name]; if (!L) return; trkFade(name, 0, fade); try { L.s.stop(AU.ctx.currentTime + fade + 0.05); } catch (e) {} delete TRK.lay[name]; }
function trkWant() {
  if (!AU.on || !AU.musicOn) return null; const m = AU.mood;
  if (m === 'menu') return 'theme'; if (m === 'camp') return 'camp';
  if (m === 'duel' || (m === 'battle' && AU.bossLock)) return 'boss';
  if (m === 'battle') return GS.phase === 'enemy' && !(GS.war && GS.war.pfac === 'car') ? 'carthage' : GS.war && !warTense() ? 'war' : 'orders';
  return null;
}
function trkUpdate() {
  if (!AU.ctx || TRK.failed || !TRK.out) return;
  if (AU.ctx.currentTime < TRK.stingT) { if (AU.mood === TRK.stingM) return; TRK.stingT = 0; if (TRK.stingG) { const g = TRK.stingG.gain, t = AU.ctx.currentTime; g.cancelScheduledValues(t); g.setValueAtTime(g.value, t); g.linearRampToValueAtTime(0, t + 1.2); } }
  const w = trkWant(); if (w === TRK.cur) return;
  if (w && !TRK.buf.has(w)) { trkDecode(w).catch(trkFail); return; }
  const prev = TRK.cur; TRK.cur = w;
  const pair = k => k === 'orders' || k === 'carthage' || k === 'war';
  for (const k of Object.keys(TRK.lay)) if (k !== w) { if (pair(k) && pair(w)) trkFade(k, 0, 1.2); else trkStop(k, prev === 'boss' || w === 'boss' ? 0.8 : 1.6); }
  if (!w) return;
  if (TRK.lay[w]) trkFade(w, 1, 1.2); else trkStart(w, prev ? 1.2 : 2.0);
  // in battle keep the other half of the pair running silently so each resumes where it left off
  if (pair(w) && !TRK.buf.has('boss') && !TRK.pend.has('dboss')) setTimeout(() => { if (pair(TRK.cur)) trkDecode('boss').catch(() => {}); }, 4000);
  if (pair(w)) { const o = w === 'carthage' ? (GS.war ? 'war' : 'orders') : 'carthage'; if (!TRK.lay[o]) trkDecode(o).then(() => { if (!TRK.lay[o] && pair(TRK.cur)) { trkStart(o, 0.1); trkFade(o, 0, 0.1); } }).catch(() => {}); }
}
// War mode: the island theme plays while the armies are apart, the march once they close within striking distance.
let WTENSE = { t: 0, v: false };
function warTense() { const now = performance.now(); if (now - WTENSE.t < 2000) return WTENSE.v; WTENSE.t = now; const A = GS.units.filter(u => alive(u) && u.side === 'A'), B = GS.units.filter(u => alive(u) && u.side === 'B'); WTENSE.v = A.some(a => B.some(b => hdist(a, b) <= 4)); return WTENSE.v; }
function trkSting(name) {
  if (!AU.ctx || TRK.failed || !TRK.out || !AU.on || !AU.musicOn) return false;
  for (const k of Object.keys(TRK.lay)) trkStop(k, 0.6); TRK.cur = null;
  const play = e => { const c = AU.ctx, s = c.createBufferSource(), g = c.createGain(); g.gain.value = 1; s.buffer = e.b; s.connect(g); g.connect(TRK.out); s.start(c.currentTime + 0.05); TRK.stingT = c.currentTime + e.b.duration * 0.85; TRK.stingG = g; TRK.stingM = name; };
  trkDecode(name).then(play).catch(() => {});
  return true;
}
