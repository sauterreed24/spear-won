// ===== battle scenes: what the camera has to keep clear of, and what the soldiers say =====
// The camera itself is in 40-view.js (cinePlan). Scenery it cannot see through: every rock and tree taller than
// knee height, read once from the instanced batches after a battlefield is built and filed in a coarse grid.
// Buildings are boxes, read again for each scene because towns change hands and gates fall.
const OCC = { dirty: true, n: 0, X: null, Z: null, Y0: null, Y1: null, R: null, T: null, G: 4, gx: 0, gz: 0, gw: 1, gh: 1, start: null, list: null, stamp: null, sv: 1, box: [], bstamp: null };
const _ob = new THREE.Box3();
{ const _cr = cullRegister; cullRegister = function (...a) { const r = _cr(...a); OCC.dirty = true; return r; }; }
function occBuild() {
  OCC.dirty = false; const X = [], Z = [], Y0 = [], Y1 = [], R = [], T = [];
  const lx0 = BOUNDS ? BOUNDS.x0 - 40 : -1e9, lx1 = BOUNDS ? BOUNDS.x1 + 40 : 1e9, lz0 = BOUNDS ? BOUNDS.z0 - 40 : -1e9, lz1 = BOUNDS ? BOUNDS.z1 + 40 : 1e9;
  WORLD.traverse(o => {
    if (!o.isInstancedMesh) return; const tree = !!(typeof TREEG !== 'undefined' && TREEG && TREEG.includes(o.geometry)); if (!tree && !o.userData.cull) return;
    const g = o.geometry; if (!g.boundingBox) g.computeBoundingBox(); const bb = g.boundingBox;
    const S = o.userData.src, n = S ? S.n : o.count, m = S ? S.m : o.instanceMatrix.array, hw = Math.max(bb.max.x - bb.min.x, bb.max.z - bb.min.z) * 0.5, thin = tree && !!o.userData.cull;
    for (let i = 0; i < n; i++) {
      const j = i * 16, x = m[j + 12], z = m[j + 14]; if (x < lx0 || x > lx1 || z < lz0 || z > lz1) continue;
      const sy = Math.hypot(m[j + 4], m[j + 5], m[j + 6]); if (bb.max.y * sy < 0.45) continue; // grass, flowers, low bushes and small stones hide nothing
      X.push(x); Z.push(z); Y0.push(m[j + 13] + bb.min.y * sy); Y1.push(m[j + 13] + bb.max.y * sy); R.push(hw * Math.hypot(m[j], m[j + 1], m[j + 2]) * (tree ? 0.7 : 0.85)); T.push(thin ? 1 : 0);
    }
  });
  const n = X.length, G = OCC.G; OCC.n = n; OCC.X = Float32Array.from(X); OCC.Z = Float32Array.from(Z); OCC.Y0 = Float32Array.from(Y0); OCC.Y1 = Float32Array.from(Y1); OCC.R = Float32Array.from(R); OCC.T = Uint8Array.from(T); OCC.stamp = new Int32Array(n);
  let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9; for (let i = 0; i < n; i++) { x0 = Math.min(x0, X[i] - R[i]); x1 = Math.max(x1, X[i] + R[i]); z0 = Math.min(z0, Z[i] - R[i]); z1 = Math.max(z1, Z[i] + R[i]); }
  if (!n) { x0 = z0 = 0; x1 = z1 = 1; }
  OCC.gx = x0; OCC.gz = z0; OCC.gw = Math.floor((x1 - x0) / G) + 1; OCC.gh = Math.floor((z1 - z0) / G) + 1;
  const cells = OCC.gw * OCC.gh, cnt = new Int32Array(cells + 1);
  const each = (i, fn) => { const a0 = Math.floor((X[i] - R[i] - x0) / G), a1 = Math.floor((X[i] + R[i] - x0) / G), b0 = Math.floor((Z[i] - R[i] - z0) / G), b1 = Math.floor((Z[i] + R[i] - z0) / G); for (let b = b0; b <= b1; b++) for (let a = a0; a <= a1; a++) fn(b * OCC.gw + a); };
  for (let i = 0; i < n; i++) each(i, c => cnt[c + 1]++);
  for (let c = 0; c < cells; c++) cnt[c + 1] += cnt[c];
  const fill = cnt.slice(0, cells), list = new Int32Array(cnt[cells]); for (let i = 0; i < n; i++) each(i, c => { list[fill[c]++] = i; });
  OCC.start = cnt; OCC.list = list;
}
function occEnsure(a, b) {
  if (OCC.dirty || !OCC.start) occBuild();
  OCC.box.length = 0; if (!MAP) return; const ha = a && hexOf(a), hb = b && hexOf(b);
  for (const h of MAP.hex) {
    if (!h.mesh || h === ha || h === hb) continue; // the fighters' own hexes are what we are looking at
    _ob.setFromObject(h.mesh); if (_ob.isEmpty() || _ob.max.y - h.y < 0.7) continue;
    OCC.box.push(_ob.min.x, _ob.max.x, _ob.min.y, _ob.max.y, _ob.min.z, _ob.max.z);
  }
  OCC.bstamp = new Int32Array(OCC.box.length / 6);
}
function occLine() { OCC.sv++; } // each sight line counts each rock, tree or building once
// how much scenery a point on a sight line is inside (near the fighters, field trees thin out and count for little)
function occHit(px, py, pz, thin) {
  let w = 0; const G = OCC.G, a = Math.floor((px - OCC.gx) / G), b = Math.floor((pz - OCC.gz) / G);
  if (a >= 0 && b >= 0 && a < OCC.gw && b < OCC.gh) {
    const c = b * OCC.gw + a, L = OCC.list, X = OCC.X, Z = OCC.Z, R = OCC.R, st = OCC.stamp, sv = OCC.sv;
    for (let k = OCC.start[c], e = OCC.start[c + 1]; k < e; k++) {
      const i = L[k]; if (st[i] === sv) continue; const dx = px - X[i], dz = pz - Z[i];
      if (dx * dx + dz * dz < R[i] * R[i] && py > OCC.Y0[i] && py < OCC.Y1[i]) { st[i] = sv; w += thin && OCC.T[i] ? 0.15 : 1; }
    }
  }
  const B = OCC.box; for (let i = 0, j = 0; i < B.length; i += 6, j++) { if (OCC.bstamp[j] === OCC.sv) continue; if (px > B[i] && px < B[i + 1] && py > B[i + 2] && py < B[i + 3] && pz > B[i + 4] && pz < B[i + 5]) { OCC.bstamp[j] = OCC.sv; w += 1.5; } }
  return w;
}
// scenery in the near part of the picture: a boulder or a tree just in front of the lens fills the frame even when
// it misses the sight lines. _cc is already placed at the camera; each one counts by how much of the screen it covers
function occView(cx, cy, cz, tx, ty, tz, a, b) {
  const D = Math.hypot(tx - cx, ty - cy, tz - cz), fx = (tx - cx) / D, fy = (ty - cy) / D, fz = (tz - cz) / D, tf = Math.tan(18 * Math.PI / 180), G = OCC.G;
  const a0 = Math.max(0, Math.floor((Math.min(cx, tx) - 3 - OCC.gx) / G)), a1 = Math.min(OCC.gw - 1, Math.floor((Math.max(cx, tx) + 3 - OCC.gx) / G));
  const b0 = Math.max(0, Math.floor((Math.min(cz, tz) - 3 - OCC.gz) / G)), b1 = Math.min(OCC.gh - 1, Math.floor((Math.max(cz, tz) + 3 - OCC.gz) / G));
  occLine(); let sc = 0;
  for (let bb = b0; bb <= b1; bb++) for (let aa = a0; aa <= a1; aa++) {
    const c = bb * OCC.gw + aa;
    for (let k = OCC.start[c], e = OCC.start[c + 1]; k < e; k++) {
      const i = OCC.list[k]; if (OCC.stamp[i] === OCC.sv) continue; OCC.stamp[i] = OCC.sv;
      const x = OCC.X[i], z = OCC.Z[i], y = (OCC.Y0[i] + OCC.Y1[i]) / 2, dep = (x - cx) * fx + (y - cy) * fy + (z - cz) * fz; if (dep < 0.3 || dep > D * 0.8) continue;
      if (OCC.T[i] && ((x - a.vx) ** 2 + (z - a.vz) ** 2 < 100 || (x - b.vx) ** 2 + (z - b.vz) ** 2 < 100)) continue; // thinned to a sapling around the fight
      const r = Math.max(OCC.R[i], (OCC.Y1[i] - OCC.Y0[i]) / 2) / (dep * tf); _cv.set(x, y, z).project(_cc);
      if (Math.abs(_cv.x) > 1 + r / _cc.aspect || Math.abs(_cv.y) > 1 + r) continue;
      sc += Math.min(1.5, r * r) * 2.5;
    }
  }
  const B = OCC.box;
  for (let i = 0; i < B.length; i += 6) {
    const x = (B[i] + B[i + 1]) / 2, y = (B[i + 2] + B[i + 3]) / 2, z = (B[i + 4] + B[i + 5]) / 2, dep = (x - cx) * fx + (y - cy) * fy + (z - cz) * fz; if (dep < 0.3 || dep > D * 0.8) continue;
    const r = Math.max(B[i + 1] - B[i], B[i + 3] - B[i + 2], B[i + 5] - B[i + 4]) / 2 / (dep * tf); _cv.set(x, y, z).project(_cc);
    if (Math.abs(_cv.x) > 1 + r / _cc.aspect || Math.abs(_cv.y) > 1 + r) continue;
    sc += Math.min(1.5, r * r) * 2.5;
  }
  return sc;
}
// a camera under the ground, or inside or within a pace and a half of a rock, tree or building, is no use at all
function occNear(cx, cy, cz) {
  let sc = 0; const g = Math.max(GY(cx, cz), GY(cx + 1, cz), GY(cx - 1, cz), GY(cx, cz + 1), GY(cx, cz - 1)); if (cy < g + 1) sc += 60;
  const G = OCC.G, a0 = Math.floor((cx - OCC.gx) / G), b0 = Math.floor((cz - OCC.gz) / G);
  outer: for (let b = b0 - 1; b <= b0 + 1; b++) for (let a = a0 - 1; a <= a0 + 1; a++) {
    if (a < 0 || b < 0 || a >= OCC.gw || b >= OCC.gh) continue; const c = b * OCC.gw + a;
    for (let k = OCC.start[c], e = OCC.start[c + 1]; k < e; k++) { const i = OCC.list[k]; if (Math.hypot(cx - OCC.X[i], cz - OCC.Z[i]) < OCC.R[i] + 1.5 && cy > OCC.Y0[i] - 1.5 && cy < OCC.Y1[i] + 1.5) { sc += 60; break outer; } }
  }
  const B = OCC.box; for (let i = 0; i < B.length; i += 6) if (cx > B[i] - 1.5 && cx < B[i + 1] + 1.5 && cy > B[i + 2] - 1.5 && cy < B[i + 3] + 1.5 && cz > B[i + 4] - 1.5 && cz < B[i + 5] + 1.5) { sc += 60; break; }
  const [q, r] = wAx(cx, cz), h = hexAt(q, r); if (h && (h.big || SIGHT_H[h.t]) && GY(cx, cz) + (h.big ? 6 : SIGHT_H[h.t]) > cy - 0.5) sc += 30;
  return sc;
}
// the duel sets its own camera; it gets the same framing, pulled back if the pair would not fit
{
  const _sd = startDuel;
  startDuel = function (h, b, ...rest) {
    const p = _sd(h, b, ...rest), c = CAM.cine, pl = CINE.plan;
    if (c && pl && pl.a === h && pl.b === b) { c.pitch = pl.pitch; c.dist = Math.max(c.dist, pl.dist); }
    return p;
  };
}
// ---- the setting ----
// sw-set.cine: 'full' (Always), 'big' (Big moments, the default) or 'off'. Older builds saved 'mine' (My attacks),
// which becomes 'big'. Their default was 'full', so a 'full' saved before cv 2 becomes 'big' once.
function cineSetting(set) {
  let c = set && set.cine;
  if (c === 'mine' || !c || (c === 'full' && !(set.cv >= 2))) c = 'big';
  if (!['full', 'big', 'off'].includes(c)) c = 'big';
  return c;
}

