// ===== Sicilian vegetation: stone pine, Mediterranean cypress, olive, holm oak, dwarf fan palm, reeds, lentisk maquis =====
function clumps(L, n, cx, cy, cz, rad, sx, sy, cols, R, yj = 0.25) { for (let i = 0; i < n; i++) { const a = i / n * TAU + R() * 0.6, d = rad * (0.55 + R() * 0.45); L.push(P(GEO.ico1, cols[i % cols.length], [cx + Math.cos(a) * d, cy + (R() - 0.5) * yj, cz + Math.sin(a) * d], [R() * 3, R() * 3, 0], [sx * (0.8 + R() * 0.35), sy * (0.8 + R() * 0.35), sx * (0.8 + R() * 0.35)])); } }
function stonePine() {
  const R = mulberry32(11), L = [], bark = 0x7a4f36;
  L.push(P(cyl(0.085, 0.16, 7), bark, [0.06, 1.65, 0], [0, 0, -0.05], [1, 3.3, 1]));
  for (const [a, t] of [[0.4, 0.7], [2.5, 0.65], [4.3, 0.75]]) L.push(P(cyl(0.04, 0.07, 5), bark, [0.12 + Math.cos(a) * 0.32, 3.45, Math.sin(a) * 0.32], [Math.sin(a) * t, 0, -Math.cos(a) * t], [1, 0.95, 1]));
  L.push(P(GEO.ico1, 0x3f5b2b, [0.12, 4.05, 0], [0, 0.4, 0], [1.55, 0.42, 1.5]));
  clumps(L, 7, 0.12, 3.82, 0, 1.15, 0.82, 0.34, [0x3a5528, 0x46642f, 0x35502a], R, 0.18);
  clumps(L, 4, 0.12, 4.22, 0, 0.55, 0.62, 0.26, [0x557538, 0x4f6d35], R, 0.1);
  return merge(L);
}
function cypress() {
  const R = mulberry32(12), L = [], c = [0x2b4124, 0x31482a, 0x283d22];
  L.push(P(cyl(0.06, 0.1, 5), 0x5a4030, [0, 0.3, 0], [0, 0, 0], [1, 0.6, 1]));
  const st = [[0.9, 0.5, 0.85], [1.8, 0.48, 1.0], [2.75, 0.4, 0.95], [3.6, 0.3, 0.8], [4.25, 0.19, 0.6]];
  st.forEach(([y, r, h], i) => { L.push(P(GEO.ico1, c[i % 3], [0, y, 0], [0, i, 0], [r, h, r])); for (let k = 0; k < 3; k++) { const a = R() * TAU; L.push(P(GEO.ico, c[(i + k) % 3], [Math.cos(a) * r * 0.6, y + (R() - 0.5) * h, Math.sin(a) * r * 0.6], [R(), R(), 0], [r * 0.55, h * 0.45, r * 0.55])); } });
  L.push(P(GEO.cone, 0x2e4527, [0, 4.75, 0], [0, 0, 0], [0.12, 0.6, 0.12]));
  return merge(L);
}
function olive() {
  const R = mulberry32(13), L = [], bark = 0x6b6355;
  // a twisted, split, hollow-looking old trunk
  L.push(P(cyl(0.13, 0.24, 7), bark, [0, 0.42, 0], [0.12, 0, 0.1], [1, 0.84, 1]));
  L.push(P(cyl(0.08, 0.13, 6), bark, [0.22, 1.02, 0.08], [0.1, 0, -0.55], [1, 0.75, 1]));
  L.push(P(cyl(0.07, 0.12, 6), bark, [-0.2, 1.0, -0.05], [-0.15, 0, 0.6], [1, 0.72, 1]));
  L.push(P(cyl(0.05, 0.08, 5), bark, [0.05, 1.12, -0.22], [-0.6, 0, 0], [1, 0.6, 1]));
  L.push(P(GEO.dode, 0x5e574b, [0.05, 0.62, 0.05], [0.3, 0.2, 0], [0.2, 0.22, 0.2]));
  clumps(L, 7, 0.0, 1.62, 0, 0.78, 0.6, 0.38, [0x6f7f54, 0x64744b, 0x7a8b5c, 0x5c6c45], R, 0.35);
  clumps(L, 3, 0.0, 2.0, 0, 0.35, 0.5, 0.3, [0x808f62, 0x728256], R, 0.12);
  return merge(L);
}
function holmOak() {
  const R = mulberry32(14), L = [];
  L.push(P(cyl(0.11, 0.2, 6), 0x5b4433, [0, 0.7, 0], [0.05, 0, 0.06], [1, 1.4, 1]));
  for (const a of [0.8, 2.9, 4.9]) L.push(P(cyl(0.04, 0.07, 5), 0x5b4433, [Math.cos(a) * 0.25, 1.5, Math.sin(a) * 0.25], [Math.sin(a) * 0.6, 0, -Math.cos(a) * 0.6], [1, 0.8, 1]));
  L.push(P(GEO.ico1, 0x3b5128, [0, 2.3, 0], [0, 0, 0], [1.25, 0.95, 1.2]));
  clumps(L, 6, 0, 2.15, 0, 0.85, 0.72, 0.6, [0x3e552b, 0x46602f, 0x34492a], R, 0.4);
  clumps(L, 3, 0, 2.85, 0, 0.4, 0.6, 0.45, [0x4d6833, 0x435c2d], R, 0.15);
  return merge(L);
}
function dwarfPalm() {
  const R = mulberry32(15), L = [];
  for (let k = 0; k < 3; k++) { const ox = (R() - 0.5) * 0.4, oz = (R() - 0.5) * 0.4, h = 0.2 + R() * 0.35; L.push(P(cyl(0.07, 0.09, 6), 0x6a5038, [ox, h / 2, oz], [0, 0, 0], [1, h, 1]));
    for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + k, tilt = 0.5 + R() * 0.5; const fx = Math.cos(a), fz = Math.sin(a);
      L.push(P(cyl(0.012, 0.015, 3), 0x7a8a48, [ox + fx * 0.2, h + 0.2, oz + fz * 0.2], [fz * tilt, 0, -fx * tilt], [1, 0.45, 1]));
      for (let j = -2; j <= 2; j++) { const b = a + j * 0.16; L.push(P(GEO.box, j % 2 ? 0x5d7a3a : 0x6b8840, [ox + Math.cos(b) * 0.5, h + 0.42 + Math.abs(j) * -0.03, oz + Math.sin(b) * 0.5], [0, -b, 0.35 + tilt * 0.4], [0.42, 0.015, 0.06])); } } }
  return merge(L);
}
function reeds() {
  const R = mulberry32(16), L = [];
  for (let i = 0; i < 16; i++) { const x = (R() - 0.5) * 0.9, z = (R() - 0.5) * 0.9, h = 0.9 + R() * 0.8, lx = (R() - 0.5) * 0.25, lz = (R() - 0.5) * 0.25; L.push(P(GEO.cone, i % 3 ? 0x8f9a5c : 0x7c8a4e, [x, h / 2, z], [lx, 0, lz], [0.03, h, 0.03])); if (i % 3 === 0) L.push(P(GEO.sph, 0x7a5a3a, [x + lz * h * 0.5, h * 0.92, z - lx * h * 0.5], [0, 0, 0], [0.035, 0.12, 0.035])); }
  return merge(L);
}
function lentisk() { const R = mulberry32(17), L = []; clumps(L, 5, 0, 0.32, 0, 0.32, 0.42, 0.34, [0x4d6634, 0x5a7339, 0x435a2e], R, 0.12); L.push(P(GEO.ico1, 0x52693a, [0, 0.42, 0], [0, 0, 0], [0.48, 0.36, 0.46])); return merge(L); }
function limestone() { const R = mulberry32(18), L = []; L.push(P(GEO.rock, 0xa8a090, [0, 0.25, 0], [0.3, 0.5, 0], [0.8, 0.5, 0.7])); L.push(P(GEO.rock, 0x9a917f, [0.45, 0.16, 0.25], [1, 0.2, 0.4], [0.42, 0.3, 0.38])); L.push(P(GEO.rock, 0xb3ab99, [-0.35, 0.12, -0.3], [0.4, 1, 0], [0.34, 0.22, 0.3])); L.push(P(GEO.ico, 0x6f7f48, [0.2, 0.08, -0.45], [0, 0, 0], [0.22, 0.12, 0.22])); return merge(L); }

