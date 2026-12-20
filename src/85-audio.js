// ===== audio: generative score with moods, synthesized effects =====
const AU = { ctx: null, on: true, musicOn: true, mood: null, step: 0, next: 0, last: {} };
function audioInit() {
  if (AU.ctx) { if (AU.ctx.state === 'suspended') AU.ctx.resume(); return; }
  try {
    const c = AU.ctx = new (window.AudioContext || window.webkitAudioContext)();
    AU.master = c.createGain(); AU.master.gain.value = 0.85; AU.master.connect(c.destination);
    const comp = c.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 3; comp.connect(AU.master);
    AU.fx = c.createGain(); AU.fx.gain.value = 0.8; AU.fx.connect(comp);
    AU.mus = c.createGain(); AU.mus.gain.value = 0.55; AU.mus.connect(comp);
    const len = c.sampleRate * 2, nb = c.createBuffer(1, len, c.sampleRate), d = nb.getChannelData(0); for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1; AU.noise = nb;
    const ir = c.createBuffer(2, c.sampleRate * 2.6, c.sampleRate); for (let ch = 0; ch < 2; ch++) { const b = ir.getChannelData(ch); for (let i = 0; i < b.length; i++) b[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / b.length, 3.2); }
    AU.rev = c.createConvolver(); AU.rev.buffer = ir; AU.revIn = c.createGain(); AU.revIn.gain.value = 0.5; AU.revIn.connect(AU.rev); AU.rev.connect(AU.mus);
    const fxr = c.createGain(); fxr.gain.value = 0.18; AU.fx.connect(fxr); fxr.connect(AU.revIn);
    AU.next = c.currentTime + 0.1; setInterval(sched, 25); trkInit(); sfxInit(); ambInit();
  } catch (e) { AU.ctx = null; }
}
const NOTE = n => 440 * Math.pow(2, (n - 69) / 12);
function env(g, t, a, peak, dec, sus = 0.0001) { g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(peak, t + a); g.gain.exponentialRampToValueAtTime(Math.max(sus, 0.0001), t + a + dec); }
function pluck(m, t, v = 0.12) { const c = AU.ctx, f = NOTE(m), g = c.createGain(), lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.setValueAtTime(4200, t); lp.frequency.exponentialRampToValueAtTime(900, t + 1.2); for (const [ty, k, vv] of [['triangle', 1, 1], ['sine', 2.003, 0.35], ['sawtooth', 1, 0.08]]) { const o = c.createOscillator(), og = c.createGain(); o.type = ty; o.frequency.value = f * k; og.gain.value = vv; o.connect(og); og.connect(lp); o.start(t); o.stop(t + 2.2); } lp.connect(g); env(g, t, 0.004, v, 1.9); g.connect(AU.mus); g.connect(AU.revIn); }
function aulos(m, t, dur, v = 0.06) { const c = AU.ctx, f = NOTE(m), g = c.createGain(), bp = c.createBiquadFilter(), lp = c.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1300; bp.Q.value = 0.9; lp.type = 'lowpass'; lp.frequency.value = 3400; const vib = c.createOscillator(), vg = c.createGain(); vib.frequency.value = 5.6; vg.gain.setValueAtTime(0, t); vg.gain.linearRampToValueAtTime(f * 0.006, t + 0.25); vib.connect(vg);
  for (const det of [-5, 6]) { const o = c.createOscillator(); o.type = 'sawtooth'; o.frequency.value = f; o.detune.value = det; vg.connect(o.frequency); o.connect(bp); o.start(t); o.stop(t + dur + 0.2); }
  vib.start(t); vib.stop(t + dur + 0.2); bp.connect(lp); lp.connect(g); g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(v, t + 0.06); g.gain.setValueAtTime(v, t + dur - 0.05); g.gain.exponentialRampToValueAtTime(0.0001, t + dur + 0.12); g.connect(AU.mus); g.connect(AU.revIn); }
