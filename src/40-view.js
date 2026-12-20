// ===== view: soldiers, animation, projectiles, camera =====
const FR = {}; const _dm = new THREE.Object3D(), _col = new THREE.Color(), _col2 = new THREE.Color(), _v3 = new THREE.Vector3(), _q3 = new THREE.Quaternion(), _fz = new THREE.Vector3(0, 0, 1);
let RING, PROJR = {}, SPEED = 1, FXL;
let BLOB;
function initView() {
  for (const k in FIGM) {
    if (!FIGM[k].b) continue; const cap = /^(phalangite|asthetairoi|hypaspist|libyan|sacred|hoplite|militia|hastatus|princeps|triarius|iberian|celt|std|stdCar|agrianian|archer|slinger|elymian|velite|campanian)$/.test(k) ? 260 : k === 'crew' ? 48 : 96;
    const mk4 = () => { const a = new THREE.InstancedBufferAttribute(new Float32Array(cap * 4), 4); a.setUsage(THREE.DynamicDrawUsage); return a; };
    const aA = mk4(), aB = mk4(), aC = mk4();
    const mk = geo => { geo.setAttribute('aA', aA); geo.setAttribute('aB', aB); geo.setAttribute('aC', aC); const m = new THREE.InstancedMesh(geo, MAT.fig, cap); m.customDepthMaterial = MAT.figDepth; for (let i = 0; i < cap; i++) m.setColorAt(i, _col.setRGB(1, 1, 1)); m.castShadow = true; m.receiveShadow = true; m.frustumCulled = false; m.count = 0; m.visible = false; scene.add(m); return m; };
    FR[k] = { b: mk(FIGM[k].b), t: mk(FIGM[k].t), aA, aB, aC, cap, n: 0 };
  }
  RING = new THREE.InstancedMesh(FIGM.ring, new THREE.MeshBasicMaterial({ transparent: true, opacity: 0.9, depthWrite: false }), 120);
  for (let i = 0; i < 120; i++) RING.setColorAt(i, _col.setRGB(1, 1, 1)); RING.frustumCulled = false; RING.renderOrder = 3; RING.count = 0; scene.add(RING);
  // soft contact shadows under every figure
  const bc = document.createElement('canvas'); bc.width = bc.height = 64; const bx = bc.getContext('2d'), gr = bx.createRadialGradient(32, 32, 2, 32, 32, 31); gr.addColorStop(0, 'rgba(0,0,0,0.55)'); gr.addColorStop(0.6, 'rgba(0,0,0,0.22)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); bx.fillStyle = gr; bx.fillRect(0, 0, 64, 64);
  const bg = new THREE.PlaneGeometry(1, 1); bg.rotateX(-Math.PI / 2);
  BLOB = new THREE.InstancedMesh(bg, new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(bc), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }), 1400); BLOB.frustumCulled = false; BLOB.renderOrder = 1; BLOB.count = 0; scene.add(BLOB);
  for (const k in FIGM.proj) { const m = new THREE.InstancedMesh(FIGM.proj[k], MAT.bld, 260); m.frustumCulled = false; m.count = 0; for (let i = 0; i < 260; i++) m.setColorAt(i, _col.setRGB(1, 1, 1)); scene.add(m); PROJR[k] = m; }
  PS.n = new PSys(false); PS.a = new PSys(true); FXL = $('fx');
}
// ---- formations: drilled blocks for heavy foot, loose screens for skirmishers, a wedge for the Companions ----
function grid(cols, rows, dx, dz, jitter = 0.06) { const o = []; for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) o.push([(c - (cols - 1) / 2) * dx + rr(-jitter, jitter), ((rows - 1) / 2 - r) * dz + rr(-jitter, jitter), r]); return o; }
function loose(n, rad) { const o = []; for (let i = 0; i < n; i++) { const a = i * 2.399 + rr(-0.3, 0.3), d = Math.sqrt((i + 0.6) / n) * rad; o.push([Math.cos(a) * d, Math.sin(a) * d * 0.85, Math.floor(i / 4)]); } return o; }
function formation(u) {
  const c = u.cls, k = u.m;
  if (u.hero && !u.mounted) return { pts: [[0, 0.55, 0], [-0.95, -0.35, 1], [0.95, -0.35, 1], [0, -1.15, 2]], std: 3 };
  if (u.hero) return { pts: [[0, 0.7, 0], [-1.25, -1.2, 1], [1.25, -1.2, 1]] };
  if (u.boss && c !== 'ele' && c !== 'chariot' && !u.mounted) return { pts: [[0, 0.7, 0], ...grid(3, 2, 0.95, 0.9).map(([x, z, r]) => [x, z - 0.6, r + 1])] };
  if (c === 'pike') return { pts: grid(4, 4, 0.84, 0.78), std: 13 };
  if (c === 'heavy' || c === 'spear') return { pts: grid(4, 3, 0.9, 0.85), std: 9 };
  if (c === 'skirm' || c === 'missile') return { pts: (u.m === 'archer' ? grid(4, 2, 1.0, 1.1, 0.12) : loose(8, 1.85)) };
  if (c === 'cav') return { pts: u.m === 'companion' || u.m === 'royalile' ? [[0, 1.5, 0], [-1.05, -0.2, 1], [1.05, -0.2, 1], [0, -1.6, 2]] : [[-0.6, 0.9, 0], [0.75, 0.6, 0], [-0.7, -1.1, 1], [0.8, -1.3, 1]] };
  if (c === 'lcav') return { pts: [[-0.4, 1.3, 0], [1.1, 0.5, 0], [-1.3, 0.1, 0], [0.4, -1.0, 1], [-0.9, -1.6, 1]] };
  if (c === 'ele') return { pts: u.boss ? [[0, 0, 0]] : [[0, 0, 0]] };
  if (c === 'chariot') return { pts: [[-0.75, 0.2, 0], [0.75, -0.2, 0]].slice(0, u.boss ? 1 : 2) };
  if (c === 'siege') return { pts: [[0, 0.2, 0]], crew: [[-1.2, -0.6], [1.15, -0.4]] };
  return { pts: loose(6, 1.6) };
}
function makeFigs(u) {
  const F = formation(u); u.figs = []; u.fscale = (u.mounted ? 0.86 : u.cls === 'ele' ? 0.82 : u.cls === 'chariot' ? 0.82 : 0.86);
  F.pts.forEach(([ox, oz, rank], i) => {
    const std = F.std === i && !u.boss, m = std ? (u.fac === 'car' || u.side === 'B' && u.fac !== 'rom' ? 'stdCar' : 'std') : u.m;
    u.figs.push({ m, ox, oz, x: u.vx + ox, z: u.vz + oz, rot: u.vrot, alive: true, dead: 0, ph: rr(0, TAU), wk: 0, at: 0, atOn: false, ty: FIGM[m] ? FIGM[m].ty : u.a, hit: 0, cheer: 0, delay: 0, br: rr(0.92, 1.04), lead: i === 0 && (u.boss || u.hero), rank: rank / 3, seed: Math.random(), var: (u.hero || u.boss) && i === 0 ? -0.5 : Math.random(), lvl: 0, guard: 0, gait: 0, lean: 0, dustT: rr(0, 0.3), fallDir: 1, std });
  });
  if (F.crew) for (const [ox, oz] of F.crew) u.figs.push({ m: 'crew', ox, oz, x: u.vx + ox, z: u.vz + oz, rot: u.vrot, alive: true, dead: 0, ph: rr(0, TAU), wk: 0, at: 0, atOn: false, ty: 6, hit: 0, cheer: 0, delay: 0, br: 1, crew: true, rank: 0, seed: Math.random(), var: Math.random(), lvl: 0, guard: 0, gait: 0, lean: 0, dustT: 0, fallDir: 1 });
  u.N = u.figs.filter(f => !f.crew).length;
}
function aliveFigsTarget(u) { if (u.hp <= 0) return 0; return Math.max(1, Math.ceil(u.hp / u.maxhp * u.N - 0.001)); }
function killFigs(u, n) {
  const al = u.figs.filter(f => f.alive && !f.lead && !f.crew && !f.std); if (!al.length) al.push(...u.figs.filter(f => f.alive && !f.lead && !f.crew));
  // the front rank goes down first
  al.sort((a, b) => a.rank - b.rank + rr(-0.4, 0.4));
  for (let i = 0; i < n && al.length; i++) { const f = al.shift(); fell(u, f, 1); CORPSES.push([u, f]); if (Math.random() < 0.75) groundMark(f.x, f.z, FIGM[u.m] && FIGM[u.m].mounted ? rr(0.5, 0.8) : rr(0.28, 0.5), Math.random() < 0.6 ? 0x4e160e : 0x3e3226); }
  if (u.hp <= 0) for (const f of u.figs) if (f.alive) { fell(u, f, 0.65); CORPSES.push([u, f]); }
  while (CORPSES.length > 220) { const [, f] = CORPSES.shift(); f.gone = true; }
}
// how a man goes down: away from the blow that killed him if there was one, some fast and some slow
// (visual randomness only: Math.random, never the battle's seeded dice)
function fell(u, f, kn) {
  const b = u._blow, R = Math.random; f.alive = false; f.dead = 0.001; f.dvar = R(); f.fallSide = (R() - 0.5) * 1.3;
  f.fsp = 0.7 + R() * 0.65 + (b ? b.tier * 0.12 : 0); f.knock = (0.3 + R() * 0.6) * kn * (b ? 0.8 + b.tier * 0.45 : 1);
  if (b) { f.fallDir = (Math.cos(b.ang - f.rot) < 0) === (R() < 0.75) ? -1 : 1; f.blowA = b.ang; } else { f.fallDir = R() < 0.6 ? 1 : -1; f.blowA = null; }
}
const CORPSES = [];
function syncFigs(u) { const want = aliveFigsTarget(u), have = u.figs.filter(f => f.alive && !f.crew).length; if (have > want) killFigs(u, have - want); else if (have < want) { for (const f of u.figs) if (!f.alive && !f.crew && have < want && !f.gone) { f.alive = true; f.dead = 0; f.x = u.vx; f.z = u.vz; } } }
let RN = 0, BN = 0;
function ringAt(x, z, r, hex, y) { if (RN >= 120) return; _dm.position.set(x, (y ?? GY(x, z)) + 0.1, z); _dm.rotation.set(0, 0, 0); _dm.scale.set(r, 1, r); _dm.updateMatrix(); RING.setMatrixAt(RN, _dm.matrix); RING.setColorAt(RN, _col.setHex(hex)); RN++; }
function blobAt(x, z, s, sz) { if (BN >= 1400) return; _dm.position.set(x, GY(x, z) + 0.04, z); _dm.rotation.set(0, 0, 0); _dm.scale.set(s, 1, sz || s); _dm.updateMatrix(); BLOB.setMatrixAt(BN++, _dm.matrix); }
function engaged(u) { const t = U_TIME.value; if (u._et !== undefined && Math.abs(t - u._et) < 0.2) return u._ev; u._et = t; u._ev = engagedNow(u); return u._ev; }
function engagedNow(u) { const h = hexOf(u); if (!h) return 0; for (const n of neighbors(h)) { const o = unitAt(n); if (o && o.side !== u.side && alive(o)) return 1; } return 0; }
const _fru = new THREE.Frustum(), _fpm = new THREE.Matrix4(), _fbs = new THREE.Sphere();
function renderFigs(dt) {
  for (const k in FR) FR[k].n = 0; RN = 0; BN = 0; const sdt = dt * SPEED;
  camera.updateMatrixWorld(); _fpm.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse); _fru.setFromProjectionMatrix(_fpm);
  for (const u of GS.units) {
    if (!u.figs) continue;
    // companies off screen still move and animate, but are not drawn (a margin keeps their shadows)
    _fbs.center.set(u.vx, (u.hy || 0) + 1.5, u.vz); _fbs.radius = u.cls === "ele" || u.mounted ? 11 : 9; const onScr = _fru.intersectsSphere(_fbs);
    const c = Math.cos(u.vrot), s = Math.sin(u.vrot), lx = u.lunge || 0, ldx = Math.sin(u.lungeA || 0) * lx, ldz = Math.cos(u.lungeA || 0) * lx;
    const dim = u.side === GS.turnSide && u.acted && GS.phase === 'player' ? 0.62 : 1, rout = u.routed ? 0.6 : 1;
    const inMelee = alive(u) && !u.routed && u.d.r[0] === 1 && u.cls !== 'siege' && engaged(u) && GS.battle, fwx = Math.sin(u.vrot), fwz = Math.cos(u.vrot);
    // where two lines touch, the front ranks keep fighting between turns: jabs, parries, sparks
    if (inMelee && Math.random() < dt * 0.7) { const o = neighbors(hexOf(u)).map(unitAt).find(e => e && alive(e) && e.side !== u.side); if (o) { const mx = (u.vx + o.vx) / 2 + rr(-1.2, 1.2), mz = (u.vz + o.vz) / 2 + rr(-1.2, 1.2); fxBurst(mx, GY(mx, mz) + rr(0.9, 1.6), mz, 3, 0xffd890, 'spark'); if (Math.random() < 0.12) sfx(pick(['clash', 'shield']), mx, mz); } }
    if (alive(u) && GS.battle) { const bad = ['pike', 'spear', 'cav', 'ele'].includes(u.cls) && groundScore(u, hexOf(u)) < -0.2; u.dis = lerp(u.dis || 0, bad ? 1 : 0, 1 - Math.exp(-dt * 1.6)); }
    const dis = u.dis || 0;
    const eng = alive(u) ? Math.max(engaged(u), u.braced ? 1 : 0, u.cls === 'pike' && GS.battle && GS.phase !== 'idle' ? 0.35 * (1 - dis) : 0) : 0, big = u.mounted || u.cls === 'ele' || u.cls === 'chariot';
    // a strike in progress: each man's own path through anticipation, contact and recovery (see stkOff)
    const st = u.stk; if (st) { st.t += sdt; if (st.t >= st.D) u.stk = null; }
    const sa = st ? Math.sin(st.ang) : 0, ca = st ? Math.cos(st.ang) : 0, sk = 1 - Math.exp(-sdt * 28), rtd = u.routed && alive(u);
    for (const f of u.figs) {
      if (f.gone) continue; const R = FR[f.m]; if (!R) continue;
      if (f.kbx) { f.kbx *= Math.exp(-dt * 3.2); f.kbz *= Math.exp(-dt * 3.2); if (Math.abs(f.kbx) + Math.abs(f.kbz) < 0.003) f.kbx = f.kbz = 0; }
      const press = inMelee && f.alive && !f.crew ? (f.rank < 0.34 ? 0.75 + Math.sin(U_TIME.value * 1.7 + f.seed * 9) * 0.2 : f.rank < 0.67 ? 0.45 : 0.2) : 0;
      // a routed company comes apart: each man a few steps from his file, looking over his shoulder
      const rs = rtd && !f.crew ? 1.5 : 1, jx = (dis ? Math.sin(f.seed * 37.1) * 0.42 * dis : 0) + (rs > 1 ? Math.sin(f.seed * 91.7) * 0.75 : 0), jz = (dis ? Math.cos(f.seed * 53.7) * 0.38 * dis : 0) + (rs > 1 ? Math.cos(f.seed * 57.3) * 0.7 : 0), ox = f.ox * rs + jx, oz = f.oz * rs + jz;
      const tx = u.vx + ox * c + oz * s + (f.crew ? 0 : ldx) + (f.kbx || 0) + fwx * press, tz = u.vz - ox * s + oz * c + (f.crew ? 0 : ldz) + (f.kbz || 0) + fwz * press;
      // strike offset: drawn on top of the man's place, eased so a new or finished strike never jumps
      let ofx = 0, ofz = 0, osp = 0;
      if (st && f.alive && !f.crew) { stkOff(u, st, f); ofx = sa * SO.f + ca * SO.s; ofz = ca * SO.f - sa * SO.s; }
      else SO.f = SO.s = SO.g = SO.ln = SO.p = SO.yaw = SO.gd = 0, SO.ph = -1;
      if (ofx || ofz || f.sx || f.sz) { const nx = lerp(f.sx || 0, ofx, sk), nz = lerp(f.sz || 0, ofz, sk); osp = sdt > 1e-5 ? Math.hypot(nx - (f.sx || 0), nz - (f.sz || 0)) / sdt : 0; f.vsx = nx - (f.sx || 0); f.vsz = nz - (f.sz || 0); f.sx = nx; f.sz = nz; if (!st && Math.abs(nx) + Math.abs(nz) < 0.002) f.sx = f.sz = 0; }
      let mvAmt = 0; const px = f.x + (f.sx || 0), pz = f.z + (f.sz || 0);
      if (f.alive) {
        const dx = tx - f.x, dz = tz - f.z, d = Math.hypot(dx, dz), sp = (u.mvSpeed || 7) * (1.05 + (f.br - 0.96)) * SPEED;
        const step = Math.min(d, sp * dt * 1.15); if (d > 0.001) { f.x += dx / d * step; f.z += dz / d * step; }
        mvAmt = d > 0.06 || osp > 0.8 ? 1 : 0; f.wk = lerp(f.wk, mvAmt, 1 - Math.exp(-dt * 10)); f.gait = lerp(f.gait, st ? SO.g : mvAmt && (u.mounted && (u.mvSpeed || 7) > 7 || u.charged) ? 1 : 0, 1 - Math.exp(-dt * (st ? 9 : 4)));
        if (SO.ph >= 0) f.ph = SO.ph; else f.ph += dt * (u.mounted ? 8.5 + 3 * f.gait : u.cls === 'ele' ? 4.5 : 7.5 + 3 * f.gait) * (0.3 + f.wk) * SPEED;
        // knocked back, a man gives ground still facing the enemy; riding a wheel, he faces where he rides
        const kb = Math.abs(f.kbx || 0) + Math.abs(f.kbz || 0) > 0.05, rideA = SO.yaw && osp > 2.5;
        const ta = rideA ? Math.atan2(f.vsx, f.vsz) : mvAmt && d > 0.25 && !kb ? Math.atan2(dx, dz) : rs > 1 && d < 0.4 ? u.vrot + Math.PI + (f.seed - 0.5) * 1.8 + Math.sin(U_TIME.value * 0.9 + f.seed * 20) * 0.5 : (u.faceA ?? u.vrot); let da = ta - f.rot; while (da > Math.PI) da -= TAU; while (da < -Math.PI) da += TAU; const tr = (st ? 12 : 6) * dt * SPEED; f.rot += clamp(da, -tr, tr);
        if (f.atOn) { if (f.delay > 0) f.delay -= sdt; else { f.at += sdt / (u.atkDur || 0.6); if (f.at >= 1) { f.at = 0; f.atOn = false; f.sty = 0; } } }
        if (inMelee && !f.crew && f.rank < 0.34 && !f.atOn && !GS.busy) { if (Math.random() < dt * 0.5) { f.atOn = true; f.at = 0; f.delay = 0; f.sty = 0; } else if (Math.random() < dt * 0.4) f.guard = Math.max(f.guard, 0.75); }
        f.hit = Math.max(0, f.hit - sdt * HIT_DECAY[f.hk || 0]); if (!f.hit) f.hk = 0; f.cheer = Math.max(0, f.cheer - dt * 0.8); f.guard = Math.max(SO.gd, f.guard - sdt * 0.9);
        f.lvl = lerp(f.lvl, f.crew ? 0 : Math.max(eng, f.atOn || (st && st.k === 'pike') ? 1 : 0), 1 - Math.exp(-dt * (st && st.k === 'pike' ? 9 : 3.5))); f.lean = lerp(f.lean, st ? SO.ln : u.charged && mvAmt ? 1 : 0, 1 - Math.exp(-dt * (st ? 9 : 5)));
        if (mvAmt && (f.dustT -= dt) <= 0) { f.dustT = big ? (osp > 3 ? 0.05 : 0.06) : osp > 3 ? 0.1 : 0.22; stepFX(px, pz, big, u); }
      } else if (f.dead < 30) f.dead += sdt;
      if (f.tt > 0) f.tt = Math.max(0, f.tt - sdt);
      if (!onScr || R.n >= R.cap) continue; const i = R.n++;
      const hk = f.hk || 0, sc = u.fscale * (u.boss && f.lead ? 1.22 : u.hero && f.lead ? 1.1 : 1);
      let y = wadeY(px, pz, u), pitch = -f.hit * (hk === 1 ? 0.24 : 0.12) + SO.p, roll = 0, yaw = f.rot + (dis ? Math.sin(f.seed * 19.3) * 0.35 * dis : 0);
      if (u.mounted) { pitch += Math.sin(f.ph * 0.9) * 0.04 * f.wk * (1 + f.gait); y += Math.abs(Math.sin(f.ph * 0.9)) * (0.08 + 0.14 * f.gait) * f.wk; }
      else if (u.cls !== 'ele' && u.cls !== 'siege' && u.cls !== 'chariot') y += Math.abs(Math.sin(f.ph)) * 0.06 * f.wk;
      if (u.routed && f.alive) pitch -= 0.15;
      if (hk === 2 && f.alive) y -= smooth(0, 0.3, f.hit) * 0.42 * sc; // down on one knee
      if (f.tt > 0) { const p = 1 - f.tt / 0.55; y += 4 * p * (1 - p) * (f.ta || 0.6); pitch -= Math.sin(Math.PI * p) * 0.55 * (f.ta || 0.6); } // thrown by the crash
      if (!f.alive) {
        // topple: a quick fall with a small bounce, then lie still; some fast, some slow, most away from the blow
        // some men sink to their knees before they fall; others twist as they go down
        const fd = f.dead * (f.fsp || 1), kn = (f.dvar || 0) < 0.3, t0 = kn ? 0.4 : 0, dd = Math.max(0, fd - t0), k = Math.min(1, dd / 0.42), e = k < 1 ? k * k : 1 - Math.sin(Math.min(1, (dd - 0.42) / 0.25) * Math.PI) * 0.06;
        if (kn && !big) { const kk = Math.min(1, fd / 0.2); y -= kk * 0.34 * (1 - k * 0.6); pitch += kk * 0.22 * (1 - k); }
        yaw += (f.fallSide || 0) * e * 0.8;
        if (big) { roll = e * 1.35 * f.fallDir; y -= e * 0.15; }
        else {
          pitch = e * 1.48 * f.fallDir; roll = f.fallSide * e; y += e * 0.08;
          if (fd < 0.4) { const back = Math.min(1, fd / 0.4) * f.knock * sdt * (f.fsp || 1) * 1.5; if (f.blowA != null) { f.x += Math.sin(f.blowA) * back; f.z += Math.cos(f.blowA) * back; } else { const sg = f.fallDir < 0 ? -1 : 1; f.x -= Math.sin(f.rot) * back * sg; f.z -= Math.cos(f.rot) * back * sg; } }
        }
      }
      _dm.position.set(px, y, pz); _dm.rotation.set(pitch, yaw, roll, 'YXZ'); _dm.scale.set(sc, sc, sc); _dm.updateMatrix();
      R.b.setMatrixAt(i, _dm.matrix); R.t.setMatrixAt(i, _dm.matrix);
      const fl = G_FLASH.get(u) || 0, br = (f.alive ? f.br * dim * rout : 0.78) * (1 + fl);
      const sd = f.seed || 0; R.b.setColorAt(i, _col.setRGB(br * (1 + 0.06 * Math.sin(sd * 41)), br * (1 + 0.04 * Math.sin(sd * 73)), br * (1 + 0.06 * Math.sin(sd * 29)))); R.t.setColorAt(i, _col.setHex(FAC[u.tint || u.fac].col).multiplyScalar((f.alive ? dim * (u.routed ? 0.55 : 1) : 0.6) * (1 + fl)));
      const A = R.aA.array, Bb = R.aB.array, Cc = R.aC.array, j = i * 4;
      // the attack and hit channels carry their style in the whole part: attack 0 plain, 1 shield bash then blow;
      // hit 0 flinch, 1 stagger, 2 down on one knee, 3 thrown
      A[j] = f.ph; A[j + 1] = f.wk; A[j + 2] = atkPose(f.at) + (f.atOn && f.sty ? 2 * f.sty : 0); A[j + 3] = f.ty + clamp(f.lean, 0, 1) * 0.9;
      Bb[j] = Math.min(1, f.hit) * 0.999 + 2 * (f.alive && !big ? hk : 0); Bb[j + 1] = f.cheer; Bb[j + 2] = f.alive ? 0 : f.dead * (f.fsp || 1) + 0.001; Bb[j + 3] = f.var;
      Cc[j] = f.gait; Cc[j + 1] = f.lvl; Cc[j + 2] = Math.round(f.rank * 3) + f.seed * 0.999; Cc[j + 3] = f.guard;
      if (f.alive) blobAt(px, pz, big ? (u.cls === 'ele' ? 3.6 : 2.0) * sc : 0.8 * sc, big ? (u.cls === 'ele' ? 4.6 : 3.2) * sc : 0.8 * sc);
    }
    if (u.hp > 0) {
      if (u === GS.sel) ringAt(u.vx, u.vz, HR * 0.86, 0xfff4d6, u.hy);
      else if (u.boss) ringAt(u.vx, u.vz, HR * 0.8, 0xe0474f, u.hy);
      if (u.hero && u.side === 'A') ringAt(u.vx, u.vz, HR * 0.72, 0xe9b93c, u.hy);
    }
  }
  for (const k in FR) { const R = FR[k]; for (let q = 0; q < 2; q++) { const m = q ? R.t : R.b; m.count = R.n; m.visible = R.n > 0; if (R.n) { m.instanceMatrix.needsUpdate = true; m.instanceColor.needsUpdate = true; } } if (R.n) { R.aA.needsUpdate = true; R.aB.needsUpdate = true; R.aC.needsUpdate = true; } }
  RING.count = RN; RING.instanceMatrix.needsUpdate = true; if (RING.instanceColor) RING.instanceColor.needsUpdate = true;
  BLOB.count = BN; BLOB.instanceMatrix.needsUpdate = true;
  for (const [u, v] of G_FLASH) { const nv = v - dt * 4; if (nv <= 0) G_FLASH.delete(u); else G_FLASH.set(u, nv); }
}
const G_FLASH = new Map();
// ---- tweens ----
const TWEENS = [];
function tween(dur, fn) { return new Promise(res => TWEENS.push({ t: 0, dur: Math.max(0.001, dur), fn, res })); }
function updTweens(dt) { for (let i = TWEENS.length - 1; i >= 0; i--) { const w = TWEENS[i]; w.t += dt * SPEED; const k = Math.min(1, w.t / w.dur); w.fn(k); if (k >= 1) { TWEENS.splice(i, 1); w.res(); } } }
const wait = s => tween(s, () => {});
async function animMove(u, path) {
  u.mvSpeed = (u.mounted ? 10 : u.cls === 'siege' ? 3.5 : 6.5) * (u.__slog || 1) * (u.__pace || 1);
  for (let i = 1; i < path.length; i++) {
    const a = path[i - 1], b = path[i]; const ang = Math.atan2(b.x - a.x, b.z - a.z); u.vrot = ang; u.faceA = ang;
    const d = Math.hypot(b.x - a.x, b.z - a.z); const x0 = u.vx, z0 = u.vz;
    await tween(d / u.mvSpeed * (GS.quick ? 0.6 : 1), k => { u.vx = lerp(x0, b.x, k); u.vz = lerp(z0, b.z, k); u.hy = GY(u.vx, u.vz); });
    if (GS.follow && !u.__still) { CAM.tx = lerp(CAM.tx, u.vx, 0.5); CAM.tz = lerp(CAM.tz, u.vz, 0.5); }
  }
  u.faceA = null; if (!u.__slog || u.__slog === 1) await wait(0.15);
}
function figAttack(u, ty, spread = 0.35, dur = 0.6, sty = 0) { u.atkDur = dur; for (const f of u.figs) if (f.alive && !f.crew) { f.atOn = true; f.at = 0; f.sty = sty; f.delay = Math.random() * spread * (0.4 + f.rank); } }
// Hit reactions differ man to man: some take it on the shield, most flinch, some stagger back a step, a few
// in the front rank go down on one knee; a crash throws the nearest off their feet (f.tt, set by animStrike).
// The blow that caused it (u._blow, left by animStrike) decides how hard; only visual randomness here.
const HIT_DECAY = [2.6, 1.7, 0.85, 1.2];
function figHit(u, k = 1) {
  const b = u._blow, tier = b ? b.tier : 0.5, frac = b ? b.frac : 0.12, big = u.mounted || u.cls === 'ele' || u.cls === 'chariot', R = Math.random;
  const bx = b ? Math.sin(b.ang) : 0, bz = b ? Math.cos(b.ang) : 0; u._blow = null;
  for (const f of u.figs) if (f.alive) {
    const front = 1.2 - Math.min(1, f.rank || 0) * 0.6, sev = k * front * (0.45 + frac * 1.8 + tier * 0.3), r = R();
    if (f.tt > 0) { f.hk = 3; f.hit = 1; continue; }
    if (big || f.crew) { f.hk = 0; f.hit = Math.min(1, f.hit + k * (0.4 + R() * 0.6) * front); continue; }
    const cur = f.hit > 0.3 ? f.hk || 0 : 0;
    if (r < 0.32 - tier * 0.1) { f.guard = 1; f.hit = Math.max(f.hit, 0.25 * k); if (!cur) f.hk = 0; } // on the shield
    else if (r < 0.32 + sev * 0.2 && f.rank < 0.5 && !f.lead) { f.hk = 2; f.hit = 1; f.guard = 1; } // down on one knee
    else if (r < 0.5 + sev * 0.22) { if (cur !== 2) f.hk = 1; f.hit = Math.max(f.hit, 0.6 + R() * 0.4); if (b) { const q = 0.25 + 0.35 * R() * sev; f.kbx = (f.kbx || 0) + bx * q; f.kbz = (f.kbz || 0) + bz * q; } } // staggers back
    else { if (!cur) f.hk = 0; f.hit = Math.min(1, f.hit + k * (0.4 + R() * 0.6) * front); }
  }
  G_FLASH.set(u, 0.3);
}
// ---- strikes: each kind of company fights its own way ----
// st = { k: kind, t, C: contact, D: end, P: reach, ang, ph, W: release }. stkOff writes one man's offset and
// pose for this moment into SO (forward f, sideways s, gait g, lean ln, pitch p, step phase ph, rides-where-he-faces yaw, shield up gd).
const SO = { f: 0, s: 0, g: 0, ln: 0, p: 0, ph: -1, yaw: 0, gd: 0 };
const bmp = (t, a, b, c, d) => smooth(a, b, t) * (1 - smooth(c, d, t));
function stkOff(u, st, f) {
  const t = st.t, C = st.C, D = st.D, P = st.P, r = Math.min(1, f.rank || 0), side = f.ox > 0.05 ? 1 : f.ox < -0.05 ? -1 : f.seed < 0.5 ? -1 : 1;
  SO.f = 0; SO.s = 0; SO.g = 0; SO.ln = 0; SO.p = 0; SO.ph = -1; SO.yaw = 0; SO.gd = 0;
  switch (st.k) {
    case 'pike': { // pikes come down level, the block steps off together and leans into one short shove
      const a0 = 0.16, bk = 0.16 * smooth(0, a0, t);
      if (t < C) { const k = clamp((t - a0) / (C - a0), 0, 1); SO.f = -bk + (P + bk) * ease(k); if (k > 0 && k < 1) SO.ph = st.ph + (t - a0) * 10; }
      else { const k = clamp((t - C - 0.14) / (D - C - 0.14), 0, 1); SO.f = P * (1 - ease(k)); }
      SO.f += 0.34 * bmp(t - r * 0.05, C - 0.05, C + 0.01, C + 0.06, C + 0.22); SO.ln = 0.7 * (1 - smooth(C + 0.1, C + 0.35, t)); break;
    }
    case 'heavy': case 'spear': case 'foot': { // a crouch behind the shield, a run in, the shield and the blow, then back to the line
      const sp = st.k === 'spear', a0 = 0.13, bk = (st.k === 'foot' ? 0.06 : 0.14) * smooth(0, a0, t), Pr = P * (1 - r * 0.35);
      if (t < C) { const k = clamp((t - a0) / (C - a0), 0, 1); SO.f = -bk + (Pr + bk) * (sp ? ease(k) : k * k * (3 - 2 * k)); if (sp && k > 0 && k < 1) SO.ph = st.ph + (t - a0) * 9; SO.g = sp ? 0 : 0.6; SO.ln = 0.5; if (st.k !== 'foot') SO.gd = 0.75 * (1 - smooth(C - 0.2, C - 0.08, t)); }
      else { const k = clamp((t - C - 0.2) / (D - C - 0.2), 0, 1); SO.f = Pr * (1 - ease(k)); }
      SO.f += (sp ? 0.3 : 0.2) * bmp(t, C - 0.03, C + 0.02, C + 0.08, C + 0.24); break;
    }
    case 'cav': case 'lcav': case 'lcavR': { // horses gather, then go from a trot to the gallop; after the shock they wheel out and back
      const R = st.k === 'lcavR', a0 = 0.12, bk = (R ? 0.15 : 0.35) * smooth(0, a0, t), Pr = P * (1.05 - r * 0.22), tE = R ? st.W : C, ov = R ? 0 : 0.35;
      SO.g = 1; SO.yaw = 1;
      if (t < tE) { const k = clamp((t - a0) / (tE - a0), 0, 1); SO.f = -bk + (Pr + bk) * (R ? ease(k) : k * k); SO.ln = 1; SO.p = -0.07 * bmp(t, 0, 0.05, 0.08, 0.16); }
      else { const w0 = tE + (R ? 0.04 : 0.1), k = clamp((t - w0) / (D - w0), 0, 1); SO.f = (Pr + ov * smooth(tE - 0.02, w0, t)) * (1 - ease(k)); SO.s = side * (st.k === 'cav' ? 1.5 : 2.3) * Math.sin(Math.PI * k); SO.ln = 1 - k; if (!R) SO.p = 0.06 * bmp(t, tE - 0.04, tE, tE + 0.06, tE + 0.2); }
      break;
    }
    case 'ele': { // the beast lifts its head and trunk, then lumbers in and drives its tusks home
      const a0 = 0.26, bk = 0.32 * smooth(0, a0, t);
      if (t < C) { const k = clamp((t - a0) / (C - a0), 0, 1); SO.f = -bk + (P + bk) * Math.pow(k, 1.6); }
      else { const k = clamp((t - C - 0.16) / (D - C - 0.16), 0, 1); SO.f = P * (1 - ease(k)); }
      SO.f += 0.3 * bmp(t, C - 0.04, C + 0.03, C + 0.1, C + 0.3); SO.p = -0.13 * bmp(t, 0.02, 0.14, 0.2, 0.34) + 0.07 * bmp(t, C - 0.1, C, C + 0.08, C + 0.32); break;
    }
    case 'chariot': { // the team lunges, the car slews into the line, then backs off
      const a0 = 0.1, bk = 0.22 * smooth(0, a0, t);
      if (t < C) { const k = clamp((t - a0) / (C - a0), 0, 1); SO.f = -bk + (P + bk) * k * k; }
      else { const w0 = C + 0.1, k = clamp((t - w0) / (D - w0), 0, 1); SO.f = (P + 0.4 * smooth(C - 0.02, w0, t)) * (1 - ease(k)); SO.s = side * 1.1 * Math.sin(Math.PI * k); }
      SO.g = 1; break;
    }
    case 'shoot': { // missile men: javelins get a run-up of two strides, slingers a step into the cast
      const rl = f.rel || C, run = st.sub === 'jav' ? 0.75 : st.sub === 'sling' ? 0.22 : 0;
      if (run) SO.f = run * bmp(t, rl - 0.34, rl - 0.02, rl + 0.12, rl + 0.5); SO.ln = st.sub === 'jav' ? 0.6 * bmp(t, rl - 0.3, rl - 0.05, rl + 0.05, rl + 0.3) : 0; break;
    }
  }
}
function figGuard(u) { for (const f of u.figs) if (f.alive) f.guard = 1; }
function cheer(u) { for (const f of u.figs) if (f.alive) f.cheer = 1; }
// ---- projectiles ----
const PROJS = [];
function shoot(kind, from, to, dur, onHit) { PROJS.push({ kind, x0: from[0], y0: from[1], z0: from[2], x1: to[0], y1: to[1], z1: to[2], t: 0, dur, arc: Math.hypot(to[0] - from[0], to[2] - from[2]) * (kind === 'arrow' ? 0.28 : kind === 'stone' ? 0.4 : kind === 'sling' ? 0.1 : 0.2), onHit, px: from[0], py: from[1], pz: from[2], x: from[0], y: from[1], z: from[2] }); }
function updProjs(dt) {
  const cnt = {}; for (const k in PROJR) cnt[k] = 0;
  for (let i = PROJS.length - 1; i >= 0; i--) {
    const p = PROJS[i]; p.t += dt * SPEED / p.dur; const t = Math.min(1, p.t); p.px = p.x; p.py = p.y; p.pz = p.z;
    p.x = lerp(p.x0, p.x1, t); p.z = lerp(p.z0, p.z1, t); p.y = lerp(p.y0, p.y1, t) + p.arc * 4 * t * (1 - t);
    if (p.t >= 1) { PROJS.splice(i, 1); if ((p.kind === 'arrow' || p.kind === 'jav') && Math.random() < 0.55) stickMissile(p.kind, p.x1 + rr(-0.5, 0.5), p.z1 + rr(-0.5, 0.5), p.x - p.px, p.y - p.py, p.z - p.pz); else if (p.kind === 'stone') groundMark(p.x1, p.z1, 0.8, 0x3a3024); p.onHit && p.onHit(); continue; }
    if (!NORENDER && PS.a && dt > 0) projStreak(p);
    const m = PROJR[p.kind]; if (!m || cnt[p.kind] >= 200) continue;
    _v3.set(p.x - p.px, p.y - p.py, p.z - p.pz); if (_v3.lengthSq() < 1e-7) _v3.set(0, 0, 1); _v3.normalize(); _q3.setFromUnitVectors(_fz, _v3);
    _dm.position.set(p.x, p.y, p.z); _dm.quaternion.copy(_q3); _dm.scale.set(1, 1, 1); _dm.updateMatrix(); m.setMatrixAt(cnt[p.kind]++, _dm.matrix);
  }
  for (const k in PROJR) { PROJR[k].count = cnt[k]; PROJR[k].instanceMatrix.needsUpdate = true; }
  _dm.rotation.set(0, 0, 0); _dm.quaternion.identity();
}
// a faint streak behind every missile so a volley reads as it arcs over: two pooled points a frame, no allocation
function projStreak(p) {
  const k = p.kind;
  for (let q = 0; q < 2; q++) { const w = q * 0.5, x = lerp(p.px, p.x, w), y = lerp(p.py, p.y, w), z = lerp(p.pz, p.z, w);
    if (k === 'stone') PS.n.emit(x, y, z, 0, 0.2, 0, 0.35, 0.3, 0.55, 0x9a9080, 0.28);
    else PS.a.emit(x, y, z, 0, 0, 0, k === 'sling' ? 0.1 : 0.13, k === 'jav' ? 0.16 : 0.12, 0.03, k === 'sling' ? 0xd8d0c0 : 0xf2e6c8, k === 'sling' ? 0.6 : 0.5); }
}
// ---- floating numbers & banners in world space ----
const FLO = [];
function floatTxt(x, y, z, txt, cls) { if (!FXL) return; { let k = 0; for (const f of FLO) if (f.t < 0.9 && Math.abs(f.x - x) < 1.6 && Math.abs(f.z - z) < 1.6 && Math.abs(f.y - y - k * 1.15) < 1.1) k++; y += k * 1.15; } const el = document.createElement('div'); el.className = 'flo ' + (cls || ''); el.textContent = txt; FXL.appendChild(el); FLO.push({ el, x, y, z, t: 0, life: cls === 'big' || cls === 'flank' || cls === 'kill' || cls === 'killA' || cls === 'rout' ? 2.2 : 1.7 }); }
const FLOTOP = { y: 0, t: 0, ids: ['topL', 'topC', 'topR', 'boss'] }; // floating text stays below the top panels
function floTop(dt) { if ((FLOTOP.t -= dt) > 0) return FLOTOP.y; FLOTOP.t = 0.5; let y = 0; for (const id of FLOTOP.ids) { const e = document.getElementById(id); if (!e || !e.offsetParent || getComputedStyle(e).visibility === 'hidden') continue; const b = e.getBoundingClientRect().bottom; if (b > y && b < innerHeight * 0.4) y = b; } return (FLOTOP.y = y); }
function floFits(f, i, sx, y, top) { if (top && y - f.h / 2 < top) return false; for (let j = 0; j < i; j++) { const g = FLO[j]; if (g.on && Math.abs(sx - g.sx) < (f.w + g.w) / 2 + 4 && Math.abs(y - g.sy) < (f.h + g.h) / 2 + 4) return false; } return true; }
function updFloats(dt) {
  const top = FLO.length ? floTop(dt) : 0;
  for (let i = FLO.length - 1; i >= 0; i--) { const f = FLO[i]; f.t += dt; if (f.t > f.life) { f.el.remove(); FLO.splice(i, 1); } }
  // place each in the order it appeared; a later one never lands on an earlier one or under the top panels
  for (let i = 0; i < FLO.length; i++) {
    const f = FLO[i], s = toScreen(f.x, f.y + f.t * 1.6, f.z); f.on = !!s; if (!s) continue;
    if (f.w == null) { f.el.style.display = ''; f.w = f.el.offsetWidth; f.h = f.el.offsetHeight; }
    const hw = f.w / 2 + 8; const sx = Math.max(hw, Math.min(innerWidth - hw, s[0])); let sy = top ? Math.max(top + f.h / 2 + 4, s[1]) : s[1];
    if (!floFits(f, i, sx, sy, top)) { // the free spot nearest where it wants to be, just above or below an earlier one
      let best = sy, bd = Infinity;
      for (let j = 0; j < i; j++) { const g = FLO[j]; if (!g.on) continue; for (let k = 0; k < 2; k++) { const c = k ? g.sy + (f.h + g.h) / 2 + 6 : g.sy - (f.h + g.h) / 2 - 6, d = Math.abs(c - sy) + (c > sy ? 1 : 0); if (d < bd && floFits(f, i, sx, c, top)) { bd = d; best = c; } } }
      sy = best;
    }
    f.sx = sx; f.sy = sy;
  }
  for (let i = 0; i < FLO.length; i++) {
    const f = FLO[i]; if (!f.on) { f.el.style.display = 'none'; continue; } f.el.style.display = '';
    f.el.style.transform = `translate(${f.sx}px,${f.sy}px) translate(-50%,-50%) scale(${f.t < 0.12 ? 0.6 + f.t * 4 : 1})`; f.el.style.opacity = f.t > f.life - 0.4 ? (f.life - f.t) / 0.4 : 1;
  }
}
const _pp = new THREE.Vector3();
function toScreen(x, y, z) { _pp.set(x, y, z).project(camera); if (_pp.z > 1) return null; return [(_pp.x + 1) / 2 * innerWidth, (1 - _pp.y) / 2 * innerHeight]; }
// ---- camera ----
const CAM = { tx: 0, tz: 0, yaw: 0.25, pitch: 0.92, dist: 38, tdist: 38, cine: null, shake: 0, orbit: 0 };
function updateCamera(dt) {
  let tx = CAM.tx, tz = CAM.tz, yaw = CAM.yaw, pitch = CAM.pitch, dist = CAM.dist;
  CAM.dist = lerp(CAM.dist, CAM.tdist, 1 - Math.exp(-dt * 9));
  if (CAM.orbit) CAM.yaw += dt * CAM.orbit;
  if (BOUNDS) { CAM.tx = clamp(CAM.tx, BOUNDS.x0 - 6, BOUNDS.x1 + 6); CAM.tz = clamp(CAM.tz, BOUNDS.z0 - 6, BOUNDS.z1 + 6); }
  const cn = CAM.cine; if (cn) { cn.k = clamp(cn.k + dt * (cn.dir) / cn.dur, 0, 1); const e = ease(cn.k); tx = lerp(CAM.tx, cn.tx, e); tz = lerp(CAM.tz, cn.tz, e); yaw = lerpAng(CAM.yaw, cn.yaw, e); pitch = lerp(CAM.pitch, cn.pitch, e); dist = lerp(CAM.dist, cn.dist, e); if (cn.k <= 0 && cn.dir < 0) CAM.cine = null; POST.comp.uniforms.uBars.value = (camera.aspect < CINE_TALL ? 0 : 0.09) * e; /* a tall phone screen has no room to spare for bars */ POST.comp.uniforms.uFocus.value = lerp(0.52, 0.5, e); }
  else POST.comp.uniforms.uBars.value = 0;
  POST.comp.uniforms.uTilt.value = cn ? 0.32 : 0.08 + 0.42 * smoothstep(18, 60, dist);
  if (!cn) pitch = lerp(pitch * 0.55, pitch, smoothstep(9, 30, dist)); // zoomed right in, the camera tilts down into the battle
  const ty = Math.max(0, GY(tx, tz)) * 0.8 + (cn && cn.ly ? cn.ly * ease(cn.k) : 0), cp = Math.cos(pitch), sp = Math.sin(pitch);
  let sx = 0, sy = 0; if (CAM.shake > 0) { CAM.shake = Math.max(0, CAM.shake - dt * 2.5); sx = (Math.random() - 0.5) * CAM.shake; sy = (Math.random() - 0.5) * CAM.shake; }
  camera.position.set(tx + Math.sin(yaw) * cp * dist + sx, ty + sp * dist + sy, tz + Math.cos(yaw) * cp * dist);
  camera.lookAt(tx, ty, tz);
  // the shadow box follows the view, snapped to whole shadow texels so shadow edges never crawl as the camera moves
  const t = CUR_TOD, L = 90, half = Math.round(clamp(dist * 0.95, 14, 70)), sc = sun.shadow.camera; if (sc.right !== half) { sc.left = -half; sc.right = half; sc.top = half; sc.bottom = -half; sc.updateProjectionMatrix(); }
  _sd.set(t.sun[0], t.sun[1], t.sun[2]).normalize(); _sr.crossVectors(_up, _sd).normalize(); _su.crossVectors(_sd, _sr); const tex = 2 * half / sun.shadow.mapSize.x;
  const pr = tx * _sr.x + ty * _sr.y + tz * _sr.z, pu = tx * _su.x + ty * _su.y + tz * _su.z, dr = Math.round(pr / tex) * tex - pr, du = Math.round(pu / tex) * tex - pu;
  const sx0 = tx + _sr.x * dr + _su.x * du, sy0 = ty + _sr.y * dr + _su.y * du, sz0 = tz + _sr.z * dr + _su.z * du;
  sun.position.set(sx0 + _sd.x * L, sy0 + _sd.y * L, sz0 + _sd.z * L); sun.target.position.set(sx0, sy0, sz0); sun.target.updateMatrixWorld();
  sky.position.copy(camera.position);
}
const _sd = new THREE.Vector3(), _sr = new THREE.Vector3(), _su = new THREE.Vector3(), _up = new THREE.Vector3(0, 1, 0);
function lerpAng(a, b, t) { let d = b - a; while (d > Math.PI) d -= TAU; while (d < -Math.PI) d += TAU; return a + d * t; }
function panCam(dx, dz) { const c = Math.cos(CAM.yaw), s = Math.sin(CAM.yaw); CAM.tx += dx * c + dz * s; CAM.tz += -dx * s + dz * c; }
function segDist(px, pz, ax, az, bx, bz) { const vx = bx - ax, vz = bz - az, L = vx * vx + vz * vz || 1, t = clamp(((px - ax) * vx + (pz - az) * vz) / L, 0, 1); return Math.hypot(px - ax - vx * t, pz - az - vz * t); }
// ---- the battle-scene camera ----
// It tries views around the pair. Each view is pulled back until both companies fit on the screen, then scored on
// its sight lines: other companies, rocks, trees, buildings and the ground count against it, and a view that sits in
// or right beside any of them is thrown out. On a tall phone screen it looks along the line between the two, so they
// stack up the screen instead of falling off its sides.
const CINE = { pitch: 0.36, dist: 12, score: 0, plan: null, tall: false };
const SIGHT_H = { forest: 4.5, town: 3.5, fort: 5.5, temple: 4.5, camp: 1.6, wall: 3.5, gate: 4.5, ruin: 1.8 };
const _cc = new THREE.PerspectiveCamera(36, 1, 0.5, 4000), _cv = new THREE.Vector3(), CPTS = new Float32Array(16 * 3);
const CINE_TALL = 0.8; // narrower than this (portrait) and the scene is framed for a tall screen
// the corners of both companies (most of each), at their feet and at head height
function cinePts(a, b) {
  let n = 0;
  for (const u of [a, b]) {
    let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
    if (u.figs) for (const f of u.figs) { if (!f.alive) continue; if (f.x < x0) x0 = f.x; if (f.x > x1) x1 = f.x; if (f.z < z0) z0 = f.z; if (f.z > z1) z1 = f.z; }
    if (x0 > x1) { x0 = u.vx - 1; x1 = u.vx + 1; z0 = u.vz - 1; z1 = u.vz + 1; }
    const k = u.N > 2 ? 0.7 : 1, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2; x0 = cx + (x0 - cx) * k; x1 = cx + (x1 - cx) * k; z0 = cz + (z0 - cz) * k; z1 = cz + (z1 - cz) * k; // the outer files of a big company may run off the edge, not an engine or a pair of elephants
    const y0 = u.hy || 0, y1 = y0 + (FIGM[u.m] ? FIGM[u.m].h : 2.5);
    for (const [x, z] of [[x0, z0], [x1, z0], [x0, z1], [x1, z1]]) { CPTS[n++] = x; CPTS[n++] = y0; CPTS[n++] = z; CPTS[n++] = x; CPTS[n++] = y1; CPTS[n++] = z; }
  }
  return n / 3;
}
// does everything fit? Room is left above for the damage numbers and below for the caption
function cineFits(cx, cy, cz, tx, ty, tz, n) {
  _cc.position.set(cx, cy, cz); _cc.lookAt(tx, ty, tz); _cc.updateMatrixWorld();
  const top = CINE.tall ? 0.6 : 0.62, bot = CINE.tall ? -0.74 : -0.7, side = CINE.tall ? 0.9 : 0.82;
  for (let i = 0; i < n; i++) { _cv.set(CPTS[i * 3], CPTS[i * 3 + 1], CPTS[i * 3 + 2]).project(_cc); if (_cv.z > 1 || _cv.x > side || _cv.x < -side || _cv.y > top || _cv.y < bot) return false; }
  return true;
}
// what stands between a camera at (cx, cy, cz) and the fight: the higher the score, the worse the view
function cineBlock(a, b, cx, cy, cz, tx, ty, tz) {
  let sc = occNear(cx, cy, cz); // inside or right beside a rock, a tree, a building, or under the ground
  const ends = [a.vx, (a.hy || 0) + 1.2, a.vz, b.vx, (b.hy || 0) + 1.2, b.vz, tx, ty, tz];
  for (let e = 0; e < 3; e++) {
    const ex = ends[e * 3], ey = ends[e * 3 + 1], ez = ends[e * 3 + 2], L = Math.hypot(ex - cx, ez - cz), steps = Math.max(8, Math.ceil(L / 0.6)), w = e === 2 ? 0.6 : 1;
    // other companies in the way, and the near fighter hiding the far one (that counts for less: it is the fight)
    const other = e === 0 ? b : e === 1 ? a : null;
    for (const u of GS.units) {
      if (!alive(u) || (u === a || u === b) && u !== other) continue; const own = u === other ? 0.5 : 1;
      const vx = ex - cx, vz = ez - cz, l2 = vx * vx + vz * vz || 1, t = clamp(((u.vx - cx) * vx + (u.vz - cz) * vz) / l2, 0, 0.97), d = Math.hypot(u.vx - cx - vx * t, u.vz - cz - vz * t);
      if (d >= 3.2) continue; const top = (u.hy || 0) + (u.cls === 'ele' ? 5 : u.mounted || u.cls === 'chariot' ? 3.2 : 2.5);
      if (lerp(cy, ey, t) < top + 0.3) sc += own * w * (3.2 - d) * (u.mounted || u.cls === 'ele' ? 2 : 1.3);
    }
    // scenery and the lie of the land, sampled from the camera to the company
    occLine();
    for (let s = 1; s < steps; s++) {
      const k = s / steps; if (k > 0.93) break;
      const px = lerp(cx, ex, k), pz = lerp(cz, ez, k), py = lerp(cy, ey, k), wk = w * (k < 0.2 ? 3.5 : k < 0.5 ? 1.6 : 2.6); // close to the lens it fills the frame, close to the fighters it hides them
      const [q, r] = wAx(px, pz), h = hexAt(q, r), g = GY(px, pz), thin = (px - a.vx) ** 2 + (pz - a.vz) ** 2 < 90 || (px - b.vx) ** 2 + (pz - b.vz) ** 2 < 90; // near the fighters the woods thin out (45-readable.js)
      if (g + (h && !(thin && h.t === 'forest') ? (h.big ? 6 : SIGHT_H[h.t] || 0) : 0) > py - 0.4) sc += wk * (h && SIGHT_H[h.t] ? 0.5 : 1) / steps * 8;
      sc += wk * occHit(px, py, pz, thin);
    }
  }
  return sc;
}
// the view: where to look from and how far back, for a fight between a and b
function cinePlan(a, b, base, ly) {
  occEnsure(a, b); CINE.tall = camera.aspect < CINE_TALL;
  _cc.fov = 36; _cc.aspect = camera.aspect; _cc.updateProjectionMatrix();
  const ang = Math.atan2(b.vx - a.vx, b.vz - a.vz), mx = (a.vx + b.vx) / 2, mz = (a.vz + b.vz) / 2, ty = Math.max(0, GY(mx, mz)) * 0.8 + ly, n = cinePts(a, b), P = Math.PI;
  // [angle from the line a to b, how much less we like it]. Wide screens look across the line, tall ones along it, from behind the striker
  const offs = CINE.tall ? [[P + 0.3, 0], [P - 0.3, 0], [P + 0.55, 0.3], [P - 0.55, 0.3], [P + 0.1, 0.4], [P - 0.1, 0.4], [P + 0.85, 0.6], [P - 0.85, 0.6], [0.35, 0.7], [-0.35, 0.7], [P + 1.2, 1.1], [P - 1.2, 1.1], [1.4, 1.4], [-1.4, 1.4]]
    : [[1.3, 0], [-1.3, 0], [0.95, 0.3], [-0.95, 0.3], [1.75, 0.3], [-1.75, 0.3], [2.3, 0.8], [-2.3, 0.8], [0.6, 1.1], [-0.6, 1.1]];
  const pitches = CINE.tall ? [[0.6, 0], [0.48, 0.4], [0.76, 0.5], [0.98, 2.5], [1.2, 5]] : [[0.36, 0], [0.5, 0.6], [0.66, 1.6], [0.9, 3.5], [1.2, 6]];
  let best = null, bs = 1e9;
  for (const [pitch, pp] of pitches) {
    const cp = Math.cos(pitch), sp = Math.sin(pitch);
    for (const [off, op] of offs) {
      const yaw = ang + off, sy = Math.sin(yaw) * cp, cy0 = Math.cos(yaw) * cp; let d = base * (CINE.tall ? 0.92 : 0.85), fit = false; // as close as both companies allow
      for (let i = 0; i < 12; i++) { if (cineFits(mx + sy * d, ty + sp * d, mz + cy0 * d, mx, ty, mz, n)) { fit = true; break; } d *= 1.1; }
      if (!fit) d = base * 2.6;
      const cx = mx + sy * d, cy = ty + sp * d, cz = mz + cy0 * d; _cc.position.set(cx, cy, cz); _cc.lookAt(mx, ty, mz); _cc.updateMatrixWorld();
      const sc = op + pp + 2.5 * Math.max(0, d / base - 1) + (fit ? 0 : 8) + occView(cx, cy, cz, mx, ty, mz, a, b) + cineBlock(a, b, cx, cy, cz, mx, ty, mz);
      if (sc < bs) { bs = sc; best = { a, b, yaw, pitch, dist: d, tx: mx, tz: mz, ly, score: sc }; }
    }
    if (bs < 1.6) break; // a clear view at this height: no need to look over the top
  }
  CINE.pitch = best.pitch; CINE.dist = best.dist; CINE.score = best.score; CINE.plan = best; return best;
}
// kept for the duel, which asks only for the angle and reads the height from CINE (the full plan is in CINE.plan)
function cineYaw(a, b, R, ly) { return cinePlan(a, b, R, ly == null ? 1.3 : ly).yaw; }
// 'full' shows every attack, 'big' only the big moments (see doAttack), 'off' none; 'mine' is from older builds
async function cineIn(a, b, big) {
  const m = GS.cineMode; if (m === 'off' || (m !== 'full' && !big)) return false;
  const base = 11.5 + (a.mounted || b.mounted ? 3 : 0) + (a.cls === 'ele' || b.cls === 'ele' ? 4 : 0) + Math.max(0, Math.hypot(b.vx - a.vx, b.vz - a.vz) - HW) * 0.8;
  const p = cinePlan(a, b, base, 1.2);
  CAM.cine = { tx: p.tx, tz: p.tz, yaw: p.yaw, pitch: p.pitch, dist: p.dist, k: 0, dir: 1, dur: 0.55, ly: 1.2 };
  document.body.classList.add('cine'); await wait(0.5); return true;
}
async function cineOut() { document.body.classList.remove('cine'); barkHide(); if (!CAM.cine) return; CAM.cine.dir = -1; CAM.cine.dur = 0.5; await wait(0.35); }
function focusOn(x, z, d) { CAM.tx = x; CAM.tz = z; if (d) CAM.tdist = d; }
