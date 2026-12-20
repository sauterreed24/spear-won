// ===== Sicilian vegetation: stone pine, Mediterranean cypress, olive, holm oak, dwarf fan palm, reeds, lentisk maquis =====
// A small mesh kit for plants and stone. A part keeps shared vertices, so foliage gets smooth normals bent out from the
// crown's centre (the whole crown lights as one mass: bright top, dark underside) while its lumps keep the silhouette;
// stone parts are flat-faced. Every part is painted per vertex, then all are flattened into one non-indexed geometry
// with the attributes merge() uses, so a species stays one instanced draw.
const _vgU = {};
function vgUnit(d) { // a welded unit icosahedron: shared vertices and triangle indices
  if (_vgU[d]) return _vgU[d];
  const g = new THREE.IcosahedronGeometry(1, d), a = g.attributes.position, key = new Map(), p = [], t = [];
  for (let i = 0; i < a.count; i++) { const x = a.getX(i), y = a.getY(i), z = a.getZ(i), k = Math.round(x * 1e4) + ',' + Math.round(y * 1e4) + ',' + Math.round(z * 1e4); let j = key.get(k); if (j === undefined) { j = p.length / 3; key.set(k, j); p.push(x, y, z); } t.push(j); }
  g.dispose(); return (_vgU[d] = { p, t });
}
const vgC = h => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255];
function vgMix(o, a, b, t) { o[0] = a[0] + (b[0] - a[0]) * t; o[1] = a[1] + (b[1] - a[1]) * t; o[2] = a[2] + (b[2] - a[2]) * t; return o; }
function vgPart(col, flat) { return { p: [], t: [], r: [], col, flat: !!flat, bend: null }; }
function vgV(m, x, y, z, R) { m.p.push(x, y, z); m.r.push(R ? R() : 0.5); return m.p.length / 3 - 1; }
function vgQ(m, a, b, c, d) { m.t.push(a, b, c, a, c, d); }
function vgNormals(m) {
  const p = m.p, t = m.t, n = new Float32Array(p.length), B = m.bend;
  for (let f = 0; f < t.length; f += 3) { const a = t[f] * 3, b = t[f + 1] * 3, c = t[f + 2] * 3, ux = p[b] - p[a], uy = p[b + 1] - p[a + 1], uz = p[b + 2] - p[a + 2], vx = p[c] - p[a], vy = p[c + 1] - p[a + 1], vz = p[c + 2] - p[a + 2], nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    n[a] += nx; n[a + 1] += ny; n[a + 2] += nz; n[b] += nx; n[b + 1] += ny; n[b + 2] += nz; n[c] += nx; n[c + 1] += ny; n[c + 2] += nz; }
  for (let i = 0; i < n.length; i += 3) { let x = n[i], y = n[i + 1], z = n[i + 2], l = Math.hypot(x, y, z) || 1; x /= l; y /= l; z /= l;
    if (B) { const dx = p[i] - B[0], dy = (p[i + 1] - B[1]) / B[4], dz = p[i + 2] - B[2], dl = Math.hypot(dx, dy, dz) || 1; x = x * (1 - B[3]) + dx / dl * B[3]; y = y * (1 - B[3]) + dy / dl * B[3]; z = z * (1 - B[3]) + dz / dl * B[3]; l = Math.hypot(x, y, z) || 1; x /= l; y /= l; z /= l; }
    n[i] = x; n[i + 1] = y; n[i + 2] = z; }
  return n;
}
// `ao` (0..1) lifts low vertices against the vegetation material's ground occlusion, which is tuned for trees and buries rocks and scrub
function vgGeo(parts, ao = 0) {
  let n = 0; for (const m of parts) n += m.t.length;
  const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), col = new Float32Array(n * 3), o = [0, 0, 0]; let k = 0;
  for (const m of parts) {
    const p = m.p, t = m.t, N = m.flat ? null : vgNormals(m);
    for (let f = 0; f < t.length; f += 3) {
      let fx = 0, fy = 0, fz = 0;
      if (N === null) { const a = t[f] * 3, b = t[f + 1] * 3, c = t[f + 2] * 3, ux = p[b] - p[a], uy = p[b + 1] - p[a + 1], uz = p[b + 2] - p[a + 2], vx = p[c] - p[a], vy = p[c + 1] - p[a + 1], vz = p[c + 2] - p[a + 2]; fx = uy * vz - uz * vy; fy = uz * vx - ux * vz; fz = ux * vy - uy * vx; const l = Math.hypot(fx, fy, fz) || 1; fx /= l; fy /= l; fz /= l; }
      for (let j = 0; j < 3; j++) {
        const i = t[f + j], i3 = i * 3, x = p[i3], y = p[i3 + 1], z = p[i3 + 2], nx = N ? N[i3] : fx, ny = N ? N[i3 + 1] : fy, nz = N ? N[i3 + 2] : fz;
        m.col(o, x, y, z, nx, ny, nz, N ? m.r[i] : m.r[t[f]]); if (ao) { const k = Math.pow(0.55 + 0.45 * smooth(0.2, 2.6, y), -ao); o[0] *= k; o[1] *= k; o[2] *= k; }
        pos[k] = x; pos[k + 1] = y; pos[k + 2] = z; nor[k] = nx; nor[k + 1] = ny; nor[k + 2] = nz; col[k] = o[0]; col[k + 1] = o[1]; col[k + 2] = o[2]; k += 3;
      }
    }
  }
  const g = new THREE.BufferGeometry(), v = n;
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nor, 3)); g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.setAttribute('aPart', new THREE.BufferAttribute(new Float32Array(v), 1)); g.setAttribute('aPivot', new THREE.BufferAttribute(new Float32Array(v * 3), 3)); g.setAttribute('aMat', new THREE.BufferAttribute(new Float32Array(v), 1));
  g.computeBoundingSphere(); return g;
}
// a lumpy clump of leaves (or a pebble): an icosahedron pushed in and out, its underside flattened below -flat
function vgBlob(R, d, c, rad, jit, flat, col, bend) {
  const u = vgUnit(d), m = vgPart(col), yaw = R() * TAU, cs = Math.cos(yaw), sn = Math.sin(yaw);
  for (let i = 0; i < u.p.length; i += 3) { const r = 1 + (R() - 0.5) * 2 * jit; let x = u.p[i] * r, y = u.p[i + 1] * r, z = u.p[i + 2] * r; if (y < -flat) y = -flat + (y + flat) * 0.3;
    vgV(m, c[0] + (x * cs - z * sn) * rad[0], c[1] + y * rad[1], c[2] + (x * sn + z * cs) * rad[2], R); }
  m.t = u.t.slice(); m.bend = bend || null; return m;
}
// a trunk, limb or column along a polyline; `flute` alternates the ring radius so, with `twist`, the ribs spiral round
function vgTube(R, pts, rad, sides, col, o = {}) {
  const m = vgPart(col, o.flat), n = pts.length; let ax = 0, ay = 0, az = 0;
  for (let i = 0; i < n; i++) {
    const p0 = pts[Math.max(i - 1, 0)], p1 = pts[Math.min(i + 1, n - 1)]; let tx = p1[0] - p0[0], ty = p1[1] - p0[1], tz = p1[2] - p0[2]; const tl = Math.hypot(tx, ty, tz) || 1; tx /= tl; ty /= tl; tz /= tl;
    if (i === 0) { if (Math.abs(ty) < 0.9) { ax = 0; ay = 1; az = 0; } else { ax = 1; ay = 0; az = 0; } }
    const d = ax * tx + ay * ty + az * tz; ax -= tx * d; ay -= ty * d; az -= tz * d; const al = Math.hypot(ax, ay, az) || 1; ax /= al; ay /= al; az /= al;
    const bx = ty * az - tz * ay, by = tz * ax - tx * az, bz = tx * ay - ty * ax, P0 = pts[i];
    for (let s = 0; s < sides; s++) { const an = s / sides * TAU + (o.twist || 0) * i, rr = rad[i] * (1 + (o.flute || 0) * (s % 2 ? -1 : 1)) * (1 + (o.jit || 0) * (R() - 0.5) * 2), c = Math.cos(an) * rr, sn = Math.sin(an) * rr;
      vgV(m, P0[0] + ax * c + bx * sn, P0[1] + ay * c + by * sn, P0[2] + az * c + bz * sn, R); }
  }
  for (let i = 0; i < n - 1; i++) for (let s = 0; s < sides; s++) { const s1 = (s + 1) % sides; vgQ(m, i * sides + s, i * sides + s1, (i + 1) * sides + s1, (i + 1) * sides + s); }
  if (o.top) { const a = vgV(m, o.top[0], o.top[1], o.top[2], R), b = (n - 1) * sides; for (let s = 0; s < sides; s++) m.t.push(b + s, b + (s + 1) % sides, a); }
  if (o.bot) { const a = vgV(m, o.bot[0], o.bot[1], o.bot[2], R); for (let s = 0; s < sides; s++) m.t.push((s + 1) % sides, s, a); }
  m.bend = o.bend || null; return m;
}
// a weathered limestone slab: an uneven prism sunk in the ground, its top edge chamfered (bev) and tilted with the bedding
function vgSlab(R, c, rx, rz, h, sides, yaw, col, o = {}) {
  const m = vgPart(col, true), cs = Math.cos(yaw), sn = Math.sin(yaw), tx = o.tx || 0, tz = o.tz || 0, jr = [], ja = [];
  for (let s = 0; s < sides; s++) { jr.push(0.78 + R() * 0.36); ja.push((R() - 0.5) * 0.5 / sides * TAU); }
  const put = (x, y, z) => { const X = x * rx, Z = z * rz; return vgV(m, c[0] + X * cs - Z * sn, c[1] + y + X * tx + Z * tz, c[2] + X * sn + Z * cs, R); };
  const rings = o.bev === false ? [[-(o.sink ?? 0.3), 1.02], [h, 1]] : [[-(o.sink ?? 0.3), 1.03], [h * (0.6 + R() * 0.15), 1], [h, 0.72 + R() * 0.1]];
  rings.forEach(([y, k]) => { for (let s = 0; s < sides; s++) { const an = s / sides * TAU + ja[s], r = jr[s] * k * (1 + (R() - 0.5) * 0.08); put(Math.cos(an) * r, y + (R() - 0.5) * h * 0.12, -Math.sin(an) * r); } });
  for (let i = 0; i < rings.length - 1; i++) for (let s = 0; s < sides; s++) { const s1 = (s + 1) % sides; vgQ(m, i * sides + s, i * sides + s1, (i + 1) * sides + s1, (i + 1) * sides + s); }
  const a = put((R() - 0.5) * 0.2, h + h * (o.dome ?? 0.06), (R() - 0.5) * 0.2), b = (rings.length - 1) * sides; for (let s = 0; s < sides; s++) m.t.push(b + s, b + (s + 1) % sides, a);
  return m;
}
// a thin double-sided blade (reed leaf, wheat straw): a strip along pts, `w` wide at the base, tapering to a point
function vgBlade(R, m, pts, w, lx, lz) {
  const n = pts.length, L = [], Rr = [];
  for (let i = 0; i < n; i++) { const k = w * (1 - i / (n - 1)) * 0.5, p = pts[i]; if (i === n - 1) { const v = vgV(m, p[0], p[1], p[2], R); L.push(v); Rr.push(v); } else { L.push(vgV(m, p[0] - lx * k, p[1], p[2] - lz * k, R)); Rr.push(vgV(m, p[0] + lx * k, p[1], p[2] + lz * k, R)); } }
  for (let i = 0; i < n - 1; i++) { if (i === n - 2) { m.t.push(L[i], Rr[i], L[i + 1], Rr[i], L[i], L[i + 1]); } else { vgQ(m, L[i], Rr[i], Rr[i + 1], L[i + 1]); vgQ(m, Rr[i], L[i], L[i + 1], Rr[i + 1]); } }
}
// painters: foliage lit toward `hi` on top and `lo` underneath, darker low in the plant; bark and stone by height and facing
function vgLeaf(hi, lo, y0, y1, sp = 0.18, k = 1, up = 0.42) { const A = vgC(hi), B = vgC(lo); return (o, x, y, z, nx, ny, nz, r) => { vgMix(o, B, A, clamp(ny * 0.65 + up, 0, 1)); const s = k * (0.7 + 0.3 * clamp((y - y0) / (y1 - y0), 0, 1)) * (1 - sp / 2 + sp * r); o[0] *= s; o[1] *= s; o[2] *= s; return o; }; }
function vgBark(lo, hi, y0, y1, sp = 0.12) { const A = vgC(lo), B = vgC(hi); return (o, x, y, z, nx, ny, nz, r) => { vgMix(o, A, B, clamp((y - y0) / (y1 - y0), 0, 1)); const s = 1 - sp / 2 + sp * r; o[0] *= s; o[1] *= s; o[2] *= s; return o; }; }
function vgStone(top, side, low, y1, li = 0) { const T = vgC(top), S = vgC(side), L = vgC(low), G = vgC(0x9c9e84); return (o, x, y, z, nx, ny, nz, r) => { vgMix(o, S, T, clamp((ny - 0.35) * 1.8, 0, 1)); const lo = clamp(1 - y / y1, 0, 1) * clamp(1 - ny, 0, 1); vgMix(o, o, L, lo * 0.6); if (r < li) vgMix(o, o, G, 0.5); const s = 0.9 + 0.2 * r; o[0] *= s; o[1] *= s; o[2] *= s; return o; }; }

