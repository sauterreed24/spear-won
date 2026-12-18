// ===== architecture: hex structures, researched to period =====
// Surface codes (aMat on building geometry): 1 metal, 2 ashlar, 3 plaster, 4 roof tile, 5 wood, 6 linen, 7 rubble, 8 paving
const SURFC = new Map([[C.stone, 2], [C.sand, 2], [C.grey, 7], [0xbdb39d, 2], [0xb5ab98, 7], [C.plaster, 3], [C.white, 3], [C.linen, 6], [C.terra, 4], [C.terraD, 4], [C.wood, 5], [C.woodD, 5], [C.straw, 5]]);
let SURF = 0;
const AC = { ash: 0xcdbf9f, ashD: 0xa99b7e, lime: 0xd9ceb7, white: 0xe2d9c5, stucco: 0xdccfb5, ochre: 0xc98f4e, red: 0xa9402c, blue: 0x2e4f86, dblue: 0x23304f, tile: 0xb75a35, tileD: 0x8f4128, door: 0x4a2d1c, dark: 0x1d1611, marble: 0xe0d9cb, signin: 0xc9917c, linen: 0xeadfc2, hide: 0xb89270, rope: 0x9b8160 };
for (const [c, s] of [[AC.ash, 2], [AC.ashD, 2], [AC.lime, 3], [AC.white, 3], [AC.stucco, 3], [AC.marble, 3], [AC.tile, 4], [AC.tileD, 4], [AC.door, 5], [AC.linen, 6], [AC.hide, 6], [AC.signin, 8]]) SURFC.set(c, s);
function surfOf(color) { return SURF || SURFC.get(color) || 0; }

function gparts(fn) { const b = [], t = []; fn((team, ...a) => (team ? t : b).push(P(...a))); return { b, t }; }
function hgeo(kind, fac, parts) { return merge([...parts.b, ...parts.t.map(g => tint(g, FAC[fac] ? FAC[fac].col : 0xaaaaaa))]); }
const rot2 = (x, z, a) => [x * Math.cos(a) + z * Math.sin(a), -x * Math.sin(a) + z * Math.cos(a)];
// a box placed in a local frame rotated by ry around (ox, oz)
function BXr(A, col, ox, oz, ry, x, y, z, w, h, d, team = 0, rx = 0) { const [px, pz] = rot2(x, z, ry); A(team, GEO.box, col, [ox + px, y, oz + pz], [rx, ry, 0], [w, h, d]); }
// gable roof with eaves, ridge tiles and antefixes; w = span (local z), l = length along ridge (local x)
function roofG(A, ox, oz, ry, y, w, l, h, col = AC.tile) {
  const [px, pz] = [ox, oz]; A(0, GEO.prism, col, [px, y, pz], [0, ry, 0], [l + 0.18, h, w + 0.26]);
  BXr(A, AC.tileD, ox, oz, ry, 0, y + h + 0.015, 0, l + 0.2, 0.07, 0.11);
  const n = Math.max(2, Math.round(l / 0.32)); for (let i = 0; i <= n; i++) { const x = -l / 2 - 0.05 + (l + 0.1) * i / n; for (const s of [-1, 1]) BXr(A, AC.white, ox, oz, ry, x, y + 0.03, s * (w / 2 + 0.13), 0.06, 0.09, 0.03); }
}
// Egyptianising cavetto cornice on Punic houses: a red band, a flared lip and a flat terrace parapet
function cornice(A, ox, oz, ry, y, w, d) { BXr(A, AC.red, ox, oz, ry, 0, y - 0.05, 0, w + 0.02, 0.08, d + 0.02); BXr(A, AC.stucco, ox, oz, ry, 0, y + 0.04, 0, w + 0.14, 0.1, d + 0.14); BXr(A, AC.stucco, ox, oz, ry, 0, y + 0.14, 0, w + 0.22, 0.06, d + 0.22); }
function windows(A, ox, oz, ry, x0, x1, y, z, n, col = AC.dark, w = 0.14, h = 0.22) { for (let i = 0; i < n; i++) { const x = n > 1 ? lerp(x0, x1, i / (n - 1)) : (x0 + x1) / 2; BXr(A, col, ox, oz, ry, x, y, z, w, h, 0.03); BXr(A, AC.lime, ox, oz, ry, x, y - h / 2 - 0.02, z + 0.01, w + 0.06, 0.03, 0.05); } }
function doricCol(A, x, z, h, r, col = AC.marble, y = 0) {
  A(0, cyl(r * 0.8, r, 16), col, [x, y + h * 0.45, z], [0, 0, 0], [1, h * 0.9, 1]);
  A(0, cyl(r * 1.25, r * 0.82, 16), col, [x, y + h * 0.93, z], [0, 0, 0], [1, h * 0.07, 1]);
  A(0, GEO.box, col, [x, y + h * 0.985, z], [0, 0, 0], [r * 2.7, h * 0.03, r * 2.7]);
}
function amphora(A, x, z, s = 1, col = C.terra, y = 0) { A(0, GEO.sph, col, [x, y + 0.32 * s, z], [0, 0, 0], [0.16 * s, 0.3 * s, 0.16 * s]); A(0, GEO.cone, col, [x, y + 0.05 * s, z], [Math.PI, 0, 0], [0.07 * s, 0.14 * s, 0.07 * s]); A(0, cyl(0.04 * s, 0.06 * s, 6), col, [x, y + 0.66 * s, z], [0, 0, 0], [1, 0.12 * s, 1]); }
function pithos(A, x, z, s = 1) { A(0, GEO.sph, 0xa9603a, [x, 0.36 * s, z], [0, 0, 0], [0.34 * s, 0.38 * s, 0.34 * s]); A(0, cyl(0.17 * s, 0.2 * s, 10), 0x93522f, [x, 0.74 * s, z], [0, 0, 0], [1, 0.1 * s, 1]); }
const bannerP = (A, x, z, h, kind = 'vex') => { A(0, cyl(0.035, 0.05, 6), C.woodD, [x, h / 2, z], [0, 0, 0], [1, h, 1]); if (kind === 'vex') { A(0, GEO.box, C.woodD, [x + 0.33, h - 0.05, z], [0, 0, 0], [0.75, 0.04, 0.04]); A(1, GEO.box, WT, [x + 0.33, h - 0.47, z], [0, 0, 0], [0.66, 0.78, 0.025]); for (let i = 0; i < 4; i++) A(0, GEO.box, C.gold, [x + 0.06 + i * 0.18, h - 0.9, z], [0, 0, 0], [0.04, 0.08, 0.035]); } else A(1, GEO.box, WT, [x + 0.35, h - 0.4, z], [0, 0, 0], [0.65, 0.75, 0.03]); A(0, GEO.sph, C.gold, [x, h + 0.06, z], [0, 0, 0], [0.08, 0.08, 0.08]); };

