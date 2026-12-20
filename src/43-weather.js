// ===== weather: mist, rain and storm. They change the look, the sound and the fighting =====
const WXDEF = {
  clear: { n: 'Clear', rain: 0, fogN: 1, fogF: 1, dark: 0, sat: 1, miss: 1 },
  mist: { n: 'Mist', rain: 0, fogN: 0.08, fogF: 0.2, dark: 0.04, sat: 0.85, miss: 0.85, tip: 'Mist. Missiles do 15% less damage.' },
  rain: { n: 'Rain', rain: 0.55, fogN: 0.3, fogF: 0.38, dark: 0.16, sat: 0.8, miss: 0.8, wet: 1, tip: 'Rain. Missiles do 20% less damage. Nothing burns.' },
  storm: { n: 'Storm', rain: 1, fogN: 0.22, fogF: 0.3, dark: 0.26, sat: 0.72, miss: 0.7, wet: 1, light: 1, tip: 'Storm. Missiles do 30% less damage. Nothing burns.' },
};
const _wxc = new THREE.Color();
const WX = { lit: 0, mist: [], k: 'clear', lines: null, pos: null, vel: null, N: 0, next: 4, bolt: null, boltT: 0, thunder: [] };
function wxInit() {
  const N = WX.N = QUALITY === 'fast' ? 1400 : QUALITY === 'ultra' ? 4200 : 2800;
  const g = new THREE.BufferGeometry(), p = new Float32Array(N * 6); WX.pos = p; WX.vel = new Float32Array(N);
  g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  const m = new THREE.LineBasicMaterial({ color: 0xdfe8f2, transparent: true, opacity: 0.45, depthWrite: false, fog: false });
  WX.lines = new THREE.LineSegments(g, m); WX.lines.frustumCulled = false; WX.lines.visible = false; scene.add(WX.lines);
  for (let i = 0; i < N; i++) { WX.vel[i] = 0.75 + Math.random() * 0.5; wxDrop(i, true); }
  const bg = new THREE.BufferGeometry(); bg.setAttribute('position', new THREE.BufferAttribute(new Float32Array(60 * 3), 3));
  WX.bolt = new THREE.Line(bg, new THREE.LineBasicMaterial({ color: 0xf2f4ff, transparent: true, opacity: 0, fog: false })); WX.bolt.frustumCulled = false; scene.add(WX.bolt);
}
function wxDrop(i, any) {
  const p = WX.pos, j = i * 6, R = 60; let x, z, y, tries = 0;
  // never right in front of the lens, where a drop would streak across the whole screen
  do { x = CAM.tx + (Math.random() - 0.5) * R * 2; z = CAM.tz + (Math.random() - 0.5) * R * 2; y = (any ? Math.random() * 34 : 30 + Math.random() * 6) + (MAP ? H(x, z) : 0); } while (++tries < 6 && camera && Math.hypot(x - camera.position.x, y - camera.position.y, z - camera.position.z) < 16);
  p[j] = x; p[j + 1] = y; p[j + 2] = z; p[j + 3] = x - 0.45; p[j + 4] = y - 2.2; p[j + 5] = z - 0.14;
}
function wxSet(k) {
  if (!WX.lines) wxInit(); WX.k = WXDEF[k] ? k : 'clear'; const W = WXDEF[WX.k];
  WX.lines.visible = W.rain > 0; WX.lines.material.opacity = 0.28 + W.rain * 0.2;
  scene.fog.near = 180 * W.fogN; scene.fog.far = 1500 * W.fogF;
  // weather greys the air toward its own colour (pale lilac-grey mist, slate rain) so the sky's sunset tint does not wash the whole field
  scene.fog.color.setHex(CUR_TOD.hor); if (WX.k !== 'clear') scene.fog.color.lerp(_wxc.setHex(WX.k === 'mist' ? 0xb7b9c6 : WX.k === 'storm' ? 0x5c6574 : 0x7c8694), WX.k === 'mist' ? 0.5 : 0.6);
  if (CUR_TOD === TOD.night) scene.fog.color.setHex(CUR_TOD.hor);
  POST.comp.uniforms.uCon.value = CUR_TOD.con * (WX.k === 'mist' ? 0.7 : W.rain ? 0.85 : 1); wxMist(WX.k === 'mist' ? 1 : W.rain ? 0.35 : 0);
  POST.comp.uniforms.uExp.value = CUR_TOD.exp * (1 - W.dark * 0.55); hemi.color.setHex(CUR_TOD.hs); if (W.rain) hemi.color.lerp(_wxc.setHex(0x9ea4ac), 0.5); // rain light is grey, not sunset lilac POST.comp.uniforms.uSat.value = (CUR_TOD.sat || 1.16) * W.sat;
  sun.intensity = CUR_TOD.si * (1 - W.dark * 1.6); U_CLOUD.value = W.rain ? 0.15 : U_CLOUD.value;
  if (typeof ambRain === 'function') ambRain(W.rain); WX.wetT = W.rain ? 1 : 0;
  WX.next = 3 + Math.random() * 5; uiDirty = true;
}
// a lightning strike somewhere on the horizon, then thunder after the light, as far away as it is
function wxBolt() {
  const a = Math.random() * TAU, d = 160 + Math.random() * 380, x = CAM.tx + Math.cos(a) * d, z = CAM.tz + Math.sin(a) * d, p = WX.bolt.geometry.attributes.position.array;
  let px = x, pz = z, py = 190;
  for (let i = 0; i < 60; i++) { p[i * 3] = px; p[i * 3 + 1] = py; p[i * 3 + 2] = pz; px += (Math.random() - 0.5) * 9; pz += (Math.random() - 0.5) * 9; py -= 190 / 59; }
  WX.bolt.geometry.attributes.position.needsUpdate = true; WX.bolt.material.opacity = 1; WX.boltT = 0.22;
  POST.comp.uniforms.uFlash.value = Math.max(POST.comp.uniforms.uFlash.value, 0.2 + Math.random() * 0.12); WX.lit = 1;
  WX.thunder.push(d / 340 * 3 + 0.3);
}
function wxThunder() {
  if (!AU.ctx || !AU.on) return; const c = AU.ctx, t = c.currentTime, s = c.createBufferSource(), f = c.createBiquadFilter(), g = c.createGain();
  s.buffer = AU.noise; s.loop = true; s.playbackRate.value = 0.35; f.type = 'lowpass'; f.frequency.setValueAtTime(900, t); f.frequency.exponentialRampToValueAtTime(90, t + 3.5);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.5, t + 0.08); g.gain.exponentialRampToValueAtTime(0.25, t + 0.6); g.gain.exponentialRampToValueAtTime(0.0001, t + 4.2);
  s.connect(f); f.connect(g); g.connect(AU.master); s.start(t, Math.random()); s.stop(t + 4.3);
}
function updWeather(dt) {
  if (!WX.lines) return; const W = WXDEF[WX.k];
  U_WET.value += ((WX.wetT || 0) - U_WET.value) * Math.min(1, dt * (WX.wetT ? 0.25 : 2)); if (WX.wetT && U_WET.value < 0.6) U_WET.value = 0.6;
  if (W.rain > 0 && MAP && (WX.spT = (WX.spT || 0) - dt) <= 0) { WX.spT = 0.03; for (let i = 0; i < 1 + W.rain * 3; i++) { const x = CAM.tx + rr(-30, 30), z = CAM.tz + rr(-22, 22); fxBurst(x, H(x, z) + 0.05, z, 1, 0xdfe8f2, 'splash', 0.25); } }
  if (W.rain > 0) {
    const p = WX.pos, n = Math.floor(WX.N * W.rain);
    for (let i = 0; i < WX.N; i++) { const j = i * 6; if (i >= n) { p[j + 1] = p[j + 4] = -500; continue; }
      const dy = 40 * WX.vel[i] * dt; p[j + 1] -= dy; p[j + 4] -= dy; p[j] -= dy * 0.22; p[j + 3] -= dy * 0.22;
      if (p[j + 4] < (MAP ? H(p[j], p[j + 2]) : 0) || Math.abs(p[j] - CAM.tx) > 80 || Math.abs(p[j + 2] - CAM.tz) > 80) wxDrop(i); }
    WX.lines.geometry.attributes.position.needsUpdate = true;
  }
  if (W.wet && MAP && GS.battle) for (const h of MAP.hex) if (h.fire > 0) h.fire = 0;
  if (W.light) { WX.next -= dt; if (WX.next <= 0) { WX.next = 5 + Math.random() * 9; wxBolt(); } }
  if (WX.lit > 0) { WX.lit = Math.max(0, WX.lit - dt * 4); hemi.intensity = CUR_TOD.hi * 0.8 + WX.lit * 0.9 * (Math.sin(WX.lit * 40) > -0.3 ? 1 : 0.2); }
  for (const m of WX.mist) { m.position.x += dt * 0.6; if (m.position.x > m.userData.x0 + 30) m.position.x -= 60; }
  if (WX.boltT > 0) { WX.boltT -= dt; WX.bolt.material.opacity = WX.boltT > 0.12 ? 1 : Math.max(0, WX.boltT / 0.12) * (Math.random() < 0.5 ? 1 : 0.3); }
  for (let i = WX.thunder.length - 1; i >= 0; i--) { WX.thunder[i] -= dt; if (WX.thunder[i] <= 0) { WX.thunder.splice(i, 1); wxThunder(); } }
}
const wxMiss = () => (WXDEF[WX.k] || WXDEF.clear).miss;
const wxWet = () => !!(WXDEF[WX.k] || {}).wet;
// War mode: the weather turns every few days
function wxWarTurn() {
  if (GS.turn % 3 !== 1 || GS.turn === 1) return;
  const r = Math.random(), k = r < 0.55 ? 'clear' : r < 0.72 ? 'mist' : r < 0.92 ? 'rain' : 'storm';
  if (k !== WX.k) { wxSet(k); bigBanner(WXDEF[k].n, k === 'clear' ? 'gold' : ''); if (WXDEF[k].tip) floatTxt(CAM.tx, 8, CAM.tz, WXDEF[k].tip.split('.')[0], 'warn'); }
}
// low-lying mist: big soft sheets lying close to the ground between the companies
function wxMist(level) {
  for (const m of WX.mist) { WORLD.remove(m); m.material.dispose(); } WX.mist.length = 0; if (!level || !MAP || !MAP.hex.length) return;
  const R = mulberry32(77), xs = MAP.hex.map(h => h.x), zs = MAP.hex.map(h => h.z), x0 = Math.min(...xs) - 10, x1 = Math.max(...xs) + 10, z0 = Math.min(...zs) - 10, z1 = Math.max(...zs) + 10;
  const n = Math.round((QUALITY === 'fast' ? 26 : 48) * level);
  for (let i = 0; i < n; i++) {
    const x = x0 + R() * (x1 - x0), z = z0 + R() * (z1 - z0), mat = new THREE.SpriteMaterial({ map: mistTex(), color: scene.fog.color, transparent: true, opacity: (0.09 + R() * 0.08) * Math.min(1, level + 0.3), depthWrite: false });
    const sp = new THREE.Sprite(mat); sp.position.set(x, H(x, z) + 1.2 + R() * 2.2, z); sp.scale.set(22 + R() * 16, 7 + R() * 4, 1); sp.userData.x0 = x; sp.renderOrder = 3; WORLD.add(sp); WX.mist.push(sp);
  }
}
let MISTTEX = null;
function mistTex() {
  if (MISTTEX) return MISTTEX; const cv = document.createElement('canvas'); cv.width = 128; cv.height = 64; const g = cv.getContext('2d');
  for (let i = 0; i < 14; i++) { const x = 20 + Math.random() * 88, y = 22 + Math.random() * 20, r = 14 + Math.random() * 18, gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, 'rgba(255,255,255,0.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 64); }
  MISTTEX = new THREE.CanvasTexture(cv); return MISTTEX;
}
