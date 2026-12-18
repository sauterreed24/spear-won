// ===== geometry helpers & building models (from the RTS slice) =====
// ===== procedural models =====
const GEO = {}; const _CY = {};
const _pm = new THREE.Matrix4(), _pq = new THREE.Quaternion(), _pe = new THREE.Euler(), _pv = new THREE.Vector3(), _ps = new THREE.Vector3(), _pc = new THREE.Color();
function cyl(rt, rb, seg = 8) { const k = rt + '|' + rb + '|' + seg; return _CY[k] || (_CY[k] = new THREE.CylinderGeometry(rt, rb, 1, seg)); }
function initGeo() {
  GEO.box = new THREE.BoxGeometry(1, 1, 1); GEO.sph = new THREE.SphereGeometry(1, 10, 7); GEO.ico = new THREE.IcosahedronGeometry(1, 0); GEO.ico1 = new THREE.IcosahedronGeometry(1, 1);
  GEO.dode = new THREE.DodecahedronGeometry(1, 0); GEO.cone = new THREE.ConeGeometry(1, 1, 8); GEO.pyr = new THREE.ConeGeometry(1, 1, 4, 1); GEO.hemi = new THREE.SphereGeometry(1, 10, 5, 0, TAU, 0, Math.PI / 2);
  const sh = new THREE.Shape(); sh.moveTo(-0.5, 0); sh.lineTo(0.5, 0); sh.lineTo(0, 1); sh.lineTo(-0.5, 0);
  const pr = new THREE.ExtrudeGeometry(sh, { depth: 1, bevelEnabled: false }); pr.translate(0, 0, -0.5); pr.rotateY(Math.PI / 2); GEO.prism = pr; // gable along x: width z, height y
  GEO.torusHalf = new THREE.TorusGeometry(0.55, 0.035, 4, 10, Math.PI);
  // chipped limestone: a subdivided ball pushed in and out by noise, so every face is a fracture plane
  GEO.rock = QUALITY === 'fast' ? GEO.dode : rockGeo(QUALITY === 'ultra' ? 2 : 1, 0.34); GEO.stone = QUALITY === 'ultra' ? rockGeo(1, 0.28) : GEO.dode;
}
function rockGeo(detail, amp) {
  const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes.position, n3 = (x, y, z) => Math.sin(x * 3.1 + y * 1.7) * Math.cos(z * 2.9 - x * 1.3) + 0.5 * Math.sin(x * 7.3 - z * 5.1 + y * 6.7);
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), k = 1 + amp * n3(x * 1.3, y * 1.3, z * 1.3) * 0.5 - (y < -0.4 ? (-0.4 - y) * 0.6 : 0); p.setXYZ(i, x * k, y * k * 0.9, z * k); }
  g.computeVertexNormals(); return g;
}
function P(geo, color, pos = [0, 0, 0], rot = [0, 0, 0], scl = [1, 1, 1]) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  _pe.set(rot[0], rot[1], rot[2]); _pq.setFromEuler(_pe); _pm.compose(_pv.set(pos[0], pos[1], pos[2]), _pq, _ps.set(scl[0], scl[1], scl[2])); g.applyMatrix4(_pm);
  const n = g.attributes.position.count, col = new Float32Array(n * 3); _pc.setHex(color);
  for (let i = 0; i < n; i++) { col[i * 3] = _pc.r; col[i * 3 + 1] = _pc.g; col[i * 3 + 2] = _pc.b; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  const ap = new Float32Array(n), apv = new Float32Array(n * 3), am = new Float32Array(n), mt = METAL.has(color) ? 1 : 0;
  for (let i = 0; i < n; i++) { ap[i] = PART; apv[i * 3] = PIV[0]; apv[i * 3 + 1] = PIV[1]; apv[i * 3 + 2] = PIV[2]; am[i] = mt || surfOf(color); }
  g.setAttribute('aPart', new THREE.BufferAttribute(ap, 1)); g.setAttribute('aPivot', new THREE.BufferAttribute(apv, 3)); g.setAttribute('aMat', new THREE.BufferAttribute(am, 1));
  return g;
}
function merge(list) {
  const names = ['position', 'normal', 'color', 'aPart', 'aPivot', 'aMat']; let n = 0; for (const g of list) n += g.attributes.position.count;
  const m = new THREE.BufferGeometry();
  for (const nm of names) { const sz = list[0].attributes[nm].itemSize, arr = new Float32Array(n * sz); let o = 0; for (const g of list) { arr.set(g.attributes[nm].array, o); o += g.attributes[nm].array.length; } m.setAttribute(nm, new THREE.BufferAttribute(arr, sz)); }
  m.computeBoundingSphere(); return m;
}
function tint(g, hex) { _pc.setHex(hex); const c = g.attributes.color.array; for (let i = 0; i < c.length; i += 3) { c[i] *= _pc.r; c[i + 1] *= _pc.g; c[i + 2] *= _pc.b; } return g; }
const C = { skin: 0xd6a078, bronze: 0xc89548, bronzeD: 0x93672f, gold: 0xe5b53a, linen: 0xeee3c4, iron: 0x9aa0a6, wood: 0x8b5a32, woodD: 0x5f3f23, white: 0xf2ede2, brown: 0x6e4a2c, black: 0x2b2421, grey: 0x8e8a86, stone: 0xcfc6b2, sand: 0xdcc79c, plaster: 0xf3ece0, terra: 0xc0643a, terraD: 0x9d4d2b, straw: 0xd9bf72, green: 0x4f6b35, hair: 0x3b2a1e };
const WT = 0xffffff, WT2 = 0xd8d8d8; // team shades
let PART = 0, PIV = [0, 0, 0];
const METAL = new Set([C.bronze, C.bronzeD, C.gold, C.iron, 0xd7b25a, 0xc9ccd2, 0xb8bcc4]);
function shipGeo() {
  const b = [], t = []; const A = (team, ...a) => (team ? t : b).push(P(...a));
  A(0, GEO.sph, 0x4a3322, [0, 0.35, 0], [0, 0, 0], [1.25, 0.65, 5.2]); A(0, GEO.box, C.wood, [0, 0.75, 0], [0, 0, 0], [1.6, 0.15, 7.6]);
  A(0, GEO.cone, C.bronze, [0, 0.1, 5.35], [Math.PI / 2, 0, 0], [0.2, 0.9, 0.2]); A(0, GEO.cone, 0x4a3322, [0, 1.5, -4.6], [-0.6, 0, 0], [0.32, 1.8, 0.32]);
  for (let i = 0; i < 9; i++) { const z = -3 + i * 0.75; A(0, GEO.box, C.wood, [-1.5, 0.45, z], [0, 0, -0.35], [1.6, 0.05, 0.08]); A(0, GEO.box, C.wood, [1.5, 0.45, z], [0, 0, 0.35], [1.6, 0.05, 0.08]); }
  A(0, cyl(0.07, 0.09), C.woodD, [0, 3.2, 0.4], [0, 0, 0], [1, 5, 1]); A(0, GEO.box, C.woodD, [0, 5.1, 0.4], [0, 0, 0], [3.4, 0.1, 0.1]);
  A(1, GEO.box, WT, [0, 3.95, 0.45], [0, 0, 0], [3.2, 2.3, 0.05]); A(0, GEO.sph, C.white, [-0.6, 0.85, 4.6], [0, 0, 0], [0.12, 0.12, 0.12]); A(0, GEO.sph, C.white, [0.6, 0.85, 4.6], [0, 0, 0], [0.12, 0.12, 0.12]);
  return { b: merge(b), t: merge(t) };
}