function nz(t, type, f, q, dur, v, dest) { const c = AU.ctx, s = c.createBufferSource(); s.buffer = AU.noise; const fl = c.createBiquadFilter(); fl.type = type; fl.frequency.value = f; fl.Q.value = q; const g = c.createGain(); g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(0.0001, t + dur); s.connect(fl); fl.connect(g); g.connect(dest || AU.mus); s.start(t, Math.random() * 1.5); s.stop(t + dur + 0.05); }
function drum(t, k, v = 1) {
  const c = AU.ctx;
  if (k === 'low') { const o = c.createOscillator(), g = c.createGain(); o.frequency.setValueAtTime(95, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.32); env(g, t, 0.004, 0.5 * v, 0.45); o.connect(g); g.connect(AU.mus); g.connect(AU.revIn); o.start(t); o.stop(t + 0.6); nz(t, 'lowpass', 260, 0.7, 0.12, 0.25 * v); }
  else if (k === 'slap') { nz(t, 'bandpass', 950, 1.1, 0.11, 0.32 * v); const o = c.createOscillator(), g = c.createGain(); o.frequency.setValueAtTime(220, t); o.frequency.exponentialRampToValueAtTime(130, t + 0.08); env(g, t, 0.002, 0.15 * v, 0.1); o.connect(g); g.connect(AU.mus); o.start(t); o.stop(t + 0.2); }
  else nz(t, 'highpass', 5200, 1, 0.035, 0.12 * v);
}
let droneNodes = [];
function drone(notes, v) { const c = AU.ctx; for (const n of droneNodes) { try { n.g.gain.setTargetAtTime(0.0001, c.currentTime, 0.4); n.o.forEach(o => o.stop(c.currentTime + 2)); } catch (e) {} } droneNodes = []; if (!notes) return; for (const m of notes) { const g = c.createGain(), lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 420; const os = [-7, 7].map(det => { const o = c.createOscillator(); o.type = 'sawtooth'; o.frequency.value = NOTE(m); o.detune.value = det; o.connect(lp); o.start(); return o; }); lp.connect(g); g.gain.value = 0.0001; g.gain.setTargetAtTime(v, c.currentTime, 1.2); g.connect(AU.mus); g.connect(AU.revIn); droneNodes.push({ g, o: os }); } }
const MOODS = {
  menu: { bpm: 68, root: 50, sc: [0, 2, 3, 5, 7, 9, 10], drone: [38, 45], dv: 0.035 },
  camp: { bpm: 76, root: 50, sc: [0, 2, 3, 5, 7, 9, 10], drone: [38], dv: 0.025 },
  battle: { bpm: 104, root: 52, sc: [0, 1, 3, 5, 7, 8, 10], drone: [40, 47], dv: 0.03, drums: 1 },
  boss: { bpm: 122, root: 52, sc: [0, 1, 4, 5, 7, 8, 10], drone: [28, 40], dv: 0.05, drums: 2 },
  defeat: { bpm: 56, root: 45, sc: [0, 1, 3, 5, 7, 8, 10], drone: [33], dv: 0.04 },
};
function music(m) {
  if (m === 'boss2') { AU.bossLock = true; return; }
  if (m === 'boss') m = 'battle';
  if (m === 'menu' || m === 'camp') AU.bossLock = false;
  if ((m === 'victory' || m === 'defeat') && !TRK.failed && AU.ctx) { AU.bossLock = false; drone(null); AU.mood = m; trkSting(m); return; }
  if (m === 'victoryStab') { if (!AU.ctx) return; const t = AU.ctx.currentTime + 0.05; [0, 4, 7, 12].forEach((k, i) => pluck(64 + k, t + i * 0.09, 0.14)); aulos(76, t + 0.36, 0.9, 0.07); return; }
  if (m === 'boss2') return;
  if (m === 'victory') { if (!AU.ctx) return; const t = AU.ctx.currentTime + 0.05; drone(null); [[62, 0], [66, 0.18], [69, 0.36], [74, 0.6]].forEach(([n, d]) => { pluck(n, t + d, 0.15); aulos(n + 12, t + d, 0.22, 0.05); }); aulos(74, t + 0.9, 1.4, 0.07); drum(t, 'low'); drum(t + 0.6, 'low'); AU.mood = null; setTimeout(() => music('camp'), 3200); return; }
  if (AU.mood === m) return; AU.mood = m; if (!AU.ctx) return; if (!TRK.failed) { drone(null); return; } const M = MOODS[m === 'duel' ? 'boss' : m]; if (!M) { drone(null); return; }
  AU.step = 0; AU.motif = null; drone(AU.musicOn ? M.drone : null, M.dv);
}
function genMotif(M) { const len = 6 + Math.floor(Math.random() * 3), out = []; let d = 2 + Math.floor(Math.random() * 3); for (let i = 0; i < len; i++) { d = clamp(d + [-2, -1, -1, 1, 1, 2, 0][Math.floor(Math.random() * 7)], 0, 9); out.push({ d, l: [1, 2, 2, 3, 4][Math.floor(Math.random() * 5)] }); } return out; }
const deg = (M, d) => M.root + 12 * Math.floor(d / 7) + M.sc[((d % 7) + 7) % 7];
function sched() {
  trkUpdate(); const c = AU.ctx; if (!c || !TRK.failed || !AU.mood || !AU.musicOn || !AU.on) { if (c) AU.next = c.currentTime + 0.1; return; }
  const M = MOODS[AU.mood === 'duel' ? 'boss' : AU.mood]; if (!M) return; const sp = 60 / M.bpm / 4;
  while (AU.next < c.currentTime + 0.15) {
    const s = AU.step % 16, bar = Math.floor(AU.step / 16), t = AU.next;
    if (M.drums === 1) { const L = [0, 6, 8, 11], S = [4, 12]; if (L.includes(s) || (bar % 4 === 3 && s === 14)) drum(t, 'low', s === 0 ? 1 : 0.75); if (S.includes(s)) drum(t, 'slap', 0.8); if (s % 2 === 1) drum(t, 'click', 0.5); }
    if (M.drums === 2) { const L = [0, 3, 6, 8, 10, 13, 14]; if (L.includes(s)) drum(t, 'low', s === 0 || s === 8 ? 1.1 : 0.7); if (s === 4 || s === 12) drum(t, 'slap', 1); if (s % 2 === 1) drum(t, 'click', 0.7); if (s === 0 && bar % 2 === 0) { aulos(deg(M, 0) - 12, t, sp * 6, 0.05); } }
    if (!AU.motif || (s === 0 && bar % 4 === 0)) { AU.motif = genMotif(M); AU.mi = 0; AU.mw = 0; }
    if (M.drums) { if (bar % 4 < 3 || s < 8) { if (AU.mw <= 0) { const n = AU.motif[AU.mi % AU.motif.length]; AU.mi++; if (Math.random() < 0.88) aulos(deg(M, n.d + (bar % 2 ? 2 : 0)) + 12, t, sp * n.l * 0.95, M.drums === 2 ? 0.055 : 0.045); AU.mw = n.l; } AU.mw--; } if (s % 4 === 0 && Math.random() < 0.5) pluck(deg(M, [0, 4, 2, 5][(s / 4) | 0]), t, 0.06); }
    else { if (s % 4 === 0 || (s % 2 === 0 && Math.random() < 0.3)) { AU.md = clamp((AU.md ?? 7) + Math.floor(Math.random() * 5) - 2, 0, 12); pluck(deg(M, AU.md), t, 0.09); if (Math.random() < 0.2) pluck(deg(M, AU.md - 2), t + 0.01, 0.05); } if (s === 0 && bar % 4 === 2 && AU.mood === 'camp') aulos(deg(M, 4) + 12, t, sp * 8, 0.03); }
    AU.step++; AU.next += sp;
  }
}
function sfx(name, x, z) {
  if (!AU.ctx || !AU.on) return; const c = AU.ctx, t = c.currentTime; if (t - (AU.last[name] || 0) < 0.05) return; AU.last[name] = t;
  let v = 1; if (x != null) { const d = Math.hypot(x - CAM.tx, z - CAM.tz); v = clamp(1.2 - d / 90, 0.25, 1); }
  if (sfxSample(name, v * 0.95, x, z)) return;
  const F = AU.fx, tn = (ty, f0, f1, dur, vol, t0 = 0) => { const o = c.createOscillator(), g = c.createGain(); o.type = ty; o.frequency.setValueAtTime(f0, t + t0); o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t + t0 + dur); env(g, t + t0, 0.004, vol, dur); o.connect(g); g.connect(F); o.start(t + t0); o.stop(t + t0 + dur + 0.05); };
  switch (name) {
    case 'clash': for (let i = 0; i < 3; i++) { nz(t + i * 0.045, 'bandpass', 2600 + Math.random() * 1800, 4, 0.12, 0.28 * v, F); tn('square', 1700 + Math.random() * 900, 800, 0.08, 0.025 * v, i * 0.045); } nz(t, 'lowpass', 500, 1, 0.2, 0.25 * v, F); break;
    case 'charge': nz(t, 'lowpass', 400, 0.8, 0.45, 0.2 * v, F); tn('sine', 80, 50, 0.3, 0.2 * v); break;
    case 'bow': for (let i = 0; i < 3; i++) { tn('triangle', 320 + i * 20, 150, 0.12, 0.08 * v, i * 0.05); nz(t + 0.1 + i * 0.05, 'highpass', 2500, 1, 0.25, 0.05 * v, F); } break;
    case 'throw': nz(t, 'bandpass', 800, 1.5, 0.3, 0.16 * v, F); break;
    case 'flank': tn('sine', 150, 48, 0.42, 0.34 * v); nz(t, 'lowpass', 900, 1, 0.35, 0.3 * v, F); break; // a drum-like blow from the side
    case 'rear': tn('sine', 120, 36, 0.55, 0.42 * v); tn('sine', 150, 44, 0.4, 0.3 * v, 0.09); nz(t, 'lowpass', 700, 1, 0.5, 0.36 * v, F); break;
    case 'thud': tn('sine', 75, 35, 0.35, 0.4 * v); nz(t, 'lowpass', 600, 1, 0.3, 0.3 * v, F); break;
    case 'crit': tn('sawtooth', 120, 40, 0.5, 0.18); nz(t, 'lowpass', 1200, 0.8, 0.6, 0.35, F); break;
    case 'critHit': for (let i = 0; i < 4; i++) nz(t + i * 0.03, 'bandpass', 3200 + Math.random() * 2000, 5, 0.18, 0.4, F); tn('sine', 60, 30, 0.6, 0.45); break;
    case 'level': [0, 4, 7, 12, 16].forEach((k, i) => tn('triangle', NOTE(67 + k), NOTE(67 + k), 0.35, 0.09, i * 0.07)); break;
    case 'click': tn('sine', 880, 880, 0.03, 0.04); break;
    case 'select': tn('triangle', 660, 760, 0.07, 0.05); break;
    case 'order': tn('triangle', 520, 700, 0.09, 0.06); drum(t, 'slap', 0.25); break;
    case 'collapse': nz(t, 'lowpass', 900, 0.7, 1.4, 0.5, F); tn('sine', 50, 28, 1.2, 0.35); break;
    case 'horn': { const o = c.createOscillator(), g = c.createGain(), lp = c.createBiquadFilter(); o.type = 'sawtooth'; o.frequency.setValueAtTime(196, t); o.frequency.linearRampToValueAtTime(233, t + 0.25); lp.type = 'lowpass'; lp.frequency.value = 1400; env(g, t, 0.12, 0.12, 1.3, 0.05); o.connect(lp); lp.connect(g); g.connect(F); o.start(t); o.stop(t + 1.6); break; }
    case 'coin': tn('sine', 2100, 2100, 0.15, 0.08); tn('sine', 2700, 2700, 0.25, 0.06, 0.07); break;
    case 'duel': for (let i = 0; i < 2; i++) nz(t + i * 0.06, 'bandpass', 4000, 6, 0.3, 0.5, F); tn('sine', 90, 40, 0.5, 0.3); break;
    case 'turn': drum(t, 'low', 1); drum(t + 0.18, 'low', 0.8); break;
  }
}