// ---- birds: gulls over the coast, swifts over the hills; they wheel, glide and flap ----
let BIRDS = null;
function buildBirds() {
  const g = new THREE.BufferGeometry(); const v = [0, 0, 0.35, 0, 0.04, -0.3, -1, 0.3, -0.12, 0, 0, 0.35, 1, 0.3, -0.12, 0, 0.04, -0.3, -1, 0.3, -0.12, -0.55, 0.12, 0.05, 0, 0, 0.35, 1, 0.3, -0.12, 0, 0, 0.35, 0.55, 0.12, 0.05];
  g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals();
  // dark wingtips, pale body: tinted per bird, so gulls read white and swifts dark instead of as black shards from above
  const vc = []; for (let i = 0; i < v.length; i += 3) { const k = Math.abs(v[i]) > 0.9 ? 0.35 : Math.abs(v[i]) > 0.4 ? 0.8 : 1; vc.push(k, k, k); } g.setAttribute('color', new THREE.Float32BufferAttribute(vc, 3));
  const N = 22, m = new THREE.InstancedMesh(g, new THREE.MeshBasicMaterial({ color: 0xffffff, vertexColors: true, side: THREE.DoubleSide, fog: true }), N); m.frustumCulled = false; WORLD.add(m);
  const R = mulberry32(9), G = geoOf(); const coast = (G.sea && G.sea.length) || G.seaY < -10;
  BIRDS = { m, b: [] }; for (let i = 0; i < N; i++) { const fl = i < N / 2 ? 0 : 1; BIRDS.b.push({ fl, a: R() * TAU, r: (fl ? 34 : 52) + R() * 14, y: (fl ? 8 : 11) + R() * 4, sp: (0.07 + R() * 0.05) * (R() < 0.5 ? 1 : -1) * (fl ? 1.6 : 1), ph: R() * 10, s: fl ? 0.3 : (coast ? 0.5 : 0.4), cx: MCX + (fl ? 20 : -15), cz: MCZ + (fl ? -10 : 12) }); }
  { const c = new THREE.Color(); BIRDS.b.forEach((b, i) => m.setColorAt(i, c.setHex(b.fl ? 0x3b342d : 0xf1eee6))); m.instanceColor.needsUpdate = true; }
}
const _bm = new THREE.Matrix4(), _bq = new THREE.Quaternion(), _be = new THREE.Euler(), _bv = new THREE.Vector3(), _bs = new THREE.Vector3();
function flyBirds(dt, t) {
  if (!BIRDS) return;
  BIRDS.b.forEach((b, i) => { b.a += b.sp * dt; const x = b.cx + Math.cos(b.a) * b.r, z = b.cz + Math.sin(b.a) * b.r * 0.7, y = Math.max(b.y + Math.sin(t * 0.3 + b.ph) * 2, GY(x, z) + 4); // never through a hillside
    const glide = b.fl ? 0.2 : Math.max(0, Math.sin(t * 0.25 + b.ph)), flap = Math.sin(t * (b.fl ? 16 : 7) + b.ph * 3) * (1 - glide * 0.85);
    const head = Math.atan2(-Math.sin(b.a) * Math.sign(b.sp), Math.cos(b.a) * Math.sign(b.sp) * 0.7);
    _be.set(0, head, -Math.sign(b.sp) * 0.35); _bq.setFromEuler(_be); _bm.compose(_bv.set(x, y, z), _bq, _bs.set(b.s, b.s * (0.2 + flap * 0.7), b.s)); BIRDS.m.setMatrixAt(i, _bm); });
  BIRDS.m.instanceMatrix.needsUpdate = true;
}
function wheatTuft() { const R = mulberry32(19), L = []; for (let i = 0; i < 11; i++) { const x = (R() - 0.5) * 0.5, z = (R() - 0.5) * 0.5, h = 0.55 + R() * 0.25, lx = (R() - 0.5) * 0.3, lz = (R() - 0.5) * 0.3; L.push(P(cyl(0.008, 0.012, 3), 0xc9ad5a, [x, h / 2, z], [lx, 0, lz], [1, h, 1])); L.push(P(GEO.sph, i % 3 ? 0xd9bd68 : 0xcaa850, [x + lz * h * 0.5, h, z - lx * h * 0.5], [lx, 0, lz], [0.025, 0.09, 0.025])); } return merge(L); }

