// ===== ambience: wind, surf, cicadas by day, crickets at night, birds at dawn. All synthesized, no files =====
const AMB = { out: null, L: {}, tod: 'day', coast: 0, timer: 0, nextBird: 0, nextCricket: 0 };
function ambInit() {
  if (AMB.out || !AU.ctx) return; const c = AU.ctx;
  AMB.out = c.createGain(); AMB.out.gain.value = 0.0001; AMB.out.connect(AU.master);
  const pan = v => { const p = c.createStereoPanner ? c.createStereoPanner() : c.createGain(); if (p.pan) p.pan.value = v; return p; };
  const noise = (rate, off) => { const s = c.createBufferSource(); s.buffer = AU.noise; s.loop = true; s.playbackRate.value = rate; s.start(c.currentTime + 0.01, off); return s; };
  const lfo = (f, depth, target, type = 'sine') => { const o = c.createOscillator(), g = c.createGain(); o.type = type; o.frequency.value = f; g.gain.value = depth; o.connect(g); g.connect(target); o.start(); return o; };
  // wind: two slow-breathing bands of noise, left and right
  const wind = c.createGain(); wind.gain.value = 0; wind.connect(AMB.out); AMB.L.wind = wind;
  for (const [pv, f, off] of [[-0.6, 380, 0], [0.6, 520, 0.9]]) { const n = noise(0.5, off), bp = c.createBiquadFilter(), g = c.createGain(), p = pan(pv); bp.type = 'bandpass'; bp.frequency.value = f; bp.Q.value = 0.7; g.gain.value = 0.5; lfo(0.06 + Math.random() * 0.05, 0.35, g.gain); lfo(0.023, f * 0.35, bp.frequency); n.connect(bp); bp.connect(g); g.connect(p); p.connect(wind); }
  // surf: low swell and foam hiss rising and falling on a long period
  const surf = c.createGain(); surf.gain.value = 0; surf.connect(AMB.out); AMB.L.surf = surf;
  for (const [pv, f, ty, per, v] of [[-0.3, 520, 'lowpass', 0.105, 0.9], [0.35, 2600, 'highpass', 0.087, 0.25]]) { const n = noise(1, Math.random()), fl = c.createBiquadFilter(), g = c.createGain(), p = pan(pv); fl.type = ty; fl.frequency.value = f; g.gain.value = v * 0.55; lfo(per, v * 0.5, g.gain); n.connect(fl); fl.connect(g); g.connect(p); p.connect(surf); }
  // cicadas: a narrow band of high noise, pulsed fast and swelling slowly
  const cic = c.createGain(); cic.gain.value = 0; cic.connect(AMB.out); AMB.L.cic = cic;
  for (const [pv, f, rate] of [[-0.7, 5600, 41], [0.55, 6300, 47]]) { const n = noise(1.3, Math.random()), bp = c.createBiquadFilter(), am = c.createGain(), sw = c.createGain(), p = pan(pv); bp.type = 'bandpass'; bp.frequency.value = f; bp.Q.value = 7; am.gain.value = 0.5; lfo(rate, 0.5, am.gain, 'square'); sw.gain.value = 0.55; lfo(0.04 + Math.random() * 0.03, 0.45, sw.gain); n.connect(bp); bp.connect(am); am.connect(sw); sw.connect(p); p.connect(cic); }
  // crickets and birds are scheduled one call at a time
  const cr = c.createGain(); cr.gain.value = 0; cr.connect(AMB.out); AMB.L.cr = cr;
  const bi = c.createGain(); bi.gain.value = 0; bi.connect(AMB.out); AMB.L.bi = bi;
  // rain: a hiss on the ground and a soft roar behind it
  const rain = c.createGain(); rain.gain.value = 0; rain.connect(AMB.out); AMB.rain = rain;
  for (const [pv, ty, f, v] of [[-0.5, 'bandpass', 2600, 0.9], [0.5, 'bandpass', 3400, 0.8], [0, 'lowpass', 420, 1.4]]) { const n = noise(1, Math.random()), fl = c.createBiquadFilter(), g = c.createGain(), p = pan(pv); fl.type = ty; fl.frequency.value = f; fl.Q.value = 0.4; g.gain.value = v; n.connect(fl); fl.connect(g); g.connect(p); p.connect(rain); }
  AMB.timer = setInterval(ambTick, 120); ambApply(1); ambRain(WXDEF[WX.k].rain);
}
function ambSet(tod, coast) { AMB.tod = tod || AMB.tod; if (coast != null) AMB.coast = coast; ambApply(2.5); }
function ambLevels() {
  const t = AMB.tod, c = AMB.coast, wet = typeof WX !== 'undefined' && WXDEF[WX.k].rain ? 0 : 1, gust = typeof WX !== 'undefined' ? 1 + WXDEF[WX.k].rain * 0.8 : 1;
  return { wind: (t === 'night' ? 0.13 : t === 'dusk' ? 0.16 : 0.18) * gust, surf: 0.42 * c * gust, cic: wet * (t === 'day' ? 0.26 : t === 'dawn' ? 0.06 : 0), cr: wet * (t === 'night' ? 0.05 : t === 'dusk' ? 0.03 : 0), bi: wet * (t === 'dawn' ? 0.06 : t === 'day' ? 0.035 : t === 'dusk' ? 0.02 : 0) };
}
function ambApply(fade) {
  if (!AMB.out) return; const c = AU.ctx, now = c.currentTime, L = ambLevels();
  for (const k in L) { const g = AMB.L[k].gain; g.cancelScheduledValues(now); g.setValueAtTime(g.value, now); g.linearRampToValueAtTime(L[k], now + fade); }
}
function ambTick() {
  if (!AMB.out || !AU.ctx) return; const c = AU.ctx, now = c.currentTime;
  const want = AU.on && !document.hidden ? 0.4 : 0.0001, g = AMB.out.gain; if (Math.abs(g.value - want) > 0.01 && !AMB.ramp) { AMB.ramp = true; g.cancelScheduledValues(now); g.setValueAtTime(Math.max(0.0001, g.value), now); g.exponentialRampToValueAtTime(want, now + 0.8); setTimeout(() => AMB.ramp = false, 900); }
  if (want < 0.2) return; const L = ambLevels();
  if (L.cr > 0 && now > AMB.nextCricket) { AMB.nextCricket = now + 0.35 + Math.random() * 0.9; ambCricket(now + 0.05, Math.random() * 1.6 - 0.8); }
  if (L.bi > 0 && now > AMB.nextBird) { AMB.nextBird = now + (AMB.tod === 'dawn' ? 0.8 : 2.2) + Math.random() * (AMB.tod === 'dawn' ? 2 : 5); ambBird(now + 0.05, Math.random() * 1.6 - 0.8); }
}
function ambCricket(t, pv) {
  const c = AU.ctx, o = c.createOscillator(), g = c.createGain(), p = c.createStereoPanner ? c.createStereoPanner() : c.createGain(); if (p.pan) p.pan.value = pv;
  o.frequency.value = 4100 + Math.random() * 700; g.gain.value = 0; const n = 2 + Math.floor(Math.random() * 3);
  for (let i = 0; i < n; i++) { const s = t + i * 0.055; g.gain.setValueAtTime(0, s); g.gain.linearRampToValueAtTime(0.45, s + 0.008); g.gain.linearRampToValueAtTime(0, s + 0.035); }
  o.connect(g); g.connect(p); p.connect(AMB.L.cr); o.start(t); o.stop(t + n * 0.055 + 0.05);
}
function ambBird(t, pv) {
  const c = AU.ctx, p = c.createStereoPanner ? c.createStereoPanner() : c.createGain(); if (p.pan) p.pan.value = pv; p.connect(AMB.L.bi);
  const kind = Math.random(), notes = kind < 0.5 ? 2 + Math.floor(Math.random() * 4) : 1, base = 2300 + Math.random() * 1800;
  for (let i = 0; i < notes; i++) {
    const s = t + i * (0.11 + Math.random() * 0.05), o = c.createOscillator(), g = c.createGain(), d = 0.06 + Math.random() * 0.08, f = base * (1 + (Math.random() - 0.5) * 0.25);
    o.frequency.setValueAtTime(f, s); o.frequency.exponentialRampToValueAtTime(f * (kind < 0.5 ? 1.35 : 0.62), s + d);
    g.gain.setValueAtTime(0.0001, s); g.gain.exponentialRampToValueAtTime(0.5, s + 0.012); g.gain.exponentialRampToValueAtTime(0.0001, s + d);
    o.connect(g); g.connect(p); o.start(s); o.stop(s + d + 0.02);
  }
}
// how much sea the current map has, for the surf
function ambCoast() { if (!MAP || !MAP.hex) return 0; if (MAP.geo === 'war') return 0.45; const n = MAP.hex.filter(h => h.t === 'sea').length; return clamp(n / (MAP.hex.length * 0.12), 0, 1); }

function ambRain(level) { if (!AMB.rain) return; const g = AMB.rain.gain, now = AU.ctx.currentTime; g.cancelScheduledValues(now); g.setValueAtTime(g.value, now); g.linearRampToValueAtTime(0.32 * level, now + 2); ambApply(2); }