// Stone pine (Pinus pinea): a tall bare reddish trunk that forks under a flat, wide umbrella of dark needles
function stonePine() {
  const R = mulberry32(11), P_ = [], bark = vgBark(0x5c4a3e, 0x8a5a3e, 0, 3.6), lx = 0.28, lz = 0.1;
  P_.push(vgTube(R, [[0, -0.25, 0], [0.04, 1.0, 0.02], [0.15, 2.0, 0.07], [lx, 2.85, lz]], [0.19, 0.15, 0.13, 0.11], 6, bark, { jit: 0.08 }));
  const limbs = [[1.15, 3.7, 0.55], [-0.55, 3.72, 0.45], [0.75, 3.75, -0.75], [-0.25, 3.8, -0.55]];
  for (const [x, y, z] of limbs) P_.push(vgTube(R, [[lx, 2.7, lz], [lx + (x - lx) * 0.45, 3.3, lz + (z - lz) * 0.45], [x, y, z]], [0.085, 0.06, 0.035], 5, bark));
  const cc = [0.3, 3.75, 0.05], bend = [cc[0], cc[1], cc[2], 0.55, 0.32], leaf = vgLeaf(0x3b5733, 0x1a2617, 3.5, 4.5, 0.12);
  const pads = [[0.3, 4.12, 0.05, 1.2, 0.4, 1.15], [1.3, 3.98, 0.5, 0.85, 0.32, 0.8], [-0.62, 3.98, 0.5, 0.82, 0.32, 0.8], [0.75, 3.96, -0.85, 0.82, 0.3, 0.78], [-0.4, 4.02, -0.6, 0.72, 0.3, 0.72], [0.55, 4.05, 1.15, 0.6, 0.27, 0.6]];
  for (const [x, y, z, a, b, c] of pads) P_.push(vgBlob(R, 1, [0.3 + (x - 0.3) * 0.9, y, 0.05 + (z - 0.05) * 0.9], [a * 0.92, b, c * 0.92], 0.1, 0.15, leaf, bend));
  return vgGeo(P_);
}
// Italian cypress: a tall, narrow, dark flame, its sprays twisting up to a point
function cypress() {
  const R = mulberry32(12), P_ = [], leaf = vgLeaf(0x3d5a2e, 0x18241a, 0.3, 5.0, 0.3);
  P_.push(vgTube(R, [[0, -0.25, 0], [0, 0.45, 0]], [0.09, 0.08], 5, vgBark(0x4a3a2e, 0x5a4535, 0, 0.5)));
  const ys = [0.12, 0.55, 1.25, 2.05, 2.85, 3.6, 4.25, 4.8, 5.2], rs = [0.2, 0.34, 0.4, 0.4, 0.37, 0.31, 0.24, 0.16, 0.08];
  P_.push(vgTube(R, ys.map(y => [0, y, 0]), rs, 8, leaf, { twist: 0.5, jit: 0.2, top: [0.02, 5.6, 0], bot: [0, 0.05, 0], bend: [0, 2.5, 0, 0.35, 8] }));
  for (const [x, y, z, r, h] of [[0.27, 1.9, 0.1, 0.2, 0.6], [-0.22, 3.0, -0.15, 0.17, 0.55], [0.04, 1.15, -0.32, 0.19, 0.5]]) P_.push(vgBlob(R, 0, [x, y, z], [r, h, r], 0.15, 1, leaf, [0, y, 0, 0.5, 8]));
  return vgGeo(P_);
}
// Olive: a short, gnarled, split and twisting trunk under an open, broken canopy of separate silver-green clumps
function olive() {
  const R = mulberry32(13), P_ = [], bark = vgBark(0x8a8476, 0xa39c8c, 0, 1.4, 0.2);
  P_.push(vgTube(R, [[0, -0.4, 0], [0.02, 0.1, 0.01], [0.04, 0.5, 0]], [0.25, 0.21, 0.18], 7, bark, { flute: 0.18, twist: 0.6 }));
  const stems = [
    [[[0.06, 0.45, 0.02], [0.24, 0.85, 0.1], [0.44, 1.2, 0.12], [0.66, 1.48, 0.2]], [0.13, 0.11, 0.08, 0.05]],
    [[[0.0, 0.45, -0.02], [-0.2, 0.82, -0.1], [-0.34, 1.15, -0.28], [-0.55, 1.42, -0.46]], [0.12, 0.1, 0.075, 0.045]],
    [[[0.02, 0.5, 0.03], [0.0, 0.9, 0.22], [-0.16, 1.25, 0.44], [-0.24, 1.5, 0.66]], [0.09, 0.075, 0.06, 0.04]]];
  for (const [pts, rad] of stems) P_.push(vgTube(R, pts, rad, 5, bark, { flute: 0.2, twist: 0.7 }));
  for (const [a, b] of [[[0.44, 1.2, 0.12], [0.35, 1.85, -0.2]], [[-0.34, 1.15, -0.28], [0.55, 1.5, -0.62]], [[-0.16, 1.25, 0.44], [0.08, 1.95, 0.2]], [[0.24, 0.85, 0.1], [0.95, 1.4, 0.55]]]) P_.push(vgTube(R, [a, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.05, (a[2] + b[2]) / 2], b], [0.045, 0.032, 0.02], 4, bark));
  // two tones: dull grey-green above, the silver undersides of the leaves below; big clumps on the limbs, small ones ragged round the edge
  const bend = [0.05, 1.5, 0.0, 0.4, 0.7], leafA = vgLeaf(0x6c7e50, 0xa3aa92, 1.1, 2.3, 0.12, 1, 0.6), leafB = vgLeaf(0x7a8a60, 0xaeb39e, 1.1, 2.3, 0.12, 1, 0.6);
  const cl = [[0.74, 1.74, 0.28, 0.5], [0.3, 2.06, -0.22, 0.46], [-0.6, 1.7, -0.5, 0.48], [-0.32, 1.84, 0.68, 0.47], [0.04, 2.18, 0.26, 0.44], [0.58, 1.62, -0.66, 0.42]];
  cl.forEach(([x, y, z, r], i) => P_.push(vgBlob(R, 1, [x, y, z], [r, r * 0.72, r * 0.95], 0.1, 0.75, i % 2 ? leafB : leafA, bend)));
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + R() * 0.5, d = 0.75 + R() * 0.4, s = 0.2 + R() * 0.12; P_.push(vgBlob(R, 0, [Math.cos(a) * d, 1.45 + R() * 0.75 - d * 0.15, Math.sin(a) * d], [s, s * 0.75, s], 0.12, 0.8, i % 3 ? leafA : leafB, bend)); }
  return vgGeo(P_);
}
// Holm oak: a short dark trunk and a dense, rounded, very dark evergreen crown of a few big lobes
function holmOak() {
  const R = mulberry32(14), P_ = [], bark = vgBark(0x3a3029, 0x5a4b3e, 0, 2);
  P_.push(vgTube(R, [[0, -0.25, 0], [0.03, 0.6, 0.02], [0.06, 1.25, 0]], [0.19, 0.15, 0.12], 6, bark, { flute: 0.1, twist: 0.4 }));
  for (const a of [0.6, 2.7, 4.6]) P_.push(vgTube(R, [[0.06, 1.15, 0], [0.06 + Math.cos(a) * 0.35, 1.6, Math.sin(a) * 0.35], [0.06 + Math.cos(a) * 0.62, 1.95, Math.sin(a) * 0.62]], [0.08, 0.06, 0.04], 5, bark));
  const cc = [0.05, 2.35, 0], bend = [cc[0], cc[1], cc[2], 0.55, 0.85], leaf = vgLeaf(0x354b2a, 0x172213, 1.4, 3.4, 0.14);
  P_.push(vgBlob(R, 1, [0.05, 2.35, 0], [1.15, 0.92, 1.1], 0.12, 0.5, leaf, bend));
  for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.4 + R() * 0.4, d = 0.75 + R() * 0.15; P_.push(vgBlob(R, 1, [Math.cos(a) * d, 2.1 + R() * 0.4, Math.sin(a) * d], [0.68, 0.6, 0.66], 0.1, 0.4, leaf, bend)); }
  P_.push(vgBlob(R, 1, [0.15, 3.0, 0.1], [0.68, 0.52, 0.66], 0.1, 0.4, leaf, bend));
  return vgGeo(P_);
}
// Dwarf fan palm (Chamaerops): a few short shaggy stems, each with a spray of stiff, pleated fan leaves
function dwarfPalm() {
  const R = mulberry32(15), P_ = [], fan = vgPart(null, true), stalk = vgPart(null, true);
  const FA = vgC(0x5c7a4a), FB = vgC(0x86a065), ST = vgC(0x8a8a50);
  fan.col = (o, x, y, z, nx, ny, nz, r) => { vgMix(o, FA, FB, r); return o; }; stalk.col = (o) => { o[0] = ST[0]; o[1] = ST[1]; o[2] = ST[2]; return o; };
  for (let k = 0; k < 3; k++) {
    const ox = (R() - 0.5) * 0.5, oz = (R() - 0.5) * 0.5, h = 0.1 + R() * 0.28;
    P_.push(vgTube(R, [[ox, -0.2, oz], [ox, h, oz]], [0.1, 0.08], 5, vgBark(0x5a4630, 0x8a6e48, 0, 0.4, 0.2), { jit: 0.2 }));
    const nf = 5 + (k === 0 ? 1 : 0);
    for (let i = 0; i < nf; i++) {
      const a = i / nf * TAU + k * 1.3 + R() * 0.5, e = 0.3 + R() * 0.7, ca = Math.cos(a), sa = Math.sin(a), ce = Math.cos(e), se = Math.sin(e);
      const pl = 0.36 + R() * 0.2, cx = ox + ca * ce * pl, cy = h + se * pl + 0.05, cz = oz + sa * ce * pl;
      vgBlade(R, stalk, [[ox, h, oz], [cx, cy, cz]], 0.03, -sa, ca);
      // the fan: a pleated half-disc around the leaf's axis d, in the plane of d and the side vector l
      const dx = ca * Math.cos(e * 0.6), dy = Math.sin(e * 0.6), dz = sa * Math.cos(e * 0.6), lx = -sa, lz = ca, nx = dy * lz, ny = dz * lx - dx * lz, nz = -dy * lx;
      const F = 10, L = 0.36 + R() * 0.1, c0 = vgV(fan, cx, cy, cz, R), inner = [], tips = [];
      for (let j = 0; j <= F; j++) { const ph = (j / F - 0.5) * 3.6, cp = Math.cos(ph), sp = Math.sin(ph), pk = (j % 2 ? 1 : -1) * 0.035; inner.push(vgV(fan, cx + (dx * cp + lx * sp) * L * 0.5 + nx * pk, cy + dy * cp * L * 0.5 + ny * pk, cz + (dz * cp + lz * sp) * L * 0.5 + nz * pk, R)); }
      for (let j = 0; j < F; j++) { const ph = ((j + 0.5) / F - 0.5) * 3.6, cp = Math.cos(ph), sp = Math.sin(ph); tips.push(vgV(fan, cx + (dx * cp + lx * sp) * L - 0.0, cy + dy * cp * L - 0.06 * Math.abs(sp), cz + (dz * cp + lz * sp) * L, R)); }
      for (let j = 0; j < F; j++) { fan.t.push(c0, inner[j], inner[j + 1], c0, inner[j + 1], inner[j]); fan.t.push(inner[j], tips[j], inner[j + 1], inner[j + 1], tips[j], inner[j]); }
    }
  }
  P_.push(fan, stalk); return vgGeo(P_, 0.3);
}
// Reeds (giant cane and common reed): leaning stems with arching leaves, some carrying a brown plume
function reeds() {
  const R = mulberry32(16), P_ = [], stem = vgBark(0x7c874c, 0xa3a468, 0, 1.6, 0.25), leaf = vgPart(null, true), A = vgC(0x7f9150), B = vgC(0xa2a870);
  leaf.col = (o, x, y, z, nx, ny, nz, r) => vgMix(o, A, B, r);
  for (let i = 0; i < 15; i++) {
    const x = (R() - 0.5) * 0.9, z = (R() - 0.5) * 0.9, h = 1.0 + R() * 0.8, lx = (R() - 0.5) * 0.5, lz = (R() - 0.5) * 0.5, tx = x + lx * h * 0.5, tz = z + lz * h * 0.5;
    P_.push(vgTube(R, [[x, -0.1, z], [tx, h, tz]], [0.022, 0.012], 3, stem));
    if (i % 3 === 0) P_.push(vgBlob(R, 0, [tx + lx * 0.08, h + 0.12, tz + lz * 0.08], [0.06, 0.18, 0.06], 0.1, 1, vgLeaf(0x9a7d5c, 0x6a5440, h - 0.2, h + 0.3, 0.2)));
    if (i % 2 === 0) { const a = R() * TAU, ca = Math.cos(a), sa = Math.sin(a), y0 = h * (0.3 + R() * 0.3), bx = x + lx * y0 * 0.5, bz = z + lz * y0 * 0.5, L = 0.45 + R() * 0.25;
      vgBlade(R, leaf, [[bx, y0, bz], [bx + ca * L * 0.5, y0 + L * 0.35, bz + sa * L * 0.5], [bx + ca * L, y0 + L * 0.1, bz + sa * L]], 0.07, -sa, ca); }
  }
  P_.push(leaf); return vgGeo(P_);
}
// Lentisk (mastic) maquis: a low, dense, dark mound, here and there the red of new shoots
function lentisk() {
  const R = mulberry32(17), P_ = [], bend = [0, 0.15, 0, 0.45, 0.7], A = vgLeaf(0x5d7a3c, 0x26331c, 0, 0.7, 0.24), B = vgLeaf(0x7a6a3c, 0x2f2a1c, 0, 0.7, 0.24);
  P_.push(vgBlob(R, 1, [0, 0.36, 0], [0.56, 0.4, 0.52], 0.16, 0.4, A, bend));
  P_.push(vgBlob(R, 1, [0.42, 0.26, 0.22], [0.38, 0.3, 0.36], 0.16, 0.4, A, bend));
  P_.push(vgBlob(R, 1, [-0.38, 0.27, -0.16], [0.4, 0.3, 0.38], 0.16, 0.4, B, bend));
  P_.push(vgBlob(R, 0, [0.06, 0.2, 0.48], [0.3, 0.22, 0.3], 0.18, 0.5, A, bend));
  P_.push(vgBlob(R, 0, [-0.12, 0.22, -0.5], [0.28, 0.2, 0.28], 0.18, 0.5, A, bend));
  return vgGeo(P_, 0.45);
}
// Limestone outcrop: pale bedded slabs, split by a cleft, a loose block or two, a tuft of scrub in the lee
function limestone() {
  const R = mulberry32(18), P_ = [], st = vgStone(0xeae7dc, 0xc9c4b4, 0x8e8a7e, 0.7, 0.12);
  P_.push(vgSlab(R, [-0.36, 0, 0.02], 0.58, 0.5, 0.26, 7, 0.2, st, { tx: 0.08, tz: 0.04 }));
  P_.push(vgSlab(R, [0.4, 0, -0.06], 0.42, 0.5, 0.22, 6, 0.5, st, { tx: 0.08, tz: 0.04 }));
  P_.push(vgSlab(R, [-0.42, 0.24, -0.06], 0.4, 0.36, 0.17, 6, 1.1, st, { tx: 0.1, tz: -0.04, sink: 0.12 }));
  P_.push(vgSlab(R, [0.78, 0, 0.5], 0.2, 0.16, 0.11, 5, 0.9, st, { bev: false, sink: 0.1, dome: 0.3 }));
  P_.push(vgSlab(R, [-0.2, 0, -0.66], 0.18, 0.14, 0.09, 5, 2.4, st, { bev: false, sink: 0.1, dome: 0.3 }));
  P_.push(vgBlob(R, 0, [0.12, 0.06, 0.6], [0.26, 0.16, 0.22], 0.15, 0.3, vgLeaf(0x6a7d44, 0x3a4a26, 0, 0.3, 0.15)));
  return vgGeo(P_, 0.8);
}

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
function wheatTuft() {
  const R = mulberry32(19), straw = vgPart(null, true), heads = vgPart(null, true), S = vgC(0xc9ad5a), H1 = vgC(0xd9bd68), H2 = vgC(0xc4a24c);
  straw.col = (o, x, y, z, nx, ny, nz, r) => { vgMix(o, S, H1, r * 0.5); const s = 0.8 + 0.25 * clamp(y / 0.6, 0, 1); o[0] *= s; o[1] *= s; o[2] *= s; return o; }; heads.col = (o, x, y, z, nx, ny, nz, r) => vgMix(o, H2, H1, r);
  for (let i = 0; i < 13; i++) {
    const x = (R() - 0.5) * 0.5, z = (R() - 0.5) * 0.5, h = 0.55 + R() * 0.25, lx = (R() - 0.5) * 0.3, lz = (R() - 0.5) * 0.3, tx = x + lx * h * 0.5, tz = z + lz * h * 0.5, a = R() * TAU;
    vgBlade(R, straw, [[x, 0, z], [tx, h, tz]], 0.022, Math.cos(a), Math.sin(a));
    // the ear: a slim four-sided spindle leaning with its straw
    const L = 0.09, b = [tx, h - 0.02, tz], t = [tx + lx * 0.12, h + L * 2, tz + lz * 0.12], m = [(b[0] + t[0]) / 2, (b[1] + t[1]) / 2, (b[2] + t[2]) / 2], v0 = vgV(heads, ...b, R), v1 = vgV(heads, ...t, R), rg = [];
    for (let k = 0; k < 4; k++) { const an = a + k / 4 * TAU; rg.push(vgV(heads, m[0] + Math.cos(an) * 0.026, m[1], m[2] - Math.sin(an) * 0.026, R)); }
    for (let k = 0; k < 4; k++) { const k1 = (k + 1) % 4; heads.t.push(rg[k], rg[k1], v1, rg[k1], rg[k], v0); }
  }
  return vgGeo([straw, heads]);
}

