// ===== soldiers: anatomy, period kit per unit, horses, elephants, chariots, engines =====
// Every vertex carries a bone id (aPart), joint pivots, a rig origin (aOrg) and a material code (aMat):
// 0 cloth, 1 bronze, 2 iron, 3 gold, 4 silver, 5 leather, 6 skin, 7 wood, 8 hair, 9 horse coat.
const FIGM = {};
let BONE = 0, BPIV = [0, 0, 0], BPIV2 = [0, 0, 0], ORG = [0, 0, 0], SEG = 8;
const _qm = new THREE.Matrix4(), _qe = new THREE.Euler(), _qq = new THREE.Quaternion(), _qv = new THREE.Vector3(), _qs = new THREE.Vector3(), _qc = new THREE.Color();
function Q(geo, color, pos = [0, 0, 0], rot = [0, 0, 0], scl = [1, 1, 1], mat = 0, cell = 0) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  _qe.set(rot[0], rot[1], rot[2]); _qq.setFromEuler(_qe); _qm.compose(_qv.set(pos[0], pos[1], pos[2]), _qq, _qs.set(scl[0], scl[1], scl[2])); g.applyMatrix4(_qm);
  return tag(g, color, mat, cell);
}
function tag(g, color, mat = 0, cell = 0) {
  const n = g.attributes.position.count; _qc.setHex(color); const col = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { col[i * 3] = _qc.r; col[i * 3 + 1] = _qc.g; col[i * 3 + 2] = _qc.b; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); uvCell(g, cell, !!cell);
  const f1 = (v) => { const a = new Float32Array(n); a.fill(v); return new THREE.BufferAttribute(a, 1); }, f3 = (v) => { const a = new Float32Array(n * 3); for (let i = 0; i < n; i++) a.set(v, i * 3); return new THREE.BufferAttribute(a, 3); };
  const isLowLeg = BONE >= 17 && BONE <= 20; g.setAttribute('aPM', f1(BONE + mat * 64)); g.setAttribute('aPivot', f3(BPIV)); g.setAttribute('aAux', f3(isLowLeg ? BPIV2 : ORG));
  return g;
}
function mergeF(list) {
  const names = ['position', 'normal', 'color', 'uv', 'aPM', 'aPivot', 'aAux']; let n = 0; for (const g of list) { if (g.index) throw new Error('indexed part in figure'); n += g.attributes.position.count; }
  const m = new THREE.BufferGeometry();
  for (const nm of names) { const sz = list[0].attributes[nm].itemSize, arr = new Float32Array(n * sz); let o = 0; for (const g of list) { arr.set(g.attributes[nm].array, o); o += g.attributes[nm].array.length; } m.setAttribute(nm, new THREE.BufferAttribute(arr, sz)); }
  m.computeBoundingSphere(); return m;
}
const B = (id, piv, piv2) => { BONE = id; if (piv) BPIV = piv; if (piv2) BPIV2 = piv2; };
const CY = (rt, rb, s) => new THREE.CylinderGeometry(rt, rb, 1, s || SEG, 1);
const SP = (w = SEG + 2, h = SEG, ps = 0, pl = TAU, ts = 0, tl = Math.PI) => new THREE.SphereGeometry(1, w, h, ps, pl, ts, tl);
const BX = () => new THREE.BoxGeometry(1, 1, 1);
const CN = (s) => new THREE.ConeGeometry(1, 1, s || SEG);
// capsule-like limb between two points (rest pose)
function limb(A, team, a, b, r0, r1, col, mat = 6) {
  const dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], L = Math.hypot(dx, dy, dz);
  const g = CY(r1, r0).toNonIndexed(); const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), new THREE.Vector3(dx, dy, dz).normalize());
  const m = new THREE.Matrix4().compose(new THREE.Vector3((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2), q, new THREE.Vector3(1, L, 1)); g.applyMatrix4(m);
  A(team, tag(g, col, mat));
}
// ---- pose math mirrored from the GLSL rig: model attachments in the posed stance, then convert to rest coordinates ----
const RIGJ = { SH_L: [0.26, 1.54, 0], EL_L: [0.3, 1.26, 0.03], SH_R: [-0.26, 1.54, 0], EL_R: [-0.3, 1.26, 0.03] }; // a figure facing +z has its left hand at +x
function aboutM(pv, ex, ey, ez) { const T = new THREE.Matrix4().makeTranslation(pv[0], pv[1], pv[2]), R = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(ex, ey, ez, 'YXZ')), Ti = new THREE.Matrix4().makeTranslation(-pv[0], -pv[1], -pv[2]); return T.multiply(R).multiply(Ti); }
function toRest(g, side, ua, fa) {
  const o = ORG, sh = side === 'L' ? RIGJ.SH_L : RIGJ.SH_R, el = side === 'L' ? RIGJ.EL_L : RIGJ.EL_R;
  const S = aboutM([sh[0] + o[0], sh[1] + o[1], sh[2] + o[2]], ua[0], -ua[1], -ua[2]), Eb = aboutM([el[0] + o[0], el[1] + o[1], el[2] + o[2]], fa, 0, 0);
  const M = S.multiply(Eb); g.applyMatrix4(M.invert()); return g;
}
// default stances (match the shader with lvl = wk = guard = 0)
const POSE = { shieldL: [[-0.55, 0, 0.22], -0.95], bowL: [[-0.35, 0, 0.12], -0.3], pikeL: [[-0.85, 0, 0.1], -0.7] };
// ======================= the human =======================
// o: skin, hair, beard, tunic (team if null), tunicLen, armour {type, col, ptery, team}, greaves, feet, trousers, helm {...}, crest, shield {...}, weapon, side arm, cloak, extras
let DET = true, DET2 = true;
// cloth hangs in folds: push an (indexed) cylinder in and out around its axis, more towards the hem
function folds(g, n, amp, h = 1) {
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), r = Math.hypot(x, z); if (r < 1e-4) continue; const k = clamp((h / 2 - y) / h, 0, 1), th = Math.atan2(x, z), f = 1 + amp * (0.35 + 0.65 * k) * Math.sin(n * th + Math.sin(th * 3.0) * 0.8) / r; p.setX(i, x * f); p.setZ(i, z * f); }
  g.computeVertexNormals(); return g;
}
function human(o, org = [0, 0, 0], seated = false) {
  const b = [], t = []; const A = (team, g) => (team ? t : b).push(g); ORG = org; const [ox, oy, oz] = org;
  const skin = o.skin ?? 0xc98f66, hair = o.hair ?? 0x3a2618, tunic = o.tunic, teamTunic = tunic == null;
  const at = (x, y, z) => [x + ox, y + oy, z + oz];
  // --- legs ---
  if (!seated) {
    for (const s of [-1, 1]) {
      const L = s > 0, hip = at(0.12 * s, 0.95, 0), knee = at(0.12 * s, 0.52, 0.03), ank = at(0.12 * s, 0.1, 0.0);
      B(L ? 1 : 2); limb(A, 0, hip, knee, 0.085, 0.064, o.trousers ?? skin, o.trousers ? 0 : 6);
      if (DET) { const lc = o.trousers ?? skin, lm = o.trousers ? 0 : 6; A(0, Q(SP(8, 6), lc, at(0.122 * s, 0.76, 0.035), [0.08, 0, 0], [0.078, 0.17, 0.072], lm)); A(0, Q(SP(7, 5), lc, at(0.15 * s, 0.7, 0.0), [0, 0, -0.1 * s], [0.05, 0.14, 0.06], lm)); }
      if (o.trousers) A(0, Q(CY(0.072, 0.07), o.trousers, at(0.12 * s, 0.56, 0.02), [0, 0, 0], [1, 0.12, 1], 0, o.check ? ATL.cell.checker : 0));
      B(L ? 3 : 4); limb(A, 0, knee, ank, 0.06, 0.042, o.trousers ?? skin, o.trousers ? 0 : 6);
      if (DET && !o.greaves) { const lc = o.trousers ?? skin, lm = o.trousers ? 0 : 6; A(0, Q(SP(8, 6), lc, at(0.12 * s, 0.37, -0.028), [-0.05, 0, 0], [0.056, 0.11, 0.058], lm)); }
      if (DET && o.greaves) { const gc = o.greavesC ?? C.bronze, gm = gc === C.gold ? 3 : gc === 0xd8dde4 ? 4 : 1; A(0, Q(SP(8, 6), gc, at(0.12 * s, 0.36, -0.02), [-0.05, 0, 0], [0.066, 0.12, 0.064], gm)); }
      A(0, Q(SP(8, 6), o.trousers ?? skin, knee, [0, 0, 0], [0.066, 0.06, 0.07], o.trousers ? 0 : 6));
      if (o.greaves) { A(0, Q(CY(0.07, 0.056), o.greavesC ?? C.bronze, at(0.12 * s, 0.32, 0.02), [0.05, 0, 0], [1, 0.42, 1.05], 1)); A(0, Q(SP(8, 6), o.greavesC ?? C.bronze, at(0.12 * s, 0.54, 0.05), [0, 0, 0], [0.068, 0.07, 0.06], 1)); }
      const fc = o.feet === 'bare' ? skin : o.feet === 'boot' ? 0x4a3020 : 0x6b4a2c;
      if (DET) { A(0, Q(SP(8, 6), fc, at(0.12 * s, 0.045, 0.1), [0, 0, 0], [0.052, 0.042, 0.12], o.feet === 'bare' ? 6 : 5)); A(0, Q(SP(7, 5), fc, at(0.12 * s, 0.055, -0.02), [0, 0, 0], [0.048, 0.055, 0.06], o.feet === 'bare' ? 6 : 5)); A(0, Q(BX(), fc, at(0.12 * s, 0.018, 0.05), [0, 0, 0], [0.09, 0.03, 0.22], o.feet === 'bare' ? 6 : 5)); }
      else A(0, Q(BX(), fc, at(0.12 * s, 0.045, 0.06), [0, 0, 0], [0.1, 0.07, 0.25], o.feet === 'bare' ? 6 : 5));
      if (o.feet === 'boot' || o.feet === 'krepis') A(0, Q(CY(0.05, 0.048), fc, at(0.12 * s, 0.16, 0.0), [0, 0, 0], [1, 0.16, 1], 5));
      if (DET2 && o.feet === 'krepis') { for (const y of [0.09, 0.14, 0.2]) A(0, Q(new THREE.TorusGeometry(0.05, 0.006, 4, 10), 0x3a2414, at(0.12 * s, y, 0.0), [Math.PI / 2, 0, 0], [1, 1, 1], 5)); A(0, Q(BX(), 0x3a2414, at(0.12 * s, 0.075, 0.12), [0.3, 0, 0], [0.09, 0.012, 0.012], 5)); }
      if (DET && o.feet === 'bare') A(0, Q(BX(), 0x5a3a22, at(0.12 * s, 0.006, 0.05), [0, 0, 0], [0.095, 0.012, 0.23], 5));
    }
  } else {
    // seated rider: thighs forward over the horse, shins down its flanks (static with the horse)
    B(0); for (const s of [-1, 1]) { limb(A, 0, at(0.14 * s, 0.95, 0.0), at(0.3 * s, 0.82, 0.38), 0.085, 0.066, o.trousers ?? skin, o.trousers ? 0 : 6); limb(A, 0, at(0.3 * s, 0.82, 0.38), at(0.3 * s, 0.38, 0.28), 0.06, 0.045, o.trousers ?? skin, o.trousers ? 0 : 6); A(0, Q(BX(), o.feet === 'bare' ? skin : 0x6b4a2c, at(0.3 * s, 0.33, 0.34), [0.5, 0, 0], [0.09, 0.07, 0.22], 5)); if (o.greaves) A(0, Q(CY(0.066, 0.052), C.bronze, at(0.3 * s, 0.6, 0.33), [0.2, 0, 0], [1, 0.38, 1.05], 1)); }
  }
  // --- pelvis, tunic skirt (static) ---
  B(0);
  const tl = o.tunicLen ?? 0.34, ar = o.armour || { type: 'none' }, armoured = ar.type === 'lino' || ar.type === 'muscle' || ar.type === 'mail' || ar.type === 'triple';
  A(teamTunic ? 1 : 0, Q(DET ? folds(new THREE.CylinderGeometry(0.185, 0.235 + tl * 0.1, 1, 28, 3), 11, 0.012) : CY(0.185, 0.235 + tl * 0.1, SEG + 3), teamTunic ? WT : tunic, at(0, 0.97 - tl / 2, 0), [0, 0, 0], [1, tl, 0.82]));
  if (o.border) A(0, Q(CY(0.237 + tl * 0.1, 0.24 + tl * 0.1, SEG + 3), o.border, at(0, 0.97 - tl + 0.025, 0), [0, 0, 0], [1, 0.045, 0.83]));
  // pteruges hang from the corselet: two staggered rows of leather or linen strips
  if (ar.ptery) { const n = QUALITY !== 'fast' ? 13 : 9; for (let row = 0; row < 2; row++) for (let i = 0; i < n; i++) { const a = (i + row * 0.5) / n * TAU, r = 0.215 + row * 0.014; A(0, Q(BX(), row ? ar.ptery : (ar.ptery2 ?? ar.ptery), at(Math.sin(a) * r, 0.86 - row * 0.06, Math.cos(a) * r * 0.84), [0.12 * Math.cos(a), a, 0], [0.075, 0.17, 0.016], ar.ptery === C.bronze ? 1 : 5)); } }
  // --- torso (bone 5): chest wider than the waist, shoulders rounded ---
  B(5);
  const torsoC = armoured ? null : (teamTunic ? WT : tunic), torsoTeam = !armoured && teamTunic;
  if (!armoured) { A(torsoTeam ? 1 : 0, Q(CY(0.225, 0.185, SEG + 3), torsoC, at(0, 1.27, 0), [0, 0, 0], [1, 0.5, 0.72])); A(torsoTeam ? 1 : 0, Q(SP(SEG + 3, 6), torsoC, at(0, 1.47, -0.005), [0, 0, 0], [0.24, 0.1, 0.17])); }
  else { for (const s of [-1, 1]) A(teamTunic ? 1 : 0, Q(SP(8, 6), teamTunic ? WT : tunic, at(0.235 * s, 1.44, 0), [0, 0, 0], [0.068, 0.07, 0.068])); }
  if (ar.type === 'lino') {
    A(ar.team ? 1 : 0, Q(CY(0.238, 0.198, SEG + 3), ar.team ? WT : ar.col, at(0, 1.25, 0), [0, 0, 0], [1, 0.44, 0.76]));
    A(0, Q(SP(SEG + 3, 6), ar.col, at(0, 1.465, -0.005), [0, 0, 0], [0.25, 0.09, 0.18]));
    for (const s of [-1, 1]) A(0, Q(BX(), ar.flap ?? ar.col, at(0.12 * s, 1.52, 0.0), [0, 0, s * 0.22], [0.16, 0.04, 0.3]));
    if (ar.trim) { const tm = ar.trim === C.bronze || ar.trim === C.gold ? 1 : 0; A(0, Q(CY(0.201, 0.199, SEG + 3), ar.trim, at(0, 1.05, 0), [0, 0, 0], [1, 0.045, 0.77], tm)); A(0, Q(CY(0.232, 0.23, SEG + 3), ar.trim, at(0, 1.4, 0), [0, 0, 0], [1, 0.03, 0.77], tm)); }
    if (ar.scales) A(0, Q(CY(0.222, 0.21, SEG + 3), ar.scales, at(0, 1.17, 0), [0, 0, 0], [1, 0.16, 0.78], 4));
    if (DET) { for (const s2 of [-1, 1]) { A(0, Q(BX(), ar.flap ?? ar.col, at(0.1 * s2, 1.46, 0.135), [0.25, 0, s2 * 0.12], [0.07, 0.11, 0.02])); A(0, Q(SP(5, 4), ar.trim ?? 0x8e1a2a, at(0.1 * s2, 1.4, 0.158), [0, 0, 0], [0.018, 0.018, 0.012], 0)); } A(0, Q(CY(0.045, 0.045, 12), C.gold, at(0, 1.31, 0.183), [Math.PI / 2 - 0.12, 0, 0], [1, 0.02, 1], 3)); if (DET2) A(0, Q(SP(6, 5), 0x6a4a2a, at(0, 1.31, 0.19), [0, 0, 0], [0.022, 0.024, 0.01], 1)); for (const s2 of [-1, 1]) A(0, Q(BX(), ar.trim ?? ar.col, at(0.215 * s2, 1.2, 0.0), [0, 0, 0], [0.012, 0.36, 0.3])); }
  } else if (ar.type === 'muscle') {
    const mc = ar.col ?? C.bronze, mm = mc === C.gold ? 3 : mc === 0xc9ccd2 ? 4 : 1;
    A(0, Q(CY(0.24, 0.195, SEG + 3), mc, at(0, 1.25, 0), [0, 0, 0], [1, 0.48, 0.76], mm)); A(0, Q(SP(SEG + 3, 6), mc, at(0, 1.47, -0.005), [0, 0, 0], [0.25, 0.09, 0.18], mm));
    for (const s of [-1, 1]) A(0, Q(SP(8, 6), mc, at(0.095 * s, 1.37, 0.12), [0, 0, 0], [0.1, 0.075, 0.07], mm));
    for (let i = 0; i < 3; i++) for (const s of [-1, 1]) A(0, Q(SP(6, 4), mc, at(0.05 * s, 1.24 - i * 0.065, 0.15), [0, 0, 0], [0.045, 0.03, 0.028], mm));
    if (DET) { A(0, Q(CY(0.236, 0.232, SEG + 3), mc, at(0, 1.035, 0), [0, 0, 0], [1, 0.03, 0.78], mm)); for (const s of [-1, 1]) A(0, Q(SP(6, 4), mc, at(0.13 * s, 1.5, 0.11), [0, 0, 0.3 * s], [0.07, 0.022, 0.03], mm)); if (DET2) for (const s of [-1, 1]) A(0, Q(SP(5, 4), C.gold, at(0.1 * s, 1.52, 0.12), [0, 0, 0], [0.016, 0.016, 0.012], 3)); }
  } else if (ar.type === 'triple') { // Samnite triple-disc cuirass on a leather corselet
    A(0, Q(CY(0.232, 0.195, SEG + 3), 0x6b4a2c, at(0, 1.26, 0), [0, 0, 0], [1, 0.46, 0.75], 5)); A(0, Q(SP(SEG + 3, 6), 0x6b4a2c, at(0, 1.47, -0.005), [0, 0, 0], [0.24, 0.09, 0.17], 5));
    for (const [x, y] of [[-0.075, 1.37], [0.075, 1.37], [0, 1.24]]) A(0, Q(CY(0.07, 0.07, 12), C.bronze, at(x, y, 0.17), [Math.PI / 2, 0, 0], [1, 0.02, 1], 1));
    A(0, Q(CY(0.21, 0.2, SEG + 3), C.bronze, at(0, 1.06, 0), [0, 0, 0], [1, 0.09, 0.78], 1));
  } else if (ar.type === 'mail') {
    A(0, Q(CY(0.236, 0.21, SEG + 3), 0x8c9096, at(0, 1.2, 0), [0, 0, 0], [1, 0.58, 0.77], 2)); A(0, Q(SP(SEG + 3, 6), 0x8c9096, at(0, 1.47, -0.005), [0, 0, 0], [0.25, 0.09, 0.18], 2));
    for (const s of [-1, 1]) A(0, Q(BX(), 0x8c9096, at(0.12 * s, 1.52, 0.0), [0, 0, s * 0.22], [0.16, 0.035, 0.3], 2));
  } else if (ar.type === 'pectoral') { A(0, Q(BX(), C.bronze, at(0, 1.33, 0.15), [0.1, 0, 0], [0.19, 0.19, 0.02], 1)); }
  if (o.belt) A(0, Q(CY(0.202, 0.2, SEG + 3), o.belt, at(0, 1.06, 0), [0, 0, 0], [1, 0.05, 0.78], o.belt === C.bronze ? 1 : 5));
  if (o.baldric) A(0, Q(BX(), 0x5a3a22, at(0, 1.3, 0.02), [0, 0, -0.75], [0.04, 0.62, 0.42], 5));
  if (o.torc) A(0, Q(new THREE.TorusGeometry(0.075, 0.014, 6, 12), C.gold, at(0, 1.56, 0.02), [Math.PI / 2 + 0.2, 0, 0], [1, 1, 1], 3));
  if (o.quiver) { A(0, Q(CY(0.06, 0.05, 8), 0x7a4a26, at(-0.12, 1.32, -0.2), [0.35, 0, 0.35], [1, 0.62, 1], 5)); for (let i = 0; i < 4; i++) A(0, Q(BX(), 0xe8e0d0, at(-0.2 - i * 0.015, 1.66, -0.33 + i * 0.01), [0.35, 0, 0.35], [0.03, 0.1, 0.015])); }
  if (o.slingWraps) { A(0, Q(new THREE.TorusGeometry(0.235, 0.014, 5, 14), 0x8a6a42, at(0, 1.08, 0), [Math.PI / 2, 0, 0], [1, 0.84, 1], 5)); }
  if (DET && !o.sideSword && (o.weapon === 'spear' || o.weapon === 'sarissa') && o.shield && !seated) { A(0, Q(BX(), 0x3a2a1e, at(0.25, 1.0, -0.04), [-0.55, 0, -0.12], [0.045, 0.4, 0.075], 5)); A(0, Q(BX(), C.bronze, at(0.25, 0.83, -0.14), [-0.55, 0, -0.12], [0.05, 0.04, 0.08], 1)); A(0, Q(BX(), 0x5a3a22, at(0.24, 1.17, 0.07), [-0.55, 0, -0.12], [0.03, 0.12, 0.03], 7)); A(0, Q(BX(), 0x4a3020, at(0.02, 1.3, 0.0), [0, 0, 0.75], [0.028, 0.66, 0.43], 5)); }
  if (o.sideSword) { A(0, Q(BX(), 0x3a2a1e, at(0.24, 1.0, 0.05), [0.35, 0, -0.1], [0.05, 0.42, 0.08], 5)); A(0, Q(BX(), C.bronze, at(0.22, 1.2, 0.12), [0.35, 0, -0.1], [0.12, 0.03, 0.05], 1)); }
  // neck
  B(5); A(0, Q(CY(0.055, 0.062, 8), skin, at(0, 1.6, 0.0), [0, 0, 0], [1, 0.12, 1], 6));
  // --- cloak (bone 11): chlamys pinned at the right shoulder, hanging behind ---
  if (o.cloak) { B(11); const cl = o.cloak === true ? null : o.cloak; const dg = DET ? folds(new THREE.CylinderGeometry(0.22, 0.33, 0.9, 26, 4, true, Math.PI - 1.25, 2.5), 13, 0.022, 0.9) : new THREE.CylinderGeometry(0.22, 0.33, 0.9, 12, 3, true, Math.PI - 1.25, 2.5); A(cl ? 0 : 1, Q(dg, cl ?? WT2, at(0, 1.07, -0.02), [0.08, 0, 0], [1, 1, 0.85])); A(cl ? 0 : 1, Q(new THREE.CylinderGeometry(0.2, 0.235, 0.1, 12, 1, true, Math.PI - 1.6, 3.2), cl ?? WT2, at(0, 1.5, 0), [0, 0, 0], [1, 1, 0.86])); A(0, Q(SP(6, 4), C.gold, at(-0.19, 1.5, 0.09), [0, 0, 0], [0.03, 0.03, 0.02], 3)); }
  // --- head (bone 6) ---
  B(6); headParts(A, o, at);
  // --- shield arm (7 upper, 8 forearm + shield) ---
  for (const side of ['L', 'R']) {
    const s = side === 'L' ? 1 : -1, sh = at(0.26 * s, 1.54, 0), el = at(0.3 * s, 1.26, 0.03), wr = at(0.31 * s, 1.0, 0.04);
    const armC = o.sleeves ?? skin, armM = o.sleeves ? 0 : 6;
    B(side === 'L' ? 7 : 9); limb(A, 0, sh, el, 0.068, 0.054, armC, armM); A(0, Q(SP(8, 6), armC, sh, [0, 0, 0], [0.074, 0.07, 0.072], armM));
    if (DET) { A(0, Q(SP(8, 6), armC, at(0.282 * s, 1.4, 0.03), [0, 0, 0.08 * s], [0.06, 0.11, 0.058], armM)); A(0, Q(SP(7, 5), armC, at(0.27 * s, 1.43, -0.02), [0, 0, 0.08 * s], [0.054, 0.095, 0.052], armM)); }
    B(side === 'L' ? 8 : 10); limb(A, 0, el, wr, 0.054, 0.038, skin, 6); if (!(side === 'L' && o.shield)) A(0, Q(SP(7, 5), skin, at(0.31 * s, 0.95, 0.05), [0, 0, 0], [0.048, 0.06, 0.052], 6));
    if (DET) { A(0, Q(SP(7, 5), skin, at(0.303 * s, 1.18, 0.04), [0, 0, 0], [0.058, 0.09, 0.055], 6)); }
    if (o.bracer) A(0, Q(CY(0.045, 0.04, 8), o.bracer, at(0.305 * s, 1.1, 0.035), [0, 0, 0], [1, 0.14, 1], o.bracer === C.bronze ? 1 : 5));
  }
  // shield on the left forearm, modelled in the guard stance
  if (o.shield) shieldParts(A, o.shield, o.ty === 5 ? POSE.pikeL : POSE.shieldL);
  if (o.bow) { B(8); const bg = []; const bA = (tm, g) => bg.push(g); bowParts(bA, at); for (const g of bg) A(0, toRest(g, 'L', POSE.bowL[0], POSE.bowL[1])); }
  // --- weapon (bone 27): modelled upright in the right fist ---
  B(27); weaponParts(A, o, at(-0.31, 0.95, 0.05));
  B(0); return { b, t };
}
function headParts(A, o, at) {
  const skin = o.skin ?? 0xc98f66, hair = o.hair ?? 0x3a2618, hy = 1.74, hm = o.helm || {};
  A(0, Q(SP(12, 10), skin, at(0, hy, 0.005), [0, 0, 0], [0.098, 0.12, 0.11], 6));
  A(0, Q(SP(8, 6), skin, at(0, hy - 0.08, 0.05), [0, 0, 0], [0.07, 0.05, 0.065], 6)); // jaw
  A(0, Q(BX(), skin, at(0, hy - 0.01, 0.11), [0.25, 0, 0], [0.028, 0.06, 0.035], 6)); // nose
  for (const s of [-1, 1]) { A(0, Q(SP(6, 4), 0x1a120e, at(0.038 * s, hy + 0.015, 0.098), [0, 0, 0], [0.014, 0.01, 0.008])); A(0, Q(BX(), hair, at(0.04 * s, hy + 0.045, 0.1), [0, 0, s * 0.12], [0.045, 0.012, 0.015], 8)); A(0, Q(SP(6, 4), skin, at(0.098 * s, hy, 0.0), [0, 0, 0], [0.018, 0.035, 0.025], 6)); }
  A(0, Q(BX(), 0x7a3a30, at(0, hy - 0.06, 0.098), [0, 0, 0], [0.04, 0.008, 0.01]));
  if (DET) { A(0, Q(BX(), skin, at(0, hy + 0.03, 0.098), [0.1, 0, 0], [0.12, 0.022, 0.02], 6)); for (const s of [-1, 1]) A(0, Q(SP(6, 4), skin, at(0.058 * s, hy - 0.03, 0.08), [0, 0, 0], [0.03, 0.025, 0.025], 6)); }
  // hair and beard
  if (hm.type !== 'none-hair') {
    if (!hm.type || hm.type === 'band' || hm.type === 'diadem' || hm.type === 'bare' || hm.type === 'wreath' || hm.type === 'kausia' || hm.type === 'pilos' || hm.type === 'sling' || hm.type === 'none') { A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.6), hair, at(0, hy + 0.0, -0.012), [-0.25, 0, 0], [0.108, 0.13, 0.118], 8)); if (o.longHair) A(0, Q(BX(), hair, at(0, hy - 0.08, -0.09), [0.1, 0, 0], [0.18, 0.2, 0.06], 8)); }
    if (o.curls) for (let i = 0; i < 7; i++) { const a = -1.4 + i / 6 * 2.8; A(0, Q(SP(5, 4), hair, at(Math.sin(a) * 0.105, hy + 0.06, Math.cos(a) * 0.1 - 0.01), [0, 0, 0], [0.03, 0.03, 0.03], 8)); }
  }
  if (o.beard === 'full') { A(0, Q(SP(8, 6), o.beardC ?? hair, at(0, hy - 0.1, 0.06), [0.3, 0, 0], [0.085, 0.08, 0.06], 8)); A(0, Q(BX(), o.beardC ?? hair, at(0, hy - 0.04, 0.1), [0, 0, 0], [0.07, 0.015, 0.02], 8)); }
  if (o.beard === 'curled') { for (let i = 0; i < 9; i++) { const x = (i % 3 - 1) * 0.035, y = -0.09 - Math.floor(i / 3) * 0.035; A(0, Q(SP(5, 4), o.beardC ?? hair, at(x, hy + y, 0.075 - Math.floor(i / 3) * 0.01), [0, 0, 0], [0.024, 0.024, 0.024], 8)); } }
  if (o.beard === 'short') A(0, Q(SP(8, 6), o.beardC ?? hair, at(0, hy - 0.085, 0.055), [0.3, 0, 0], [0.078, 0.055, 0.055], 8));
  if (o.moustache) A(0, Q(BX(), o.beardC ?? hair, at(0, hy - 0.045, 0.104), [0, 0, 0], [0.08, 0.014, 0.014], 8));
  helmParts(A, hm, at, hy);
}
// ---- helmets after excavated and painted examples ----
function helmParts(A, h, at, hy) {
  const c = h.col ?? C.bronze, m = c === C.gold ? 3 : c === 0xc9ccd2 || c === 0xd8dde4 ? 4 : c === C.iron ? 2 : 1, B12 = () => { BONE = 12; }, B6 = () => { BONE = 6; };
  const crest = (col, kind = 'long', h0 = hy + 0.13) => { B12(); if (kind === 'long') { A(0, Q(BX(), C.bronze, at(0, h0 + 0.0, 0), [0, 0, 0], [0.02, 0.035, 0.17], 1)); A(col == null ? 1 : 0, Q(new THREE.CylinderGeometry(0.085, 0.085, 0.035, 12, 1, false, 0, Math.PI), col ?? WT, at(0, h0 + 0.02, -0.02), [0, Math.PI / 2, Math.PI / 2], [1, 0.75, 1.15])); A(col == null ? 1 : 0, Q(BX(), col ?? WT, at(0, h0 - 0.04, -0.16), [-0.35, 0, 0], [0.035, 0.2, 0.03])); }
    else if (kind === 'trans') A(col == null ? 1 : 0, Q(new THREE.CylinderGeometry(0.12, 0.12, 0.045, 12, 1, false, 0, Math.PI), col ?? WT, at(0, h0 + 0.05, 0), [0, 0, Math.PI / 2], [1, 1, 1]));
    else if (kind === 'feathers') { for (const s of [-1, 1]) A(0, Q(BX(), col ?? 0xf4f0e6, at(0.09 * s, h0 + 0.12, -0.02), [0, 0, -0.25 * s], [0.025, 0.3, 0.05])); }
    else if (kind === 'tri') { for (const s of [-1, 0, 1]) A(0, Q(BX(), s ? 0x1a1416 : 0x6a1a3a, at(0.03 * s, h0 + 0.16, 0), [0, 0, -0.12 * s], [0.02, 0.38, 0.04])); }
    else if (kind === 'plume') A(col == null ? 1 : 0, Q(SP(6, 6), col ?? WT, at(0, h0 + 0.12, -0.06), [0.5, 0, 0], [0.05, 0.16, 0.05]));
    B6(); };
  switch (h.type) {
    case 'phryg': // Thracian/Phrygian: forward-curving apex, peak, cheek-pieces moulded as a beard
      A(0, Q(SP(12, 8, 0, TAU, 0, Math.PI * 0.55), c, at(0, hy + 0.0, 0), [0, 0, 0], [0.125, 0.15, 0.135], m));
      A(0, Q(CN(10), c, at(0, hy + 0.15, 0.07), [0.75, 0, 0], [0.07, 0.17, 0.07], m)); A(0, Q(SP(8, 6), c, at(0, hy + 0.17, 0.12), [0, 0, 0], [0.05, 0.05, 0.05], m));
      A(0, Q(BX(), c, at(0, hy + 0.035, 0.125), [0.5, 0, 0], [0.22, 0.012, 0.06], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.098 * s, hy - 0.065, 0.045), [0.12, s * 0.25, s * 0.06], [0.022, 0.13, 0.12], m));
      A(0, Q(BX(), c, at(0, hy - 0.05, -0.12), [-0.4, 0, 0], [0.2, 0.1, 0.02], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long', hy + 0.15); break;
    case 'attic':
      A(0, Q(SP(12, 8, 0, TAU, 0, Math.PI * 0.55), c, at(0, hy, 0), [0, 0, 0], [0.124, 0.14, 0.135], m)); A(0, Q(BX(), c, at(0, hy + 0.05, 0.12), [0.3, 0, 0], [0.2, 0.03, 0.03], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.1 * s, hy - 0.06, 0.04), [0.15, 0, s * 0.1], [0.022, 0.12, 0.1], m)); A(0, Q(BX(), c, at(0, hy - 0.04, -0.12), [-0.3, 0, 0], [0.2, 0.1, 0.02], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long'); break;
    case 'cor': // Corinthian, pushed up or worn down
      A(0, Q(SP(12, 9, 0, TAU, 0, Math.PI * 0.62), c, at(0, hy, 0), [0, 0, 0], [0.125, 0.14, 0.135], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.06 * s, hy - 0.06, 0.1), [0, s * 0.35, 0], [0.07, 0.13, 0.02], m)); A(0, Q(BX(), c, at(0, hy - 0.0, 0.13), [0, 0, 0], [0.02, 0.09, 0.02], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long'); break;
    case 'boeot': // Boeotian: folded brim, recommended by Xenophon for horsemen
      A(0, Q(SP(12, 8, 0, TAU, 0, Math.PI * 0.5), c, at(0, hy + 0.02, 0), [0, 0, 0], [0.12, 0.13, 0.13], m));
      A(0, Q(new THREE.CylinderGeometry(0.21, 0.2, 0.05, 14, 1, true), c, at(0, hy + 0.0, 0), [0.04, 0, 0], [1, 1, 1], m));
      for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; A(0, Q(BX(), c, at(Math.sin(a) * 0.19, hy - 0.04, Math.cos(a) * 0.19), [0.5 * Math.cos(a), a, 0], [0.12, 0.08, 0.012], m)); }
      if (h.crest !== undefined) crest(h.crest, 'plume'); break;
    case 'konos': case 'pilos': // conical felt cap or its bronze copy
      A(0, Q(CN(12), c, at(0, hy + 0.12, -0.01), [0, 0, 0], [0.12, 0.24, 0.13], m)); A(0, Q(CY(0.13, 0.13, 12), c, at(0, hy + 0.02, -0.01), [0, 0, 0], [1, 0.03, 1.05], m)); if (h.crest !== undefined) crest(h.crest, 'plume', hy + 0.12); break;
    case 'kausia': A(0, Q(CY(0.15, 0.15, 14), c, at(0, hy + 0.07, 0), [0, 0, 0], [1, 0.07, 1], 0)); A(0, Q(CY(0.13, 0.15, 14), c, at(0, hy + 0.11, 0), [0, 0, 0], [1, 0.05, 1], 0)); break;
    case 'monte': // Montefortino: top knob, short neck-guard, plumes
      A(0, Q(SP(12, 8, 0, TAU, 0, Math.PI * 0.55), c, at(0, hy + 0.01, 0), [0, 0, 0], [0.122, 0.15, 0.13], m)); A(0, Q(SP(6, 5), c, at(0, hy + 0.16, 0), [0, 0, 0], [0.025, 0.035, 0.025], m)); A(0, Q(BX(), c, at(0, hy - 0.02, -0.12), [-0.6, 0, 0], [0.2, 0.08, 0.015], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.1 * s, hy - 0.06, 0.04), [0, 0, s * 0.1], [0.02, 0.12, 0.09], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'tri', hy + 0.1); break;
    case 'punic': // Hellenistic-Punic bronze with brow ridge and tall crest
      A(0, Q(SP(12, 8, 0, TAU, 0, Math.PI * 0.55), c, at(0, hy + 0.01, 0), [0, 0, 0], [0.125, 0.16, 0.135], m)); A(0, Q(BX(), c, at(0, hy + 0.04, 0.125), [0.4, 0, 0], [0.22, 0.02, 0.04], m));
      for (const s of [-1, 1]) A(0, Q(BX(), c, at(0.1 * s, hy - 0.06, 0.04), [0.1, 0, s * 0.1], [0.022, 0.12, 0.1], m));
      if (h.crest !== undefined) crest(h.crest, h.crestKind || 'long', hy + 0.14); break;
    case 'iberian': A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.5), 0x4a3424, at(0, hy + 0.02, 0), [0, 0, 0], [0.12, 0.13, 0.13], 5)); A(0, Q(SP(6, 4), 0x4a3424, at(0, hy + 0.15, 0), [0, 0, 0], [0.05, 0.05, 0.05], 5)); if (h.crest !== undefined) crest(h.crest, 'plume', hy + 0.1); break;
    case 'band': A(0, Q(CY(0.113, 0.113, 12), h.col ?? 0xefe6d2, at(0, hy + 0.05, -0.01), [0, 0, 0], [1, 0.035, 1.06], 0)); if (h.feather) { A(0, Q(BX(), h.feather, at(-0.07, hy + 0.17, -0.06), [-0.2, 0, 0.3], [0.025, 0.22, 0.04])); } break;
    case 'diadem': A(0, Q(CY(0.114, 0.114, 12), 0xf4efe2, at(0, hy + 0.055, -0.01), [0, 0, 0], [1, 0.03, 1.06], 0)); A(0, Q(BX(), 0xf4efe2, at(0, hy + 0.03, -0.14), [0.4, 0, 0], [0.02, 0.12, 0.015])); break;
    case 'wreath': for (let i = 0; i < 12; i++) { const a = -1.3 + i / 11 * 2.6, s = i % 2 ? 1 : -1; A(0, Q(SP(4, 3), 0x7c8c46, at(Math.sin(a) * 0.112, hy + 0.06, Math.cos(a) * 0.112 - 0.01), [0, a, 0.5 * s], [0.03, 0.012, 0.018])); } break;
    case 'wolf': A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.55), 0x6a5038, at(0, hy + 0.02, 0), [0, 0, 0], [0.125, 0.14, 0.135], 5)); A(0, Q(BX(), 0x5a4030, at(0, hy - 0.06, -0.13), [0, 0, 0], [0.22, 0.25, 0.04], 5)); for (const s of [-1, 1]) A(0, Q(CN(4), 0x5a4030, at(0.06 * s, hy + 0.15, 0.02), [0, 0, 0], [0.025, 0.06, 0.02], 5)); break;
    case 'sling': A(0, Q(new THREE.TorusGeometry(0.11, 0.012, 5, 14), 0x8a6a42, at(0, hy + 0.06, -0.01), [Math.PI / 2, 0, 0], [1, 1.05, 1], 5)); break;
    case 'lionskin': A(0, Q(SP(10, 6, 0, TAU, 0, Math.PI * 0.6), 0xb98a48, at(0, hy + 0.03, -0.01), [0, 0, 0], [0.13, 0.15, 0.14], 5)); A(0, Q(BX(), 0xb98a48, at(0, hy - 0.1, -0.16), [0.1, 0, 0], [0.26, 0.4, 0.04], 5)); break;
  }
}
function shieldParts(A, s, pose) {
  // built facing +z in front of the posed forearm, then carried back to rest pose
  const parts = []; const sA = (team, g) => parts.push([team, g]);
  const cx = 0.36 + ORG[0], cy = 1.16 + ORG[1], cz = 0.34 + ORG[2];
  const BUILD = {
    aspis: () => { const r = 0.48; sA(0, Q(CY(r, r * 0.96, 20), s.rim ?? C.bronze, [cx, cy, cz - 0.025], [Math.PI / 2, 0, 0], [1, 0.05, 1], 1)); const face = Q(new THREE.CircleGeometry(r * 0.92, 20), s.face ?? C.bronze, [cx, cy, cz + 0.003], [0, 0, 0], [1, 1, 1], s.faceMat ?? 1, s.cell ?? 0); sA(s.team ? 1 : 0, face); sA(0, Q(new THREE.TorusGeometry(r * 0.95, 0.025, 4, 22), s.rim ?? C.bronze, [cx, cy, cz], [0, 0, 0], [1, 1, 1], 1)); },
    pelte: () => { const r = 0.34; sA(0, Q(CY(r, r, 16), s.rim ?? C.bronze, [cx + 0.02, cy + 0.05, cz - 0.02], [Math.PI / 2, 0, 0], [1, 0.03, 1], 1)); sA(s.team ? 1 : 0, Q(new THREE.CircleGeometry(r * 0.94, 16), s.face ?? C.bronze, [cx + 0.02, cy + 0.05, cz + 0.002], [0, 0, 0], [1, 1, 1], s.faceMat ?? 1, s.cell ?? 0)); },
    oval: () => { sA(0, Q(CY(0.4, 0.4, 18), s.rim ?? 0x6b4a2c, [cx, cy, cz - 0.02], [Math.PI / 2, 0, 0], [0.72, 0.04, 1.35], 5)); sA(s.team ? 1 : 0, Q(new THREE.CircleGeometry(0.38, 18), s.face ?? 0xe9e0cc, [cx, cy, cz + 0.002], [0, 0, 0], [0.72, 1.35, 1], 0, s.cell ?? 0)); sA(0, Q(SP(8, 6), C.bronze, [cx, cy, cz + 0.02], [0, 0, 0], [0.07, 0.09, 0.04], 1)); },
    scutum: () => { const g = new THREE.CylinderGeometry(0.5, 0.5, 0.9, 12, 1, true, -0.7, 1.4); sA(s.team ? 1 : 0, Q(g, s.face ?? 0xa8402a, [cx, cy, cz - 0.42], [0, 0, 0], [1, 1.3, 1], 0, s.cell ?? ATL.cell.scutum)); sA(0, Q(BX(), C.bronze, [cx, cy, cz + 0.08], [0, 0, 0], [0.06, 1.15, 0.04], 1)); sA(0, Q(SP(8, 6), C.iron, [cx, cy, cz + 0.1], [0, 0, 0], [0.1, 0.12, 0.05], 2)); },
    small: () => { sA(0, Q(CY(0.23, 0.23, 14), s.rim ?? 0x6b4a2c, [cx, cy + 0.05, cz], [Math.PI / 2, 0, 0], [1, 0.03, 1], 5)); sA(s.team ? 1 : 0, Q(new THREE.CircleGeometry(0.22, 14), s.face ?? 0xd8c8a2, [cx, cy + 0.05, cz + 0.017], [0, 0, 0], [1, 1, 1], 0, s.cell ?? 0)); sA(0, Q(SP(6, 4), C.bronze, [cx, cy + 0.05, cz + 0.03], [0, 0, 0], [0.05, 0.05, 0.03], 1)); },
    celt: () => { sA(s.team ? 1 : 0, Q(CY(0.42, 0.42, 16), s.face ?? 0x7a6a42, [cx, cy - 0.05, cz], [Math.PI / 2, 0, 0], [0.62, 0.035, 1.5], 7, s.cell ?? 0)); sA(0, Q(BX(), 0x5a3a22, [cx, cy - 0.05, cz + 0.03], [0, 0, 0], [0.05, 1.1, 0.03], 7)); sA(0, Q(SP(8, 6), C.iron, [cx, cy - 0.05, cz + 0.05], [0, 0, 0], [0.08, 0.1, 0.04], 2)); },
  };
  (BUILD[s.type] || BUILD.aspis)();
  BONE = 8; for (const [team, g] of parts) { const gg = g.clone(); toRest(g, 'L', pose[0], pose[1]); retag(g, 8); A(team, g); }
}
function retag(g, bone) { const a = g.attributes.aPM.array; for (let i = 0; i < a.length; i++) a[i] = bone + Math.floor((a[i] + 0.5) / 64) * 64; }
function bowParts(A, at) { // composite bow held out in the left fist (built in the draw stance)
  const cx = 0.31 + ORG[0], cy = 1.5 + ORG[1], cz = 0.62 + ORG[2];
  for (let i = 0; i < 7; i++) { const t = (i - 3) / 3, y = cy + t * 0.48, z = cz - 0.08 * (1 - t * t) + (Math.abs(t) > 0.8 ? 0.04 : 0); A(0, Q(BX(), 0x5a3a20, [cx, y, z], [-(t * 0.5), 0, 0], [0.03, 0.17, 0.03], 7)); }
  A(0, Q(BX(), 0xe8e0d0, [cx, cy, cz - 0.1], [0, 0, 0], [0.006, 0.95, 0.006]));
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
      BONE = 29; BPIV = [hx, hy + 1.9, hz]; A(1, Q(new THREE.PlaneGeometry(0.62, 0.48, 6, 2), WT, [hx + 0.33, hy + 1.86, hz], [0, 0, 0], [1, 1, 1], 0, o.banner ?? ATL.cell.bannerMac)); A(1, Q(new THREE.PlaneGeometry(0.62, 0.48, 6, 2), WT, [hx + 0.33, hy + 1.86, hz - 0.002], [0, Math.PI, 0], [1, 1, 1], 0, o.banner ?? ATL.cell.bannerMac)); BONE = 27; break;
  }
}
// ======================= horses =======================
// a smooth tube through a list of centres with an elliptical section (rx across the body, ry in the plane of the curve)
function loftFrames(pts) {
  return pts.map((c, i) => {
    const a = pts[Math.max(0, i - 1)], b = pts[Math.min(pts.length - 1, i + 1)]; let tx = b[0] - a[0], ty = b[1] - a[1], tz = b[2] - a[2]; const tl = Math.hypot(tx, ty, tz) || 1; tx /= tl; ty /= tl; tz /= tl;
    let uy = tz, uz = -ty; const ul = Math.hypot(uy, uz) || 1; uy /= ul; uz /= ul; // up = t x X
    return { t: [tx, ty, tz], u: [0, uy, uz], s: [uy * tz - uz * ty, uz * tx, -uy * tx] };
  });
}
function loft(pts, rx, ry, seg) {
  const F = loftFrames(pts), n = pts.length, P = [], N = [], ring = (i, j) => { const th = j / seg * TAU, c = Math.cos(th), sn = Math.sin(th), f = F[i], p = pts[i];
    const nx = f.s[0] * c / rx[i] + f.u[0] * sn / ry[i], ny = f.s[1] * c / rx[i] + f.u[1] * sn / ry[i], nz = f.s[2] * c / rx[i] + f.u[2] * sn / ry[i], nl = Math.hypot(nx, ny, nz) || 1;
    return [p[0] + f.s[0] * c * rx[i] + f.u[0] * sn * ry[i], p[1] + f.s[1] * c * rx[i] + f.u[1] * sn * ry[i], p[2] + f.s[2] * c * rx[i] + f.u[2] * sn * ry[i], nx / nl, ny / nl, nz / nl]; };
  const tri = (a, b, c) => { // keep every face turned outward
    const e1 = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], e2 = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], fn = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]];
    if (fn[0] * (a[3] + b[3] + c[3]) + fn[1] * (a[4] + b[4] + c[4]) + fn[2] * (a[5] + b[5] + c[5]) < 0) { const t = b; b = c; c = t; }
    for (const v of [a, b, c]) { P.push(v[0], v[1], v[2]); N.push(v[3], v[4], v[5]); } };
  for (let i = 0; i < n - 1; i++) for (let j = 0; j < seg; j++) { const a = ring(i, j), b = ring(i + 1, j), c = ring(i, j + 1), d = ring(i + 1, j + 1); tri(a, b, c); tri(c, b, d); }
  for (const [i, sg] of [[0, -1], [n - 1, 1]]) { const f = F[i], p = pts[i], k = Math.min(rx[i], ry[i]) * 0.6, tip = [p[0] + f.t[0] * k * sg, p[1] + f.t[1] * k * sg, p[2] + f.t[2] * k * sg, f.t[0] * sg, f.t[1] * sg, f.t[2] * sg]; for (let j = 0; j < seg; j++) tri(tip, ring(i, j), ring(i, j + 1)); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3)); return g;
}
// material 10 is the coat's dark points: lower legs and muzzle (black on a bay, grey on a grey)
function horse(A, coat, o = {}, ox = 0, oz = 0) {
  const mane = o.mane ?? 0x1d1612, P0 = (x, y, z) => [x + ox, y, z + oz], PL = l => l.map(p => P0(p[0], p[1], p[2])), RS = DET ? 12 : 7, LS = DET ? 8 : 6;
  const dark = new THREE.Color(coat).multiplyScalar(0.38).getHex();
  const L = (team, list, rx, ry, col, mat, seg) => A(team, tag(loft(PL(list), rx, ry, seg || LS), col, mat));
  B(0); ORG = [0, 0, 0];
  // barrel from rump to chest, deepest at the girth
  L(0, [[0, 1.52, -1.02], [0, 1.5, -0.9], [0, 1.48, -0.64], [0, 1.43, -0.3], [0, 1.41, 0.02], [0, 1.43, 0.36], [0, 1.42, 0.6], [0, 1.37, 0.78], [0, 1.34, 0.87]],
    [0.17, 0.27, 0.32, 0.3, 0.3, 0.29, 0.26, 0.2, 0.09], [0.2, 0.3, 0.35, 0.33, 0.35, 0.37, 0.34, 0.25, 0.1], coat, 9, RS);
  A(0, Q(SP(10, 8), coat, P0(0, 1.7, -0.6), [0, 0, 0], [0.21, 0.1, 0.32], 9)); // croup
  A(0, Q(SP(10, 8), coat, P0(0, 1.74, 0.4), [0.1, 0, 0], [0.11, 0.1, 0.24], 9)); // withers
  if (DET) for (const s of [-1, 1]) {
    A(0, Q(SP(10, 8), coat, P0(0.14 * s, 1.45, 0.5), [0.3, 0, 0], [0.15, 0.27, 0.2], 9)); // shoulder, mostly inside the barrel
    A(0, Q(SP(10, 8), coat, P0(0.15 * s, 1.45, -0.66), [-0.25, 0, 0], [0.18, 0.28, 0.26], 9)); // haunch
  }
  // saddle cloth (team) and breastplate with phalerae
  if (o.cloth !== false) { if (DET) { const cg = new THREE.CylinderGeometry(1, 1, 0.64, 16, 1, true, Math.PI - 1.3, 2.6); A(o.clothC ? 0 : 1, Q(cg, o.clothC ?? WT2, P0(0, 1.4, -0.05), [Math.PI / 2, 0, 0], [0.345, 1, 0.39], 0, o.clothCell ?? 0)); A(0, Q(new THREE.CylinderGeometry(1, 1, 0.66, 16, 1, true, Math.PI - 1.32, 2.64), 0xd8b45a, P0(0, 1.4, -0.05), [Math.PI / 2, 0, 0], [0.34, 1, 0.385], 0)); A(0, Q(BX(), 0x5a3a22, P0(0, 1.78, -0.05), [0, 0, 0], [0.26, 0.04, 0.4], 5)); }
    else { A(o.clothC ? 0 : 1, Q(BX(), o.clothC ?? WT2, P0(0, 1.7, -0.05), [0, 0, 0], [0.7, 0.05, 0.62], 0, o.clothCell ?? 0)); for (const s of [-1, 1]) A(o.clothC ? 0 : 1, Q(BX(), o.clothC ?? WT2, P0(0.33 * s, 1.5, -0.05), [0, 0, 0.12 * s], [0.03, 0.42, 0.6], 0, o.clothCell ?? 0)); } }
  if (o.leopard) { if (DET) A(0, Q(new THREE.CylinderGeometry(1, 1, 0.6, 14, 1, true, Math.PI - 0.95, 1.9), 0xd6a24a, P0(0, 1.4, -0.05), [Math.PI / 2, 0, 0], [0.36, 1, 0.4], 0)); else A(0, Q(BX(), 0xd6a24a, P0(0, 1.75, -0.05), [0, 0, 0], [0.72, 0.04, 0.66], 0)); for (let i = 0; i < 10; i++) A(0, Q(SP(4, 3), 0x2a1a10, P0(Math.sin(i * 2.3) * 0.3, 1.775, Math.cos(i * 1.7) * 0.28 - 0.05), [0, 0, 0], [0.035, 0.008, 0.03])); }
  A(0, Q(new THREE.TorusGeometry(0.33, 0.02, 4, 16, Math.PI), 0x5a3a22, P0(0, 1.44, 0.66), [0.25, 0, Math.PI], [0.86, 0.95, 1], 5));
  if (o.phalera !== false) for (const s of [-1, 0, 1]) A(0, Q(CY(0.045, 0.045, 10), C.bronze, P0(0.17 * s, 1.27 - Math.abs(s) * 0.04, 0.84 - Math.abs(s) * 0.09), [Math.PI / 2, 0, 0], [1, 0.02, 1], 1));
  // neck and head (bone 21): an arched neck into a wedge head, carried a little ahead of the vertical
  B(21, P0(0, 1.6, 0.6));
  const NK = [[0, 1.5, 0.58], [0, 1.74, 0.78], [0, 1.94, 0.96], [0, 2.1, 1.1], [0, 2.2, 1.18]], nrx = [0.19, 0.15, 0.12, 0.105, 0.1], nry = [0.3, 0.25, 0.19, 0.15, 0.13];
  L(0, NK, nrx, nry, coat, 9, RS);
  { const F = loftFrames(NK), MN = NK.map((p, i) => [p[0], p[1] + F[i].u[1] * nry[i] * 0.86, p[2] + F[i].u[2] * nry[i] * 0.86]); L(0, MN.slice(1), [0.04, 0.045, 0.04, 0.035], [0.07, 0.08, 0.07, 0.05], mane, 8, 6); } // upright mane along the crest
  const HD = [[0, 2.27, 1.13], [0, 2.18, 1.24], [0, 2.03, 1.36], [0, 1.89, 1.47], [0, 1.8, 1.55], [0, 1.76, 1.59]], FR = -0.69; // the head hangs at about fifty degrees
  L(0, HD, [0.095, 0.11, 0.09, 0.075, 0.07, 0.05], [0.1, 0.16, 0.13, 0.095, 0.08, 0.05], coat, 9, LS + 2);
  A(0, Q(SP(8, 6), coat, P0(0, 1.81, 1.53), [FR, 0, 0], [0.074, 0.08, 0.075], 10)); // soft dark muzzle
  for (const s of [-1, 1]) {
    A(0, Q(CN(5), coat, P0(0.06 * s, 2.38, 1.1), [-0.35, 0, 0.22 * s], [0.032, 0.13, 0.024], 9)); // ears
    A(0, Q(SP(6, 5), 0x0e0a08, P0(0.097 * s, 2.17, 1.26), [0, 0, 0], [0.024, 0.026, 0.026])); // eyes
    if (DET) { A(0, Q(SP(8, 6), coat, P0(0.06 * s, 2.1, 1.22), [FR, 0, 0], [0.05, 0.1, 0.08], 9)); A(0, Q(SP(5, 4), 0x0e0a08, P0(0.035 * s, 1.77, 1.6), [0, 0, 0], [0.016, 0.02, 0.014])); } // cheek, nostrils
  }
  A(0, Q(new THREE.TorusGeometry(0.095, 0.012, 4, 12), 0x3a2414, P0(0, 1.88, 1.47), [FR + Math.PI / 2, 0, 0], [1, 1.15, 1], 5)); // noseband
  if (DET) { A(0, Q(BX(), mane, P0(0, 2.3, 1.2), [-0.9, 0, 0], [0.07, 0.12, 0.03], 8)); for (const s of [-1, 1]) { A(0, Q(BX(), 0x3a2414, P0(0.1 * s, 2.05, 1.33), [FR, 0, 0], [0.012, 0.3, 0.012], 5)); A(0, Q(BX(), 0x3a2414, P0(0.115 * s, 1.8, 1.03), [-0.1, 0, 0], [0.012, 0.012, 0.96], 5)); } } // forelock, cheek straps, reins
  if (o.star) A(0, Q(BX(), 0xf2eee4, P0(0, 2.19, 1.41), [FR, 0, 0], [0.05, 0.12, 0.01]));
  if (o.chamfron) A(0, Q(BX(), C.bronze, P0(0, 2.1, 1.46), [FR, 0, 0], [0.12, 0.32, 0.02], 1));
  // tail (22): dock, then a long hanging switch
  B(22, P0(0, 1.6, -0.95));
  A(0, Q(SP(6, 5), coat, P0(0, 1.6, -1.0), [-0.5, 0, 0], [0.06, 0.12, 0.07], 9));
  L(0, [[0, 1.6, -1.02], [0, 1.4, -1.1], [0, 1.12, -1.14], [0, 0.82, -1.14], [0, 0.62, -1.1]], [0.05, 0.09, 0.11, 0.1, 0.04], [0.05, 0.08, 0.1, 0.08, 0.03], mane, 8, 6);
  // legs (13-16 upper, 17-20 lower): forearm and knee in front, gaskin and hock behind, dark cannons, fetlocks and hooves
  [[-0.17, 0.6], [0.17, 0.6], [-0.19, -0.7], [0.19, -0.7]].forEach(([x, z], k) => {
    const fr = k < 2, top = P0(x, 1.32, z), knee = fr ? P0(x, 0.74, z + 0.01) : P0(x, 0.78, z - 0.12);
    B(13 + k, top);
    if (fr) L(0, [[x, 1.4, z + 0.04], [x, 1.06, z + 0.02], [x, 0.76, z + 0.01]], [0.1, 0.085, 0.062], [0.15, 0.12, 0.075], coat, 9);
    else L(0, [[x, 1.42, z + 0.02], [x, 1.1, z - 0.03], [x, 0.8, z - 0.12]], [0.13, 0.09, 0.06], [0.22, 0.15, 0.085], coat, 9);
    B(17 + k, knee, top);
    const low = fr ? [[x, 0.8, z + 0.01], [x, 0.7, z + 0.01], [x, 0.52, z], [x, 0.3, z], [x, 0.2, z + 0.01], [x, 0.12, z + 0.045]] : [[x, 0.84, z - 0.12], [x, 0.74, z - 0.14], [x, 0.5, z - 0.1], [x, 0.3, z - 0.075], [x, 0.2, z - 0.06], [x, 0.12, z - 0.025]];
    L(0, low, [0.064, 0.06, 0.044, 0.042, 0.052, 0.042], [0.075, 0.075, 0.055, 0.05, 0.064, 0.046], dark, 10);
    const hz = fr ? z + 0.065 : z - 0.0; A(0, Q(CY(0.05, 0.066, 8), 0x1b1512, P0(x, 0.05, hz), [0.18, 0, 0], [1, 0.1, 1.1], 5));
    if (o.socks) A(0, Q(CY(0.056, 0.06, 7), 0xefeae0, P0(x, 0.19, fr ? z + 0.012 : z - 0.06), [0, 0, 0], [1, 0.2, 1.1], 0));
  });
  B(0);
}
function rider(coat, o, ho = {}) {
  const b = [], t = []; const A = (team, g) => (team ? t : b).push(g);
  horse(A, coat, ho);
  const r = human(o, [0, 0.82, -0.05], true); b.push(...r.b); t.push(...r.t); return { b, t };
}
// ======================= the army list =======================
// Macedonian royal colours follow the painted figures of the Alexander Sarcophagus (Sidon) and the Agios Athanasios tomb:
// crimson and purple tunics, white or saffron linen corselets with coloured trim, yellow and purple cloaks, gilded helmets for officers.
const KIT = () => ({
  // ---- Macedon ----
  hero: { helm: { type: 'phryg', col: C.gold, crest: 0xf4f0e6 }, armour: { type: 'muscle', col: C.gold, ptery: 0xf2e6c8, ptery2: 0x8e1a2a }, tunic: 0x8e1a2a, greaves: true, greavesC: C.gold, feet: 'krepis', shield: { type: 'aspis', face: C.gold, faceMat: 3, cell: ATL.cell.lion, rim: C.gold }, weapon: 'kopis', cloak: 0x6a2a8a, ty: 1, beard: 'short', hair: 0x2a1a10 },
  hypaspist: { helm: { type: 'phryg', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0x8e1a2a, ptery: 0xefe6cf, ptery2: 0x8e1a2a, flap: 0xefe6cf }, tunic: null, greaves: true, feet: 'krepis', shield: { type: 'aspis', face: C.bronze, cell: ATL.cell.macStar }, weapon: 'spear', ty: 0, sideSword: true },
  argyraspid: { helm: { type: 'phryg', col: 0xd8dde4, crest: 0xf4f0e6 }, armour: { type: 'lino', col: 0xefe6cf, trim: 0xd8dde4, ptery: 0xefe6cf, ptery2: 0x6a2a8a, scales: 0xd8dde4 }, tunic: null, greaves: true, greavesC: 0xd8dde4, feet: 'krepis', shield: { type: 'aspis', face: 0xd8dde4, faceMat: 4, rim: 0xd8dde4, cell: ATL.cell.macStarS }, weapon: 'spear', ty: 0, beard: 'full', beardC: 0x8a8580, hair: 0x6a625a },
  agema: { helm: { type: 'attic', col: C.gold, crest: 0x8e1a2a }, armour: { type: 'muscle', col: C.bronze, ptery: 0xefe6cf, ptery2: 0x8e1a2a }, tunic: null, greaves: true, feet: 'krepis', shield: { type: 'aspis', face: C.gold, faceMat: 3, cell: ATL.cell.lion }, weapon: 'kopis', ty: 1, cloak: 0xd89a2a },
  phalangite: { helm: { type: 'konos', col: C.bronze }, armour: { type: 'lino', col: 0xe8dcc0, trim: 0x8e1a2a, ptery: 0xe8dcc0 }, tunic: null, feet: 'krepis', shield: { type: 'pelte', face: C.bronze, cell: ATL.cell.macStar }, weapon: 'sarissa', ty: 5 },
  asthetairoi: { helm: { type: 'phryg', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0x8e1a2a, ptery: 0xefe6cf, ptery2: 0x8e1a2a }, tunic: null, greaves: true, feet: 'krepis', shield: { type: 'pelte', face: C.bronze, cell: ATL.cell.macStar }, weapon: 'sarissa', ty: 5 },
  agrianian: { helm: { type: 'pilos', col: 0x6b4a2c }, armour: { type: 'none' }, tunic: 0x9a7a52, tunicLen: 0.44, feet: 'boot', shield: { type: 'pelte', face: 0xb8a070, faceMat: 5, rim: 0x6b4a2c, cell: ATL.cell.rosette }, weapon: 'jav', ty: 3, cloak: 0x7a5a3a, hair: 0x5a3a20, beard: 'short', sleeves: 0x9a7a52 },
  archer: { helm: { type: 'pilos', col: 0xb89a6a }, armour: { type: 'none' }, tunic: 0xa83a2a, tunicLen: 0.42, feet: 'krepis', bow: true, quiver: true, ty: 2, weapon: 'none', hair: 0x2a1a10, beard: 'full' },
  companion: { helm: { type: 'boeot', col: C.bronze, crest: null }, armour: { type: 'lino', col: 0xefe6cf, trim: 0x6a2a8a, ptery: 0xefe6cf, ptery2: 0x6a2a8a }, tunic: null, feet: 'krepis', weapon: 'xyston', ty: 0, cloak: 0xd8a52a, sideSword: true },
  royalile: { helm: { type: 'boeot', col: C.gold, crest: 0xf4f0e6 }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf, ptery2: 0x6a2a8a }, tunic: 0x6a2a8a, feet: 'krepis', weapon: 'xyston', ty: 0, cloak: 0x6a2a8a },
  prodromos: { helm: { type: 'boeot', col: C.bronze }, armour: { type: 'none' }, tunic: null, tunicLen: 0.3, feet: 'boot', weapon: 'xyston', ty: 0, cloak: 0x7a5a3a, hair: 0x4a2c18 },
  heroM: { helm: { type: 'boeot', col: C.gold, crest: 0xf4f0e6 }, armour: { type: 'muscle', col: C.gold, ptery: 0xf2e6c8, ptery2: 0x8e1a2a }, tunic: 0x8e1a2a, feet: 'krepis', weapon: 'kopis', ty: 1, cloak: 0x6a2a8a, beard: 'short' },
  // ---- Greek Sicily and Italy ----
  hoplite: { helm: { type: 'cor', col: C.bronze, crest: 0x1d1a18, crestKind: 'long' }, armour: { type: 'muscle', col: C.bronze, ptery: 0xe8dcc0 }, tunic: 0xb8442a, greaves: true, feet: 'bare', shield: { type: 'aspis', face: 0xe9e0cc, faceMat: 0, cell: ATL.cell.pegasus }, weapon: 'spear', ty: 0, beard: 'full' },
  elymian: { helm: { type: 'band', col: 0xefe6d2 }, armour: { type: 'none' }, tunic: 0xd8c9a2, tunicLen: 0.42, feet: 'boot', shield: { type: 'pelte', face: 0x9e5a32, faceMat: 0, rim: 0x5a3a22, cell: ATL.cell.dove }, weapon: 'jav', ty: 3, hair: 0x2a1a10, beard: 'full', longHair: true },
  elymianLord: { helm: { type: 'wreath' }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf }, tunic: 0xefe6cf, feet: 'krepis', shield: { type: 'aspis', face: 0xf4efe2, faceMat: 0, cell: ATL.cell.dove, rim: C.gold }, weapon: 'spear', ty: 0, beard: 'full', beardC: 0xd8d4cc, hair: 0xc8c4bc, cloak: 0x7c8c46 },
  campanian: { helm: { type: 'attic', col: C.bronze, crest: 0xf4f0e6, crestKind: 'feathers' }, armour: { type: 'triple' }, tunic: 0xb8442a, greaves: true, feet: 'boot', shield: { type: 'aspis', face: 0x2a1d16, faceMat: 0, cell: ATL.cell.boar }, weapon: 'kopis', ty: 1, beard: 'short' },
  agathocles: { helm: { type: 'attic', col: C.gold, crest: 0x8e1a2a }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf, ptery2: 0x6a2a8a }, tunic: 0x6a2a8a, greaves: true, greavesC: C.gold, feet: 'krepis', shield: { type: 'aspis', face: 0xe9e0cc, faceMat: 0, cell: ATL.cell.trinacria, rim: C.gold }, weapon: 'kopis', ty: 1, cloak: 0x6a2a8a, beard: 'curled', hair: 0x1a120c, curls: true },
  militia: { helm: { type: 'pilos', col: 0x7a6a52 }, armour: { type: 'none' }, tunic: 0x8e7a5c, tunicLen: 0.4, feet: 'bare', shield: { type: 'pelte', face: 0xc8b48a, faceMat: 0, rim: 0x6b4a2c, cell: ATL.cell.trinacria }, weapon: 'spear', ty: 0, beard: 'full', sleeves: 0x8e7a5c },
  // ---- Carthage and her levies ----
  libyan: { helm: { type: 'punic', col: C.bronze, crest: 0xb8242e, crestKind: 'plume' }, armour: { type: 'lino', col: 0xf2ece0, ptery: 0xf2ece0 }, tunic: null, feet: 'bare', shield: { type: 'oval', face: 0xe9e0cc, cell: ATL.cell.oxhide }, weapon: 'spear', ty: 0, skin: 0xa8704a, hair: 0x140e0a, beard: 'curled' },
  sacred: { helm: { type: 'punic', col: 0xd8b860, crest: 0xf4f0e6, crestKind: 'long' }, armour: { type: 'muscle', col: C.bronze, ptery: 0xf4f0e6 }, tunic: 0xf4f0e6, greaves: true, feet: 'krepis', shield: { type: 'aspis', face: 0xf4f0e6, faceMat: 0, cell: ATL.cell.tanit }, weapon: 'spear', ty: 0, skin: 0xb88058, hair: 0x140e0a, beard: 'curled', cloak: null },
  hamilcar: { helm: { type: 'punic', col: C.gold, crest: 0x8e1a2a, crestKind: 'long' }, armour: { type: 'muscle', col: C.gold, ptery: 0xf4f0e6, ptery2: 0x8e1a2a }, tunic: 0x6a1020, greaves: true, greavesC: C.gold, feet: 'krepis', shield: { type: 'aspis', face: 0x6a1020, faceMat: 0, cell: ATL.cell.palm, rim: C.gold }, weapon: 'sword', ty: 1, cloak: 0x6a1020, skin: 0xb88058, hair: 0x140e0a, beard: 'curled', beardC: 0x1a120c },
  slinger: { helm: { type: 'sling' }, armour: { type: 'none' }, tunic: 0xd8c8a8, tunicLen: 0.4, feet: 'bare', slingWraps: true, weapon: 'sling', ty: 4, hair: 0x2a1a10, beard: 'short', skin: 0xc08860 },
  numidian: { helm: { type: 'band', col: 0xefe6d2 }, armour: { type: 'none' }, tunic: 0xe6dcc4, tunicLen: 0.3, feet: 'bare', shield: { type: 'small', face: 0x8a5a32, cell: ATL.cell.oxhide }, weapon: 'jav', ty: 3, skin: 0x8a5a3a, hair: 0x0e0a08, curls: true, beard: 'short' },
  punicCav: { helm: { type: 'punic', col: C.bronze, crest: 0xb8242e, crestKind: 'plume' }, armour: { type: 'lino', col: 0xf2ece0, ptery: 0xf2ece0 }, tunic: null, feet: 'krepis', shield: { type: 'small', face: 0xf2ece0, cell: ATL.cell.tanit }, weapon: 'xyston', ty: 0, skin: 0xb88058, beard: 'curled', cloak: 0x8e1a2a },
  iberian: { helm: { type: 'iberian', crest: 0x8e1a2a }, armour: { type: 'pectoral' }, tunic: 0xf4f0e6, border: 0x8e1a2a, tunicLen: 0.34, feet: 'krepis', shield: { type: 'oval', face: 0xf4f0e6, cell: ATL.cell.iberian }, weapon: 'falcata', ty: 1, belt: 0x5a3a22, hair: 0x1a120c, beard: 'short' },
  celt: { helm: { type: 'none' }, armour: { type: 'none' }, tunic: 0x8a6a3a, tunicLen: 0.36, trousers: 0x7a6a4a, check: true, feet: 'boot', shield: { type: 'celt', face: 0x6a7a4a, cell: ATL.cell.triskele }, weapon: 'longsword', ty: 1, hair: 0xc08a3a, moustache: true, beardC: 0xc08a3a, torc: true, longHair: true, cloak: 0x6a4a2a, sleeves: 0x8a6a3a },
  // ---- Rome, Second Samnite War era ----
  hastatus: { helm: { type: 'monte', col: C.bronze, crest: null, crestKind: 'tri' }, armour: { type: 'pectoral' }, tunic: 0xd8ccb0, feet: 'krepis', greaves: true, shield: { type: 'scutum', face: 0xa8402a }, weapon: 'pilum', ty: 3, beard: 'short' },
  princeps: { helm: { type: 'monte', col: C.bronze, crest: null, crestKind: 'tri' }, armour: { type: 'mail' }, tunic: 0xd8ccb0, feet: 'krepis', greaves: true, shield: { type: 'scutum', face: 0x8e2a22 }, weapon: 'gladius', ty: 1, beard: 'short' },
  triarius: { helm: { type: 'monte', col: C.bronze, crest: null, crestKind: 'tri' }, armour: { type: 'mail' }, tunic: 0xd8ccb0, feet: 'krepis', greaves: true, shield: { type: 'scutum', face: 0x6a1a1a }, weapon: 'spear', ty: 0, beard: 'full', beardC: 0x8a8580 },
  velite: { helm: { type: 'wolf' }, armour: { type: 'none' }, tunic: 0xc8b896, feet: 'bare', shield: { type: 'small', face: 0x8a6a42 }, weapon: 'jav', ty: 3 },
  eques: { helm: { type: 'attic', col: C.bronze, crest: 0x8e1a2a }, armour: { type: 'muscle', col: C.bronze, ptery: 0xd8ccb0 }, tunic: 0xd8ccb0, feet: 'krepis', shield: { type: 'small', face: 0xa8402a, cell: ATL.cell.thunder }, weapon: 'xyston', ty: 0, cloak: 0x8e1a2a },
  consul: { helm: { type: 'attic', col: C.gold, crest: 0x8e1a2a }, armour: { type: 'muscle', col: C.gold, ptery: 0xefe6cf, ptery2: 0x8e1a2a }, tunic: 0xefe6cf, greaves: true, feet: 'krepis', shield: { type: 'scutum', face: 0x8e1a2a, cell: ATL.cell.eagle }, weapon: 'sword', ty: 1, cloak: 0x8e1a2a, beard: 'none' },
  crew: { helm: { type: 'pilos', col: 0x8a7a5a }, armour: { type: 'none' }, tunic: 0x9a8a6a, tunicLen: 0.38, feet: 'boot', weapon: 'staff', ty: 6, beard: 'full', sleeves: 0x9a8a6a },
});
function buildFigs() {
  SEG = QUALITY === 'ultra' ? 12 : QUALITY !== 'fast' ? 9 : 6; DET = QUALITY !== 'fast'; DET2 = QUALITY === 'ultra'; // rounder limbs and helmets when the machine can afford them
  const K = KIT(), M = {}, H = k => human(K[k]);
  for (const k of ['hero', 'hypaspist', 'argyraspid', 'agema', 'phalangite', 'asthetairoi', 'agrianian', 'archer', 'hoplite', 'elymian', 'elymianLord', 'campanian', 'agathocles', 'militia', 'libyan', 'sacred', 'hamilcar', 'slinger', 'iberian', 'celt', 'hastatus', 'princeps', 'triarius', 'velite', 'consul', 'crew']) M[k] = H(k);
  M.std = human({ ...K.hypaspist, shield: null, weapon: 'standard', ty: 6, helm: { type: 'phryg', col: C.bronze, crest: null } });
  M.stdCar = human({ ...K.libyan, shield: null, weapon: 'standard', banner: ATL.cell.bannerCar, ty: 6 });
  M.companion = rider(0x6a3e22, K.companion, { leopard: true, star: true });
  M.royalile = rider(0x1e1a18, K.royalile, { clothC: 0x6a2a8a, chamfron: true });
  M.prodromos = rider(0x8a6440, K.prodromos, { socks: true });
  M.heroM = rider(0xe8e2d6, K.heroM, { clothC: 0x8e1a2a, chamfron: true, mane: 0xd8d2c4 });
  M.numidian = rider(0x7a5030, K.numidian, { cloth: false, phalera: false, mane: 0x1a120c });
  M.punicCav = rider(0x5a3a26, K.punicCav, {});
  M.eques = rider(0x7a5434, K.eques, {});
  // ---- war elephant with tower, mahout and archer ----
  { const b = [], t = []; const A = (team, g) => (team ? t : b).push(g); const g = 0x6e6760, gd = 0x5c5650; B(0); ORG = [0, 0, 0];
    A(0, Q(SP(16, 12), g, [0, 2.55, -0.1], [0, 0, 0], [1.2, 1.25, 1.75], 0)); A(0, Q(SP(12, 8), g, [0, 2.75, 0.95], [0, 0, 0], [1.05, 1.15, 0.9], 0));
    for (let i = 0; i < 6; i++) A(0, Q(new THREE.TorusGeometry(1.0, 0.02, 4, 18, Math.PI), gd, [0, 2.55 - 0.15, -0.9 + i * 0.32], [0, 0, 0], [1.15, 1.2, 1], 0));
    A(0, Q(SP(12, 10), g, [0, 3.3, 1.95], [0.2, 0, 0], [0.86, 0.92, 0.82], 0)); A(0, Q(SP(10, 8), g, [0, 3.85, 1.75], [0, 0, 0], [0.6, 0.45, 0.6], 0)); for (const s of [-1, 1]) A(0, Q(SP(5, 4), 0x120c08, [0.38 * s, 3.45, 2.32], [0, 0, 0], [0.05, 0.05, 0.04]));
    B(24, [-0.6, 3.5, 1.7]); A(0, Q(new THREE.CircleGeometry(0.62, 12), g, [-0.86, 3.25, 1.55], [0, -1.2, 0], [1, 1.2, 1], 0)); A(0, Q(new THREE.CircleGeometry(0.62, 12), g, [-0.86, 3.25, 1.55], [0, -1.2 + Math.PI, 0], [1, 1.2, 1], 0));
    B(25, [0.6, 3.5, 1.7]); A(0, Q(new THREE.CircleGeometry(0.62, 12), g, [0.86, 3.25, 1.55], [0, 1.2, 0], [1, 1.2, 1], 0)); A(0, Q(new THREE.CircleGeometry(0.62, 12), g, [0.86, 3.25, 1.55], [0, 1.2 + Math.PI, 0], [1, 1.2, 1], 0));
    B(23, [0, 3.05, 2.55]); for (let i = 0; i < 9; i++) { const y = 2.9 - i * 0.3, z = 2.62 + Math.sin(i * 0.35) * 0.18 + (i > 6 ? (i - 6) * 0.12 : 0), r = 0.27 - i * 0.022; A(0, Q(CY(r, r + 0.025, 10), g, [0, y, z], [0.12 + (i > 6 ? -0.4 : 0), 0, 0], [1, 0.34, 1], 0)); }
    B(0); for (const s of [-1, 1]) { A(0, Q(CN(8), 0xf2ead8, [0.32 * s, 2.55, 2.75], [1.4, 0, 0], [0.07, 0.9, 0.07], 0)); A(0, Q(CY(0.075, 0.075, 8), C.bronze, [0.32 * s, 2.6, 2.4], [1.4, 0, 0], [1, 0.08, 1], 1)); }
    B(22, [0, 2.9, -1.75]); A(0, Q(CY(0.03, 0.05, 6), gd, [0, 2.3, -1.85], [-0.15, 0, 0], [1, 1.2, 1], 0));
    B(0); A(1, Q(BX(), WT2, [0, 3.75, -0.2], [0, 0, 0], [2.1, 0.12, 2.2], 0, ATL.cell.wave)); for (const s of [-1, 1]) A(1, Q(BX(), WT2, [1.05 * s, 3.1, -0.2], [0, 0, 0.06 * s], [0.04, 1.3, 2.2], 0, ATL.cell.wave));
    A(0, Q(CY(0.06, 0.06, 6), C.bronze, [0, 2.0, 2.1], [0, 0, 0], [1, 0.22, 1], 1));
    // tower: planked box hung with shields
    A(0, Q(BX(), 0x6b4a2c, [0, 4.35, -0.35], [0, 0, 0], [1.5, 0.08, 1.5], 7)); for (const [x, z, w, d] of [[0, -1.08, 1.5, 0.06], [0, 0.38, 1.5, 0.06], [-0.74, -0.35, 0.06, 1.5], [0.74, -0.35, 0.06, 1.5]]) A(0, Q(BX(), 0x8a6236, [x, 4.75, z], [0, 0, 0], [w, 0.75, d], 7));
    for (const [x, z, a] of [[-0.78, -0.65, -Math.PI / 2], [-0.78, 0.0, -Math.PI / 2], [0.78, -0.65, Math.PI / 2], [0.78, 0.0, Math.PI / 2]]) { A(1, Q(new THREE.CircleGeometry(0.26, 14), WT, [x, 4.75, z], [0, a, 0], [1, 1, 1], 0)); A(0, Q(new THREE.TorusGeometry(0.26, 0.02, 4, 14), C.bronze, [x, 4.75, z], [0, a, 0], [1, 1, 1], 1)); }
    // legs 13-16 / 17-20
    [[-0.62, 0.85], [0.62, 0.85], [-0.62, -1.0], [0.62, -1.0]].forEach(([x, z], k) => { const top = [x, 2.2, z], knee = [x, 1.15, z]; B(13 + k, top); A(0, Q(CY(0.34, 0.4, 10), g, [x, 1.7, z], [0, 0, 0], [1, 1.1, 1], 0)); B(17 + k, knee, top); A(0, Q(CY(0.33, 0.36, 10), g, [x, 0.6, z], [0, 0, 0], [1, 1.15, 1], 0)); for (let i = 0; i < 3; i++) A(0, Q(SP(5, 3), 0xe0d8c8, [x + (i - 1) * 0.15, 0.06, z + 0.3], [0, 0, 0], [0.07, 0.05, 0.05])); });
    const crew = human({ ...K.libyan, shield: null, weapon: 'staff', ty: 6, helm: { type: 'band', col: 0xefe6d2 } }, [0, 2.62, 1.75], true); b.push(...crew.b); t.push(...crew.t);
    const arch = human({ ...K.archer, tunic: 0xd8c8a8 }, [0, 3.3, -0.4]); b.push(...arch.b.filter(g => g.attributes.position.array[1] > 3.3 + 0.75 || true)); t.push(...arch.t);
    M.elephant = { b, t };
    // Macedonian (Indian) elephant: same beast, a Macedonian crew and a purple caparison
    const b2 = [], t2 = []; const A2 = (team, gg) => (team ? t2 : b2).push(gg); for (const gg of b) if (!crewGeo(gg)) b2.push(gg); for (const gg of t) if (!crewGeo(gg)) t2.push(gg);
    const c2 = human({ ...K.agrianian, shield: null, weapon: 'staff', ty: 6, helm: { type: 'kausia', col: 0xe8dcc0 } }, [0, 2.62, 1.75], true); b2.push(...c2.b); t2.push(...c2.t);
    M.elephantM = { b: b2, t: t2 };
  }
  // ---- heavy four-horse chariot (two horses modelled), driver and warrior ----
  { const b = [], t = []; const A = (team, g) => (team ? t : b).push(g);
    horse(A, 0x6a4024, { mane: 0x1a120c, phalera: true }, -0.42, 0.6); horse(A, 0xe0d6c4, { mane: 0x6a5a48 }, 0.42, 0.6);
    B(0); ORG = [0, 0, 0]; A(0, Q(BX(), 0x6b4a2c, [0, 0.85, -1.45], [0, 0, 0], [1.4, 0.1, 1.1], 7)); A(1, Q(BX(), WT, [0, 1.2, -0.92], [0, 0, 0], [1.4, 0.65, 0.06], 0, ATL.cell.wave)); for (const s of [-1, 1]) A(0, Q(BX(), 0x8a6236, [0.68 * s, 1.15, -1.45], [0, 0, 0], [0.05, 0.6, 1.1], 7));
    A(0, Q(BX(), 0x5a3a22, [0, 1.0, -0.2], [0.05, 0, 0], [0.08, 0.08, 2.0], 7)); A(0, Q(BX(), 0x5a3a22, [0, 1.85, 0.75], [0, 0, 0], [1.3, 0.06, 0.08], 7));
    for (const s of [-1, 1]) { B(30, [0.85 * s, 0.6, -1.55]); A(0, Q(new THREE.TorusGeometry(0.55, 0.05, 6, 16), 0x5a3a22, [0.85 * s, 0.6, -1.55], [0, Math.PI / 2, 0], [1, 1, 1], 7)); for (let i = 0; i < 6; i++) A(0, Q(BX(), 0x6b4a2c, [0.85 * s, 0.6, -1.55], [i / 6 * Math.PI, 0, 0], [0.04, 1.08, 0.04], 7)); A(0, Q(CY(0.1, 0.1, 8), C.bronze, [0.85 * s, 0.6, -1.55], [0, 0, Math.PI / 2], [1, 0.2, 1], 1)); B(0); A(0, Q(CN(6), C.iron, [1.18 * s, 0.6, -1.55], [0, 0, -s * Math.PI / 2], [0.06, 0.55, 0.06], 2)); }
    const d = human({ ...K.libyan, shield: null, weapon: 'staff', ty: 6 }, [-0.3, 0.35, -1.45]); b.push(...d.b); t.push(...d.t);
    const w = human({ ...K.sacred, cloak: 0x8e1a2a }, [0.32, 0.35, -1.5]); b.push(...w.b); t.push(...w.t);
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
function crewGeo(g) { const o = g.attributes.aAux.array; return Math.abs(o[1] - 2.62) < 0.01 && Math.abs(o[2] - 1.75) < 0.01; }
