// ===== a readable field: side rings on the ground, and trees that thin out around the fighting =====
// ---- side marks: a ring on the ground under every company, blue for yours, red for the enemy's ----
// The ring is drawn by the terrain shader from the hex flag texture (green channel: 255 in play, 0 off the
// field; 160/192/224 in play with a company of side A/B/N on it), so it follows the ground and costs no
// draw calls. A company that is still walking to its hex gets no ring until it arrives.
const MARK = { on: true, cur: null, prev: null, title: null, fd: null };
const MARKV = { A: 160, B: 192, N: 224 };
function sideMarks() {
  if (!MAP || !flagData) return;
  const n = MAP.cols * MAP.rows;
  if (!MARK.cur || MARK.cur.length !== n) { MARK.cur = new Uint8Array(n); MARK.prev = new Uint8Array(n); MARK.title = $('title'); }
  if (MARK.fd !== flagData) { MARK.fd = flagData; MARK.prev.fill(0); } // a new field starts unmarked
  const cur = MARK.cur; cur.fill(0);
  if (MARK.on && !CAM.cine && !(MARK.title && MARK.title.classList.contains('on'))) { // battle scenes show the fighters, not the markings
    for (const u of GS.units) {
      if (!alive(u) || !u.figs) continue; const h = hexOf(u); if (!h) continue;
      const dx = u.vx - h.x, dz = u.vz - h.z; if (dx * dx + dz * dz > 0.12) continue; // still on the way
      cur[h.row * MAP.cols + h.col] = MARKV[u.side] || 0;
    }
  }
  const prev = MARK.prev; let changed = false;
  for (let i = 0; i < n; i++) {
    if (cur[i] === prev[i]) continue; prev[i] = cur[i];
    const j = i * 4 + 1; if (flagData[j] < 128) continue; // off the field
    flagData[j] = cur[i] || 255; changed = true;
  }
  if (changed) flagTex.needsUpdate = true;
}
{ const _rf = renderFigs; renderFigs = function (dt) { _rf(dt); sideMarks(); }; }