// ---- ground scatter: poppies, fennel and chamomile, wheat stooks, dry-stone field walls, beach pebbles ----
function flowers(col, mid) {
  const R = mulberry32(col & 255), st = vgPart(null, true), pet = vgPart(null, true), G = vgC(0x587a30), G2 = vgC(0x6a8a3a), PC = vgC(col), MC = mid ? vgC(mid) : null;
  st.col = (o, x, y, z, nx, ny, nz, r) => vgMix(o, G, G2, r); pet.col = (o, x, y, z, nx, ny, nz, r) => { const s = 0.85 + 0.25 * r; o[0] = PC[0] * s; o[1] = PC[1] * s; o[2] = PC[2] * s; return o; };
  const ctr = vgPart(null, true); ctr.col = (o) => { o[0] = MC[0]; o[1] = MC[1]; o[2] = MC[2]; return o; };
  for (let i = 0; i < 7; i++) {
    const x = (R() - 0.5) * 0.7, z = (R() - 0.5) * 0.7, h = 0.14 + R() * 0.22, a = R() * TAU;
    vgBlade(R, st, [[x, 0, z], [x, h, z]], 0.014, Math.cos(a), Math.sin(a));
    // a shallow cup of petals open to the sky
    const c = vgV(pet, x, h - 0.006, z, R), rg = []; for (let k = 0; k < 6; k++) { const an = a + k / 6 * TAU; rg.push(vgV(pet, x + Math.cos(an) * 0.055, h + 0.012, z - Math.sin(an) * 0.055, R)); }
    for (let k = 0; k < 6; k++) pet.t.push(rg[k], rg[(k + 1) % 6], c);
    if (MC) { const t = vgV(ctr, x, h + 0.028, z, R), q = []; for (let k = 0; k < 3; k++) { const an = a + k / 3 * TAU; q.push(vgV(ctr, x + Math.cos(an) * 0.02, h + 0.01, z - Math.sin(an) * 0.02, R)); } for (let k = 0; k < 3; k++) ctr.t.push(q[k], q[(k + 1) % 3], t); }
  }
  for (let i = 0; i < 4; i++) { const a = i * 1.6, ca = Math.cos(a), sa = Math.sin(a); vgBlade(R, st, [[ca * 0.03, 0.01, sa * 0.03], [ca * 0.12, 0.05, sa * 0.12], [ca * 0.2, 0.02, sa * 0.2]], 0.05, -sa, ca); }
  return vgGeo(MC ? [st, pet, ctr] : [st, pet]);
}
function stook() { const L = [P(GEO.cone, 0xcdae5e, [0, 0.42, 0], [0, 0, 0], [0.24, 0.84, 0.24]), P(cyl(0.2, 0.22, 8), 0xb7964a, [0, 0.42, 0], [0, 0, 0], [1, 0.06, 1]), P(GEO.cone, 0xd8bb6a, [0, 0.86, 0], [Math.PI, 0, 0], [0.16, 0.2, 0.16])]; return merge(L); }
// field wall: flat fieldstones laid in courses, the top course gapped
function dryWall() {
  const R = mulberry32(31), P_ = [], st = vgStone(0xcfc8b6, 0xb3ab98, 0x8a8272, 0.3, 0.1);
  for (let row = 0; row < 3; row++) for (let i = 0; i < 9; i++) { const x = -1.15 + i * 0.29 + (row % 2) * 0.14 + (R() - 0.5) * 0.05; if (row === 2 && R() < 0.35) continue; P_.push(vgSlab(R, [x, 0.05 + row * 0.17, (R() - 0.5) * 0.05], 0.18, 0.15, 0.12, 4, 0.785 + (R() - 0.5) * 0.3, st, { bev: false, sink: 0.06, dome: 0.1 })); }
  return vgGeo(P_, 0.5);
}
function pebbles() { const R = mulberry32(41), P_ = []; for (let i = 0; i < 7; i++) { const s = 0.05 + R() * 0.06; P_.push(vgBlob(R, 0, [(R() - 0.5) * 0.9, 0.0, (R() - 0.5) * 0.9], [s, 0.03 + R() * 0.03, s * (0.7 + R() * 0.4)], 0.1, 0.2, vgStone(0xcfc6b2, 0xa9a090, 0x8f8676, 0.05))); } return vgGeo(P_, 0.5); }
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