// --- Greek pastas house (Olynthos type): rooms on the north side of a walled court, pent roofs falling inward
function greekHouse(A, ox, oz, s, ry, R) {
  const W = 1.9 * s, D = 1.7 * s, H = 1.15 * s;
  BXr(A, AC.ashD, ox, oz, ry, 0, 0.09, 0, W + 0.1, 0.18, D + 0.1); // socle of rubble, mudbrick above
  BXr(A, AC.lime, ox, oz, ry, 0, H / 2 + 0.1, -D * 0.22, W, H, D * 0.56);
  BXr(A, AC.lime, ox, oz, ry, -W * 0.38, H * 0.42 + 0.1, D * 0.25, W * 0.24, H * 0.84, D * 0.5);
  // court wall and street door
  BXr(A, AC.lime, ox, oz, ry, W * 0.12, 0.42, D * 0.48, W * 0.76, 0.84, 0.12); BXr(A, AC.lime, ox, oz, ry, W * 0.47, 0.42, D * 0.27, 0.12, 0.84, D * 0.42);
  BXr(A, AC.door, ox, oz, ry, W * 0.1, 0.34, D * 0.545, 0.32, 0.6, 0.03); BXr(A, AC.ash, ox, oz, ry, W * 0.1, 0.68, D * 0.55, 0.44, 0.07, 0.06);
  // gabled tile roofs over the main range and the side wing
  { const [mx, mz] = rot2(0, -D * 0.22, ry); roofG(A, ox + mx, oz + mz, ry, H + 0.1, D * 0.56, W, 0.36 * s); }
  { const [wx2, wz2] = rot2(-W * 0.38, D * 0.25, ry); roofG(A, ox + wx2, oz + wz2, ry + Math.PI / 2, H * 0.84 + 0.1, W * 0.24, D * 0.5, 0.24 * s); }
  windows(A, ox, oz, ry, -W * 0.3, W * 0.3, H * 0.75, -D * 0.5 - 0.005, 2);
  // court: well head, pithos, a loom post and the courtyard floor
  BXr(A, AC.signin, ox, oz, ry, W * 0.12, 0.012, D * 0.22, W * 0.66, 0.02, D * 0.42);
  const [wx, wz] = rot2(W * 0.28, D * 0.2, ry); A(0, cyl(0.13, 0.15, 10), AC.ash, [ox + wx, 0.16, oz + wz], [0, 0, 0], [1, 0.32, 1]);
  const [px, pz] = rot2(W * 0.0, D * 0.33, ry); pithos(A, ox + px, oz + pz, 0.6 * s);
  if (R() < 0.5) { const tm = 1; BXr(A, WT, ox, oz, ry, W * 0.36, 0.55, D * 0.555, 0.34, 0.42, 0.02, tm); }
}
// --- Punic house (Kerkouane / Byrsa type): two-three storeys, whitewashed, cavetto cornice, roof terrace
function punicHouse(A, ox, oz, s, ry, R, storeys = 2) {
  const W = 1.55 * s, D = 1.5 * s, H = (0.95 * storeys + 0.15) * s;
  BXr(A, AC.ash, ox, oz, ry, 0, 0.12, 0, W + 0.06, 0.24, D + 0.06);
  BXr(A, AC.stucco, ox, oz, ry, 0, H / 2 + 0.12, 0, W, H, D);
  for (let k = 1; k < storeys; k++) BXr(A, AC.ochre, ox, oz, ry, 0, 0.12 + k * 0.95 * s, 0, W + 0.02, 0.05, D + 0.02);
  cornice(A, ox, oz, ry, H + 0.12, W, D);
  for (const [x, z, w, d] of [[0, -D / 2 - 0.08, W + 0.2, 0.06], [-W / 2 - 0.08, 0, 0.06, D + 0.2], [W / 2 + 0.08, 0, 0.06, D + 0.2]]) BXr(A, AC.stucco, ox, oz, ry, x, H + 0.36, z, w, 0.22, d);
  for (let k = 0; k < storeys; k++) windows(A, ox, oz, ry, -W * 0.3, W * 0.3, 0.12 + (k + 0.62) * 0.95 * s, D / 2 + 0.005, k ? 3 : 2, AC.dark, 0.12, k ? 0.2 : 0.16);
  BXr(A, AC.door, ox, oz, ry, W * 0.32, 0.48, D / 2 + 0.01, 0.3, 0.66, 0.03); BXr(A, AC.ochre, ox, oz, ry, W * 0.32, 0.86, D / 2 + 0.02, 0.44, 0.08, 0.05);
  // roof terrace: amphorae, a linen awning on poles, drying rack
  const ty = H + 0.24; const [a1x, a1z] = rot2(-W * 0.25, -D * 0.2, ry); amphora(A, ox + a1x, oz + a1z, 0.7, C.terra, ty); const [a2x, a2z] = rot2(-W * 0.1, -D * 0.28, ry); amphora(A, ox + a2x, oz + a2z, 0.65, C.terraD, ty);
  if (R() < 0.7) { for (const [x, z] of [[0.1, 0.05], [0.6, 0.05], [0.1, 0.55], [0.6, 0.55]]) BXr(A, C.woodD, ox, oz, ry, (x - 0.35) * W, ty + 0.32, (z - 0.3) * D, 0.04, 0.64, 0.04); { const tm = R() < 0.6 ? 1 : 0; BXr(A, tm ? WT : AC.linen, ox, oz, ry, 0, ty + 0.66, 0.0, W * 0.56, 0.03, D * 0.58, tm, 0.12); } }
  // external stair to the terrace
  for (let i = 0; i < 6; i++) BXr(A, AC.stucco, ox, oz, ry, -W / 2 - 0.2, 0.12 + (i + 0.5) * H / 6 * 0.5, D / 2 - 0.15 - i * 0.2, 0.36, (i + 1) * H / 6, 0.2);
}
// --- Doric peripteral temple (hexastyle), painted as the Greeks painted them
function doricTemple(A, ox, oz, s, ry) {
  const L = 4.2 * s, Wd = 2.9 * s, ch = 1.62 * s, cr = 0.13 * s;
  for (let i = 0; i < 3; i++) BXr(A, AC.ash, ox, oz, ry, 0, 0.09 * s + i * 0.17 * s, 0, L + 0.5 * s - i * 0.22 * s, 0.17 * s, Wd + 0.5 * s - i * 0.22 * s);
  const y0 = 0.52 * s; BXr(A, AC.signin, ox, oz, ry, 0, y0 - 0.005, 0, L - 0.05, 0.02, Wd - 0.05);
  const nx = 6, nz = 4; for (let i = 0; i < nx; i++) for (let j = 0; j < nz; j++) { if (i > 0 && i < nx - 1 && j > 0 && j < nz - 1) continue; const x = -L / 2 + 0.22 * s + (L - 0.44 * s) * i / (nx - 1), z = -Wd / 2 + 0.22 * s + (Wd - 0.44 * s) * j / (nz - 1); const [px, pz] = rot2(z, x, ry + Math.PI / 2); doricCol(A, ox + rot2(x, z, ry)[0], oz + rot2(x, z, ry)[1], ch, cr, AC.marble, y0); }
  // cella with bronze doors and pronaos antae
  BXr(A, AC.lime, ox, oz, ry, -0.15 * s, y0 + ch / 2, 0, L * 0.58, ch, Wd * 0.5);
  BXr(A, 0x6f4a22, ox, oz, ry, L * 0.29 - 0.15 * s + 0.01, y0 + ch * 0.38, 0, 0.03, ch * 0.72, Wd * 0.18);
  // entablature: architrave, red taenia, triglyph frieze, cornice with mutules
  const ey = y0 + ch; BXr(A, AC.marble, ox, oz, ry, 0, ey + 0.1 * s, 0, L - 0.2 * s, 0.2 * s, Wd - 0.2 * s);
  BXr(A, AC.red, ox, oz, ry, 0, ey + 0.215 * s, 0, L - 0.17 * s, 0.03 * s, Wd - 0.17 * s);
  BXr(A, AC.marble, ox, oz, ry, 0, ey + 0.33 * s, 0, L - 0.22 * s, 0.2 * s, Wd - 0.22 * s);
  const tg = (x, z, rr) => BXr(A, AC.dblue, ox, oz, ry, x, ey + 0.33 * s, z, rr ? 0.035 * s : 0.11 * s, 0.2 * s, rr ? 0.11 * s : 0.035 * s);
  for (let i = 0; i <= 10; i++) { const x = -L / 2 + 0.22 * s + (L - 0.44 * s) * i / 10; tg(x, Wd / 2 - 0.105 * s, 0); tg(x, -Wd / 2 + 0.105 * s, 0); }
  for (let j = 0; j <= 6; j++) { const z = -Wd / 2 + 0.22 * s + (Wd - 0.44 * s) * j / 6; tg(L / 2 - 0.105 * s, z, 1); tg(-L / 2 + 0.105 * s, z, 1); }
  BXr(A, AC.marble, ox, oz, ry, 0, ey + 0.47 * s, 0, L + 0.06 * s, 0.09 * s, Wd + 0.06 * s); BXr(A, AC.blue, ox, oz, ry, 0, ey + 0.425 * s, 0, L + 0.04 * s, 0.025 * s, Wd + 0.04 * s);
  // pediments: blue tympanum set back inside a white raking cornice; tiled roof; gilded acroteria
  const py = ey + 0.515 * s, ph = 0.62 * s; A(0, GEO.prism, AC.marble, [ox, py, oz], [0, ry, 0], [L + 0.08 * s, ph, Wd + 0.08 * s]);
  for (const sx of [-1, 1]) { const [qx, qz] = rot2(sx * (L / 2 + 0.035 * s), 0, ry); A(0, GEO.prism, AC.blue, [ox + qx, py + 0.06 * s, oz + qz], [0, ry, 0], [0.02, ph * 0.78, Wd * 0.8]); }
  A(0, GEO.prism, AC.tile, [ox, py + 0.03 * s, oz], [0, ry, 0], [L - 0.04 * s, ph * 0.96, Wd + 0.2 * s]);
  BXr(A, AC.tileD, ox, oz, ry, 0, py + ph + 0.02 * s, 0, L, 0.06 * s, 0.1 * s);
  for (const sx of [-1, 1]) { const [qx, qz] = rot2(sx * (L / 2 + 0.05 * s), 0, ry); A(0, GEO.cone, C.gold, [ox + qx, py + ph + 0.14 * s, oz + qz], [0, 0, 0], [0.1 * s, 0.28 * s, 0.1 * s]); for (const sz of [-1, 1]) { const [cx2, cz2] = rot2(sx * (L / 2 + 0.05 * s), sz * (Wd / 2 + 0.05 * s), ry); A(0, GEO.sph, C.gold, [ox + cx2, py + 0.08 * s, oz + cz2], [0, 0, 0], [0.07 * s, 0.09 * s, 0.07 * s]); } }
  // altar before the east front
  const [axx, azz] = rot2(L / 2 + 0.75 * s, 0, ry); A(0, GEO.box, AC.ash, [ox + axx, 0.22 * s, oz + azz], [0, ry, 0], [0.4 * s, 0.44 * s, 0.8 * s]); A(0, GEO.box, AC.red, [ox + axx, 0.46 * s, oz + azz], [0, ry, 0], [0.42 * s, 0.04 * s, 0.82 * s]);
}
// --- Hellenistic stoa: a colonnaded hall with tiled lean-to roof
function stoa(A, ox, oz, s, ry) {
  const L = 2.6 * s, D = 1.0 * s, h = 1.1 * s;
  BXr(A, AC.ash, ox, oz, ry, 0, 0.08, 0, L + 0.2, 0.16, D + 0.2); BXr(A, AC.lime, ox, oz, ry, 0, h / 2 + 0.16, -D / 2 + 0.06, L, h, 0.12);
  for (let i = 0; i < 7; i++) { const x = -L / 2 + 0.12 + (L - 0.24) * i / 6; const [px, pz] = rot2(x, D / 2 - 0.12, ry); doricCol(A, ox + px, oz + pz, h, 0.07 * s, AC.marble, 0.16); }
  BXr(A, AC.marble, ox, oz, ry, 0, h + 0.24, 0, L + 0.06, 0.14, D + 0.04); BXr(A, AC.red, ox, oz, ry, 0, h + 0.18, D / 2 + 0.03, L + 0.06, 0.03, 0.02);
  const [rx, rz] = rot2(0, 0, ry); A(0, GEO.box, AC.tile, [ox + rx, h + 0.44, oz + rz], [0.28, ry, 0], [L + 0.24, 0.06, D + 0.36]);
  for (let i = 0; i < 9; i++) BXr(A, AC.tileD, ox, oz, ry, -L / 2 + L * (i + 0.5) / 9, h + 0.48, 0, 0.05, 0.05, D + 0.3, 0, 0.28);
}
// --- ashlar tower: Greek towers carried tiled roofs with shuttered artillery ports; Punic towers a crenellated terrace
function tower(A, x, z, w, h, punic, ry = 0) {
  const sd = AC.ash;
  BXr(A, AC.ashD, x, z, ry, 0, 0.25, 0, w + 0.22, 0.5, w + 0.22); BXr(A, sd, x, z, ry, 0, h / 2, 0, w, h, w);
  BXr(A, punic ? AC.red : AC.ashD, x, z, ry, 0, h * 0.62, 0, w + 0.06, 0.07, w + 0.06);
  for (let k = 0; k < 4; k++) { const a = ry + k * Math.PI / 2; BXr(A, AC.dark, x, z, a, 0, h * 0.78, w / 2 + 0.005, 0.16, 0.24, 0.03); BXr(A, C.woodD, x, z, a, 0, h * 0.78 + 0.16, w / 2 + 0.04, 0.22, 0.05, 0.06); BXr(A, AC.dark, x, z, a, 0, h * 0.4, w / 2 + 0.005, 0.07, 0.2, 0.03); }
  if (punic) { cornice(A, x, z, ry, h + 0.02, w, w); for (let i = 0; i < 4; i++) for (const sgn of [-1, 1]) { const f = -0.5 + (i + 0.5) / 4; BXr(A, sd, x, z, ry, f * w, h + 0.4, sgn * (w / 2 + 0.06), 0.18, 0.3, 0.12); BXr(A, sd, x, z, ry, sgn * (w / 2 + 0.06), h + 0.4, f * w, 0.12, 0.3, 0.18); } }
  else { BXr(A, AC.marble, x, z, ry, 0, h + 0.05, 0, w + 0.16, 0.1, w + 0.16); roofG(A, x, z, ry, h + 0.1, w + 0.1, w + 0.1, 0.55); }
}
function curtain(A, dx, dz, L, punic) {
  const a = Math.atan2(dx, dz), sd = AC.ash, cx = dx * 0.5, cz = dz * 0.5;
  BXr(A, AC.ashD, cx, cz, a, 0, 0.22, 0, 1.35, 0.44, L); BXr(A, sd, cx, cz, a, 0, 1.2, 0, 1.1, 2.4, L);
  BXr(A, punic ? AC.red : AC.ashD, cx, cz, a, 0, 2.05, 0, 1.14, 0.06, L);
  const n = Math.max(2, Math.floor(L / 0.42)); for (let k = 0; k < n; k++) { const zz = -L / 2 + (k + 0.5) * L / n; for (const sgn of [-1, 1]) BXr(A, sd, cx, cz, a, sgn * 0.48, 2.56, zz, 0.14, 0.32, L / n * 0.56); }
}
function wallAxis(h) { let ax = 0, az = 0; for (const n of neighbors(h)) if (n.t === 'wall' || n.t === 'gate') { let dx = n.x - h.x, dz = n.z - h.z; if (ax * dx + az * dz < 0) { dx = -dx; dz = -dz; } ax += dx; az += dz; } return ax || az ? Math.atan2(ax, az) : 0; }
function gateGeo(h) { const a = wallAxis(h) + Math.PI / 2, b = []; const A = (t, ...x) => b.push(P(...x)); BXr(A, 0x5a3a22, 0, 0, a, 0, 1.0, 0, 1.25, 2.0, 0.22); for (const y of [0.45, 1.0, 1.55]) BXr(A, C.bronze, 0, 0, a, 0, y, 0.12, 1.22, 0.09, 0.03); for (let i = 0; i < 9; i++) BXr(A, C.bronzeD, 0, 0, a, -0.5 + i * 0.125, 1.82, 0.13, 0.05, 0.05, 0.04); return merge(b); }