// ---- barks: one short line from the striking company, shown under the picture ----
// Pools by kind of company, a few by side, and by what is happening. Written in the house voice (docs/voice.md).
const BARK = {
  pike: ['Lower pikes!', 'Keep the points level.', 'Step. Step. Push.', 'Five points in front of every man.', 'Keep the line straight.', 'Let them try to climb the sarissas.', 'Ranks behind, lean in.', 'Nobody gets past the points.', 'Slow and together, lads.', 'Let them come onto the points.'],
  heavy: ['Shields up. Close in.', 'Shield to shield.', 'Get in close and cut.', 'Push them back!', 'Keep your shield on your neighbour.', 'Stab low, under the rim.', 'All together now!', 'Into them!', 'Don\'t give them room to swing.', 'Feet set. Here we go.'],
  spear: ['Spears level!', 'Lock shields.', 'Overhand. Go for the throat.', 'Step with me.', 'Keep the wall tight.', 'Thrust and pull back.', 'Rims up.', 'One more push!', 'Mind the man on your right.', 'Let them come onto the points.'],
  skirm: ['Throw and fall back!', 'Loose and run.', 'Two javelins each, then go.', 'Put one in every shield.', 'Stay out of reach.', 'Throw!', 'Keep moving.', 'Pick the ones without shields.', 'Grab another and throw again.'],
  missile: ['Nock. Draw. Loose.', 'Aim high, let it drop.', 'Pick your man.', 'Volley!', 'Wait for it. Now.', 'Mind the wind.', 'Count your arrows.', 'Shoot over the front rank.', 'They\'re in range.'],
  sling: ['Let fly!', 'Wind it up and loose.', 'Two turns and let go.', 'Aim at the heads.', 'Plenty of stones here.', 'They\'ll feel that through the bronze.', 'Again!', 'Load and throw. Faster.'],
  cav: ['Wedge on me!', 'Spears down, ride through.', 'At the gallop!', 'Knee to knee.', 'Hit them and wheel off.', 'Lances low.', 'Ride them down!', 'Go for the gap.', 'Keep the horses together.'],
  lcav: ['Get in, throw, get out.', 'Throw and turn!', 'Run them ragged.', 'Circle round. Again.', 'Don\'t stop to fight.', 'Hit the flank.', 'Let the horses do the work.', 'One pass, then away.'],
  chariot: ['Whip them up!', 'Straight through them!', 'Hold on to the rail.', 'Drive! Don\'t slow down.', 'Run them under.', 'Keep the horses straight.', 'Spear ready, we\'re going in fast.', 'Mind the wheels.'],
  ele: ['Forward, forward!', 'Keep him pointed at them.', 'Don\'t let him turn.', 'Goad him on!', 'Tusks first.', 'Up, big one. Go.', 'Hold tight up here.', 'Watch their horses bolt.'],
  siege: ['Wind it back.', 'Loose!', 'Down a hand\'s breadth.', 'Reload. Quick now.', 'Right on them.'],
  hero: ['With me, lads.', 'Keep up.', 'Right. Let\'s get on with it.', 'Stay behind my shield.', 'Don\'t wait for me.', 'I\'ve done this before.'],
  boss: ['Stand with me.', 'Show them how we fight.', 'Hold. Then strike.', 'Watch me, and do the same.', 'Steady. Now.'],
  // sides
  mac: ['We didn\'t walk from Babylon to lose here.', 'Same as at the Granicus, lads.', 'The king is watching.'],
  rom: ['Pila first, then swords.', 'Shields together. Stab from behind them.', 'Hold your place in the line.'],
  car: ['Melqart, stand with us.', 'Show them how Libya fights.', 'Macedonians are just Greeks with longer spears.'],
  syr: ['We beat Athens. We can beat these.', 'Show the Macedonians some real hoplites.', 'Keep the rims together.'],
  merc: ['Earn your pay.', 'Nobody pays us to stand still.', 'Carthage pays for every one of these.'],
  triarii: ['It\'s come to the triarii.', 'Up, old men. Our turn.'],
  sacred: ['We\'re citizens. We don\'t run.', 'The city is watching us.'],
  // what is happening
  kill: ['That\'s them finished.', 'They\'re done.', 'Down they go.', 'Next!', 'Nobody left standing there.', 'That\'s one less.', 'Good work. Close up.', 'Clear. Who\'s next?'],
  crit: ['Right through the gap!', 'Did you see that?', 'Straight through the shield.', 'That one hurt them.', 'Again, same place!', 'Clean hit.'],
  hurt: ['We can\'t take much more.', 'Close up, we\'ve lost men.', 'Hold together. Nearly there.', 'Fill the gaps!', 'Who\'s still on his feet?', 'One more, then we pull back.'],
  counter: ['Brace! Here they come.', 'They came to us. Good.', 'Hit them back!', 'Pay them back.', 'Our turn.', 'Hold, hold. Now!'],
  rout: ['They\'re running!', 'Look at them go.', 'They\'ve broken!', 'Let them run. Stay in line.', 'Hold your places. Let them go.'],
  gen: ['Go for their commander!', 'That\'s the man in charge. Get him.', 'Kill him and they\'ll break.', 'There he is. Push!', 'Get to the commander.'],
};
for (const k in BARK) BARK[k] = BARK[k].map(s => s.replace(/'/g, '\u2019'));
const BK = { el: null, last: '', t0: 0, on: false, timer: 0 };
const BARK_MERC = new Set(['iberian', 'celt', 'campanian', 'slinger', 'numidian']);
function barkKind(u) { return u.hero && u.side === 'A' ? 'hero' : u.boss ? 'boss' : u.t === 'slinger' ? 'sling' : BARK[u.cls] ? u.cls : 'heavy'; }
// what a company would say: by situation, else by its kind with now and then a line of its side
function barkLine(u, sit) {
  let pool;
  if (sit && sit !== 'first' && BARK[sit]) pool = BARK[sit];
  else {
    const k = barkKind(u); pool = BARK[k];
    if (k !== 'hero' && k !== 'boss' && Math.random() < 0.35) { const side = BARK[u.t] || (BARK_MERC.has(u.t) ? BARK.merc : BARK[u.fac]); if (side) pool = side; }
  }
  if (!pool || !pool.length) return null;
  let s = pool[Math.floor(Math.random() * pool.length)]; for (let i = 0; i < 4 && s === BK.last && pool.length > 1; i++) s = pool[Math.floor(Math.random() * pool.length)];
  if (s === BK.last) return null; return s;
}
function barkEl() {
  if (BK.el) return BK.el;
  const st = document.createElement('style'); st.textContent = `
#bark{position:fixed;left:50%;bottom:calc(4.5vh + var(--sb));transform:translate(-50%,50%);z-index:30;pointer-events:none;opacity:0;transition:opacity .35s;text-align:center;white-space:nowrap;font:italic 600 17px/1.2 var(--bd);color:#fff3d6;text-shadow:0 1px 0 #000,0 0 6px rgba(0,0,0,.9)}
#bark.on{opacity:1}
#bark b{font:400 14px var(--hd);font-style:normal;color:var(--gold);margin-right:9px;letter-spacing:.03em}
@media (max-height:500px){#bark{font-size:15px}#bark b{font-size:13px}}
@media (orientation:portrait){#bark{bottom:calc(64px + var(--sb));transform:translateX(-50%);white-space:normal;width:max-content;max-width:88vw;padding:6px 14px 7px;border-radius:12px;background:rgba(18,12,8,.66);border:1px solid rgba(106,80,48,.8);font-size:17px}#bark b{display:block;margin:0 0 2px;font-size:13px}}`;
  document.head.appendChild(st); const el = document.createElement('div'); el.id = 'bark'; el.setAttribute('aria-live', 'polite'); document.body.appendChild(el); BK.el = el; return el;
}
// say it: shown at once, gone after about 1.6 s (or when the scene ends)
function barkSay(u, sit) {
  if (NORENDER || !u || !CAM.cine) return false; const s = barkLine(u, sit); if (!s) return false;
  const el = barkEl(), nm = u.hero && u.side === 'A' ? (GS.heroName || u.name) : u.boss ? u.name : (u.d && u.d.n) || u.name;
  el.innerHTML = `<b>${esc(nm)}</b>\u201c${esc(s)}\u201d`; BK.last = s; BK.on = true; BK.t0 = performance.now(); BK.n = (BK.n || 0) + 1;
  el.classList.add('on'); clearTimeout(BK.timer); BK.timer = setTimeout(barkHide, 1600 / Math.max(1, Math.min(2, SPEED || 1))); return true;
}
function barkHide() { if (!BK.el) return; BK.on = false; clearTimeout(BK.timer); BK.el.classList.remove('on'); }
// before the scene closes, give a fresh line time to be read
async function barkHold() { if (!BK.on) return; const left = 1.1 - (performance.now() - BK.t0) / 1000; if (left > 0.05) await wait(left); }