// ---- buildings ----
const BGEO = {};
function bparts(type, tier) {
  const b = [], t = []; const A = (team, ...a) => (team ? t : b).push(P(...a));
  const roof = (x, y, z, w, h, l, col = C.terra, ry = 0) => A(0, GEO.prism, col, [x, y, z], [0, ry, 0], [l, h, w]);
  const cols = (x0, x1, z, n, h, r = 0.22, col = C.white, y = 0) => { for (let i = 0; i < n; i++) A(0, cyl(r, r * 1.1, 8), col, [lerp(x0, x1, n > 1 ? i / (n - 1) : 0.5), y + h / 2, z], [0, 0, 0], [1, h, 1]); };
  const tent = (x, z, s, team, ry = 0) => { A(team, GEO.prism, team ? WT : C.linen, [x, 0, z], [0, ry, 0], [1.9 * s, 1.5 * s, 1.7 * s]); };
  const banner = (x, z, h = 4.5) => { A(0, cyl(0.06, 0.08), C.woodD, [x, h / 2, z], [0, 0, 0], [1, h, 1]); A(1, GEO.box, WT, [x + 0.55, h - 0.65, z], [0, 0, 0], [1.0, 1.2, 0.05]); A(0, GEO.sph, C.gold, [x, h + 0.1, z], [0, 0, 0], [0.13, 0.13, 0.13]); };
  const amph = (x, z) => { A(0, GEO.sph, C.terra, [x, 0.45, z], [0, 0, 0], [0.24, 0.42, 0.24]); A(0, cyl(0.07, 0.1), C.terraD, [x, 0.92, z], [0, 0, 0], [1, 0.25, 1]); };
  const crenels = (cx, cz, w, d, y, col) => { for (let i = 0; i < 5; i++) { const f = -0.5 + i / 4; A(0, GEO.box, col, [cx + f * w, y, cz - d / 2], [0, 0, 0], [0.4, 0.45, 0.25]); A(0, GEO.box, col, [cx + f * w, y, cz + d / 2], [0, 0, 0], [0.4, 0.45, 0.25]); A(0, GEO.box, col, [cx - w / 2, y, cz + f * d], [0, 0, 0], [0.25, 0.45, 0.4]); A(0, GEO.box, col, [cx + w / 2, y, cz + f * d], [0, 0, 0], [0.25, 0.45, 0.4]); } };
  const sun = (x, y, z, s) => { A(0, cyl(s, s, 12), C.gold, [x, y, z], [Math.PI / 2, 0, 0], [1, 0.05, 1]); };
  switch (type) {
    case 'camp':
      A(1, cyl(2.5, 2.6, 12), WT, [0, 0.85, -0.6], [0, 0, 0], [1, 1.7, 1]); A(0, cyl(2.62, 2.62, 12), C.gold, [0, 1.55, -0.6], [0, 0, 0], [1, 0.18, 1]);
      A(1, GEO.cone, WT2, [0, 2.95, -0.6], [0, 0, 0], [3.1, 2.5, 3.1]); A(0, GEO.sph, C.gold, [0, 4.3, -0.6], [0, 0, 0], [0.22, 0.22, 0.22]);
      A(0, GEO.box, 0x2a1a12, [0, 0.75, 1.9], [0, 0, 0], [1.1, 1.4, 0.2]);
      tent(-3.2, -3, 0.95, 0, 0.3); tent(3.2, -3.1, 0.95, 0, -0.3); tent(-3.4, 2.4, 0.85, 1, Math.PI / 2); tent(3.3, 2.6, 0.85, 0, Math.PI / 2);
      for (let i = 0; i < 30; i++) { const a = (i / 30) * TAU; if (Math.abs(a - Math.PI / 2) < 0.35) continue; A(0, cyl(0.1, 0.13, 5), C.woodD, [Math.cos(a) * 4.7, 0.7, Math.sin(a) * 4.7], [0, 0, 0], [1, 1.4, 1]); }
      banner(-1.2, 4.2, 5); banner(1.2, 4.2, 5); sun(0, 4.6, 4.2, 0.4); amph(1.7, 1.7); amph(2.1, 1.5); amph(-1.9, 1.6);
      A(0, cyl(0.5, 0.6, 8), C.grey, [-0.2, 0.12, 2.8], [0, 0, 0], [1, 0.25, 1]); break;
    case 'tents': tent(-0.85, 0, 1.0, 1, Math.PI / 2); tent(0.9, 0.2, 0.9, 0, Math.PI / 2); A(0, GEO.box, C.wood, [0.6, 0.3, 1.4], [0, 0.4, 0], [0.6, 0.6, 0.6]); amph(-0.4, 1.5); break;
    case 'store': A(0, GEO.box, C.wood, [0, 1.0, -0.3], [0, 0, 0], [3.2, 2.0, 2.4]); roof(0, 2.0, -0.3, 2.8, 1.1, 3.6); A(0, GEO.box, C.woodD, [0, 0.8, 0.92], [0, 0, 0], [0.9, 1.6, 0.05]); amph(-1.2, 1.4); amph(-0.7, 1.55); amph(1.3, 1.3); A(0, GEO.sph, C.straw, [0.6, 0.3, 1.5], [0, 0, 0], [0.38, 0.32, 0.3]); A(1, GEO.box, WT, [1.6, 2.6, -0.3], [0, 0, 0], [0.05, 0.5, 0.8]); break;
    case 'farm':
      for (let i = 0; i < 6; i++) A(0, GEO.box, i % 2 ? 0x8a6340 : 0x9e7449, [0, 0.06, -2.5 + i], [0, 0, 0], [5.8, 0.12, 0.95]);
      for (let i = 0; i < 26; i++) { const x = -2.5 + (i % 6) * 1.0 + (i % 2) * 0.2, z = -2.4 + Math.floor(i / 6) * 1.15; A(0, GEO.cone, i % 3 ? 0xd9b44c : 0xe6c25e, [x, 0.5, z], [0, 0, 0], [0.22, 0.85, 0.22]); }
      for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; A(0, cyl(0.05, 0.06, 4), C.woodD, [Math.cos(a) * 3.1, 0.4, Math.sin(a) * 3.1], [0, 0, 0], [1, 0.8, 1]); } break;
    case 'barracks':
      A(0, GEO.box, C.stone, [0, 0.3, 0], [0, 0, 0], [7.6, 0.6, 5.4]); A(0, GEO.box, C.plaster, [0, 1.9, -1.3], [0, 0, 0], [6.8, 2.6, 2.4]); cols(-3.2, 3.2, 1.9, 6, 2.6, 0.22, C.white, 0.6);
      A(0, GEO.box, C.stone, [0, 3.35, 0], [0, 0, 0], [7.4, 0.35, 5.0]); A(1, GEO.box, WT2, [0, 3.35, 2.52], [0, 0, 0], [7.4, 0.2, 0.05]); roof(0, 3.5, 0, 5.4, 1.4, 7.8);
      banner(-3.6, 3.4, 5.2); banner(3.6, 3.4, 5.2); A(0, GEO.box, C.woodD, [2.4, 0.9, 2.3], [0, 0, 0], [1.4, 0.08, 0.08]); for (let i = 0; i < 4; i++) A(0, cyl(0.025, 0.025, 4), C.wood, [1.8 + i * 0.4, 1.8, 2.3], [0.1, 0, 0], [1, 3.4, 1]); break;
    case 'stables':
      A(0, GEO.box, C.wood, [0, 1.2, -1.2], [0, 0, 0], [7.0, 2.4, 3.6]); roof(0, 2.4, -1.2, 4.2, 1.3, 7.4); A(0, GEO.box, C.woodD, [-1.5, 0.9, 0.62], [0, 0, 0], [1.2, 1.8, 0.05]); A(0, GEO.box, C.woodD, [1.5, 0.9, 0.62], [0, 0, 0], [1.2, 1.8, 0.05]);
      for (let i = 0; i < 9; i++) A(0, cyl(0.06, 0.07, 4), C.woodD, [-3.6 + i * 0.9, 0.55, 3.4], [0, 0, 0], [1, 1.1, 1]); A(0, GEO.box, C.wood, [0, 0.8, 3.4], [0, 0, 0], [7.4, 0.08, 0.08]);
      A(0, cyl(0.5, 0.5, 10), C.straw, [2.9, 0.5, 1.6], [0, 0, Math.PI / 2], [1, 1, 1]); A(0, cyl(0.5, 0.5, 10), C.straw, [2.3, 0.5, 2.3], [0, 0.7, Math.PI / 2], [1, 1, 1]); banner(-3.5, 1.5, 4); break;
    case 'workshop':
      for (const [x, z] of [[-3, -2], [3, -2], [-3, 1.5], [3, 1.5]]) A(0, GEO.box, C.woodD, [x, 1.4, z], [0, 0, 0], [0.25, 2.8, 0.25]); roof(0, 2.8, -0.25, 4.6, 1.2, 7);
      for (let i = 0; i < 5; i++) A(0, cyl(0.22, 0.22, 7), C.wood, [-2.4, 0.22 + (i > 2 ? 0.4 : 0), 2.6 + (i % 3) * 0.45 - (i > 2 ? 0.2 : 0)], [0, 0, Math.PI / 2], [1, 2.4, 1]);
      A(0, GEO.box, C.wood, [0.8, 0.5, -0.4], [0, 0.3, 0], [2.2, 0.3, 3]); A(0, GEO.box, C.woodD, [0.8, 1.4, -0.9], [-0.7, 0.3, 0], [0.18, 2.2, 0.18]); A(1, GEO.box, WT, [3, 3.3, 1.5], [0, 0, 0], [0.05, 0.6, 0.9]); break;
    case 'tower': {
      if (tier === 1) {
        A(0, GEO.box, C.grey, [0, 0.55, 0], [0, 0, 0], [2.8, 1.1, 2.8]); for (const [x, z] of [[-1.1, -1.1], [1.1, -1.1], [-1.1, 1.1], [1.1, 1.1]]) A(0, GEO.box, C.wood, [x, 3.0, z], [0, 0, 0], [0.25, 4.2, 0.25]);
        A(0, GEO.box, C.woodD, [0, 3.0, 0], [0, 0.78, 0], [0.12, 4.2, 0.12]); A(0, GEO.box, C.wood, [0, 5.15, 0], [0, 0, 0], [3.1, 0.22, 3.1]);
        for (const [x, z, w, d] of [[0, -1.5, 3.1, 0.12], [0, 1.5, 3.1, 0.12], [-1.5, 0, 0.12, 3.1], [1.5, 0, 0.12, 3.1]]) A(0, GEO.box, C.woodD, [x, 5.6, z], [0, 0, 0], [w, 0.7, d]);
        A(0, GEO.pyr, C.straw, [0, 7.0, 0], [0, Math.PI / 4, 0], [2.3, 1.6, 2.3]); A(1, GEO.box, WT, [0.5, 8.0, 0], [0, 0, 0], [0.8, 0.5, 0.04]); A(0, cyl(0.04, 0.04), C.woodD, [0, 8.0, 0], [0, 0, 0], [1, 1.0, 1]);
      } else {
        A(0, GEO.box, C.stone, [0, 3.4, 0], [0, 0, 0], [2.9, 6.8, 2.9]); A(0, GEO.box, 0xbdb39d, [0, 0.5, 0], [0, 0, 0], [3.3, 1.0, 3.3]); A(0, GEO.box, C.stone, [0, 6.95, 0], [0, 0, 0], [3.4, 0.3, 3.4]);
        crenels(0, 0, 3.2, 3.2, 7.35, C.stone); A(0, GEO.box, 0x2a1a12, [0, 1.0, 1.46], [0, 0, 0], [0.8, 1.6, 0.05]); A(0, GEO.box, 0x2a1a12, [0, 4.2, 1.46], [0, 0, 0], [0.3, 0.7, 0.05]);
        A(1, GEO.box, WT, [1.47, 4.8, 0], [0, 0, 0], [0.05, 2.4, 1.0]); A(0, GEO.box, C.gold, [1.5, 4.8, 0], [0, 0, 0], [0.04, 0.25, 0.25]);
        if (tier === 3) { A(0, GEO.box, C.woodD, [0, 7.6, 0], [0, 0, 0], [0.5, 0.5, 2.2]); A(0, GEO.box, C.wood, [0, 7.9, 0.7], [0, 0, 0], [2.6, 0.18, 0.18]); A(0, GEO.box, C.woodD, [0, 8.3, 0], [0, 0, 0], [0.3, 0.6, 0.3]); A(0, cyl(0.05, 0.05), C.iron, [0, 7.95, 1.2], [Math.PI / 2, 0, 0], [1, 1.3, 1]); }
        if (tier === 4) { A(0, GEO.box, C.wood, [-0.6, 8.2, 0], [0, 0, 0], [0.2, 1.3, 0.2]); A(0, GEO.box, C.wood, [0.6, 8.2, 0], [0, 0, 0], [0.2, 1.3, 0.2]); A(0, GEO.box, C.woodD, [0, 8.6, -0.4], [-0.9, 0, 0], [0.18, 2.4, 0.18]); A(0, GEO.sph, C.grey, [0, 9.3, -1.0], [0, 0, 0], [0.3, 0.3, 0.3]); }
      } break; }
    case 'citadel': {
      const S = C.sand, Pl = C.plaster;
      for (const [x, z, w, d] of [[0, -5.6, 11.4, 0.9], [-5.6, 0, 0.9, 11.4], [5.6, -2.8, 0.9, 5.8], [5.6, 3.6, 0.9, 4.2], [-2.6, 5.6, 6.2, 0.9], [3.8, 5.6, 3.8, 0.9]]) { A(0, GEO.box, S, [x, 2.4, z], [0, 0, 0], [w, 4.8, d]); }
      for (const [x, z] of [[-5.6, -5.6], [5.6, -5.6], [-5.6, 5.6], [5.6, 5.6], [5.6, 0.6], [0.9, 5.6]]) { A(0, GEO.box, S, [x, 3.3, z], [0, 0, 0], [2.2, 6.6, 2.2]); crenels(x, z, 2.1, 2.1, 6.85, S); }
      A(0, GEO.box, Pl, [-0.8, 3.6, -0.9], [0, 0, 0], [5.2, 7.2, 5.0]); A(0, GEO.box, S, [-0.8, 7.35, -0.9], [0, 0, 0], [5.6, 0.3, 5.4]); crenels(-0.8, -0.9, 5.4, 5.2, 7.7, Pl);
      A(0, GEO.box, Pl, [2.6, 1.5, 2.5], [0, 0, 0], [3.0, 3.0, 3.0]); A(0, GEO.box, Pl, [-3.4, 1.2, 3.0], [0, 0, 0], [2.4, 2.4, 2.6]);
      A(0, GEO.box, 0x2a1a12, [-0.8, 1.2, 1.62], [0, 0, 0], [1.2, 2.4, 0.06]); for (const x of [-2.6, -0.8, 1.0]) A(0, GEO.box, 0x2a1a12, [x, 5.2, 1.62], [0, 0, 0], [0.35, 0.8, 0.06]);
      banner(-0.8, -0.9, 10.2); banner(5.6, -5.6, 8.6); banner(-5.6, 5.6, 8.6); A(1, GEO.box, WT, [-0.8, 4.0, 1.66], [0, 0, 0], [1.5, 2.0, 0.04]); break; }
    case 'pbarracks': A(0, GEO.box, C.plaster, [0, 1.4, -1.0], [0, 0, 0], [7.2, 2.8, 3.6]); A(0, GEO.box, C.sand, [0, 2.9, -1.0], [0, 0, 0], [7.4, 0.25, 3.8]);
      for (const [x, z, w, d] of [[-3.5, 1.8, 0.4, 2.4], [3.5, 1.8, 0.4, 2.4], [-2.2, 3.0, 2.6, 0.4], [2.2, 3.0, 2.6, 0.4]]) A(0, GEO.box, C.sand, [x, 0.8, z], [0, 0, 0], [w, 1.6, d]);
      for (let i = 0; i < 5; i++) A(1, cyl(0.35, 0.35, 10), WT, [-2.6 + i * 1.3, 1.8, 0.82], [Math.PI / 2, 0, 0], [1, 0.05, 1]); banner(3.4, -2.6, 4.8); break;
    case 'pens': for (const [x, z, w, d] of [[0, -3.5, 7.6, 0.5], [-3.6, 0, 0.5, 7.4], [3.6, 0, 0.5, 7.4], [-2.4, 3.5, 3, 0.5], [2.4, 3.5, 3, 0.5]]) A(0, GEO.box, C.sand, [x, 0.9, z], [0, 0, 0], [w, 1.8, d]);
      A(0, GEO.box, C.wood, [0, 1.6, -2.4], [0, 0, 0], [6.6, 0.2, 2.0]); for (const x of [-3, 0, 3]) A(0, GEO.box, C.woodD, [x, 0.8, -1.5], [0, 0, 0], [0.2, 1.6, 0.2]);
      A(0, cyl(0.6, 0.6, 10), C.straw, [2.2, 0.6, 1.8], [0, 0, Math.PI / 2], [1, 1.2, 1]); banner(-3.4, 3.4, 4.6); break;
    case 'ptower': A(0, GEO.box, C.sand, [0, 4.0, 0], [0, 0, 0], [2.8, 8.0, 2.8]); A(0, GEO.box, C.sand, [0, 8.15, 0], [0, 0, 0], [3.2, 0.3, 3.2]); crenels(0, 0, 3.0, 3.0, 8.55, C.sand); A(0, GEO.box, 0x2a1a12, [0, 5, 1.41], [0, 0, 0], [0.3, 0.8, 0.05]); A(1, GEO.box, WT, [1.42, 6, 0], [0, 0, 0], [0.05, 2.0, 0.9]); break;
    case 'temple': A(0, GEO.box, C.sand, [0, 0.3, 0], [0, 0, 0], [5.6, 0.6, 5.6]); A(0, GEO.box, C.sand, [0, 0.75, 0], [0, 0, 0], [4.6, 0.4, 4.6]); A(0, GEO.box, C.plaster, [0, 2.4, -0.6], [0, 0, 0], [3.4, 3.0, 2.8]);
      cols(-1.2, 1.2, 1.4, 2, 3.0, 0.3, C.sand, 0.9); A(0, GEO.box, C.sand, [0, 4.05, 0.1], [0, 0, 0], [3.8, 0.35, 4.2]); A(0, GEO.pyr, C.sand, [1.9, 1.9, 1.9], [0, Math.PI / 4, 0], [0.35, 2.6, 0.35]); A(1, GEO.box, WT, [0, 3.2, 0.82], [0, 0, 0], [1.0, 0.6, 0.04]); break;
    case 'phouse': A(0, GEO.box, C.plaster, [-0.6, 1.0, -0.5], [0, 0, 0], [2.4, 2.0, 2.2]); A(0, GEO.box, C.plaster, [0.9, 0.75, 0.8], [0, 0, 0], [1.8, 1.5, 1.8]); A(0, GEO.box, 0x2a1a12, [-0.6, 0.6, 0.62], [0, 0, 0], [0.5, 1.0, 0.05]); A(1, GEO.box, WT2, [0.9, 1.55, 0.8], [0, 0, 0], [1.9, 0.1, 1.9]); break;
    case 'eryx': eryxSanctuary(A); break;
    case 'merccamp': for (const [x, z, r] of [[-2, -2, 0.3], [2, -2.2, -0.2], [-2.4, 1.6, 1.6], [2.2, 1.8, 1.4]]) tent(x, z, 0.9, 1, r);
      for (let i = 0; i < 24; i++) { const a = i / 24 * TAU; if (Math.abs(a - Math.PI / 2) < 0.3) continue; A(0, cyl(0.1, 0.12, 5), C.woodD, [Math.cos(a) * 3.8, 0.6, Math.sin(a) * 3.8], [0, 0, 0], [1, 1.2, 1]); }
      A(0, cyl(0.5, 0.6, 8), C.grey, [0, 0.12, 0.2], [0, 0, 0], [1, 0.25, 1]); banner(0.8, 3.6, 4); for (let i = 0; i < 3; i++) A(1, cyl(0.38, 0.38, 10), WT, [-1 + i * 0.8, 0.6, -0.2], [Math.PI / 2 - 0.3, 0, 0], [1, 0.05, 1.5]); break;
  }
  return { b, t };
}
