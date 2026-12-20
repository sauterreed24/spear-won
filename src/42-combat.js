// ===== combat feel: anticipation and snap, hit-stop, camera kick, weapon trails, knockback, battle cries, sampled impacts =====
// Attack pose: a slow wind-up, a snap through the strike, then follow-through and recovery (speed ramping).
function atkPose(t) {
  if (t <= 0) return 0; if (t < 0.45) { const k = t / 0.45; return 0.36 * (k * k * (3 - 2 * k)); }
  if (t < 0.57) return 0.36 + 0.26 * ((t - 0.45) / 0.12);
  const k = (t - 0.57) / 0.43; return 0.62 + 0.38 * (1 - (1 - k) * (1 - k));
}
const IMPACT_AT = 0.57;
// Hit-stop: the world nearly freezes for a few frames at contact; heavier blows hold longer.
let SLOWQ = [];
function hitStop(sec, after) { SLOW = { k: 0.035, t: sec }; SLOWQ = after ? [after] : []; }
function tickSlowQueue() { if (!SLOW && SLOWQ.length) { const [k, t] = SLOWQ.shift(); SLOW = { k, t }; } }
// Camera: a directional kick toward the blow and a quick field-of-view punch.
const KICK = { x: 0, z: 0, y: 0, fov: 0 };
function camKick(dx, dz, amt, fov = 0) { const L = Math.hypot(dx, dz) || 1; KICK.x += dx / L * amt; KICK.z += dz / L * amt; KICK.y -= amt * 0.4; KICK.fov = Math.max(KICK.fov, fov); }
function applyKick(dt) {
  const k = Math.exp(-dt * 14); KICK.x *= k; KICK.z *= k; KICK.y *= k; KICK.fov *= Math.exp(-dt * 7);
  camera.position.x += KICK.x; camera.position.y += KICK.y; camera.position.z += KICK.z;
  const f = 36 - KICK.fov * 5; if (Math.abs(camera.fov - f) > 0.01) { camera.fov = f; camera.updateProjectionMatrix(); }
}
// Weapon trails: short additive ribbons along the path of a swing or a thrust.
const TRAILS = { pool: [], geo: {} };
function trailGeo(kind) {
  if (TRAILS.geo[kind]) return TRAILS.geo[kind];
  const P = [], T = [], I = [], N = 18;
  for (let i = 0; i <= N; i++) {
    const k = i / N;
    if (kind === 'thrust') { const z = -0.4 + k * 1.9, w = 0.012 + 0.05 * k; P.push(-w, 0, z, w, 0, z); } // a thin streak, not a plank seen from above
    else { const a = -1.05 + k * 2.1, r0 = 0.55 + 0.25 * (1 - k) * 0.2, r1 = 0.62 + 0.42 * k; P.push(Math.sin(a) * r0, 0, Math.cos(a) * r0, Math.sin(a) * r1, 0, Math.cos(a) * r1); }
    T.push(k, k); if (i < N) { const j = i * 2; I.push(j, j + 1, j + 2, j + 1, j + 3, j + 2); }
  }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aT', new THREE.Float32BufferAttribute(T, 1)); g.setIndex(I);
  return TRAILS.geo[kind] = g;
}
function trailMat() {
  return new THREE.ShaderMaterial({ uniforms: { uL: { value: 0 }, uC: { value: new THREE.Color(1, 0.92, 0.75) } }, transparent: true, depthWrite: false, side: THREE.DoubleSide,
    vertexShader: 'attribute float aT; varying float vT; void main(){ vT = aT; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: 'uniform float uL; uniform vec3 uC; varying float vT; void main(){ float head = 1.0 - uL * 1.4; float a = smoothstep(head - 0.75, head, vT) * (1.0 - smoothstep(head, head + 0.08, vT)) * (1.0 - uL); gl_FragColor = vec4(mix(uC, vec3(1.0), smoothstep(0.6, 1.0, vT) * 0.6), a * 0.85); }' });
}
function spawnTrail(x, y, z, yaw, roll, kind, col) {
  if (NORENDER) return; let t = TRAILS.pool.find(t => !t.on);
  if (!t) { if (TRAILS.pool.length >= 24) return; const m = new THREE.Mesh(trailGeo('swing'), trailMat()); m.frustumCulled = false; m.renderOrder = 6; scene.add(m); t = { m, on: false }; TRAILS.pool.push(t); }
  t.m.geometry = trailGeo(kind); t.on = true; t.life = 0; t.dur = kind === 'thrust' ? 0.16 : 0.22; t.m.visible = true; t.m.position.set(x, y, z); t.m.rotation.set(0, 0, 0); t.m.rotateY(yaw); t.m.rotateZ(roll);
  t.m.material.uniforms.uC.value.setHex(col || 0xffeccc);
}
function updTrails(dt) { for (const t of TRAILS.pool) if (t.on) { t.life += dt / t.dur; t.m.material.uniforms.uL.value = Math.min(1, t.life); if (t.life >= 1) { t.on = false; t.m.visible = false; } } }
// Knockback: the struck rank is shoved back and recovers.
function knock(u, fromX, fromZ, amt) { for (const f of u.figs) if (f.alive) { const dx = f.x - fromX, dz = f.z - fromZ, L = Math.hypot(dx, dz) || 1; const k = amt * (1.2 - Math.min(1, (f.rank || 0))) * (0.6 + Math.random() * 0.6); f.kbx = (f.kbx || 0) + dx / L * k; f.kbz = (f.kbz || 0) + dz / L * k; } }
// Battle cries in their own languages, shown over the striking company on a critical blow.
const CRIES = {
  mac: ['Alalalai!', 'Enyalios!', 'Through the shields!', 'Again, same spot!'], car: ['By Melqart!', 'Baal Hammon sees this!', 'Qart-hadasht!', 'Close up and push!'],
  rom: ['Feri!', 'Roma!', 'Pila, then swords!', 'Mars Gradivus!'], syr: ['Eleleu!', 'That\u2019s for Syracuse!', 'Athena with us!'], ely: ['The Lady takes that one!', 'Eryx!'], neu: ['Off our walls!'], cam: ['That\u2019s a day\u2019s pay!'], reb: ['Eryx is ours!'],
};
const HERO_CRIES = ['Now!', 'With me!', 'Alalalai!', 'Too slow.', 'That\u2019s one.', 'Again, same spot!', 'Push!', 'I\u2019ve seen worse at the Hydaspes!'];
// What each commander says when the hero first comes for him, as in the boss conversations of Fire Emblem.
const MEET = {
  bostar: 'A file leader, come to fight a captain of the Sacred Band. All right. Come on.',
  ailymas: 'You walked all the way up here to fight a man on a horse?',
  entellos: 'I was breaking jaws in the boxing ring before you were born, boy.',
  gisgo: 'Get off the road, Macedonian, or go under the wheels.',
  hamilcar: 'So you\u2019re the one who keeps taking my towns. I wanted a look at you.',
  hanno: 'Mind the tusks, Macedonian. This elephant has killed better men than you.',
  bomilcar: 'The Council wants your head. I\u2019d like to keep mine, so here we are.',
  sosistratus: 'The Six Hundred run Syracuse. We don\u2019t take orders from a king\u2019s officer.',
  postumius: 'Rome doesn\u2019t bargain with invaders. Draw your sword.',
};
const MEET_H = ['There you are.', 'Step out from behind your men.', 'Just you and me, then.', 'I\u2019ve been looking for you all day.'];
// in War, a power other than Macedon is led by its own general, with his own face and his own words
function heroPort() { return GS.war && GS.war.lead ? BOSS[GS.war.lead].port : 'menon'; }
function meetLine(k) { return (GS.war && GS.war.lead && WMEET[k]) || MEET[k]; }
async function bossMeet(a, d) {
  const b = a.boss ? a : d.boss ? d : null, h = a.hero && a.side === 'A' ? a : d.hero && d.side === 'A' ? d : null;
  if (!b || !h || b.met || !meetLine(b.boss)) return; b.met = true;
  await say([{ c: heroPort(), t: pick(MEET_H) }, { c: BOSS[b.boss].port, t: meetLine(b.boss) }]);
}
function battleCry(u) { const L = u.hero && u.side === 'A' && u.fac === 'mac' ? HERO_CRIES : u.hero && CRIES[u.fac] ? CRIES[u.fac] : u.boss ? [BOSS[u.boss].cry || 'Stand!'] : CRIES[u.fac] || CRIES.mac; floatTxt(u.vx, u.hy + (FIGM[u.m] ? FIGM[u.m].h : 2.5) + 1.1, u.vz, pick(L), 'quote'); }
// Sampled impacts: metal, hide and bronze, cut from the orchestra's percussion.
const SFXS = { list: ['clash1', 'clash2', 'clash3', 'shield1', 'shield2', 'body1', 'body2', 'critHit', 'glint', 'horn', 'gallop', 'collapse'], buf: {}, started: false };
const SFXMAP = { clash: ['clash1', 'clash2', 'clash3'], critHit: ['critHit'], thud: ['body1', 'body2'], crit: ['glint'], horn: ['horn'], gallop: ['gallop'], collapse: ['collapse'], shield: ['shield1', 'shield2'], body: ['body1', 'body2'] };
function sfxInit() { if (SFXS.started || !AU.ctx) return; SFXS.started = true; for (const n of SFXS.list) fetch('sfx/' + n + '.mp3').then(r => r.ok ? r.arrayBuffer() : Promise.reject(0)).then(a => new Promise((res, rej) => AU.ctx.decodeAudioData(a, res, rej))).then(b => { SFXS.buf[n] = b; }).catch(() => {}); }
function sfxSample(name, v, x, z) {
  const L = SFXMAP[name]; if (!L || !AU.ctx) return false; const av = L.filter(n => SFXS.buf[n]); if (!av.length) return false;
  const c = AU.ctx, s = c.createBufferSource(), g = c.createGain(); s.buffer = SFXS.buf[pick(av)]; s.playbackRate.value = 1 + (Math.random() - 0.5) * 0.14; g.gain.value = v;
  let out = g; if (c.createStereoPanner && x != null) { const p = c.createStereoPanner(), cy = Math.cos(CAM.yaw), sy = Math.sin(CAM.yaw); p.pan.value = clamp(((x - CAM.tx) * cy - (z - CAM.tz) * sy) / 28, -0.8, 0.8); g.connect(p); out = p; }
  s.connect(g); out.connect(AU.fx); s.start(); return true;
}
// Impact at the contact point: sparks for metal, a puff of dust, a little dark spray for a wound.
function impactFX(x, y, z, k, wound) {
  fxBurst(x, y, z, Math.round(4 + 6 * k), 0xffd28a, 'spark'); fxBurst(x, y - 0.9, z, 2, 0x9b8a6c, 'dust', 0.45);
  if (wound && PS.n) for (let i = 0; i < Math.round(3 + 5 * k); i++) { const a = Math.random() * TAU; PS.n.emit(x, y - 0.2, z, Math.cos(a) * rr(0.5, 1.8), rr(0.6, 2), Math.sin(a) * rr(0.5, 1.8), rr(0.35, 0.6), 0.16, 0.06, 0x5a0e0a, 0.75, 9); }
}
