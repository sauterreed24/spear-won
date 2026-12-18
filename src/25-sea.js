// ===== the sea war: quinqueremes and triremes off the coast, hearth smoke over the towns =====
// Hulls follow the Punic wrecks of Marsala (Lilybaeum): tarred black, a bronze ram, painted eyes, a curling stern ornament (aphlaston),
// three banks of oars through an outrigger, a mast stepped amidships with the sail brailed up to the yard.
const FLEET = { ships: [], smoke: [] };
function shipGeo(fac, sailSet, rowing, R) {
  const b = [], A = (team, ...a) => b.push(team ? tint(P(...a), FAC[fac] ? FAC[fac].col : 0xaaaaaa) : P(...a));
  const hull = fac === 'car' ? 0x2b231d : 0x5b3d28, band = fac === 'car' ? 0x8c2f1e : 0x2f4f7a, L = 14;
  A(0, GEO.sph, hull, [0, 0.2, 0], [0, 0, 0], [1.35, 1.2, L / 2]); for (const s of [-1, 1]) A(0, GEO.box, hull, [s * 1.12, 0.62, 0], [0, 0, s * 0.18], [0.12, 0.9, L * 0.74]);
  A(0, GEO.box, band, [0, 0.72, 0.2], [0, 0, 0], [2.62, 0.16, L * 0.8]);
  A(0, GEO.box, C.wood, [0, 1.02, 0], [0, 0, 0], [2.1, 0.1, L * 0.86]);
  for (const s of [-1, 1]) { A(0, GEO.box, 0x3d2c20, [s * 1.4, 0.95, 0], [0, 0, 0], [0.42, 0.22, L * 0.7]); A(0, GEO.box, C.woodD, [s * 1.0, 1.25, 0], [0, 0, 0], [0.06, 0.32, L * 0.78]); }
  // ram, stem post, eyes, stern ornament
  A(0, GEO.cone, C.bronze, [0, 0.12, L / 2 + 0.55], [Math.PI / 2, 0, 0], [0.26, 1.3, 0.22]); for (const y of [0.0, 0.22]) A(0, GEO.box, C.bronze, [0, y, L / 2 + 0.2], [0, 0, 0], [0.5, 0.05, 0.5]);
  A(0, cyl(0.1, 0.16, 6), hull, [0, 1.35, L / 2 - 0.15], [0.35, 0, 0], [1, 1.3, 1]);
  for (const s of [-1, 1]) { A(0, cyl(0.24, 0.24, 12), 0xeee6d6, [s * 1.0, 0.75, L / 2 - 1.0], [0, 0, Math.PI / 2], [1, 0.04, 1]); A(0, cyl(0.12, 0.12, 10), 0x15110e, [s * 1.03, 0.75, L / 2 - 0.95], [0, 0, Math.PI / 2], [1, 0.04, 1]); }
  for (let i = 0; i < 6; i++) { const a = -0.3 + i * 0.22; A(0, cyl(0.03, 0.06, 5), hull, [0, 1.6 + Math.cos(a) * 0.6, -L / 2 - 0.1 - Math.sin(a) * 0.5], [-0.8 + i * 0.32, 0, 0], [1, 1.6, 1]); }
  A(0, GEO.box, C.wood, [0, 1.45, -L / 2 + 1.6], [0, 0, 0], [1.4, 0.7, 1.6]); A(0, GEO.box, AC.tileD, [0, 1.85, -L / 2 + 1.6], [0, 0, 0], [1.5, 0.08, 1.7]);
  for (const s of [-1, 1]) for (let k = 0; k < 2; k++) A(0, GEO.box, C.woodD, [s * 0.55, 0.7, -L / 2 + 0.6 + k * 0.3], [0.5, 0, 0], [0.12, 1.4, 0.06]);
  // oars: three banks; dipped when rowing, raised and shipped at anchor
  if (rowing) for (const s of [-1, 1]) for (let bank = 0; bank < 3; bank++) for (let i = 0; i < 16; i++) {
    const z = -L * 0.32 + i * L * 0.64 / 15 + bank * 0.12, y = 0.55 + bank * 0.18, len = 3.2 + bank * 0.5;
    const tilt = rowing ? -0.45 - bank * 0.06 : 0.75, sw = rowing ? Math.sin(i * 0.4) * 0.05 : 0;
    A(0, cyl(0.025, 0.025, 4), C.wood, [s * (1.5 + Math.cos(tilt) * len / 2), y + Math.sin(tilt) * len / 2, z + sw], [0, 0, -s * (Math.PI / 2 - tilt)], [1, len, 1]);
  }
  // shields on the rails
  for (const s of [-1, 1]) for (let i = 0; i < 9; i++) A(1, cyl(0.26, 0.26, 10), WT, [s * 1.07, 1.32, -L * 0.3 + i * L * 0.6 / 8], [0, 0, Math.PI / 2], [1, 0.04, 1]);
  // mast, yard and sail
  A(0, cyl(0.08, 0.12, 6), C.woodD, [0, 4.2, 0.6], [0, 0, 0], [1, 6.4, 1]); A(0, cyl(0.06, 0.06, 5), C.woodD, [0, 6.9, 0.6], [0, 0, Math.PI / 2], [1, 7.2, 1]);
  if (sailSet) { A(0, GEO.box, AC.linen, [0, 5.0, 0.75], [0.08, 0, 0], [6.8, 3.8, 0.06]); for (const y of [4.0, 5.9]) A(1, GEO.box, WT, [0, y, 0.78], [0.08, 0, 0], [6.85, 0.36, 0.07]); }
  else A(0, cyl(0.18, 0.18, 7), AC.linen, [0, 6.7, 0.65], [0, 0, Math.PI / 2], [1, 6.8, 1]);
  A(0, cyl(0.03, 0.03, 4), C.woodD, [0, 4.0, L * 0.3], [0.62, 0, 0], [1, 6.4, 1]);
  if (fac === 'car') A(0, GEO.cone, C.gold, [0, 7.4, 0.6], [0, 0, 0], [0.12, 0.3, 0.12]);
  return merge(b);
}
function buildFleet() {
  FLEET.ships.length = 0; const G = geoOf(); if (!G.sea || !G.sea.length) return; const sy = G.seaY || 0;
  const fac = { lily: 'car', war: 'car', beach: 'mac', title: 'mac', hermaeum: 'mac', tunis: 'car', carthage: CAMP && CAMP.flags.fleetKept ? 'mac' : 'car' }[MAP.geo] || 'car';
  const n = { lily: 8, beach: 7, title: 4, war: 4, hermaeum: 11, carthage: 9, tunis: 2 }[MAP.geo] || 3, R = mulberry32(4242), cand = [];
  for (let r = 0; r < 34; r++) for (let a = 0; a < 48; a++) {
    const ang = a / 48 * TAU, rad = 22 + r * 6, x = MCX + Math.cos(ang) * (rad + (BOUNDS.x1 - BOUNDS.x0) / 2), z = MCZ + Math.sin(ang) * (rad + (BOUNDS.z1 - BOUNDS.z0) / 2);
    if (x > BOUNDS.x0 - 6 && x < BOUNDS.x1 + 6 && z > BOUNDS.z0 - 6 && z < BOUNDS.z1 + 6) continue;
    if (rawH(x, z) < sy - 3 && rawH(x + 8, z) < sy - 2 && rawH(x - 8, z) < sy - 2 && rawH(x, z + 8) < sy - 2 && rawH(x, z - 8) < sy - 2) cand.push([x, z, rad]);
  }
  cand.sort((p, q) => p[2] - q[2] + (R() - 0.5) * 30);
  const got = []; for (const c of cand) { if (got.length >= n) break; if (got.every(g => Math.hypot(g[0] - c[0], g[1] - c[1]) > 20)) got.push(c); }
  got.forEach(([x, z], i) => {
    // head along the coast, which runs across the slope of the sea floor
    const gx = rawH(x + 4, z) - rawH(x - 4, z), gz = rawH(x, z + 4) - rawH(x, z - 4); let hd = Math.atan2(gx, gz) + Math.PI / 2 + (R() - 0.5) * 0.9; if (R() < 0.5) hd += Math.PI;
    const f = i < n - 2 || fac === 'mac' ? fac : (fac === 'car' ? 'mac' : 'car'), rowing = R() < 0.45, sail = !rowing && R() < 0.5;
    const m = new THREE.Mesh(shipGeo(f, sail, rowing, R), MAT.bld); m.castShadow = true; m.receiveShadow = true; m.position.set(x, sy + 0.25, z); m.rotation.y = hd; m.scale.setScalar(0.9 + R() * 0.25);
    WORLD.add(m); FLEET.ships.push({ m, ph: R() * 10, y: sy + 0.25, hd, sp: rowing ? 0.6 + R() * 0.4 : sail ? 0.9 : 0 });
  });
  // hearth smoke: a few households in every town have a fire going
  FLEET.smoke.length = 0;
  for (const h of MAP.hex) if (h.t === 'town' && R() < 0.75) { const k = 1 + (R() < 0.4 ? 1 : 0); for (let j = 0; j < k; j++) FLEET.smoke.push({ x: h.x + (R() - 0.5) * 3, y: H(h.x, h.z) + (h.style === 'punic' ? 2.6 : 1.6), z: h.z + (R() - 0.5) * 3, t: R() }); }
  for (const h of MAP.hex) if (h.t === 'camp') FLEET.smoke.push({ x: h.x, y: H(h.x, h.z) + 0.4, z: h.z + 0.35, t: 0 });
}
function updFleet(dt, t) {
  for (const s of FLEET.ships) {
    s.m.position.y = s.y + Math.sin(t * 0.7 + s.ph) * 0.09; s.m.rotation.z = Math.sin(t * 0.55 + s.ph) * 0.025; s.m.rotation.x = Math.sin(t * 0.43 + s.ph * 2) * 0.012;
  }
  if (!PS.n || NORENDER) return;
  // drifting pollen by day, fireflies by night, near where the camera looks
  FLEET.mt = (FLEET.mt || 0) - dt; if (FLEET.mt <= 0 && PS.a) { FLEET.mt = 0.07; const night = (CUR_TOD.lit || 1) < 0.55, a = Math.random() * TAU, d = Math.random() * 20, x = CAM.tx + Math.cos(a) * d, z = CAM.tz + Math.sin(a) * d, y = H(x, z) + rr(0.4, night ? 2.5 : 4.5); if (y > 0.2) PS.a.emit(x, y, z, rr(-0.25, 0.35), rr(-0.05, 0.12), rr(-0.2, 0.2), rr(4, 7), night ? 0.16 : 0.09, night ? 0.05 : 0.07, night ? 0xc8ff6a : 0xfff2c8, night ? 0.9 : 0.35, 0); }
  for (const s of FLEET.smoke) { s.t -= dt; if (s.t <= 0) { s.t = 0.35 + Math.random() * 0.3; PS.n.emit(s.x, s.y, s.z, 0.12 + rr(-0.05, 0.05), rr(0.45, 0.7), rr(-0.05, 0.08), rr(5, 7), 0.35, rr(2.4, 3.4), 0x8f8a84, 0.2, -0.02); } }
}
