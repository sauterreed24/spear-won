// ===== soldiers: anatomy, period kit per unit, horses, elephants, chariots, engines =====
// Every vertex carries a bone id, joint pivots, a rig origin (aAux) and a material code, packed as aPM = bone + 64 * material + 1024 * kit variant.
// Materials: 0 cloth, 1 bronze, 2 iron, 3 gold, 4 silver, 5 leather, 6 skin, 7 wood, 8 hair, 9 horse coat, 10 dyed tunic (each man his own dye),
// 11 cloth dyed in the side's colour, 12 linen. Kit variants 1-4 appear on only some men of a company (kitShown in the figure shader).
const FIGM = {};
let BONE = 0, BPIV = [0, 0, 0], BPIV2 = [0, 0, 0], ORG = [0, 0, 0], SEG = 8, VARC = 0;
const _qm = new THREE.Matrix4(), _qe = new THREE.Euler(), _qq = new THREE.Quaternion(), _qv = new THREE.Vector3(), _qs = new THREE.Vector3(), _qc = new THREE.Color();
function Q(geo, color, pos = [0, 0, 0], rot = [0, 0, 0], scl = [1, 1, 1], mat = 0, cell = 0, order = 'XYZ') {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  _qe.set(rot[0], rot[1], rot[2], order); _qq.setFromEuler(_qe); _qm.compose(_qv.set(pos[0], pos[1], pos[2]), _qq, _qs.set(scl[0], scl[1], scl[2])); g.applyMatrix4(_qm);
  return tag(g, color, mat, cell);
}
function tag(g, color, mat = 0, cell = 0) {
  const n = g.attributes.position.count; _qc.setHex(color); const col = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { col[i * 3] = _qc.r; col[i * 3 + 1] = _qc.g; col[i * 3 + 2] = _qc.b; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); uvCell(g, cell, !!cell);
  const f1 = (v) => { const a = new Float32Array(n); a.fill(v); return new THREE.BufferAttribute(a, 1); }, f3 = (v) => { const a = new Float32Array(n * 3); for (let i = 0; i < n; i++) a.set(v, i * 3); return new THREE.BufferAttribute(a, 3); };
  const isLowLeg = BONE >= 17 && BONE <= 20; g.setAttribute('aPM', f1(BONE + mat * 64 + VARC * 1024)); g.setAttribute('aPivot', f3(BPIV)); g.setAttribute('aAux', f3(isLowLeg ? BPIV2 : ORG));
  return g;
}
function mergeF(list) {
  const names = ['position', 'normal', 'color', 'uv', 'aPM', 'aPivot', 'aAux']; let n = 0; for (const g of list) { if (g.index) throw new Error('indexed part in figure'); n += g.attributes.position.count; }
  const m = new THREE.BufferGeometry();
  for (const nm of names) { const sz = list[0].attributes[nm].itemSize, arr = new Float32Array(n * sz); let o = 0; for (const g of list) { arr.set(g.attributes[nm].array, o); o += g.attributes[nm].array.length; } m.setAttribute(nm, new THREE.BufferAttribute(arr, sz)); }
  m.computeBoundingSphere(); return m;
}
const B = (id, piv, piv2) => { BONE = id; if (piv) BPIV = piv; if (piv2) BPIV2 = piv2; };
const KV = (v, fn) => { const o = VARC; VARC = v; fn(); VARC = o; }; // parts built inside fn show only on the men whose kit roll picks variant v
const CY = (rt, rb, s) => new THREE.CylinderGeometry(rt, rb, 1, s || SEG, 1);
const SP = (w = SEG + 2, h = SEG, ps = 0, pl = TAU, ts = 0, tl = Math.PI) => new THREE.SphereGeometry(1, w, h, ps, pl, ts, tl);
const BX = () => new THREE.BoxGeometry(1, 1, 1);
const PL = () => new THREE.PlaneGeometry(1, 1);
const CN = (s) => new THREE.ConeGeometry(1, 1, s || SEG);
// capsule-like limb between two points (rest pose); rz scales the cross-section front to back
function limb(A, team, a, b, r0, r1, col, mat = 6, seg, rz = 1) {
  const dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], L = Math.hypot(dx, dy, dz);
  const g = CY(r1, r0, seg).toNonIndexed(); if (rz !== 1) g.scale(1, 1, rz); const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(dx, dy, dz).normalize());
  const m = new THREE.Matrix4().compose(new THREE.Vector3((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2), q, new THREE.Vector3(1, L, 1)); g.applyMatrix4(m);
  A(team, tag(g, col, mat));
}
// a tapered tube along a smooth path: trunks, tusks, tails (r0 at the start, r1 at the end)
function tube(pts, r0, r1, segs, rad, rz = 1) {
  const path = new THREE.CatmullRomCurve3(pts.map(p => new THREE.Vector3(p[0], p[1], p[2]))), g = new THREE.TubeGeometry(path, segs, 1, rad, false), P = g.attributes.position, c = new THREE.Vector3();
  for (let i = 0; i <= segs; i++) { const t = i / segs, r = r0 + (r1 - r0) * t; path.getPointAt(t, c); for (let j = 0; j <= rad; j++) { const k = i * (rad + 1) + j; P.setXYZ(k, c.x + (P.getX(k) - c.x) * r, c.y + (P.getY(k) - c.y) * r, c.z + (P.getZ(k) - c.z) * r * rz); } }
  g.computeVertexNormals(); return g;
}
// ---- pose math mirrored from the GLSL rig: model attachments in the posed stance, then convert to rest coordinates ----
const RIGJ = { SH_L: [0.225, 1.53, 0], EL_L: [0.255, 1.25, 0.03], SH_R: [-0.225, 1.53, 0], EL_R: [-0.255, 1.25, 0.03], WR: [0.265, 0.99, 0.04] }; // a figure facing +z has its left hand at +x
function aboutM(pv, ex, ey, ez) { const T = new THREE.Matrix4().makeTranslation(pv[0], pv[1], pv[2]), R = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(ex, ey, ez, 'YXZ')), Ti = new THREE.Matrix4().makeTranslation(-pv[0], -pv[1], -pv[2]); return T.multiply(R).multiply(Ti); }
function poseM(side, ua, fa, fy = 0) {
  const o = ORG, sh = side === 'L' ? RIGJ.SH_L : RIGJ.SH_R, el = side === 'L' ? RIGJ.EL_L : RIGJ.EL_R;
  return aboutM([sh[0] + o[0], sh[1] + o[1], sh[2] + o[2]], ua[0], -ua[1], -ua[2]).multiply(aboutM([el[0] + o[0], el[1] + o[1], el[2] + o[2]], fa, fy, 0));
}
function toRest(g, side, ua, fa, fy = 0) { g.applyMatrix4(poseM(side, ua, fa, fy).invert()); return g; }
// default stances (match the shader with lvl = wk = guard = 0): upper arm, forearm bend, forearm turn
const POSE = { shieldL: [[-0.55, 0, 0.22], -0.95, -0.85], bowL: [[-0.35, 0, 0.12], -0.3, 0], pikeL: [[-0.85, 0, 0.1], -0.7, 0] };
// ======================= the human =======================
// o: skin, hair, beard (or [beard, other beard] split across the company), tunic (a dye; tunicFixed keeps every man in it), tunicLen,
// armour {type, col, ptery, ptery2, trim, flap}, greaves ('some' for half the men), feet, trousers, helm {type, col, crest (null: the side's colour), crestKind},
// shield {type, face, team (face in the side's colour), band (a painted band in the side's colour), cell}, weapon, cloak (true or null: the side's colour), border
let DET = true, DET2 = true;
function human(o, org = [0, 0, 0], seated = false) {
  const b = [], t = []; const A = (team, g) => (team ? t : b).push(g); ORG = org; const [ox, oy, oz] = org;
  const skin = o.skin ?? 0x8a5034, tunic = o.tunic ?? 0x6a160c, tm = o.tunicFixed ? 0 : 10;
  const at = (x, y, z) => [x + ox, y + oy, z + oz];
  const lc = o.trousers ?? skin, lm = o.trousers ? 0 : 6;
  // --- legs ---
  if (!seated) {
    for (const s of [-1, 1]) {
      const L = s > 0, hip = at(0.1 * s, 0.95, 0), knee = at(0.1 * s, 0.52, 0.03), ank = at(0.1 * s, 0.1, 0.0);
      B(L ? 1 : 2); limb(A, 0, hip, knee, 0.082, 0.056, lc, lm, SEG, 1.05);
      if (DET) { A(0, Q(SP(8, 6), lc, at(0.1 * s, 0.76, 0.035), [0.08, 0, 0], [0.074, 0.17, 0.07], lm)); A(0, Q(SP(7, 5), lc, at(0.125 * s, 0.71, 0.0), [0, 0, -0.1 * s], [0.048, 0.13, 0.056], lm)); }
      if (o.trousers) A(0, Q(CY(0.066, 0.064), o.trousers, at(0.1 * s, 0.56, 0.02), [0, 0, 0], [1, 0.12, 1], 0, o.check ? ATL.cell.checker : 0));
      B(L ? 3 : 4); limb(A, 0, knee, ank, 0.054, 0.034, lc, lm, SEG, 1.1);
      const calf = () => A(0, Q(SP(8, 6), lc, at(0.1 * s, 0.37, -0.024), [-0.05, 0, 0], [0.05, 0.11, 0.052], lm));
      const grv = () => { const gc = o.greavesC ?? C.bronze, gm = gc === C.gold ? 3 : gc === 0xd8dde4 ? 4 : 1; A(0, Q(CY(0.061, 0.043, SEG), gc, at(0.1 * s, 0.32, 0.012), [0.04, 0, 0], [1, 0.38, 1.08], gm)); if (DET) A(0, Q(SP(8, 6), gc, at(0.1 * s, 0.37, -0.016), [-0.05, 0, 0], [0.058, 0.115, 0.058], gm)); A(0, Q(SP(7, 5), gc, at(0.1 * s, 0.53, 0.05), [0, 0, 0], [0.058, 0.06, 0.05], gm)); };
      if (o.greaves === 'some') { KV(3, grv); if (DET) KV(4, calf); } else if (o.greaves) grv(); else if (DET) calf();
      A(0, Q(SP(7, 5), lc, knee, [0, 0, 0], [0.058, 0.056, 0.062], lm));
      const fc = o.feet === 'bare' ? skin : o.feet === 'boot' ? 0x4a3020 : 0x6b4a2c, fm = o.feet === 'bare' ? 6 : 5;
      if (DET) { A(0, Q(SP(8, 6), fc, at(0.1 * s, 0.042, 0.09), [0, 0, 0], [0.047, 0.04, 0.11], fm)); A(0, Q(SP(7, 5), fc, at(0.1 * s, 0.055, -0.02), [0, 0, 0], [0.042, 0.052, 0.055], fm)); A(0, Q(BX(), o.feet === 'bare' ? 0x5a3a22 : fc, at(0.1 * s, 0.012, 0.045), [0, 0, 0], [0.085, 0.024, 0.22], 5)); }
      else A(0, Q(BX(), fc, at(0.1 * s, 0.045, 0.05), [0, 0, 0], [0.09, 0.07, 0.23], fm));
      if (o.feet === 'boot' || o.feet === 'krepis') A(0, Q(CY(0.044, 0.042), fc, at(0.1 * s, 0.15, 0.0), [0, 0, 0], [1, 0.14, 1.1], 5));
      if (DET2 && o.feet === 'krepis') { for (const y of [0.09, 0.14, 0.2]) A(0, Q(new THREE.TorusGeometry(0.045, 0.006, 4, 10), 0x3a2414, at(0.1 * s, y, 0.0), [Math.PI / 2, 0, 0], [1, 1.1, 1], 5)); }
    }
  } else {
    // seated rider: thighs forward over the horse, shins down its flanks (static with the horse)
    B(0); for (const s of [-1, 1]) { limb(A, 0, at(0.12 * s, 0.95, 0.0), at(0.27 * s, 0.82, 0.36), 0.08, 0.06, lc, lm); limb(A, 0, at(0.27 * s, 0.82, 0.36), at(0.28 * s, 0.4, 0.26), 0.054, 0.036, lc, lm); A(0, Q(SP(7, 5), lc, at(0.27 * s, 0.82, 0.36), [0, 0, 0], [0.058, 0.058, 0.062], lm)); A(0, Q(BX(), o.feet === 'bare' ? skin : 0x6b4a2c, at(0.28 * s, 0.35, 0.31), [0.5, 0, 0], [0.08, 0.06, 0.2], 5)); if (o.greaves) A(0, Q(CY(0.06, 0.045), C.bronze, at(0.28 * s, 0.6, 0.31), [0.22, 0, 0], [1, 0.36, 1.05], 1)); }
  }
  // --- pelvis, tunic skirt and pteruges (static) ---
  B(0);
  const tl = o.tunicLen ?? 0.3, ar = o.armour || { type: 'none' }, armoured = ar.type === 'lino' || ar.type === 'muscle' || ar.type === 'mail' || ar.type === 'triple';
  A(0, Q(CY(0.168, 0.2 + tl * 0.1, SEG + 3), tunic, at(0, 0.995 - tl / 2, 0), [0, 0, 0], [1, tl, 0.8], tm));
  if (o.border || o.borderTeam) A(o.borderTeam ? 1 : 0, Q(new THREE.CylinderGeometry(0.203 + tl * 0.1, 0.204 + tl * 0.1, 1, SEG + 3, 1, true), o.borderTeam ? WT : o.border, at(0, 0.995 - tl + 0.035, 0), [0, 0, 0], [1, 0.07, 0.81], o.borderTeam ? 11 : 0));
  // pteruges: linen strips hanging in two staggered rows from the corselet (flat cards facing out; the skirt fills behind them)
  if (ar.ptery) {
    const n = DET ? 14 : 10, rows = DET ? 2 : 1, pm = ar.ptery === C.bronze ? 1 : 12;
    for (let row = 0; row < rows; row++) for (let i = 0; i < n; i++) { const a = (i + row * 0.5) / n * TAU, r = 0.198 - row * 0.012, h = row ? 0.15 : 0.17;
      A(0, Q(PL(), row ? (ar.ptery2 ?? ar.ptery) : ar.ptery, at(Math.sin(a) * r, 1.0 - h / 2 - 0.02 - row * 0.05, Math.cos(a) * r * 0.86), [-0.14, a, 0], [0.074, h, 1], row && ar.ptery2 ? 0 : pm, 0, 'YXZ')); }
  }
  // --- torso (bone 5): chest wider than the waist, rounded shoulders ---
  B(5);
  if (!armoured) { A(0, Q(CY(0.198, 0.165, SEG + 3), tunic, at(0, 1.27, 0), [0, 0, 0], [1, 0.5, 0.72], tm)); A(0, Q(SP(SEG + 3, 6), tunic, at(0, 1.455, -0.005), [0, 0, 0], [0.212, 0.095, 0.152], tm)); if (DET) A(0, Q(BX(), tunic, at(0, 1.035, 0.0), [0, 0, 0], [0.33, 0.05, 0.24], tm)); }
  if (ar.type === 'lino') { // linen corselet: the tube round the body, the shoulder yoke folded forward and tied down on the chest
    const lin = ar.col ?? 0xefe6cf;
    A(0, Q(CY(0.209, 0.176, SEG + 3), lin, at(0, 1.245, 0), [0, 0, 0], [1, 0.45, 0.76], 12));
    A(0, Q(SP(SEG + 3, 6), lin, at(0, 1.452, -0.005), [0, 0, 0], [0.218, 0.088, 0.16], 12));
    for (const s of [-1, 1]) A(0, Q(BX(), ar.flap ?? lin, at(0.105 * s, 1.512, -0.01), [0, 0, s * 0.2], [0.12, 0.028, 0.27], ar.flap ? 0 : 12));
    if (ar.trim) { const tmm = ar.trim === C.bronze || ar.trim === C.gold ? 1 : 0; A(0, Q(new THREE.CylinderGeometry(0.179, 0.178, 1, SEG + 3, 1, true), ar.trim, at(0, 1.04, 0), [0, 0, 0], [1, 0.04, 0.77], tmm)); A(0, Q(new THREE.CylinderGeometry(0.205, 0.204, 1, SEG + 3, 1, true), ar.trim, at(0, 1.4, 0), [0, 0, 0], [1, 0.026, 0.77], tmm)); }
    if (ar.scales) A(0, Q(new THREE.CylinderGeometry(0.2, 0.188, 1, SEG + 3, 1, true), ar.scales, at(0, 1.17, 0), [0, 0, 0], [1, 0.16, 0.78], 4, ATL.cell.checker));
    if (DET) { for (const s2 of [-1, 1]) { A(0, Q(BX(), ar.flap ?? lin, at(0.09 * s2, 1.445, 0.125), [0.25, 0, s2 * 0.12], [0.064, 0.1, 0.018], ar.flap ? 0 : 12)); A(0, Q(SP(5, 4), ar.trim ?? 0x580610, at(0.09 * s2, 1.395, 0.145), [0, 0, 0], [0.016, 0.016, 0.01], 0)); }
      A(0, Q(CY(0.04, 0.04, 12), C.gold, at(0, 1.3, 0.162), [Math.PI / 2 - 0.12, 0, 0], [1, 0.02, 1], 3)); if (DET2) A(0, Q(SP(6, 5), 0x6a4a2a, at(0, 1.3, 0.168), [0, 0, 0], [0.02, 0.022, 0.01], 1));
      for (const s2 of [-1, 1]) A(0, Q(BX(), ar.trim ?? lin, at(0.195 * s2, 1.2, 0.04), [0, 0, 0], [0.012, 0.3, 0.03], ar.trim ? 0 : 12)); }
  } else if (ar.type === 'muscle') {
    const mc = ar.col ?? C.bronze, mm = mc === C.gold ? 3 : mc === 0xc9ccd2 ? 4 : 1;
    A(0, Q(CY(0.212, 0.176, SEG + 3), mc, at(0, 1.25, 0), [0, 0, 0], [1, 0.48, 0.76], mm)); A(0, Q(SP(SEG + 3, 6), mc, at(0, 1.458, -0.005), [0, 0, 0], [0.222, 0.088, 0.162], mm));
    for (const s of [-1, 1]) A(0, Q(SP(8, 6), mc, at(0.085 * s, 1.37, 0.105), [0, 0, 0], [0.09, 0.068, 0.065], mm));
    for (let i = 0; i < 3; i++) for (const s of [-1, 1]) A(0, Q(SP(6, 4), mc, at(0.045 * s, 1.24 - i * 0.062, 0.135), [0, 0, 0], [0.04, 0.028, 0.025], mm));
    if (DET) { A(0, Q(new THREE.CylinderGeometry(0.212, 0.21, 1, SEG + 3, 1, true), mc, at(0, 1.035, 0), [0, 0, 0], [1, 0.03, 0.78], mm)); for (const s of [-1, 1]) A(0, Q(SP(6, 4), mc, at(0.12 * s, 1.5, 0.1), [0, 0, 0.3 * s], [0.064, 0.02, 0.028], mm)); if (DET2) for (const s of [-1, 1]) A(0, Q(SP(5, 4), C.gold, at(0.09 * s, 1.515, 0.11), [0, 0, 0], [0.015, 0.015, 0.011], 3)); }
  } else if (ar.type === 'triple') { // Samnite triple-disc cuirass on a leather corselet
    A(0, Q(CY(0.206, 0.174, SEG + 3), 0x6b4a2c, at(0, 1.26, 0), [0, 0, 0], [1, 0.46, 0.75], 5)); A(0, Q(SP(SEG + 3, 6), 0x6b4a2c, at(0, 1.455, -0.005), [0, 0, 0], [0.215, 0.088, 0.155], 5));
    for (const [x, y] of [[-0.068, 1.37], [0.068, 1.37], [0, 1.24]]) A(0, Q(CY(0.064, 0.064, 12), C.bronze, at(x, y, 0.152), [Math.PI / 2, 0, 0], [1, 0.02, 1], 1));
    A(0, Q(new THREE.CylinderGeometry(0.188, 0.18, 1, SEG + 3, 1, true), C.bronze, at(0, 1.06, 0), [0, 0, 0], [1, 0.09, 0.78], 1));
  } else if (ar.type === 'mail') {
    A(0, Q(CY(0.21, 0.19, SEG + 3), 0x8c9096, at(0, 1.2, 0), [0, 0, 0], [1, 0.58, 0.77], 2)); A(0, Q(SP(SEG + 3, 6), 0x8c9096, at(0, 1.455, -0.005), [0, 0, 0], [0.222, 0.088, 0.16], 2));
    for (const s of [-1, 1]) A(0, Q(BX(), 0x8c9096, at(0.105 * s, 1.512, 0.0), [0, 0, s * 0.2], [0.13, 0.03, 0.27], 2));
  } else if (ar.type === 'pectoral') { A(0, Q(BX(), C.bronze, at(0, 1.33, 0.13), [0.1, 0, 0], [0.18, 0.18, 0.02], 1)); }
  if (o.belt) A(0, Q(CY(0.18, 0.178, SEG + 3), o.belt, at(0, 1.04, 0), [0, 0, 0], [1, 0.05, 0.78], o.belt === C.bronze ? 1 : 5));
  if (o.baldric) A(0, Q(BX(), 0x5a3a22, at(0, 1.3, 0.02), [0, 0, -0.75], [0.035, 0.58, 0.38], 5));
  if (o.torc) A(0, Q(new THREE.TorusGeometry(0.068, 0.013, 6, 12), C.gold, at(0, 1.555, 0.02), [Math.PI / 2 + 0.2, 0, 0], [1, 1, 1], 3));
  if (o.quiver) { A(0, Q(CY(0.055, 0.045, 8), 0x7a4a26, at(-0.1, 1.32, -0.18), [0.35, 0, 0.35], [1, 0.6, 1], 5)); for (let i = 0; i < 4; i++) A(0, Q(BX(), 0xe8e0d0, at(-0.18 - i * 0.015, 1.65, -0.3 + i * 0.01), [0.35, 0, 0.35], [0.028, 0.1, 0.014])); }
  if (o.slingWraps) A(o.slingWraps === 'team' ? 1 : 0, Q(new THREE.TorusGeometry(0.205, 0.016, 5, 14), o.slingWraps === 'team' ? WT : 0x8a6a42, at(0, 1.07, 0), [Math.PI / 2, 0, 0], [1, 0.84, 1], o.slingWraps === 'team' ? 11 : 5));
  if (DET && !o.sideSword && (o.weapon === 'spear' || o.weapon === 'sarissa') && o.shield && !seated) { A(0, Q(BX(), 0x3a2a1e, at(0.22, 1.0, -0.04), [-0.55, 0, -0.12], [0.042, 0.38, 0.07], 5)); A(0, Q(BX(), C.bronze, at(0.22, 0.84, -0.13), [-0.55, 0, -0.12], [0.046, 0.04, 0.075], 1)); A(0, Q(BX(), 0x5a3a22, at(0.21, 1.17, 0.07), [-0.55, 0, -0.12], [0.028, 0.11, 0.028], 7)); A(0, Q(BX(), 0x4a3020, at(0.02, 1.3, 0.0), [0, 0, 0.75], [0.026, 0.6, 0.39], 5)); }
  if (o.sideSword) { A(0, Q(BX(), 0x3a2a1e, at(0.215, 1.0, 0.05), [0.35, 0, -0.1], [0.046, 0.4, 0.075], 5)); A(0, Q(BX(), C.bronze, at(0.2, 1.19, 0.12), [0.35, 0, -0.1], [0.11, 0.028, 0.045], 1)); }
  // neck
  B(5); A(0, Q(CY(0.048, 0.056, 8), skin, at(0, 1.595, 0.0), [0, 0, 0], [1, 0.13, 1], 6));
  // --- cloak (bone 11): chlamys pinned at the right shoulder, hanging behind; three bands down its length so it can ripple ---
  if (o.cloak !== undefined && o.cloak !== false) { B(11); const team = o.cloak === true || o.cloak === null, cc = team ? WT : o.cloak, cm = team ? 11 : 0;
    const cl = seated ? 0.5 : 0.86; A(team ? 1 : 0, Q(new THREE.CylinderGeometry(0.2, 0.2 + cl * 0.1, cl, 12, 3, true, Math.PI - 1.2, 2.4), cc, at(0, 1.5 - cl / 2, -0.035), [0.08, 0, 0], [1, 1, 0.82], cm));
    A(team ? 1 : 0, Q(new THREE.CylinderGeometry(0.185, 0.21, 0.1, 12, 1, true, Math.PI - 1.55, 3.1), cc, at(0, 1.5, 0), [0, 0, 0], [1, 1, 0.84], cm));
    A(0, Q(SP(6, 4), C.gold, at(-0.165, 1.5, 0.085), [0, 0, 0], [0.026, 0.026, 0.018], 3)); }
  // --- head (bone 6) ---
  B(6); headParts(A, o, at);
  // --- arms: 7 upper / 8 forearm on the shield side, 9 / 10 on the weapon side ---
  for (const side of ['L', 'R']) {
    const s = side === 'L' ? 1 : -1, sh = at(0.225 * s, 1.53, 0), el = at(0.255 * s, 1.25, 0.03), wr = at(0.265 * s, 0.99, 0.04);
    const armC = o.sleeves ?? skin, armM = o.sleeves ? 0 : 6;
    B(side === 'L' ? 7 : 9); limb(A, 0, sh, el, 0.05, 0.041, armC, armM); A(0, Q(SP(8, 6, 0, TAU, 0, Math.PI * 0.6), o.sleeves ?? tunic, at(0.226 * s, 1.5, 0), [0, 0, -0.12 * s], [0.06, 0.07, 0.058], o.sleeves ? 0 : tm));
    if (!o.sleeves) A(0, Q(new THREE.CylinderGeometry(0.058, 0.054, 1, 8, 1, true), tunic, at(0.231 * s, 1.43, 0.005), [0, 0, 0.08 * s], [1, 0.14, 1], tm)); // the tunic's short sleeve
    if (DET) A(0, Q(SP(8, 6), armC, at(0.243 * s, 1.37, 0.025), [0, 0, 0.08 * s], [0.045, 0.09, 0.044], armM));
    B(side === 'L' ? 8 : 10); limb(A, 0, el, wr, 0.04, 0.03, skin, 6); A(0, Q(SP(6, 5), skin, at(0.268 * s, 0.94, 0.05), [0, 0, 0], [0.034, 0.05, 0.04], 6));
    if (DET) A(0, Q(SP(7, 5), skin, at(0.259 * s, 1.17, 0.04), [0, 0, 0], [0.043, 0.08, 0.042], 6));
    A(0, Q(SP(6, 5), skin, el, [0, 0, 0], [0.042, 0.042, 0.042], 6));
    if (o.bracer) A(0, Q(CY(0.04, 0.035, 8), o.bracer, at(0.262 * s, 1.08, 0.035), [0, 0, 0], [1, 0.14, 1], o.bracer === C.bronze ? 1 : 5));
  }
  // shield on the left forearm, modelled in the guard stance
  if (o.shield) shieldParts(A, o.shield, o.ty === 5 ? POSE.pikeL : POSE.shieldL);
  if (o.bow) { B(8); const bg = []; const bA = (tm2, g) => bg.push(g); bowParts(bA, at); for (const g of bg) A(0, toRest(g, 'L', POSE.bowL[0], POSE.bowL[1], POSE.bowL[2])); }
  // --- weapon (bone 27): modelled upright in the right fist ---
  B(27); weaponParts(A, o, at(-0.265, 0.94, 0.06));
  B(0); return { b, t };
}
function headParts(A, o, at) {
  const skin = o.skin ?? 0x8a5034, hair = o.hair ?? 0x1a0e08, hy = 1.72, hm = o.helm || {};
  A(0, Q(SP(12, 10), skin, at(0, hy, 0.005), [0, 0, 0], [0.09, 0.112, 0.102], 6));
  A(0, Q(SP(8, 6), skin, at(0, hy - 0.072, 0.042), [0, 0, 0], [0.064, 0.048, 0.06], 6)); // jaw
  A(0, Q(BX(), skin, at(0, hy - 0.012, 0.1), [0.25, 0, 0], [0.025, 0.055, 0.032], 6)); // nose
  for (const s of [-1, 1]) { A(0, Q(SP(6, 4), 0x1a120e, at(0.034 * s, hy + 0.012, 0.09), [0, 0, 0], [0.013, 0.009, 0.007])); A(0, Q(BX(), hair, at(0.036 * s, hy + 0.04, 0.092), [0, 0, s * 0.12], [0.04, 0.011, 0.014], 8)); A(0, Q(SP(6, 4), skin, at(0.09 * s, hy, 0.0), [0, 0, 0], [0.016, 0.032, 0.023], 6)); }
  A(0, Q(BX(), 0x7a3a30, at(0, hy - 0.054, 0.091), [0, 0, 0], [0.036, 0.007, 0.01]));
  if (DET) { A(0, Q(BX(), skin, at(0, hy + 0.027, 0.091), [0.1, 0, 0], [0.11, 0.02, 0.02], 6)); for (const s of [-1, 1]) A(0, Q(SP(6, 4), skin, at(0.053 * s, hy - 0.028, 0.073), [0, 0, 0], [0.027, 0.023, 0.023], 6)); }
  // hair and beard
  const open = !hm.type || ['band', 'diadem', 'bare', 'wreath', 'kausia', 'sling', 'none'].includes(hm.type);
  if (open) { A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.6), hair, at(0, hy + 0.0, -0.012), [-0.25, 0, 0], [0.099, 0.12, 0.109], 8)); if (o.longHair) A(0, Q(BX(), hair, at(0, hy - 0.08, -0.085), [0.1, 0, 0], [0.17, 0.19, 0.055], 8)); }
  else A(0, Q(BX(), hair, at(0, hy - 0.06, -0.08), [0.2, 0, 0], [0.11, 0.07, 0.04], 8)); // hair at the nape under the helmet
  if (o.curls) for (let i = 0; i < 7; i++) { const a = -1.4 + i / 6 * 2.8; A(0, Q(SP(5, 4), hair, at(Math.sin(a) * 0.097, hy + 0.055, Math.cos(a) * 0.092 - 0.01), [0, 0, 0], [0.028, 0.028, 0.028], 8)); }
  const beard = (kind) => { const bc = o.beardC ?? hair;
    if (kind === 'full') { A(0, Q(SP(8, 6), bc, at(0, hy - 0.095, 0.056), [0.3, 0, 0], [0.079, 0.075, 0.056], 8)); A(0, Q(BX(), bc, at(0, hy - 0.038, 0.094), [0, 0, 0], [0.064, 0.014, 0.018], 8)); }
    if (kind === 'curled') { for (let i = 0; i < 9; i++) { const x = (i % 3 - 1) * 0.033, y = -0.085 - Math.floor(i / 3) * 0.033; A(0, Q(SP(5, 4), bc, at(x, hy + y, 0.07 - Math.floor(i / 3) * 0.01), [0, 0, 0], [0.023, 0.023, 0.023], 8)); } }
    if (kind === 'short') A(0, Q(SP(8, 6), bc, at(0, hy - 0.08, 0.052), [0.3, 0, 0], [0.073, 0.052, 0.052], 8)); };
  if (Array.isArray(o.beard)) { KV(1, () => beard(o.beard[0])); KV(2, () => beard(o.beard[1])); } else beard(o.beard);
  if (o.moustache) A(0, Q(BX(), o.beardC ?? hair, at(0, hy - 0.043, 0.097), [0, 0, 0], [0.075, 0.013, 0.013], 8));
  helmParts(A, hm, at, hy);
}
// ---- helmets after excavated and painted examples; crests and plumes are horsehair or feathers, in the side's colour unless the kit says otherwise ----
function helmParts(A, h, at, hy) {
  const c = h.col ?? C.bronze, m = c === C.gold ? 3 : c === 0xc9ccd2 || c === 0xd8dde4 ? 4 : c === C.iron ? 2 : 1, B12 = () => { BONE = 12; }, B6 = () => { BONE = 6; };
  const dome = (sy = 0.13, y0 = 0, cut = 0.55) => A(0, Q(SP(12, 8, 0, TAU, 0, Math.PI * cut), c, at(0, hy + y0, 0), [0, 0, 0], [0.112, sy, 0.122], m));
  const crest = (col, kind = 'long', h0 = hy + 0.12) => { B12(); const tmC = col == null, cc = col ?? WT, cm = tmC ? 11 : 8;
    if (kind === 'long') { // a horsehair crest on a bronze holder, its tail falling to the nape
      A(0, Q(BX(), C.bronze, at(0, h0, 0), [0, 0, 0], [0.018, 0.03, 0.15], 1));
      A(tmC ? 1 : 0, Q(new THREE.CylinderGeometry(0.1, 0.1, 0.038, 12, 1, false, 0, Math.PI), cc, at(0, h0 + 0.012, -0.015), [0, Math.PI / 2, Math.PI / 2], [1, 1, 1.25], cm));
      A(tmC ? 1 : 0, Q(BX(), cc, at(0, h0 - 0.06, -0.15), [-0.45, 0, 0], [0.034, 0.21, 0.03], cm)); }
    else if (kind === 'trans') A(tmC ? 1 : 0, Q(new THREE.CylinderGeometry(0.115, 0.115, 0.042, 12, 1, false, 0, Math.PI), cc, at(0, h0 + 0.04, 0), [0, 0, Math.PI / 2], [1, 1, 1], cm));
    else if (kind === 'feathers') { for (const s of [-1, 1]) A(tmC ? 1 : 0, Q(BX(), cc, at(0.085 * s, h0 + 0.1, -0.02), [0, 0, -0.25 * s], [0.022, 0.28, 0.045], tmC ? 11 : 0)); }
    else if (kind === 'tri') { for (const s of [-1, 0, 1]) A(tmC ? 1 : 0, Q(BX(), s || !tmC ? (tmC ? WT : 0x1a1416) : WT, at(0.028 * s, h0 + 0.15, 0), [0, 0, -0.12 * s], [0.02, 0.34, 0.038], tmC ? 11 : 0)); }
    else if (kind === 'plume') { A(tmC ? 1 : 0, Q(SP(6, 6), cc, at(0, h0 + 0.1, -0.05), [0.5, 0, 0], [0.048, 0.15, 0.048], cm)); A(0, Q(CY(0.012, 0.015, 5), C.bronze, at(0, h0 - 0.005, 0), [0, 0, 0], [1, 0.05, 1], 1)); }
    B6(); };
  switch (h.type) {
    case 'phryg': // Thracian/Phrygian: forward-curving apex, peak, cheek-pieces moulded as a beard
      dome(0.135, 0.005);
      A(0, Q(CN(10), c, at(0, hy + 0.13, 0.055), [0.75, 0, 0], [0.06, 0.15, 0.062], m)); A(0, Q(SP(8, 6), c, at(0, hy + 0.15, 0.1), [0, 0, 0], [0.043, 0.043, 0.043], m));
      A(0, Q(BX(), c, at(0, hy + 0.03, 0.112), [0.5, 0, 0], [0.2, 0.011, 0.055], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.09 * s, hy - 0.062, 0.042), [0.12, s * 0.25, s * 0.06], [0.02, 0.12, 0.11], m));
      A(0, Q(BX(), c, at(0, hy - 0.045, -0.108), [-0.4, 0, 0], [0.18, 0.09, 0.018], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long', hy + 0.14); break;
    case 'attic':
      dome(0.125); A(0, Q(BX(), c, at(0, hy + 0.045, 0.108), [0.3, 0, 0], [0.18, 0.028, 0.028], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.092 * s, hy - 0.056, 0.036), [0.15, 0, s * 0.1], [0.02, 0.11, 0.09], m)); A(0, Q(BX(), c, at(0, hy - 0.036, -0.108), [-0.3, 0, 0], [0.18, 0.09, 0.018], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long', hy + 0.115); break;
    case 'cor': // Corinthian, pushed up on the brow
      A(0, Q(SP(12, 9, 0, TAU, 0, Math.PI * 0.62), c, at(0, hy, 0), [0, 0, 0], [0.113, 0.125, 0.123], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.055 * s, hy - 0.055, 0.092), [0, s * 0.35, 0], [0.064, 0.12, 0.018], m)); A(0, Q(BX(), c, at(0, hy, 0.118), [0, 0, 0], [0.018, 0.08, 0.018], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long', hy + 0.115); break;
    case 'boeot': // Boeotian: folded brim, recommended by Xenophon for horsemen
      dome(0.12, 0.02, 0.5);
      A(0, Q(new THREE.CylinderGeometry(0.19, 0.18, 0.045, 14, 1, true), c, at(0, hy + 0.0, 0), [0.04, 0, 0], [1, 1, 1], m));
      for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; A(0, Q(BX(), c, at(Math.sin(a) * 0.172, hy - 0.035, Math.cos(a) * 0.172), [0.5 * Math.cos(a), a, 0], [0.11, 0.075, 0.011], m)); }
      if (h.crest !== undefined) crest(h.crest, 'plume', hy + 0.1); break;
    case 'konos': case 'pilos': // conical felt cap or its bronze copy
      A(0, Q(CN(12), c, at(0, hy + 0.11, -0.01), [0, 0, 0], [0.108, 0.22, 0.118], m)); A(0, Q(CY(0.118, 0.118, 12), c, at(0, hy + 0.02, -0.01), [0, 0, 0], [1, 0.028, 1.05], m)); if (h.crest !== undefined) crest(h.crest, 'plume', hy + 0.13); break;
    case 'kausia': A(0, Q(CY(0.135, 0.135, 14), c, at(0, hy + 0.065, 0), [0, 0, 0], [1, 0.065, 1], 0)); A(0, Q(CY(0.118, 0.135, 14), c, at(0, hy + 0.1, 0), [0, 0, 0], [1, 0.045, 1], 0)); break;
    case 'monte': // Montefortino: top knob, short neck-guard, plumes
      dome(0.135, 0.01); A(0, Q(SP(6, 5), c, at(0, hy + 0.145, 0), [0, 0, 0], [0.022, 0.032, 0.022], m)); A(0, Q(BX(), c, at(0, hy - 0.02, -0.108), [-0.6, 0, 0], [0.18, 0.075, 0.014], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.092 * s, hy - 0.056, 0.036), [0, 0, s * 0.1], [0.018, 0.11, 0.085], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'tri', hy + 0.09); break;
    case 'punic': // Hellenistic-Punic bronze with brow ridge and tall crest
      dome(0.14, 0.01); A(0, Q(BX(), c, at(0, hy + 0.04, 0.112), [0.4, 0, 0], [0.2, 0.018, 0.036], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.092 * s, hy - 0.056, 0.036), [0.1, 0, s * 0.1], [0.02, 0.11, 0.09], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long', hy + 0.13); break;
    case 'iberian': A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.5), 0x4a3424, at(0, hy + 0.02, 0), [0, 0, 0], [0.11, 0.12, 0.12], 5)); A(0, Q(SP(6, 4), 0x4a3424, at(0, hy + 0.135, 0), [0, 0, 0], [0.045, 0.045, 0.045], 5)); if (h.crest !== undefined) crest(h.crest, 'plume', hy + 0.09); break;
    case 'band': A(0, Q(CY(0.104, 0.104, 12), h.col ?? 0xefe6d2, at(0, hy + 0.045, -0.01), [0, 0, 0], [1, 0.032, 1.06], 0)); if (h.feather) { A(0, Q(BX(), h.feather, at(-0.065, hy + 0.16, -0.055), [-0.2, 0, 0.3], [0.022, 0.2, 0.036])); } break;
    case 'diadem': A(0, Q(CY(0.105, 0.105, 12), 0xf4efe2, at(0, hy + 0.05, -0.01), [0, 0, 0], [1, 0.028, 1.06], 0)); A(0, Q(BX(), 0xf4efe2, at(0, hy + 0.028, -0.13), [0.4, 0, 0], [0.02, 0.11, 0.014])); break;
    case 'wreath': for (let i = 0; i < 12; i++) { const a = -1.3 + i / 11 * 2.6, s = i % 2 ? 1 : -1; A(0, Q(SP(4, 3), 0x3c4a16, at(Math.sin(a) * 0.103, hy + 0.055, Math.cos(a) * 0.103 - 0.01), [0, a, 0.5 * s], [0.028, 0.011, 0.017])); } break;
    case 'wolf': A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.55), 0x6a5038, at(0, hy + 0.02, 0), [0, 0, 0], [0.114, 0.128, 0.123], 5)); A(0, Q(BX(), 0x5a4030, at(0, hy - 0.06, -0.12), [0, 0, 0], [0.2, 0.23, 0.035], 5)); for (const s of [-1, 1]) A(0, Q(CN(4), 0x5a4030, at(0.055 * s, hy + 0.14, 0.02), [0, 0, 0], [0.023, 0.055, 0.018], 5)); break;
    case 'sling': A(h.team ? 1 : 0, Q(new THREE.TorusGeometry(0.1, 0.012, 5, 14), h.team ? WT : 0x8a6a42, at(0, hy + 0.055, -0.01), [Math.PI / 2, 0, 0], [1, 1.05, 1], h.team ? 11 : 5)); break;
    case 'lionskin': A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.6), 0xb98a48, at(0, hy + 0.03, -0.01), [0, 0, 0], [0.12, 0.138, 0.128], 5)); A(0, Q(BX(), 0xb98a48, at(0, hy - 0.1, -0.15), [0.1, 0, 0], [0.24, 0.37, 0.035], 5)); break;
  }
}
function shieldParts(A, s, pose) {
  // built facing +z just in front of the posed forearm, then carried back to rest pose
  const parts = []; const sA = (team, g) => parts.push([team, g]);
  const M = poseM('L', pose[0], pose[1], pose[2]), el = new THREE.Vector3(RIGJ.EL_L[0] + ORG[0], RIGJ.EL_L[1] + ORG[1], RIGJ.EL_L[2] + ORG[2]).applyMatrix4(M), wr = new THREE.Vector3(RIGJ.WR[0] + ORG[0], RIGJ.WR[1] + ORG[1], RIGJ.WR[2] + ORG[2]).applyMatrix4(M);
  const hd = new THREE.Vector3(0.268 + ORG[0], 0.94 + ORG[1], 0.05 + ORG[2]).applyMatrix4(M);
  const cx = (el.x + wr.x) / 2, cy = (el.y + wr.y) / 2 + 0.03, cz = Math.max(el.z, wr.z, hd.z) + 0.06;
  const sg = DET ? 20 : 14;
  // a round shield: dished back and edge, a painted (or bronze) face with its device, a bronze lip; band: the outer face painted in the side's colour
  const round = (r, y0, rimC, rimM) => {
    sA(0, Q(CY(r, r * 0.96, sg), rimC, [cx, cy + y0, cz - 0.025], [Math.PI / 2, 0, 0], [1, 0.05, 1], rimM));
    if (s.band) { sA(0, Q(new THREE.CircleGeometry(r * 0.7, sg), s.face ?? C.bronze, [cx, cy + y0, cz + 0.003], [0, 0, 0], [1, 1, 1], s.faceMat ?? 1, s.cell ?? 0)); sA(1, Q(new THREE.RingGeometry(r * 0.68, r * 0.9, sg, 1), WT, [cx, cy + y0, cz + 0.004], [0, 0, 0], [1, 1, 1], 11)); }
    else sA(s.team ? 1 : 0, Q(new THREE.CircleGeometry(r * 0.9, sg), s.team ? WT : s.face ?? C.bronze, [cx, cy + y0, cz + 0.003], [0, 0, 0], [1, 1, 1], s.team ? 11 : s.faceMat ?? 1, s.cell ?? 0));
    sA(0, Q(new THREE.RingGeometry(r * 0.88, r, sg, 1), rimC, [cx, cy + y0, cz + 0.008], [0, 0, 0], [1, 1, 1], rimM));
  };
  const BUILD = {
    aspis: () => { const rc = s.rim ?? C.bronze; round(0.46, 0, rc, rc === C.gold ? 3 : rc === 0xd8dde4 ? 4 : 1); },
    pelte: () => { const rc = s.rim ?? C.bronze; round(0.33, 0.05, rc, rc === C.bronze ? 1 : rc === C.gold ? 3 : 5); },
    small: () => { const rc = s.rim ?? 0x6b4a2c; round(0.23, 0.05, rc, rc === C.bronze ? 1 : 5); sA(0, Q(SP(6, 4), C.bronze, [cx, cy + 0.05, cz + 0.02], [0, 0, 0], [0.045, 0.045, 0.028], 1)); },
    oval: () => { sA(s.band ? 1 : 0, Q(CY(0.4, 0.4, 18), s.band ? WT : s.rim ?? 0x6b4a2c, [cx, cy, cz - 0.02], [Math.PI / 2, 0, 0], [0.7, 0.04, 1.32], s.band ? 11 : 5)); if (s.band) sA(1, Q(new THREE.RingGeometry(0.33, 0.4, 18, 1), WT, [cx, cy, cz + 0.003], [0, 0, 0], [0.7, 1.32, 1], 11));
      sA(s.team ? 1 : 0, Q(new THREE.CircleGeometry(s.band ? 0.34 : 0.38, 18), s.team ? WT : s.face ?? 0xe9e0cc, [cx, cy, cz + 0.002], [0, 0, 0], [0.7, 1.32, 1], s.team ? 11 : 0, s.cell ?? 0)); sA(0, Q(BX(), 0x6b4a2c, [cx, cy, cz + 0.008], [0, 0, 0], [0.035, 0.85, 0.012], 7)); sA(0, Q(SP(8, 6), C.bronze, [cx, cy, cz + 0.02], [0, 0, 0], [0.065, 0.085, 0.035], 1)); },
    scutum: () => { const g = new THREE.CylinderGeometry(0.5, 0.5, 0.9, 12, 1, true, -0.7, 1.4); sA(1, Q(g, WT, [cx, cy, cz - 0.42], [0, 0, 0], [1, 1.28, 1], 11, s.cell ?? ATL.cell.scutumBolt)); sA(0, Q(SP(8, 6), C.iron, [cx, cy, cz + 0.09], [0, 0, 0], [0.09, 0.11, 0.045], 2)); },
    celt: () => { sA(1, Q(CY(0.42, 0.42, 16), WT, [cx, cy - 0.05, cz], [Math.PI / 2, 0, 0], [0.6, 0.035, 1.48], 11, s.cell ?? 0)); sA(0, Q(BX(), 0x5a3a22, [cx, cy - 0.05, cz + 0.03], [0, 0, 0], [0.045, 1.05, 0.025], 7)); sA(0, Q(SP(8, 6), C.iron, [cx, cy - 0.05, cz + 0.045], [0, 0, 0], [0.075, 0.095, 0.035], 2)); },
  };
  (BUILD[s.type] || BUILD.aspis)();
  BONE = 8; for (const [team, g] of parts) { toRest(g, 'L', pose[0], pose[1], pose[2]); retag(g, 8); A(team, g); }
}
function retag(g, bone) { const a = g.attributes.aPM.array; for (let i = 0; i < a.length; i++) a[i] = bone + Math.floor((a[i] + 0.5) / 64) * 64; }
function bowParts(A, at) { // composite bow held out in the left fist (built in the draw stance)
  const cx = 0.275 + ORG[0], cy = 1.49 + ORG[1], cz = 0.6 + ORG[2];
  for (let i = 0; i < 7; i++) { const t = (i - 3) / 3, y = cy + t * 0.46, z = cz - 0.08 * (1 - t * t) + (Math.abs(t) > 0.8 ? 0.04 : 0); A(0, Q(BX(), 0x5a3a20, [cx, y, z], [-(t * 0.5), 0, 0], [0.028, 0.16, 0.028], 7)); }
  A(0, Q(BX(), 0xe8e0d0, [cx, cy, cz - 0.1], [0, 0, 0], [0.006, 0.92, 0.006]));
}
function weaponParts(A, o, H) {
  const w = o.weapon || 'none', [hx, hy, hz] = H; const up = (len, below, r, col, mat) => A(0, Q(CY(r, r, 6), col, [hx, hy + len / 2 - below, hz], [0, 0, 0], [1, len, 1], mat));
  switch (w) {
    case 'spear': up(2.5, 0.7, 0.018, 0x8a6236, 7); A(0, Q(CN(6), C.iron, [hx, hy + 1.92, hz], [0, 0, 0], [0.035, 0.26, 0.022], 2)); A(0, Q(CN(6), C.bronze, [hx, hy - 0.76, hz], [Math.PI, 0, 0], [0.02, 0.12, 0.02], 1)); break;
    case 'sarissa': up(5.4, 1.4, 0.02, 0x8f6a3c, 7); A(0, Q(CN(6), C.iron, [hx, hy + 4.14, hz], [0, 0, 0], [0.04, 0.32, 0.024], 2)); A(0, Q(CY(0.028, 0.028, 6), C.bronze, [hx, hy + 1.2, hz], [0, 0, 0], [1, 0.16, 1], 1)); A(0, Q(CN(6), C.bronze, [hx, hy - 1.45, hz], [Math.PI, 0, 0], [0.026, 0.2, 0.026], 1)); break;
    case 'xyston': up(3.4, 1.2, 0.017, 0x8a6236, 7); A(0, Q(CN(6), C.iron, [hx, hy + 2.32, hz], [0, 0, 0], [0.03, 0.24, 0.02], 2)); A(0, Q(CN(6), C.iron, [hx, hy - 1.27, hz], [Math.PI, 0, 0], [0.026, 0.16, 0.018], 2)); break;
    case 'sword': case 'kopis': case 'falcata': case 'gladius': case 'longsword': {
      const L = w === 'longsword' ? 0.82 : w === 'gladius' ? 0.5 : 0.62, curved = w === 'kopis' || w === 'falcata';
      A(0, Q(BX(), 0x3a2a1e, [hx, hy + 0.04, hz], [0, 0, 0], [0.035, 0.12, 0.035], 5)); A(0, Q(BX(), C.bronze, [hx, hy + 0.11, hz], [0, 0, 0], [0.13, 0.025, 0.04], 1));
      if (curved) { A(0, Q(BX(), 0xc9ccd2, [hx, hy + 0.12 + L * 0.3, hz + 0.02], [-0.12, 0, 0], [0.012, L * 0.6, 0.07], 2)); A(0, Q(BX(), 0xc9ccd2, [hx, hy + 0.12 + L * 0.78, hz + 0.05], [0.25, 0, 0], [0.012, L * 0.42, 0.08], 2)); }
      else { A(0, Q(BX(), 0xc9ccd2, [hx, hy + 0.12 + L / 2, hz], [0, 0, 0], [0.012, L, 0.055], 2)); A(0, Q(CN(4), 0xc9ccd2, [hx, hy + 0.15 + L, hz], [0, Math.PI / 4, 0], [0.03, 0.08, 0.008], 2)); }
      break; }
    case 'jav': up(1.7, 0.6, 0.013, 0x8a6236, 7); A(0, Q(CN(5), C.iron, [hx, hy + 1.16, hz], [0, 0, 0], [0.022, 0.16, 0.015], 2)); for (const s of [-1, 1]) A(0, Q(CY(0.012, 0.012, 5), 0x8a6236, [hx + 0.04 * s - 0.6, hy + 0.2, hz - 0.08], [0.2, 0, 0.1 * s], [1, 1.6, 1], 7)); break;
    case 'pilum': up(1.2, 0.4, 0.02, 0x8a6236, 7); A(0, Q(CY(0.008, 0.008, 4), C.iron, [hx, hy + 1.1, hz], [0, 0, 0], [1, 0.65, 1], 2)); A(0, Q(CN(4), C.iron, [hx, hy + 1.45, hz], [0, 0, 0], [0.02, 0.06, 0.02], 2)); break;
    case 'sling': for (let i = 0; i < 6; i++) A(0, Q(BX(), 0x8a6a42, [hx, hy - 0.05 - i * 0.07, hz + Math.sin(i) * 0.02], [0, 0, 0], [0.012, 0.075, 0.012], 5)); A(0, Q(SP(6, 4), 0x8a6a42, [hx, hy - 0.46, hz], [0, 0, 0], [0.04, 0.03, 0.04], 5)); break;
    case 'staff': up(1.8, 0.9, 0.02, 0x6b4a2c, 7); break;
    case 'standard': up(3.0, 0.9, 0.022, 0x5a3a22, 7); A(0, Q(SP(8, 6), C.gold, [hx, hy + 2.18, hz], [0, 0, 0], [0.06, 0.06, 0.06], 3));
      BONE = 29; BPIV = [hx, hy + 1.9, hz]; A(1, Q(new THREE.PlaneGeometry(0.62, 0.48, 6, 2), WT, [hx + 0.33, hy + 1.86, hz], [0, 0, 0], [1, 1, 1], 11, o.banner ?? ATL.cell.bannerMac)); A(1, Q(new THREE.PlaneGeometry(0.62, 0.48, 6, 2), WT, [hx + 0.33, hy + 1.86, hz - 0.002], [0, Math.PI, 0], [1, 1, 1], 11, o.banner ?? ATL.cell.bannerMac)); BONE = 27; break;
  }
}
// ======================= horses =======================
// A Greek or Libyan horse of about fourteen hands: deep chest, short back, round croup, fine legs with real knees, hocks and fetlocks.
function horse(A, coat, o = {}, ox = 0, oz = 0) {
  const mane = o.mane ?? 0x1d1612, P0 = (x, y, z) => [x + ox, y, z + oz], dark = 0x1b1512;
  B(0); ORG = [0, 0, 0];
  A(0, Q(SP(DET ? 14 : 10, DET ? 10 : 7), coat, P0(0, 1.2, -0.03), [0, 0, 0], [0.27, 0.3, 0.6], 9)); // barrel
  A(0, Q(SP(DET ? 12 : 9, DET ? 8 : 6), coat, P0(0, 1.24, 0.42), [-0.15, 0, 0], [0.25, 0.31, 0.3], 9)); // chest and shoulders
  A(0, Q(SP(DET ? 12 : 9, DET ? 8 : 6), coat, P0(0, 1.25, -0.5), [0, 0, 0], [0.275, 0.31, 0.32], 9)); // quarters
  A(0, Q(SP(10, 6), 0x2a2018, P0(0, 0.98, 0.04), [0, 0, 0], [0.19, 0.1, 0.44])); // belly in shadow
  if (DET) { for (const s of [-1, 1]) { A(0, Q(SP(10, 8), coat, P0(0.16 * s, 1.22, 0.44), [0.35, 0, 0], [0.11, 0.24, 0.16], 9)); A(0, Q(SP(10, 8), coat, P0(0.15 * s, 1.2, -0.58), [-0.25, 0, 0], [0.14, 0.27, 0.2], 9)); }
    A(0, Q(SP(10, 6), coat, P0(0, 1.44, -0.6), [0, 0, 0], [0.2, 0.15, 0.2], 9)); A(0, Q(SP(8, 6), coat, P0(0, 1.45, 0.34), [0, 0, 0], [0.11, 0.12, 0.2], 9)); }
  // saddle cloth (the side's colour unless the kit has its own) and a breast strap with bronze phalerae
  if (o.cloth !== false) { const tc = !o.clothC, cc = o.clothC ?? WT, cm = tc ? 11 : 0;
    if (DET) { A(tc ? 1 : 0, Q(new THREE.CylinderGeometry(1, 1, 0.58, 16, 1, true, Math.PI - 1.25, 2.5), cc, P0(0, 1.2, -0.06), [Math.PI / 2, 0, 0], [0.288, 1, 0.318], cm, o.clothCell ?? 0)); A(0, Q(new THREE.CylinderGeometry(1, 1, 0.6, 16, 1, true, Math.PI - 1.27, 2.54), 0xd8b45a, P0(0, 1.2, -0.06), [Math.PI / 2, 0, 0], [0.284, 1, 0.314], 0)); A(0, Q(BX(), 0x5a3a22, P0(0, 1.51, -0.06), [0, 0, 0], [0.22, 0.035, 0.36], 5)); }
    else { A(tc ? 1 : 0, Q(BX(), cc, P0(0, 1.5, -0.06), [0, 0, 0], [0.6, 0.05, 0.56], cm, o.clothCell ?? 0)); for (const s of [-1, 1]) A(tc ? 1 : 0, Q(BX(), cc, P0(0.28 * s, 1.32, -0.06), [0, 0, 0.12 * s], [0.03, 0.38, 0.54], cm, o.clothCell ?? 0)); } }
  if (o.leopard) { if (DET) A(0, Q(new THREE.CylinderGeometry(1, 1, 0.56, 14, 1, true, Math.PI - 0.95, 1.9), 0xd6a24a, P0(0, 1.2, -0.06), [Math.PI / 2, 0, 0], [0.296, 1, 0.326], 0)); else A(0, Q(BX(), 0xd6a24a, P0(0, 1.53, -0.06), [0, 0, 0], [0.62, 0.04, 0.6], 0)); for (let i = 0; i < 10; i++) A(0, Q(SP(4, 3), 0x2a1a10, P0(Math.sin(i * 2.3) * 0.25, 1.53, Math.cos(i * 1.7) * 0.25 - 0.06), [0, 0, 0], [0.032, 0.008, 0.028])); }
  A(0, Q(new THREE.TorusGeometry(0.27, 0.018, 4, 14, Math.PI), 0x5a3a22, P0(0, 1.28, 0.55), [-0.25, 0, Math.PI], [1, 0.85, 1], 5));
  if (o.phalera !== false) for (const s of [-1, 0, 1]) A(0, Q(CY(0.04, 0.04, 10), C.bronze, P0(0.15 * s, 1.08 - Math.abs(s) * -0.04, 0.7 - Math.abs(s) * 0.07), [Math.PI / 2 - 0.25, 0, 0], [1, 0.02, 1], 1));
  // neck and head (bone 21): a deep, arched neck; a long head carried at forty-five degrees
  B(21, P0(0, 1.38, 0.5));
  limb(A, 0, P0(0, 1.34, 0.5), P0(0, 1.88, 0.86), 0.135, 0.085, coat, 9, DET ? 10 : 7, 1.55);
  A(0, Q(SP(8, 6), coat, P0(0, 1.5, 0.6), [0.6, 0, 0], [0.13, 0.2, 0.17], 9));
  A(0, Q(BX(), mane, P0(0, 1.72, 0.6), [0.64, 0, 0], [0.045, 0.52, 0.085], 8));
  A(0, Q(SP(10, 8), coat, P0(0, 1.92, 0.92), [0.2, 0, 0], [0.09, 0.115, 0.14], 9)); // poll and jowl
  limb(A, 0, P0(0, 1.92, 0.98), P0(0, 1.67, 1.22), 0.08, 0.058, coat, 9, DET ? 8 : 6, 1.25); // face
  A(0, Q(SP(8, 6), coat, P0(0, 1.65, 1.23), [0.6, 0, 0], [0.06, 0.07, 0.068], 9)); // muzzle
  for (const s of [-1, 1]) { A(0, Q(CN(5), coat, P0(0.048 * s, 2.06, 0.88), [-0.3, 0, 0.18 * s], [0.03, 0.1, 0.02], 9)); A(0, Q(SP(5, 4), 0x0e0a08, P0(0.082 * s, 1.95, 0.99), [0, 0, 0], [0.018, 0.02, 0.02])); A(0, Q(SP(5, 4), 0x0e0a08, P0(0.032 * s, 1.61, 1.27), [0, 0, 0], [0.014, 0.018, 0.012])); }
  A(0, Q(new THREE.TorusGeometry(0.068, 0.01, 4, 10), 0x3a2414, P0(0, 1.72, 1.17), [-0.8, 0, 0], [1, 1.25, 1], 5)); // noseband
  if (DET) { A(0, Q(BX(), mane, P0(0, 2.02, 0.94), [0.8, 0, 0], [0.06, 0.11, 0.025], 8)); // forelock
    for (let i = 0; i < (DET2 ? 7 : 4); i++) { const k = i / (DET2 ? 6 : 3); A(0, Q(BX(), mane, P0((i % 2 ? 1 : -1) * 0.022, 1.5 + k * 0.4, 0.5 + k * 0.32), [0.64 + (i % 2 ? 0.15 : -0.15), 0, (i % 2 ? 1 : -1) * 0.25], [0.045, 0.14, 0.09], 8)); }
    for (const s of [-1, 1]) { limb(A, 0, P0(0.078 * s, 1.98, 0.93), P0(0.062 * s, 1.7, 1.17), 0.008, 0.008, 0x3a2414, 5, 4); limb(A, 0, P0(0.065 * s, 1.68, 1.15), P0(0.13 * s, 1.5, 0.38), 0.007, 0.007, 0x3a2414, 5, 4); } }
  if (o.star) A(0, Q(BX(), 0xf2eee4, P0(0, 1.92, 1.035), [0.79, 0, 0], [0.04, 0.1, 0.01]));
  if (o.chamfron) A(0, Q(BX(), C.bronze, P0(0, 1.82, 1.1), [0.79, 0, 0], [0.11, 0.3, 0.018], 1));
  // tail (22): dock, then a long fall of hair
  B(22, P0(0, 1.42, -0.8)); A(0, Q(SP(6, 5), coat, P0(0, 1.42, -0.84), [-0.6, 0, 0], [0.05, 0.11, 0.06], 9));
  A(0, Q(tube([[0, 1.43, -0.86], [0, 1.25, -0.98], [0, 0.95, -1.0], [0, 0.62, -0.96]], 0.05, 0.075, DET ? 6 : 4, 6, 0.7), mane, P0(0, 0, 0), [0, 0, 0], [1, 1, 1], 8));
  // legs (13-16 upper, 17-20 lower): forearm and knee in front, gaskin and hock behind; slender cannons, fetlocks, hooves
  [[-0.15, 0.42], [0.15, 0.42], [-0.15, -0.52], [0.15, -0.52]].forEach(([x, z], k) => {
    const fr = k < 2, top = P0(x, 1.2, z), jt = fr ? P0(x, 0.56, z + 0.03) : P0(x, 0.6, z - 0.12), fz = fr ? z + 0.01 : z - 0.08;
    B(13 + k, top);
    if (fr) { limb(A, 0, P0(x, 1.1, z + 0.02), jt, 0.085, 0.048, coat, 9, DET ? 8 : 6, 1.2); A(0, Q(SP(DET ? 8 : 6, DET ? 6 : 4), coat, P0(x, 0.96, z + 0.035), [0, 0, 0], [0.078, 0.16, 0.095], 9)); }
    else { limb(A, 0, P0(x, 1.08, z + 0.03), jt, 0.095, 0.048, coat, 9, DET ? 8 : 6, 1.35); A(0, Q(SP(DET ? 8 : 6, DET ? 6 : 4), coat, P0(x, 0.84, z - 0.035), [0.3, 0, 0], [0.072, 0.16, 0.1], 9)); }
    B(17 + k, jt, top);
    A(0, Q(SP(6, 5), coat, jt, [0, 0, 0], [0.05, 0.065, 0.06], 9)); if (!fr) A(0, Q(SP(5, 4), coat, P0(x, 0.64, z - 0.175), [0, 0, 0], [0.03, 0.05, 0.03], 9));
    limb(A, 0, jt, P0(x, 0.17, fz), 0.036, 0.031, o.socks ? 0xefeae0 : coat, 9, DET ? 6 : 5, 1.3);
    A(0, Q(SP(6, 5), o.socks ? 0xefeae0 : coat, P0(x, 0.16, fz), [0, 0, 0], [0.042, 0.05, 0.05], 9));
    limb(A, 0, P0(x, 0.15, fz), P0(x, 0.07, fz + 0.045), 0.033, 0.04, o.socks ? 0xefeae0 : coat, 9, DET ? 6 : 5);
    A(0, Q(CY(0.046, 0.058, 8), dark, P0(x, 0.035, fz + 0.055), [0, 0, 0], [1, 0.07, 1.1], 5));
  });
  B(0);
}
function rider(coat, o, ho = {}) {
  const b = [], t = []; const A = (team, g) => (team ? t : b).push(g);
  horse(A, coat, ho);
  const r = human(o, [0, 0.6, -0.06], true); b.push(...r.b); t.push(...r.t); return { b, t };
}
// ======================= the army list =======================
// Macedonian colours follow the painted figures of the Alexander Sarcophagus (Sidon) and the Agios Athanasios tomb: madder-red and purple tunics,
// white linen corselets with coloured trim, gilded helmets for officers. The side's own colour is carried in crests, cloaks and painted shields.
const KIT = () => ({
  // ---- Macedon ----
  hero: { helm: { type: 'phryg', col: C.gold, crest: 0xf4f0e6 }, armour: { type: 'muscle', col: C.gold, ptery: 0xf2e6c8, ptery2: 0x580610 }, tunic: 0x580610, tunicFixed: true, greaves: true, greavesC: C.gold, feet: 'krepis', shield: { type: 'aspis', face: C.gold, faceMat: 3, cell: ATL.cell.lion, rim: C.gold }, weapon: 'kopis', cloak: true, ty: 1, beard: 'short', hair: 0x2a1a10 },
  hypaspist: { helm: { type: 'phryg', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0x580610, ptery: 0xefe6cf, ptery2: 0x580610 }, tunic: 0x6a160c, greaves: 'some', feet: 'krepis', shield: { type: 'aspis', face: C.bronze, cell: ATL.cell.macStar, band: true }, weapon: 'spear', ty: 0, sideSword: true, beard: ['short', 'none'] },
  argyraspid: { helm: { type: 'phryg', col: 0xd8dde4, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0xd8dde4, ptery: 0xefe6cf, ptery2: 0x2c0838, scales: 0xd8dde4 }, tunic: 0x2c0818, greaves: true, greavesC: 0xd8dde4, feet: 'krepis', shield: { type: 'aspis', face: 0xd8dde4, faceMat: 4, rim: 0xd8dde4, cell: ATL.cell.macStarS, band: true }, weapon: 'spear', ty: 0, beard: 'full', beardC: 0x8a8580, hair: 0x6a625a },
  agema: { helm: { type: 'attic', col: C.gold, crest: null }, armour: { type: 'muscle', col: C.bronze, ptery: 0xefe6cf, ptery2: 0x580610 }, tunic: 0x580610, greaves: true, feet: 'krepis', shield: { type: 'aspis', face: C.gold, faceMat: 3, cell: ATL.cell.lion, band: true }, weapon: 'kopis', ty: 1, cloak: true },
  phalangite: { helm: { type: 'konos', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xe8dcc0, trim: 0x580610, ptery: 0xe8dcc0 }, tunic: 0x6a160c, feet: 'krepis', shield: { type: 'pelte', face: C.bronze, cell: ATL.cell.macStar, band: true }, weapon: 'sarissa', ty: 5, beard: ['none', 'short'] },
  asthetairoi: { helm: { type: 'phryg', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0x580610, ptery: 0xefe6cf, ptery2: 0x580610 }, tunic: 0x6a160c, greaves: 'some', feet: 'krepis', shield: { type: 'pelte', face: C.bronze, cell: ATL.cell.macStar, band: true }, weapon: 'sarissa', ty: 5, beard: ['short', 'none'] },
  agrianian: { helm: { type: 'pilos', col: 0x6b4a2c }, armour: { type: 'none' }, tunic: 0x5a3a1c, tunicLen: 0.42, feet: 'boot', shield: { type: 'pelte', face: 0xb8a070, faceMat: 5, rim: 0x6b4a2c, cell: ATL.cell.rosette, team: true }, weapon: 'jav', ty: 3, cloak: true, hair: 0x5a3a20, beard: ['short', 'full'], sleeves: 0x5a3a1c },
  archer: { helm: { type: 'pilos', col: 0xb89a6a }, armour: { type: 'none' }, tunic: 0x6a1008, tunicLen: 0.4, feet: 'krepis', bow: true, quiver: true, ty: 2, weapon: 'none', hair: 0x2a1a10, beard: ['full', 'short'], cloak: true },
  companion: { helm: { type: 'boeot', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0x2c0838, ptery: 0xefe6cf, ptery2: 0x2c0838 }, tunic: 0x6a160c, feet: 'krepis', weapon: 'xyston', ty: 0, cloak: true, sideSword: true },
  royalile: { helm: { type: 'boeot', col: C.gold, crest: 0xf4f0e6 }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf, ptery2: 0x2c0838 }, tunic: 0x2c0838, tunicFixed: true, feet: 'krepis', weapon: 'xyston', ty: 0, cloak: true },
  prodromos: { helm: { type: 'boeot', col: C.bronze, crest: null }, armour: { type: 'none' }, tunic: 0x5a2a10, tunicLen: 0.28, feet: 'boot', weapon: 'xyston', ty: 0, cloak: true, hair: 0x4a2c18 },
  heroM: { helm: { type: 'boeot', col: C.gold, crest: 0xf4f0e6 }, armour: { type: 'muscle', col: C.gold, ptery: 0xf2e6c8, ptery2: 0x580610 }, tunic: 0x580610, tunicFixed: true, feet: 'krepis', weapon: 'kopis', ty: 1, cloak: true, beard: 'short' },
  // ---- Greek Sicily and Italy ----
  hoplite: { helm: { type: 'cor', col: C.bronze, crest: null, crestKind: 'long' }, armour: { type: 'muscle', col: C.bronze, ptery: 0xe8dcc0 }, tunic: 0x7a1508, greaves: true, feet: 'bare', shield: { type: 'aspis', team: true, cell: ATL.cell.gorgon }, weapon: 'spear', ty: 0, beard: ['full', 'short'] },
  elymian: { helm: { type: 'band', col: 0xefe6d2 }, armour: { type: 'none' }, tunic: 0xb8a070, tunicLen: 0.42, feet: 'boot', shield: { type: 'pelte', team: true, rim: 0x5a3a22, cell: ATL.cell.dove }, weapon: 'jav', ty: 3, hair: 0x2a1a10, beard: ['full', 'short'], longHair: true },
  elymianLord: { helm: { type: 'wreath' }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf }, tunic: 0xefe6cf, tunicFixed: true, feet: 'krepis', shield: { type: 'aspis', face: 0xf4efe2, faceMat: 0, cell: ATL.cell.dove, rim: C.gold, band: true }, weapon: 'spear', ty: 0, beard: 'full', beardC: 0xd8d4cc, hair: 0xc8c4bc, cloak: true },
  campanian: { helm: { type: 'attic', col: C.bronze, crest: null, crestKind: 'feathers' }, armour: { type: 'triple' }, tunic: 0x7a1508, greaves: 'some', feet: 'boot', shield: { type: 'aspis', team: true, cell: ATL.cell.boar }, weapon: 'kopis', ty: 1, beard: ['short', 'full'] },
  agathocles: { helm: { type: 'attic', col: C.gold, crest: 0x580610 }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf, ptery2: 0x2c0838 }, tunic: 0x2c0838, tunicFixed: true, greaves: true, greavesC: C.gold, feet: 'krepis', shield: { type: 'aspis', face: 0xe9e0cc, faceMat: 0, cell: ATL.cell.trinacria, rim: C.gold }, weapon: 'kopis', ty: 1, cloak: 0x2c0838, beard: 'curled', hair: 0x1a120c, curls: true },
  militia: { helm: { type: 'pilos', col: 0x7a6a52 }, armour: { type: 'none' }, tunic: 0x5a4024, tunicLen: 0.4, feet: 'bare', shield: { type: 'pelte', team: true, rim: 0x6b4a2c, cell: ATL.cell.trinacria }, weapon: 'spear', ty: 0, beard: ['full', 'short'], sleeves: 0x5a4024 },
  // ---- Carthage and her levies ----
  libyan: { helm: { type: 'punic', col: C.bronze, crest: null, crestKind: 'plume' }, armour: { type: 'lino', col: 0xf2ece0, ptery: 0xf2ece0 }, tunic: 0x9a7a4a, feet: 'bare', shield: { type: 'oval', face: 0xe9e0cc, cell: ATL.cell.oxhide, band: true }, weapon: 'spear', ty: 0, skin: 0x4a200e, hair: 0x140e0a, beard: ['curled', 'short'] },
  sacred: { helm: { type: 'punic', col: 0xd8b860, crest: null, crestKind: 'long' }, armour: { type: 'muscle', col: C.bronze, ptery: 0xf4f0e6 }, tunic: 0xf4f0e6, tunicFixed: true, greaves: true, feet: 'krepis', shield: { type: 'aspis', face: 0xf4f0e6, faceMat: 0, cell: ATL.cell.tanit, band: true }, weapon: 'spear', ty: 0, skin: 0x6a3018, hair: 0x140e0a, beard: 'curled' },
  hamilcar: { helm: { type: 'punic', col: C.gold, crest: 0x580610, crestKind: 'long' }, armour: { type: 'muscle', col: C.gold, ptery: 0xf4f0e6, ptery2: 0x580610 }, tunic: 0x3a0208, tunicFixed: true, greaves: true, greavesC: C.gold, feet: 'krepis', shield: { type: 'aspis', face: 0x3a0208, faceMat: 0, cell: ATL.cell.palm, rim: C.gold }, weapon: 'sword', ty: 1, cloak: 0x3a0208, skin: 0x6a3018, hair: 0x140e0a, beard: 'curled', beardC: 0x1a120c },
  slinger: { helm: { type: 'sling', team: true }, armour: { type: 'none' }, tunic: 0xb09a6c, tunicLen: 0.38, feet: 'bare', slingWraps: 'team', borderTeam: true, weapon: 'sling', ty: 4, hair: 0x2a1a10, beard: ['short', 'full'], skin: 0x7a3c1e },
  numidian: { helm: { type: 'band', col: 0xefe6d2 }, armour: { type: 'none' }, tunic: 0xc8b890, tunicLen: 0.3, feet: 'bare', shield: { type: 'small', team: true, cell: ATL.cell.crescent }, weapon: 'jav', ty: 3, skin: 0x33150a, hair: 0x0e0a08, curls: true, beard: 'short' },
  punicCav: { helm: { type: 'punic', col: C.bronze, crest: null, crestKind: 'plume' }, armour: { type: 'lino', col: 0xf2ece0, ptery: 0xf2ece0 }, tunic: 0x9a7a4a, feet: 'krepis', shield: { type: 'small', team: true, cell: ATL.cell.tanit }, weapon: 'xyston', ty: 0, skin: 0x6a3018, beard: 'curled', cloak: true },
  iberian: { helm: { type: 'iberian', crest: null }, armour: { type: 'pectoral' }, tunic: 0xf4f0e6, tunicFixed: true, border: 0x580610, tunicLen: 0.34, feet: 'krepis', shield: { type: 'oval', team: true, cell: ATL.cell.iberian }, weapon: 'falcata', ty: 1, belt: 0x5a3a22, hair: 0x1a120c, beard: ['short', 'none'] },
  celt: { helm: { type: 'none' }, armour: { type: 'none' }, tunic: 0x5a3a14, tunicLen: 0.34, trousers: 0x7a6a4a, check: true, feet: 'boot', shield: { type: 'celt', cell: ATL.cell.triskele }, weapon: 'longsword', ty: 1, hair: 0x874512, moustache: true, beardC: 0x874512, torc: true, longHair: true, cloak: true, sleeves: 0x5a3a14 },
  // ---- Rome, Second Samnite War era ----
  hastatus: { helm: { type: 'monte', col: C.bronze, crest: null, crestKind: 'tri' }, armour: { type: 'pectoral' }, tunic: 0xb8a678, feet: 'krepis', greaves: 'some', shield: { type: 'scutum' }, weapon: 'pilum', ty: 3, beard: ['short', 'none'] },
  princeps: { helm: { type: 'monte', col: C.bronze, crest: null, crestKind: 'tri' }, armour: { type: 'mail' }, tunic: 0xb8a678, feet: 'krepis', greaves: 'some', shield: { type: 'scutum' }, weapon: 'gladius', ty: 1, beard: ['short', 'full'] },
  triarius: { helm: { type: 'monte', col: C.bronze, crest: null, crestKind: 'tri' }, armour: { type: 'mail' }, tunic: 0xb8a678, feet: 'krepis', greaves: true, shield: { type: 'scutum' }, weapon: 'spear', ty: 0, beard: 'full', beardC: 0x8a8580 },
  velite: { helm: { type: 'wolf' }, armour: { type: 'none' }, tunic: 0x9a8658, feet: 'bare', shield: { type: 'small', team: true }, weapon: 'jav', ty: 3 },
  eques: { helm: { type: 'attic', col: C.bronze, crest: null }, armour: { type: 'muscle', col: C.bronze, ptery: 0xd8ccb0 }, tunic: 0xb8a678, feet: 'krepis', shield: { type: 'small', team: true, cell: ATL.cell.thunder }, weapon: 'xyston', ty: 0, cloak: true },
  consul: { helm: { type: 'attic', col: C.gold, crest: 0x580610 }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf, ptery2: 0x580610 }, tunic: 0xefe6cf, tunicFixed: true, greaves: true, feet: 'krepis', shield: { type: 'scutum', cell: ATL.cell.eagle }, weapon: 'sword', ty: 1, cloak: 0x580610, beard: 'none' },
  crew: { helm: { type: 'pilos', col: 0x8a7a5a }, armour: { type: 'none' }, tunic: 0x5e4e30, tunicLen: 0.38, feet: 'boot', weapon: 'staff', ty: 6, beard: ['full', 'short'], sleeves: 0x5e4e30, borderTeam: true },
});
function flipG(g) { // the same surface seen from its other side
  const h = g.clone(), p = h.attributes.position.array, nr = h.attributes.normal.array, uv = h.attributes.uv && h.attributes.uv.array;
  for (let i = 0; i < p.length; i += 9) for (let k = 0; k < 3; k++) { const a = i + 3 + k, c = i + 6 + k, t = p[a]; p[a] = p[c]; p[c] = t; const u = nr[a]; nr[a] = nr[c]; nr[c] = u; }
  for (let i = 0; i < nr.length; i++) nr[i] = -nr[i];
  if (uv) for (let i = 0; i < uv.length; i += 6) for (let k = 0; k < 2; k++) { const a = i + 2 + k, c = i + 4 + k, t = uv[a]; uv[a] = uv[c]; uv[c] = t; }
  return h;
}
function buildFigs() {
  SEG = QUALITY === 'ultra' ? 12 : QUALITY !== 'fast' ? 9 : 6; DET = QUALITY !== 'fast'; DET2 = QUALITY === 'ultra'; // rounder limbs and helmets when the machine can afford them
  const K = KIT(), M = {}, H = k => human(K[k]);
  for (const k of ['hero', 'hypaspist', 'argyraspid', 'agema', 'phalangite', 'asthetairoi', 'agrianian', 'archer', 'hoplite', 'elymian', 'elymianLord', 'campanian', 'agathocles', 'militia', 'libyan', 'sacred', 'hamilcar', 'slinger', 'iberian', 'celt', 'hastatus', 'princeps', 'triarius', 'velite', 'consul', 'crew']) M[k] = H(k);
  M.std = human({ ...K.hypaspist, shield: null, weapon: 'standard', ty: 6, cloak: true });
  M.stdCar = human({ ...K.libyan, shield: null, weapon: 'standard', banner: ATL.cell.bannerCar, ty: 6, cloak: true });
  M.companion = rider(0x3a1a0a, K.companion, { leopard: true, star: true });
  M.royalile = rider(0x0e0a08, K.royalile, { clothC: 0x2c0838, chamfron: true });
  M.prodromos = rider(0x5a3218, K.prodromos, { socks: true });
  M.heroM = rider(0xb8b0a0, K.heroM, { clothC: 0x580610, chamfron: true, mane: 0xd8d2c4 });
  M.numidian = rider(0x3a1e0e, K.numidian, { cloth: false, phalera: false, mane: 0x1a120c });
  M.punicCav = rider(0x2a1208, K.punicCav, {});
  M.eques = rider(0x4a2410, K.eques, {});
  // ---- war elephant: an African forest elephant with a fighting tower, mahout and archer ----
  { const b = [], t = []; const A = (team, g) => (team ? t : b).push(g); const g = 0x2e2925, gd = 0x1d1a17, gl = 0x3e3730; B(0); ORG = [0, 0, 0];
    A(0, Q(SP(16, 12), g, [0, 2.4, -0.15], [0, 0, 0], [1.05, 1.1, 1.6], 0)); A(0, Q(SP(12, 8), g, [0, 2.6, 0.75], [0, 0, 0], [1.0, 1.12, 0.85], 0)); A(0, Q(SP(12, 8), g, [0, 2.45, -1.1], [0, 0, 0], [0.95, 1.0, 0.8], 0));
    A(0, Q(SP(10, 6), gd, [0, 1.55, -0.1], [0, 0, 0], [0.8, 0.35, 1.3], 0)); // belly in shadow
    A(0, Q(SP(12, 10), g, [0, 3.15, 1.72], [0.15, 0, 0], [0.7, 0.8, 0.7], 0)); A(0, Q(SP(10, 8), g, [0, 3.55, 1.95], [0, 0, 0], [0.52, 0.42, 0.44], 0)); A(0, Q(SP(8, 6), g, [0, 2.62, 2.05], [0, 0, 0], [0.42, 0.38, 0.4], 0));
    for (const s of [-1, 1]) { A(0, Q(SP(5, 4), 0x120c08, [0.47 * s, 3.25, 2.12], [0, 0, 0], [0.05, 0.045, 0.04])); A(0, Q(SP(5, 4), gd, [0.47 * s, 3.3, 2.1], [0, 0, 0], [0.1, 0.03, 0.06])); }
    // ears (24, 25): the great African ears, their outline cut from a shape and hung from the side of the head
    const ear = new THREE.Shape(); ear.moveTo(0, 0.55); ear.quadraticCurveTo(0.45, 0.72, 0.8, 0.45); ear.quadraticCurveTo(1.05, 0.1, 0.85, -0.35); ear.quadraticCurveTo(0.7, -0.8, 0.5, -1.0); ear.quadraticCurveTo(0.35, -0.75, 0.15, -0.55); ear.quadraticCurveTo(0.02, -0.2, 0, 0.55);
    const eg = new THREE.ShapeGeometry(ear, DET ? 5 : 3);
    for (const s of [-1, 1]) { B(s < 0 ? 24 : 25, [0.68 * s, 3.4, 1.65]); const e1 = Q(eg, g, [0.68 * s, 3.32, 1.7], [0, s > 0 ? Math.PI / 2 - 0.6 : Math.PI / 2 + 0.6, 0], [1, 1.1, 1], 0); A(0, e1); A(0, flipG(e1)); }
    // trunk (23) and tusks
    B(23, [0, 2.95, 2.3]); A(0, Q(tube([[0, 3.1, 2.15], [0, 2.55, 2.42], [0, 1.75, 2.5], [0, 1.0, 2.42], [0, 0.62, 2.55], [0, 0.6, 2.72]], 0.3, 0.085, DET ? 12 : 8, DET ? 10 : 8, 0.92), g, [0, 0, 0], [0, 0, 0], [1, 1, 1], 0));
    if (DET) for (let i = 0; i < 5; i++) A(0, Q(new THREE.TorusGeometry(0.22 - i * 0.025, 0.012, 3, 10), gd, [0, 2.2 - i * 0.28, 2.48], [Math.PI / 2 + 0.05, 0, 0], [1, 0.92, 1], 0));
    B(0); for (const s of [-1, 1]) { A(0, Q(tube([[0.3 * s, 2.6, 2.1], [0.36 * s, 2.15, 2.5], [0.36 * s, 2.02, 2.92], [0.3 * s, 2.2, 3.25]], 0.075, 0.018, DET ? 8 : 5, 6), 0xf0e6cc, [0, 0, 0], [0, 0, 0], [1, 1, 1], 0)); A(0, Q(CY(0.085, 0.085, 8), C.bronze, [0.31 * s, 2.5, 2.2], [0.4, 0, 0], [1, 0.08, 1], 1)); }
    B(22, [0, 2.9, -1.85]); A(0, Q(tube([[0, 2.95, -1.82], [0, 2.4, -1.98], [0, 1.7, -1.93]], 0.055, 0.025, 4, 5), gd, [0, 0, 0], [0, 0, 0], [1, 1, 1], 0)); A(0, Q(SP(5, 4), 0x2a221c, [0, 1.62, -1.93], [0, 0, 0], [0.05, 0.12, 0.05], 8));
    // the side's caparison over the back, with a fringe of cords
    B(0); A(1, Q(new THREE.CylinderGeometry(1, 1, 2.1, 16, 1, true, Math.PI - 1.2, 2.4), WT, [0, 2.42, -0.15], [Math.PI / 2, 0, 0], [1.09, 1, 1.14], 11)); A(0, Q(new THREE.CylinderGeometry(1, 1, 2.12, 16, 1, true, Math.PI - 1.22, 2.44), 0xd8b45a, [0, 2.42, -0.15], [Math.PI / 2, 0, 0], [1.075, 1, 1.125], 0));
    for (const s of [-1, 1]) A(0, Q(BX(), 0x4a3020, [0.98 * s, 2.5, 0.45], [0, 0, 0.42 * s], [0.06, 1.3, 0.12], 5)); // girth strap
    // tower: planked box hung with shields in the side's colour
    A(0, Q(BX(), 0x6b4a2c, [0, 3.72, -0.3], [0, 0, 0], [1.4, 0.08, 1.4], 7)); for (const [x, z, w, d] of [[0, -1.0, 1.4, 0.06], [0, 0.4, 1.4, 0.06], [-0.69, -0.3, 0.06, 1.4], [0.69, -0.3, 0.06, 1.4]]) A(0, Q(BX(), 0x8a6236, [x, 4.06, z], [0, 0, 0], [w, 0.62, d], 7));
    for (const [x, z, a] of [[-0.73, -0.62, -Math.PI / 2], [-0.73, 0.02, -Math.PI / 2], [0.73, -0.62, Math.PI / 2], [0.73, 0.02, Math.PI / 2]]) { A(1, Q(new THREE.CircleGeometry(0.24, 14), WT, [x, 4.06, z], [0, a, 0], [1, 1, 1], 11)); A(0, Q(new THREE.RingGeometry(0.21, 0.26, 14, 1), C.bronze, [x * 1.01, 4.06, z], [0, a, 0], [1, 1, 1], 1)); }
    // legs 13-16 / 17-20: columns with a knee, a broad pad and toenails
    [[-0.6, 0.8], [0.6, 0.8], [-0.6, -1.05], [0.6, -1.05]].forEach(([x, z], k) => { const top = [x, 2.1, z], knee = [x, 1.15, z]; B(13 + k, top); A(0, Q(CY(0.32, 0.38, 10), g, [x, 1.7, z], [0, 0, 0], [1, 1.1, 1], 0)); B(17 + k, knee, top); A(0, Q(SP(8, 6), g, [x, 1.15, z + (k < 2 ? 0.04 : -0.04)], [0, 0, 0], [0.32, 0.2, 0.32], 0)); A(0, Q(CY(0.29, 0.31, 10), g, [x, 0.62, z], [0, 0, 0], [1, 1.05, 1], 0)); A(0, Q(CY(0.33, 0.35, 10), gl, [x, 0.08, z], [0, 0, 0], [1, 0.16, 1], 0)); for (let i = 0; i < 3; i++) A(0, Q(SP(5, 3), 0xe0d8c8, [x + (i - 1) * 0.14, 0.07, z + 0.3], [0, 0, 0], [0.065, 0.05, 0.045])); });
    const crew = human({ ...K.libyan, shield: null, weapon: 'staff', ty: 6, helm: { type: 'band', col: 0xefe6d2 } }, [0, 2.75, 1.25], true); b.push(...crew.b); t.push(...crew.t);
    const arch = human({ ...K.archer, tunic: 0xb09a6c, cloak: false }, [0, 2.71, -0.35]); b.push(...arch.b); t.push(...arch.t);
    M.elephant = { b, t };
    // Macedonian (Indian) elephant: same beast, a Macedonian crew
    const b2 = [], t2 = []; for (const gg of b) if (!crewGeo(gg)) b2.push(gg); for (const gg of t) if (!crewGeo(gg)) t2.push(gg);
    const c2 = human({ ...K.agrianian, shield: null, weapon: 'staff', ty: 6, cloak: false, helm: { type: 'kausia', col: 0xe8dcc0 } }, [0, 2.75, 1.25], true); b2.push(...c2.b); t2.push(...c2.t);
    M.elephantM = { b: b2, t: t2 };
  }
  // ---- heavy four-horse chariot (two horses modelled), driver and warrior ----
  { const b = [], t = []; const A = (team, g) => (team ? t : b).push(g);
    horse(A, 0x3a1a0a, { mane: 0x1a120c, phalera: true }, -0.42, 0.6); horse(A, 0xb8b0a0, { mane: 0x6a5a48 }, 0.42, 0.6);
    B(0); ORG = [0, 0, 0]; A(0, Q(BX(), 0x6b4a2c, [0, 0.85, -1.45], [0, 0, 0], [1.4, 0.1, 1.1], 7)); A(1, Q(BX(), WT, [0, 1.2, -0.92], [0, 0, 0], [1.4, 0.65, 0.06], 11)); A(0, Q(BX(), 0xd8b45a, [0, 1.54, -0.92], [0, 0, 0], [1.42, 0.05, 0.08], 3)); for (const s of [-1, 1]) A(0, Q(BX(), 0x8a6236, [0.68 * s, 1.15, -1.45], [0, 0, 0], [0.05, 0.6, 1.1], 7));
    A(0, Q(BX(), 0x5a3a22, [0, 0.95, -0.2], [0.05, 0, 0], [0.08, 0.08, 2.0], 7)); A(0, Q(BX(), 0x5a3a22, [0, 1.58, 0.75], [0, 0, 0], [1.3, 0.06, 0.08], 7));
    for (const s of [-1, 1]) { B(30, [0.85 * s, 0.6, -1.55]); A(0, Q(new THREE.TorusGeometry(0.55, 0.05, 6, 16), 0x5a3a22, [0.85 * s, 0.6, -1.55], [0, Math.PI / 2, 0], [1, 1, 1], 7)); for (let i = 0; i < 6; i++) A(0, Q(BX(), 0x6b4a2c, [0.85 * s, 0.6, -1.55], [i / 6 * Math.PI, 0, 0], [0.04, 1.08, 0.04], 7)); A(0, Q(CY(0.1, 0.1, 8), C.bronze, [0.85 * s, 0.6, -1.55], [0, 0, Math.PI / 2], [1, 0.2, 1], 1)); B(0); A(0, Q(CN(6), C.iron, [1.18 * s, 0.6, -1.55], [0, 0, -s * Math.PI / 2], [0.06, 0.55, 0.06], 2)); }
    const d = human({ ...K.libyan, shield: null, weapon: 'staff', ty: 6 }, [-0.3, 0.35, -1.45]); b.push(...d.b); t.push(...d.t);
    const w = human({ ...K.sacred, cloak: true }, [0.32, 0.35, -1.5]); b.push(...w.b); t.push(...w.t);
    M.chariot = { b, t }; }
  // ---- torsion stone-thrower of Diades ----
  { const b = [], t = []; const A = (team, g) => (team ? t : b).push(g); B(0); ORG = [0, 0, 0]; const wd = 0x8a6236, wdd = 0x5a3a22;
    for (const s of [-1, 1]) A(0, Q(BX(), wd, [0.6 * s, 0.5, 0], [0, 0, 0], [0.2, 0.2, 2.8], 7)); for (const z of [-1.1, 0, 1.1]) A(0, Q(BX(), wdd, [0, 0.5, z], [0, 0, 0], [1.4, 0.16, 0.16], 7));
    for (const [x, z] of [[-0.75, 1.0], [0.75, 1.0], [-0.75, -1.0], [0.75, -1.0]]) { A(0, Q(CY(0.38, 0.38, 12), wdd, [x, 0.38, z], [0, 0, Math.PI / 2], [1, 0.1, 1], 7)); A(0, Q(CY(0.08, 0.08, 8), C.bronze, [x, 0.38, z], [0, 0, Math.PI / 2], [1, 0.14, 1], 1)); }
    for (const s of [-1, 1]) { A(0, Q(BX(), wd, [0.5 * s, 1.4, 0.35], [0, 0, 0], [0.16, 1.8, 0.16], 7)); A(0, Q(CY(0.16, 0.16, 10), 0x7a6a52, [0.32 * s, 1.0, 0.35], [0, 0, 0], [1, 0.75, 1], 5)); }
    A(0, Q(BX(), wd, [0, 2.3, 0.35], [0, 0, 0], [1.2, 0.18, 0.2], 7)); A(0, Q(BX(), C.bronze, [0, 2.3, 0.46], [0, 0, 0], [1.22, 0.05, 0.02], 1));
    B(26, [0, 1.0, 0.35]); A(0, Q(BX(), wdd, [0, 1.65, -0.3], [-0.75, 0, 0], [0.14, 1.9, 0.14], 7)); A(0, Q(SP(10, 8), 0x9a9387, [0, 2.3, -0.92], [0, 0, 0], [0.22, 0.2, 0.22])); B(0);
    A(1, Q(BX(), WT, [0.62, 2.7, 0.35], [0, 0, 0], [0.03, 0.45, 0.55], 0, ATL.cell.bannerMac));
    M.lithobolos = { b, t }; }
  const hgt = { elephant: 5.5, elephantM: 5.5, chariot: 2.9, lithobolos: 2.9, std: 2.6, stdCar: 2.6 };
  const TY = { lithobolos: 6, elephant: 2, elephantM: 2, chariot: 0, std: 6, stdCar: 6 };
  for (const k in M) { const m = M[k]; FIGM[k] = { ty: TY[k] ?? (K[k] ? K[k].ty : 0), b: mergeF(m.b), t: mergeF(m.t.length ? m.t : [Q(BX(), WT, [0, -50, 0], [0, 0, 0], [0.01, 0.01, 0.01])]), h: hgt[k] || (/^(companion|royalile|prodromos|heroM|numidian|punicCav|eques)$/.test(k) ? 3.0 : 2.15), mounted: /^(companion|royalile|prodromos|heroM|numidian|punicCav|eques)$/.test(k) }; }
  // projectiles and small props share the old simple-geometry path
  FIGM.ring = new THREE.RingGeometry(0.9, 1, 48); FIGM.ring.rotateX(-Math.PI / 2);
  FIGM.proj = {
    arrow: merge([P(cyl(0.02, 0.02, 4), 0xd8c8a0, [0, 0, 0], [Math.PI / 2, 0, 0], [1, 1.0, 1]), P(GEO.cone, C.iron, [0, 0, 0.55], [Math.PI / 2, 0, 0], [0.035, 0.11, 0.035]), P(GEO.box, 0xf0ece4, [0, 0, -0.45], [0, 0, 0], [0.06, 0.005, 0.14])]),
    jav: merge([P(cyl(0.022, 0.022, 4), C.wood, [0, 0, 0], [Math.PI / 2, 0, 0], [1, 1.6, 1]), P(GEO.cone, C.iron, [0, 0, 0.85], [Math.PI / 2, 0, 0], [0.04, 0.16, 0.04])]),
    sling: merge([P(GEO.sph, 0x6a6a6a, [0, 0, 0], [0, 0, 0], [0.06, 0.05, 0.08])]),
    stone: merge([P(GEO.dode, 0x9a9387, [0, 0, 0], [0, 0, 0], [0.32, 0.28, 0.32])]),
  };
}
function crewGeo(g) { const o = g.attributes.aAux.array; return Math.abs(o[1] - 2.75) < 0.01 && Math.abs(o[2] - 1.25) < 0.01; }