function structParts(h) {
  const t = h.t, punic = h.style === 'punic', R = mulberry32(((h.q * 73856093) ^ (h.r * 19349663)) >>> 0);
  const rv = (a, b) => a + (b - a) * R();
  if (t === 'town') return gparts(A => {
    // three blocks along two lanes; the capital adds a temple or stoa on its agora
    const lanes = [[-1.2, -1.0, 0.0], [1.25, -0.95, 0.0], [0.05, 1.25, Math.PI]];
    if (punic) { lanes.forEach(([x, z, r], i) => punicHouse(A, x, z, 0.9 + rv(-0.05, 0.08), r + rv(-0.08, 0.08), R, i === 0 && h.cap ? 3 : 2)); }
    else lanes.forEach(([x, z, r]) => greekHouse(A, x, z, 0.82 + rv(-0.04, 0.06), r + rv(-0.08, 0.08), R));
    BXr(A, AC.ash, 0, 0, 0, 0, 0.012, 0.15, 4.4, 0.02, 0.5); BXr(A, AC.ash, 0, 0, 0, -0.05, 0.013, 0, 0.5, 0.02, 3.8);
    if (h.cap) { if (punic) { tower(A, 1.55, 1.25, 0.95, 2.9, true); } else stoa(A, 1.4, 1.45, 0.62, Math.PI); }
    for (let i = 0; i < 4; i++) amphora(A, -0.35 + i * 0.13, 0.42 + (i % 2) * 0.1, 0.55, i % 2 ? C.terraD : C.terra);
    if (h.cap || R() < 0.3) bannerP(A, -0.3, -0.25, 2.9);
  });
  if (t === 'fort') return gparts(A => {
    // phrourion: tower keep inside a ring wall, a barrack and a cistern
    tower(A, 0, -1.1, 1.35, 3.6, punic);
    const sd = AC.ash; for (let k = 0; k < 6; k++) { const a0 = k / 6 * TAU + 0.26, a1 = (k + 1) / 6 * TAU + 0.26; if (k === 1) continue; const x0 = Math.sin(a0) * 2.05, z0 = Math.cos(a0) * 2.05, x1 = Math.sin(a1) * 2.05, z1 = Math.cos(a1) * 2.05, L = Math.hypot(x1 - x0, z1 - z0), a = Math.atan2(x1 - x0, z1 - z0); BXr(A, sd, (x0 + x1) / 2, (z0 + z1) / 2, a, 0, 0.6, 0, 0.32, 1.2, L + 0.1); for (let i = 0; i < 4; i++) BXr(A, sd, (x0 + x1) / 2, (z0 + z1) / 2, a, 0, 1.32, -L / 2 + (i + 0.5) * L / 4, 0.34, 0.24, L / 8); }
    BXr(A, AC.lime, 1.0, 0.5, 0.4, 0, 0.45, 0, 1.3, 0.9, 0.7); roofG(A, 1.0, 0.5, 0.4, 0.9, 0.7, 1.3, 0.28);
    A(0, cyl(0.28, 0.3, 12), AC.ash, [-0.9, 0.12, 0.7], [0, 0, 0], [1, 0.24, 1]); bannerP(A, 0, -1.1, 5.3);
  });
  if (t === 'camp') return gparts(A => {
    // Macedonian marching camp: linen ridge tents, the officers' pavilion, sarissa racks, fire and ditch-and-stake line
    const tent = (x, z, ry, s) => { A(0, GEO.prism, AC.linen, [x, 0, z], [0, ry, 0], [1.6 * s, 0.95 * s, 1.25 * s]); BXr(A, AC.hide, x, z, ry, 0.8 * s + 0.01, 0.3 * s, 0, 0.02, 0.6 * s, 0.5 * s); BXr(A, C.woodD, x, z, ry, 0, 0.98 * s, 0, 1.7 * s, 0.04, 0.04); for (const sx of [-1, 1]) BXr(A, C.woodD, x, z, ry, sx * 0.82 * s, 0.5 * s, 0, 0.04, 1.0 * s, 0.04); for (const sz of [-1, 1]) for (const sx of [-1, 1]) BXr(A, AC.rope, x, z, ry, sx * 0.95 * s, 0.25 * s, sz * 0.85 * s, 0.015, 0.6 * s, 0.015, 0, sz * 0.9); };
    // pavilion
    BXr(A, AC.linen, -0.1, -1.25, 0, 0, 0.55, 0, 1.9, 1.1, 1.3); A(0, GEO.prism, AC.linen, [-0.1, 1.1, -1.25], [0, 0, 0], [2.0, 0.55, 1.4]); BXr(A, AC.linen, -0.1, -1.25, 0, 0, 1.07, 0, 2.02, 0.12, 1.42, 1);
    BXr(A, AC.dark, -0.1, -1.25, 0, 0, 0.45, 0.66, 0.5, 0.8, 0.02); for (const sx of [-1, 1]) BXr(A, C.woodD, -0.1, -1.25, 0, sx * 0.4, 0.62, 1.05, 0.05, 1.24, 0.05); BXr(A, AC.linen, -0.1, -1.25, 0, 0, 1.2, 0.9, 0.95, 0.03, 0.55, 1, -0.25);
    tent(1.55, 0.55, 0.5, 0.75); tent(-1.6, 0.6, -0.5, 0.75); tent(0.35, 1.65, 1.57, 0.7);
    // fire, logs, sarissa rack, shields, palisade
    A(0, cyl(0.26, 0.3, 9), AC.ashD, [0.0, 0.05, 0.35], [0, 0, 0], [1, 0.1, 1]); for (let i = 0; i < 4; i++) A(0, cyl(0.04, 0.05, 5), C.woodD, [Math.cos(i * 1.6) * 0.1, 0.12, 0.35 + Math.sin(i * 1.6) * 0.1], [Math.PI / 2 - 0.4, i * 1.6, 0], [1, 0.5, 1]); A(0, GEO.cone, 0xe0782a, [0, 0.22, 0.35], [0, 0, 0], [0.12, 0.3, 0.12]);
    for (let i = 0; i < 6; i++) A(0, cyl(0.012, 0.016, 4), C.wood, [-1.75 + i * 0.07, 1.5, -0.6], [0.18, 0, 0], [1, 3.0, 1]); BXr(A, C.woodD, -1.6, -0.6, 0, 0, 0.95, 0.2, 0.6, 0.05, 0.05);
    for (let i = 0; i < 3; i++) { A(1, cyl(0.22, 0.22, 12), WT, [0.95 + i * 0.12, 0.24, -0.25 - i * 0.05], [Math.PI / 2 - 0.25, 0, 0], [1, 0.04, 1]); A(0, cyl(0.235, 0.235, 12), C.bronze, [0.95 + i * 0.12, 0.24, -0.26 - i * 0.05], [Math.PI / 2 - 0.25, 0, 0], [1, 0.025, 1]); }
    for (let i = 0; i < 26; i++) { const a = i / 26 * TAU; if (Math.abs(Math.sin(a) - 1) < 0.08) continue; A(0, cyl(0.03, 0.05, 4), C.woodD, [Math.cos(a) * 2.25, 0.3, Math.sin(a) * 2.25], [Math.cos(a) * 0.35, 0, -Math.sin(a) * 0.35], [1, 0.7, 1]); }
    bannerP(A, 0.9, -1.5, 3.4);
  });
  if (t === 'temple') return gparts(A => { doricTemple(A, 0, -0.15, 0.82, 0.0); bannerP(A, -1.9, 1.75, 2.6, 'flag'); });
  if (t === 'ruin') return gparts(A => {
    // a burned shrine: stylobate, standing and fallen column drums, a toppled architrave, rubble
    for (let i = 0; i < 2; i++) BXr(A, AC.ashD, 0, -0.4, 0.1, 0, 0.08 + i * 0.14, 0, 3.6 - i * 0.25, 0.14, 2.0 - i * 0.2);
    for (let i = 0; i < 5; i++) { const hh = [1.4, 0.6, 1.0, 0.35, 1.25][i]; doricCol(A, -1.4 + i * 0.7, -1.15, hh, 0.12, AC.ash, 0.28); }
    for (let i = 0; i < 4; i++) A(0, cyl(0.12, 0.12, 14), AC.ash, [-0.8 + i * 0.36 + rv(-0.05, 0.05), 0.12, 0.85 + rv(-0.1, 0.1)], [Math.PI / 2, rv(-0.3, 0.3), 0], [1, 0.32, 1]);
    BXr(A, AC.ash, 0.9, 0.55, 0.7, 0, 0.15, 0, 1.6, 0.26, 0.3, 0, 0.05); BXr(A, AC.dblue, 0.9, 0.55, 0.7, 0.3, 0.15, 0.16, 0.1, 0.24, 0.02);
    for (let i = 0; i < 14; i++) A(0, GEO.dode, R() < 0.5 ? 0xb5ab98 : 0x9e957f, [rv(-2, 2), 0.08, rv(-1.8, 1.8)], [rv(0, 3), rv(0, 3), 0], [rv(0.12, 0.3), rv(0.08, 0.2), rv(0.12, 0.3)]);
    for (let i = 0; i < 3; i++) A(0, GEO.box, 0x2c241e, [rv(-1, 1), 0.02, rv(-0.6, 0.6)], [0, rv(0, 3), 0], [rv(0.5, 1.0), 0.03, rv(0.3, 0.7)]);
  });
  if (t === 'wall' || t === 'gate') return gparts(A => {
    const ga = wallAxis(h);
    for (const n of neighbors(h)) if (n.t === 'wall' || n.t === 'gate') { const dx = n.x - h.x, dz = n.z - h.z, L = Math.hypot(dx, dz); curtain(A, dx * 0.5 + dx / L * 0.25, dz * 0.5 + dz / L * 0.25, L * 0.5 - 0.5, punic); }
    if (t === 'gate') { for (const sg of [-1, 1]) { const [x, z] = rot2(0, sg * 1.25, ga); tower(A, x, z, 1.05, 3.4, punic, ga); } BXr(A, AC.ash, 0, 0, ga, 0, 2.55, 0, 1.15, 0.9, 1.5); BXr(A, AC.marble, 0, 0, ga, 0, 2.08, 0, 1.2, 0.12, 1.55); BXr(A, punic ? AC.stucco : AC.ash, 0, 0, ga, 0, 3.1, 0, 1.2, 0.2, 1.5); bannerP(A, 0.3, 1.25 + 0.3, 4.6); }
    else { tower(A, 0, 0, 1.4, 3.3, punic, ga); if (((h.q * 7 + h.r * 3) % 3 + 3) % 3 === 0) bannerP(A, 0.35, 0.35, 4.4); }
  });
  return null;
}