// ---- trees thin out around the selected company, the one it would strike, and any fight in progress ----
// Purely a drawing change: the woods still hide and slow companies exactly as the rules say.
// Each focus is a point on the ground; trees within about a hex of it, or between it and the camera,
// shrink to saplings. The shrinking is written into the instance matrices that culling already packs
// (so shadows follow and the shaders do no extra work), and only when something changes.
// Four slots: selection, forecast target, attacker, defender.
const FOC = { u: [null, null, null, null], k: [0, 0, 0, 0], x: [0, 0, 0, 0], z: [0, 0, 0, 0], tgt: null, fight: [null, null], live: false, hold: 0, R: 3.0, any: false, was: false, lx: 0, lz: 0, lk: 0 };
const TH = { list: [], cx: 0, cz: 0 };
function thinRegister() {
  TH.list.length = 0; if (!TREEG) return;
  WORLD.traverse(o => {
    if (!o.isInstancedMesh || !o.userData.cull || !TREEG.includes(o.geometry)) return; // field trees, not the far hills
    let S = o.userData.src;
    if (!S) { const n = o.count, idx = new Int32Array(n); for (let i = 0; i < n; i++) idx[i] = i; S = o.userData.src = { n, m: o.instanceMatrix.array.slice(0, n * 16), idx }; } // too few to cull: drawn as is
    S.th = new Float32Array(S.n); o.userData.thv = -1; TH.list.push(o);
  });
}
{ const _cr = cullRegister; cullRegister = function (...a) { const r = _cr(...a); thinRegister(); return r; }; }
// how far a tree at (x, z) shrinks: 0 untouched, 1 a sapling
function thinAt(x, z) {
  let th = 0;
  for (let i = 0; i < 4; i++) {
    const w = FOC.k[i]; if (w <= 0.001) continue;
    const rx = x - FOC.x[i], rz = z - FOC.z[i], R = FOC.R, L = CAM.cine ? R * 3.4 : R * 1.7; if (rx * rx + rz * rz > (L + R) * (L + R)) continue; // battle scenes look from further off
    let dx = TH.cx - FOC.x[i], dz = TH.cz - FOC.z[i]; const dl = Math.hypot(dx, dz) || 1; dx /= dl; dz /= dl;
    const al = clamp(rx * dx + rz * dz, 0, L), ex = rx - dx * al, ez = rz - dz * al, d = Math.sqrt(ex * ex + ez * ez);
    const t = clamp((d - R * 0.75) / (R * 0.25), 0, 1), f = w * (1 - t * t * (3 - 2 * t)); if (f > th) th = f;
  }
  if (FOC.lk > 0.001) { // a low camera: clear the line from the lens to what it looks at
    const rx = x - FOC.lx, rz = z - FOC.lz, dx = TH.cx - FOC.lx, dz = TH.cz - FOC.lz, dl = Math.hypot(dx, dz) || 1, al = clamp((rx * dx + rz * dz) / dl, -2, dl + 2), ex = rx - dx / dl * al, ez = rz - dz / dl * al, R = 4.2;
    const d = Math.sqrt(ex * ex + ez * ez), t = clamp((d - R * 0.7) / (R * 0.3), 0, 1), f = FOC.lk * (1 - t * t * (3 - 2 * t)); if (f > th) th = f;
  }
  return th;
}
function thinTrees() {
  const on = FOC.any || FOC.lk > 0.001; if (!on && !FOC.was) return; FOC.was = on;
  TH.cx = camera.position.x; TH.cz = camera.position.z;
  for (const o of TH.list) {
    const S = o.userData.src, M = o.instanceMatrix.array, fresh = o.userData.thv !== CULL.ver; o.userData.thv = CULL.ver; let ch = false;
    for (let k = 0; k < o.count; k++) {
      const i = S.idx[k], j = i * 16, th = on ? thinAt(S.m[j + 12], S.m[j + 14]) : 0, prev = fresh ? 0 : S.th[i];
      if (Math.abs(th - prev) < 0.002) { S.th[i] = prev; continue; } // a repack wrote this slot unshrunk
      S.th[i] = th; const sc = 1 - 0.78 * th, b = k * 16;
      M[b] = S.m[j] * sc; M[b + 1] = S.m[j + 1] * sc; M[b + 2] = S.m[j + 2] * sc;
      M[b + 4] = S.m[j + 4] * sc; M[b + 5] = S.m[j + 5] * sc; M[b + 6] = S.m[j + 6] * sc;
      M[b + 8] = S.m[j + 8] * sc; M[b + 9] = S.m[j + 9] * sc; M[b + 10] = S.m[j + 10] * sc; ch = true;
    }
    if (ch) o.instanceMatrix.needsUpdate = true;
  }
}
function focusUpdate(dt) {
  if (FOC.fight[0] && !FOC.live && (FOC.hold -= dt) <= 0) { FOC.fight[0] = null; FOC.fight[1] = null; } // the clearing stays a moment after the blow, while the result shows
  const want = FOC.u, title = MARK.title && MARK.title.classList.contains('on');
  const W0 = title ? null : GS.sel, W1 = title ? null : FOC.tgt, W2 = title ? null : FOC.fight[0], W3 = title ? null : FOC.fight[1];
  const ease = 1 - Math.exp(-dt * 9); let any = false;
  for (let i = 0; i < 4; i++) {
    let u = i === 0 ? W0 : i === 1 ? W1 : i === 2 ? W2 : W3;
    for (let j = 0; j < i; j++) if (u && want[j] === u) u = null; // one clearing per company
    if (u && u.figs) { want[i] = u; FOC.x[i] = u.vx; FOC.z[i] = u.vz; FOC.k[i] += (1 - FOC.k[i]) * ease; }
    else { want[i] = null; FOC.k[i] += (0 - FOC.k[i]) * ease; if (FOC.k[i] < 0.002) FOC.k[i] = 0; }
    any = any || FOC.k[i] > 0;
  }
  FOC.any = any;
  // where the camera looks: when it comes down close, the trees in front of it give way
  camera.getWorldDirection(_v3); const gy = Math.max(0, GY(camera.position.x, camera.position.z)), hgt = camera.position.y - gy, tl = _v3.y < -0.05 ? Math.min(60, hgt / -_v3.y) : 60;
  FOC.lx = camera.position.x + _v3.x * tl; FOC.lz = camera.position.z + _v3.z * tl;
  const lw = title ? 0 : 1 - smoothstep(15, 26, tl); FOC.lk += (lw - FOC.lk) * ease; if (FOC.lk < 0.002) FOC.lk = 0;
}
{ const _rf = renderFigs; renderFigs = function (dt) { _rf(dt); focusUpdate(dt); }; }
// after culling has packed this frame's trees, so a repack never shows them unshrunk for a frame
{ const _uc = updCull; updCull = function (...a) { const r = _uc(...a); thinTrees(); return r; }; }
{ const _sf = showForecast; showForecast = function (a, d, ...rest) { FOC.tgt = d && d.figs ? d : null; return _sf(a, d, ...rest); }; }
{ const _hf = hideForecast; hideForecast = function (...a) { FOC.tgt = null; return _hf(...a); }; }
{
  const _atk = doAttack;
  doAttack = async function (a, d, ...rest) {
    FOC.fight[0] = a; FOC.fight[1] = d && d.figs ? d : null; FOC.live = true;
    try { return await _atk(a, d, ...rest); }
    finally { if (FOC.fight[0] === a) { FOC.live = false; FOC.hold = 1.4; } }
  };
}
{
  const _sd = startDuel;
  startDuel = async function (h, b, ...rest) {
    FOC.fight[0] = h; FOC.fight[1] = b; FOC.live = true;
    try { return await _sd(h, b, ...rest); }
    finally { if (FOC.fight[0] === h) { FOC.live = false; FOC.hold = 1.4; } }
  };
}
