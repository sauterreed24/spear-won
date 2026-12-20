// ===== boot, title diorama, main loop =====
let lastT = performance.now(), topT = 0, fireT = 0, NORENDER = false;
// Ultra renders more pixels than the screen has (supersampling) on ordinary displays, up to 2.25x on sharp ones.
function prMax() { const d = devicePixelRatio || 1; return QUALITY === 'ultra' ? Math.min(2.25, Math.max(1.6, d)) : Math.min(d, QUALITY !== 'fast' ? 1.75 : 1.15); }
function applyQuality() {
  renderer.setPixelRatio(prMax());
  const sz = QUALITY === 'ultra' ? 4096 : QUALITY !== 'fast' ? 2048 : 1024; sun.shadow.mapSize.set(sz, sz); if (sun.shadow.map) { sun.shadow.map.dispose(); sun.shadow.map = null; }
  if (POST.rt) { POST.rt.dispose(); POST.a.dispose(); POST.b.dispose(); } initPost(); onResize();
}
function onResize() {
  renderer.setSize(innerWidth, innerHeight, false); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); resizePost();
  const dpr = Math.min(devicePixelRatio || 1, 2); OV.width = innerWidth * dpr; OV.height = innerHeight * dpr; OV.dpr = dpr;
  const h = renderer.getDrawingBufferSize(new THREE.Vector2()).y; if (PS.n) { PS.n.mat.uniforms.uScale.value = h / 2; PS.a.mat.uniforms.uScale.value = h / 2; }
}
function setupTitleScene() {
  GS.units.length = 0; occ.clear(); GS.battle = null; GS.war = null; GS.sel = null; UI.info = null; if (WX.lines) wxSet('clear');
  parseMap([
    'ffhh..,..ff..,hhMM',
    'f..h.,....w..,.hhM',
    '..,....r...ww...hh',
    ',..f..r...www..,.h',
    '.....r..,.......,.',
    '..,.r...,....,...,',
    '...r.....,..ff....',
    'ss.r..ff....fff..s',
    'ssssssssssssssssss',
    'SSSSSSSSSSSSSSSSSS'], 3, 'title');
  buildBattlefield(); setTOD('dusk'); clearFlags(0); clearFlags(2); flagTex.needsUpdate = true;
  const A = (t, c, r, f) => { const h = at(c, r); const u = mkUnit(t, 'A', h.q, h.r, { facing: f ?? 2 }); return u; }, B = (t, c, r, f) => { const h = at(c, r); return mkUnit(t, 'B', h.q, h.r, { facing: f ?? 5, fac: 'car' }); };
  A('phalanx', 6, 6); A('phalanx', 7, 6); A('hypaspist', 8, 6); A('companion', 10, 6); A('archer', 7, 7); A('hero', 8, 5); A('agrianian', 5, 5);
  B('elephant', 7, 2); B('chariot', 10, 2); B('sacred', 8, 3); B('libyan', 6, 3); B('slinger', 9, 1); B('numidian', 12, 3);
  const h = at(8, 4); CAM.tx = h.x; CAM.tz = h.z + 2; CAM.dist = CAM.tdist = 30; CAM.pitch = 0.5; CAM.yaw = 0.9; CAM.orbit = 0.045; CAM.cine = null;
  music('menu');
}
let titleAnimT = 0;
function titleAnim(dt) {
  if (GS.battle || !$('title').classList.contains('on')) return; titleAnimT -= dt;
  if (titleAnimT <= 0) { titleAnimT = 1.6 + Math.random() * 1.5; const u = GS.units[Math.floor(Math.random() * GS.units.length)]; if (u) { if (Math.random() < 0.6) figAttack(u, u.a, 0.4, 0.7); else cheer(u); } }
}
let PAUSED = false; const PERF = { t: 0, n: 0, f: [] };
function tick(dt, render) {
  const rdt = dt; if (SLOW) { SLOW.t -= dt; dt *= SLOW.k; if (SLOW.t <= 0) SLOW = null; } tickSlowQueue();
  U_TIME.value += dt;
  updTweens(dt); driftClouds(dt); flyBirds(dt, U_TIME.value); updFleet(dt, U_TIME.value); updateCamera(dt); applyKick(rdt); updTrails(dt); updWeather(dt); renderFigs(dt); updCull(); updProjs(dt); PS.n.update(dt); PS.a.update(dt); titleAnim(dt);
  fireT -= dt; if (fireT <= 0 && MAP) { fireT = 0.12; for (const t of TORCH) if (Math.random() < 0.7) fxBurst(t[0], t[1], t[2], 1, Math.random() < 0.5 ? 0xffb347 : 0xff7a2a, 'torch'); for (const h of MAP.hex) if (h.fire > 0) { fxBurst(h.x + rr(-1.5, 1.5), h.y + 0.5, h.z + rr(-1.5, 1.5), 2, 0xff8a2a, 'fire'); if (Math.random() < 0.4) fxBurst(h.x, h.y + 2.5, h.z, 1, 0x4b4440, 'smoke'); } }
  const u = POST.comp.uniforms; u.uFlash.value = Math.max(0, u.uFlash.value - dt * 1.5); u.uDesat.value = lerp(u.uDesat.value, GS.phase === 'enemy' && GS.battle ? 0.12 : 0, Math.min(1, dt * 3));
  if (!render) { if (GS.battle && (uiDirty || (topT -= dt) <= 0)) { topT = 0.3; renderTop(); renderCard(); renderActs(); uiDirty = false; } return; }
  renderFrame();
  if (GS.battle) { drawOverlay(); updFloats(dt); topT -= dt; if (uiDirty || topT <= 0) { topT = 0.3; renderTop(); if (uiDirty) { renderCard(); renderActs(); uiDirty = false; } } }
  else { OX.setTransform(1, 0, 0, 1, 0, 0); OX.clearRect(0, 0, OV.width, OV.height); updFloats(dt); }
}
// battery: while nothing is moving and nobody has touched the game for a few seconds (reading a card,
// thinking over a move), draw at half rate. Battle scenes, the enemy phase and any touch bring back full rate.
let ACT_T = performance.now();
for (const ev of ['pointerdown', 'pointermove', 'wheel', 'keydown', 'touchstart', 'touchmove']) addEventListener(ev, () => { ACT_T = performance.now(); }, { passive: true, capture: true });
const idleNow = now => !NORENDER && !GS.auto && !GS.busy && GS.phase !== 'enemy' && GS.phase !== 'drill' && !document.body.classList.contains('cine') && now - ACT_T > 2500;
function frame(now) {
  requestAnimationFrame(frame);
  const slow = idleNow(now); if (slow && now - lastT < 30) return;
  const raw = (now - lastT) / 1000, dt = Math.min(0.05, raw); lastT = now; if (PAUSED) return;
  tick(dt, !NORENDER);
  // dynamic resolution: keep the frame rate up on weaker hardware
  // dynamic resolution: watch the slow frames (not the average) and trade pixels for smoothness, aiming at a steady 60
  if (!NORENDER && !slow && raw < 0.5 && !document.hidden) { PERF.f.push(raw); if (PERF.f.length >= 45) { const s = PERF.f.sort((a, b) => a - b), p90 = s[Math.floor(s.length * 0.9)], med = s[s.length >> 1]; PERF.f.length = 0;
      const pr = renderer.getPixelRatio(), max = prMax(), min = Math.min(max, COARSE ? 0.6 : 0.7);
      if (p90 > 1 / 48 && pr > min) { renderer.setPixelRatio(Math.max(min, pr * clamp(Math.sqrt((1 / 58) / p90), 0.8, 0.95))); onResize(); }
      else if (med < 1 / 75 && p90 < 1 / 58 && pr < max && (PERF.up = (PERF.up || 0) + 1) >= 3) { PERF.up = 0; renderer.setPixelRatio(Math.min(max, pr + 0.08)); onResize(); } } }
}
// first run: pick a quality from the graphics chip; dynamic resolution then keeps the frame rate steady
function autoQuality() {
  let g = ''; try { const gl = renderer.getContext(), ext = gl.getExtension('WEBGL_debug_renderer_info'); g = String(ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER)); } catch (e) {}
  const strong = /nvidia|geforce|rtx|radeon rx|radeon pro|apple m\d|apple gpu|arc\(?:tm\)?|intel\(r\) arc/i.test(g), weak = /swiftshader|llvmpipe|mali-[gt]\d{1,2}\b|adreno \(tm\) [3-5]\d\d|powervr/i.test(g);
  if (weak) return 'fast'; if (COARSE) return /apple/i.test(g) ? 'high' : 'fast'; return strong ? 'ultra' : 'high';
}
function boot() {
  const cv = $('gl');
  renderer = new THREE.WebGLRenderer({ canvas: cv, antialias: false, powerPreference: 'high-performance' });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  const set = store.get('sw-set'); GS.cineMode = cineSetting(set); if (set) { SPEED = set.speed || 1; if (set.cine !== GS.cineMode || set.cv !== 2) store.set('sw-set', { ...set, cine: GS.cineMode, cv: 2 }); } const q = store.get('sw-q'); if (q) QUALITY = q; else QUALITY = autoQuality();
  initScene(); initPost(); initMaterials(); initGeo(); buildFigs(); initView();
  OV = $('ov'); OX = OV.getContext('2d');
  applyQuality(); addEventListener('resize', onResize); bindInput();
  setupTitleScene(); requestAnimationFrame(frame);
  $('loadmsg').textContent = ''; const save = store.get(SAVEKEY); if (save) $('storySub').textContent = save.ch >= 7 ? `Campaign complete. ${save.name || 'Menon'} is level ${save.hero.lvl}. Play it again and choose differently.` : save.ch === 4 ? `Act I complete. Act II, Africa, is ready. ${save.name || 'Menon'} is level ${save.hero.lvl}.` : `Continue at chapter ${save.ch + 1} of 7. ${save.name || 'Menon'} is level ${save.hero.lvl}.`;
  for (const b of document.querySelectorAll('#diff button')) b.onclick = () => { for (const x of document.querySelectorAll('#diff button')) x.setAttribute('aria-pressed', x === b); };
  const readTitle = () => { GS.heroName = ($('hname').value || 'Menon').trim().slice(0, 16) || 'Menon'; GS.diff = +document.querySelector('#diff [aria-pressed=true]').dataset.d; audioInit(); };
  $('mStory').onclick = async () => { readTitle(); sfx('order'); const s = store.get(SAVEKEY);
    if (s) { const i = await modal(`<h3>Story</h3><p>${s.ch >= 7 ? 'The campaign is complete' : s.ch === 4 ? 'Act I is complete and Act II is ready' : 'Your campaign is saved at chapter ' + (s.ch + 1)}. ${esc(s.name || 'Menon')} is level ${s.hero.lvl}.</p>`, [{ t: 'New campaign' }, { t: 'Continue', c: 'gold' }]); if (i === 1) { CAMP = s; GS.heroName = s.name || GS.heroName; }
      else { // there is only one save: starting over replaces it, so ask first
        const k = await modal(`<h3>Start over?</h3><p>A new campaign deletes your saved one (${esc(s.name || 'Menon')}, level ${s.hero.lvl}, ${s.ch >= 7 ? 'campaign complete' : 'chapter ' + (s.ch + 1)}). You can't get it back.</p>`, [{ t: 'Start over' }, { t: 'Keep my campaign', c: 'gold' }]);
        if (k !== 0) return $('mStory').onclick();
        newCampaign(); CAMP.name = GS.heroName; } }
    else { newCampaign(); CAMP.name = GS.heroName; }
    saveCamp(); $('title').classList.remove('on'); openCampaign(); };
  $('mWar').onclick = () => { readTitle(); sfx('order'); openWarSetup(); };
  $('mLib').onclick = () => { sfx('order'); openLibrary(); };
  $('mDeeds').onclick = async () => { sfx('order'); await openDeeds(); deedsTitle(); }; deedsTitle();
}
try { if (!window.THREE) throw new Error('3D engine did not load'); boot(); } catch (e) { const m = document.getElementById('loadmsg'); if (m) m.textContent = 'Could not start: ' + e.message; throw e; }