// ---- building surface shader: masonry courses, roof tiles, plaster weathering, wood grain, with bump ----
function bldSurfPatch(mat) {
  const prev = mat.onBeforeCompile;
  mat.onBeforeCompile = (sh, r) => {
    prev(sh, r);
    sh.vertexShader = 'attribute float aMat; varying float vSurf; varying vec3 vWN;\n' + sh.vertexShader.replace('#include <beginnormal_vertex>', '#include <beginnormal_vertex>\n vSurf = aMat; vWN = normalize(mat3(modelMatrix) * objectNormal);');
    sh.fragmentShader = 'varying float vSurf; varying vec3 vWN;\n' + sh.fragmentShader
      .replace('void main() {', 'void main() { vec3 bumpW = vec3(0.0); float sf = floor(vSurf + 0.5);')
      .replace('#include <alphamap_fragment>', `#include <alphamap_fragment>
      { vec3 Nw = normalize(vWN); vec2 hn = normalize(Nw.xz + vec2(1e-5, 0.0)); vec3 T = vec3(-hn.y, 0.0, hn.x); float uu = dot(vWP.xz, vec2(-hn.y, hn.x)); float pat = 1.0;
        if (sf == 2.0) {
          if (abs(Nw.y) > 0.75) { vec2 g = vWP.xz / vec2(0.56, 0.43); vec2 f = fract(g); float m = smoothstep(0.0, 0.06, f.x) * smoothstep(1.0, 0.94, f.x) * smoothstep(0.0, 0.07, f.y) * smoothstep(1.0, 0.93, f.y); pat = mix(0.74, 1.0, m) * (0.92 + 0.14 * h21(floor(g))); }
          else { float row = floor(vWP.y / 0.29); float u = uu / 0.62 + h21(vec2(row, 3.1)); vec2 f = vec2(fract(u), fract(vWP.y / 0.29)); float id = h21(vec2(floor(u), row));
            float ex = smoothstep(0.0, 0.06, f.x) * smoothstep(1.0, 0.94, f.x), ey = smoothstep(0.0, 0.09, f.y) * smoothstep(1.0, 0.9, f.y);
            pat = mix(0.58, 1.0, ex * ey) * mix(0.9, 1.04, f.y) * (0.86 + 0.22 * id) * (0.94 + 0.12 * vn(vWP.xz * 9.0 + vWP.y * 7.0));
            bumpW = (T * ((1.0 - smoothstep(1.0, 0.93, f.x)) - (1.0 - smoothstep(0.0, 0.07, f.x))) + vec3(0.0, 1.0, 0.0) * ((1.0 - smoothstep(1.0, 0.9, f.y)) - (1.0 - smoothstep(0.0, 0.1, f.y)))) * 0.45; } }
        else if (sf == 3.0) { float st = vn(vec2(uu * 7.0, vWP.y * 0.9)) * 0.6 + vn(vWP.xz * 3.0 + vWP.y * 2.0) * 0.4; pat = mix(0.84, 1.04, st) * mix(0.78, 1.0, smoothstep(0.0, 0.5, vLH)); }
        else if (sf == 4.0) { float v = dot(vWP.xz, hn) + vWP.y * 0.4; float fu = fract(uu / 0.17), fv = fract(v / 0.13); float prof = sin(fu * 6.2832); pat = mix(0.76, 1.08, smoothstep(-0.6, 0.8, prof)) * mix(0.84, 1.03, smoothstep(0.0, 0.25, fv)) * (0.88 + 0.18 * h21(floor(vec2(uu / 0.17, v / 0.13)))); bumpW = T * cos(fu * 6.2832) * 0.55 - Nw * 0.0; }
        else if (sf == 5.0) { float pl = fract(vWP.y / 0.16 + uu * 0.02); pat = mix(0.76, 1.0, smoothstep(0.0, 0.1, pl)) * (0.84 + 0.22 * vn(vec2(uu * 1.4, vWP.y * 38.0 + vWP.x))); }
        else if (sf == 6.0) { pat = 0.93 + 0.1 * vn(vWP.xz * 11.0 + vWP.y * 11.0) - 0.06 * (1.0 - smoothstep(0.0, 0.4, vLH)); }
        else if (sf == 7.0) { pat = 0.78 + 0.36 * vn(vWP.xz * 4.0 + vWP.y * 5.0); }
        else if (sf == 8.0) { pat = 0.9 + 0.12 * vn(vWP.xz * 13.0); }
        diffuseColor.rgb *= pat; }`)
      .replace('#include <metalnessmap_fragment>', `#include <metalnessmap_fragment>
      if (sf == 1.0) { metalnessFactor = 0.8; roughnessFactor = 0.38; } else if (sf == 3.0 || sf == 6.0) roughnessFactor = 0.95; else if (sf == 4.0) roughnessFactor = 0.72;`)
      .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\n normal = normalize(normal + (viewMatrix * vec4(bumpW, 0.0)).xyz);');
  };
  return mat;
}