// ---- ground scatter: poppies, fennel and chamomile, wheat stooks, dry-stone field walls, beach pebbles ----
function flowers(col, mid) { const R = mulberry32(col & 255), L = []; for (let i = 0; i < 7; i++) { const x = (R() - 0.5) * 0.7, z = (R() - 0.5) * 0.7, h = 0.14 + R() * 0.22; L.push(P(cyl(0.006, 0.008, 3), 0x587a30, [x, h / 2, z], [0, 0, 0], [1, h, 1])); L.push(P(GEO.ico, col, [x, h, z], [R(), R(), 0], [0.055, 0.03, 0.055])); if (mid) L.push(P(GEO.ico, mid, [x, h + 0.015, z], [0, 0, 0], [0.02, 0.015, 0.02])); } for (let i = 0; i < 4; i++) L.push(P(GEO.box, 0x557530, [Math.cos(i * 1.6) * 0.1, 0.02, Math.sin(i * 1.6) * 0.1], [0, i * 1.6, 0.3], [0.16, 0.012, 0.05])); return merge(L); }
function stook() { const L = [P(GEO.cone, 0xcdae5e, [0, 0.42, 0], [0, 0, 0], [0.24, 0.84, 0.24]), P(cyl(0.2, 0.22, 8), 0xb7964a, [0, 0.42, 0], [0, 0, 0], [1, 0.06, 1]), P(GEO.cone, 0xd8bb6a, [0, 0.86, 0], [Math.PI, 0, 0], [0.16, 0.2, 0.16])]; return merge(L); }
function dryWall() { const R = mulberry32(31), L = []; for (let row = 0; row < 3; row++) for (let i = 0; i < 9; i++) { const x = -1.15 + i * 0.29 + (row % 2) * 0.14 + (R() - 0.5) * 0.05; if (row === 2 && R() < 0.35) continue; L.push(P(GEO.stone, R() < 0.5 ? 0xa79f8f : 0x8f8778, [x, 0.12 + row * 0.17, (R() - 0.5) * 0.05], [R() * 3, R() * 3, R() * 3], [0.17, 0.11, 0.16])); } return merge(L); }
function pebbles() { const R = mulberry32(41), L = []; for (let i = 0; i < 7; i++) L.push(P(GEO.stone, [0xb9b0a0, 0x9d9484, 0xcfc6b2][i % 3], [(R() - 0.5) * 0.9, 0.03, (R() - 0.5) * 0.9], [R() * 3, R() * 3, 0], [0.05 + R() * 0.06, 0.03 + R() * 0.03, 0.05 + R() * 0.06])); return merge(L); }
function buildScatter(mk, R, rv, pt) {
  if (!VEG.fR) { VEG.fR = flowers(0xc8281e, 0x1d1410); VEG.fY = flowers(0xd9b22a); VEG.fW = flowers(0xeee8d8, 0xe0b52a); VEG.stook = stook(); VEG.dwall = dryWall(); VEG.peb = pebbles(); }
  const fR = [], fY = [], fW = [], st = [], dw = [], pb = [];
  for (const h of MAP.hex) {
    const t = h.t, n = t === 'meadow' ? 12 : t === 'plain' ? 3 : t === 'hill' ? 3 : t === 'farm' ? 2 : 0;
    for (let i = 0; i < n; i++) { const [x, z] = pt(h), y = H(x, z); if (y < 0.3) continue; const k = R(); (k < 0.45 ? fR : k < 0.75 ? fY : fW).push([x, y + 0.1, z, rv(0.8, 1.4)]); }
    if (t === 'farm') {
      for (let i = 0; i < 4; i++) { const [x, z] = pt(h); st.push([x, H(x, z) + 0.1, z, rv(0.85, 1.15)]); }
      for (const nb of neighbors(h)) if (nb.t !== 'farm' && R() < 0.55) { const mx = (h.x + nb.x) / 2, mz = (h.z + nb.z) / 2, a = Math.atan2(nb.x - h.x, nb.z - h.z) + Math.PI / 2; dw.push([mx, H(mx, mz) + 0.1, mz, 1, a]); }
    }
    if ((t === 'sand' || t === 'road') && R() < 0.8) for (let i = 0; i < 2; i++) { const [x, z] = pt(h); pb.push([x, H(x, z) + 0.1, z, rv(0.8, 1.4)]); }
  }
  mk(VEG.fR, fR, false); mk(VEG.fY, fY, false); mk(VEG.fW, fW, false); mk(VEG.stook, st, true); mk(VEG.dwall, dw, true); mk(VEG.peb, pb, false);
}