// the sanctuary of Aphrodite Erycina on the summit: temenos wall, Doric temple, priests' houses, the dove-cotes
function eryxSanctuary(A) {
  const R = mulberry32(77);
  for (let k = 0; k < 16; k++) { const a0 = k / 16 * TAU, a1 = (k + 1) / 16 * TAU; if (k === 4) continue; const x0 = Math.cos(a0) * 5.0, z0 = Math.sin(a0) * 5.0, x1 = Math.cos(a1) * 5.0, z1 = Math.sin(a1) * 5.0, L = Math.hypot(x1 - x0, z1 - z0), a = Math.atan2(x1 - x0, z1 - z0); BXr(A, AC.ash, (x0 + x1) / 2, (z0 + z1) / 2, a, 0, 0.9, 0, 0.6, 1.8, L + 0.12); BXr(A, AC.ashD, (x0 + x1) / 2, (z0 + z1) / 2, a, 0, 0.18, 0, 0.8, 0.36, L + 0.12); }
  for (const sg of [-1, 1]) { const x = Math.cos(4.5 / 16 * TAU) * 5.0 + sg * 0.9 * Math.sin(4.5 / 16 * TAU), z = Math.sin(4.5 / 16 * TAU) * 5.0 - sg * 0.9 * Math.cos(4.5 / 16 * TAU); doricCol(A, x, z, 2.3, 0.2, AC.marble, 0); }
  doricTemple(A, 0, -1.0, 1.45, 0);
  for (const [x, z, r] of [[-3.3, 2.2, 0.9], [-0.8, 3.3, 0.0], [3.1, 2.4, -0.7]]) greekHouse(A, x, z, 1.25, r, R);
  for (const [x, z] of [[3.6, -2.4], [-3.7, -2.2]]) { A(0, cyl(0.45, 0.5, 12), AC.lime, [x, 0.9, z], [0, 0, 0], [1, 1.8, 1]); A(0, GEO.cone, AC.tile, [x, 2.1, z], [0, 0, 0], [0.62, 0.6, 0.62]); for (let i = 0; i < 8; i++) A(0, GEO.box, AC.dark, [x + Math.cos(i * 0.785) * 0.47, 1.35 + (i % 2) * 0.3, z + Math.sin(i * 0.785) * 0.47], [0, -i * 0.785, 0], [0.03, 0.1, 0.1]); }
  bannerP(A, 2.0, 3.9, 6, 'flag');
}
