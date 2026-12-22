// Everything painted on the pot is drawn here: men, beasts, ships, letters, borders.
// Figures stand about 96 units tall with their feet on y = 0, facing right.
export const DAY = { ink: '#1a100c', clay: '#cf7440', cut: '#e59a63', red: '#8a2434', white: '#f3e4c4', ground: '#c96f3c', dark: '#9d4d25' };
export const NIGHT = { ink: '#d9834c', clay: '#17100d', cut: '#17100d', red: '#a63a3f', white: '#f3e4c4', ground: '#17100d', dark: '#2b1a13' };
const T = Math.PI * 2;

function limb(c, x1, y1, x2, y2, a, b, bulge = 0) {
  const an = Math.atan2(y2 - y1, x2 - x1), s = Math.sin(an), k = Math.cos(an), mx = x1 + (x2 - x1) * .38, my = y1 + (y2 - y1) * .38, w = Math.max(a, b) + bulge;
  c.beginPath(); c.moveTo(x1 + s * a, y1 - k * a); c.quadraticCurveTo(mx + s * w, my - k * w, x2 + s * b, y2 - k * b); c.arc(x2, y2, b, an - T / 4, an + T / 4); c.quadraticCurveTo(mx - s * w, my + k * w, x1 - s * a, y1 + k * a); c.arc(x1, y1, a, an + T / 4, an + T * .75); c.fill();
}
function ik(ax, ay, bx, by, l1, l2, dir) { let dx = bx - ax, dy = by - ay, d = Math.hypot(dx, dy); const m = l1 + l2 - .5; if (d > m) { dx *= m / d; dy *= m / d; d = m; } const a = Math.acos(Math.max(-1, Math.min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))), b = Math.atan2(dy, dx) - a * dir; return [ax + Math.cos(b) * l1, ay + Math.sin(b) * l1, ax + dx, ay + dy]; }
function leg(c, P, hx, hy, fx, fy, back, bare) {
  const [kx, ky, ax, ay] = ik(hx, hy, fx, fy - 4, 25, 25, 1); c.fillStyle = P.ink; limb(c, hx, hy, kx, ky, 8.6, 5, 1.2); limb(c, kx, ky, ax, ay, 4.9, 2.7, 1.6);
  c.beginPath(); c.moveTo(ax - 3.4, ay - 1); c.lineTo(ax - 3, ay + 4.6); c.lineTo(ax + 11, ay + 4.6); c.quadraticCurveTo(ax + 9, ay + 1, ax + 2.6, ay - 1.6); c.fill();
  if (!back && !bare) { c.strokeStyle = P.cut; c.lineWidth = 1.1; const an = Math.atan2(ay - ky, ax - kx); c.beginPath(); c.arc(kx, ky, 3.4, an - 1.9, an + 1.9); c.stroke(); c.beginPath(); c.moveTo(kx + (ax - kx) * .2, ky + (ay - ky) * .2); c.lineTo(kx + (ax - kx) * .85, ky + (ay - ky) * .85); c.stroke(); }
}
function star(c, r, n) { c.beginPath(); for (let i = 0; i < n * 2; i++) { const a = i / n * Math.PI, q = i & 1 ? r * .38 : r; c.lineTo(Math.cos(a) * q, Math.sin(a) * q); } c.fill(); }
const EMB = {
  star: (c, P) => { c.fillStyle = P.white; star(c, 12, 8); c.fillStyle = P.red; c.beginPath(); c.arc(0, 0, 3, 0, T); c.fill(); },
  tanit: (c, P) => { c.fillStyle = P.ink; c.beginPath(); c.arc(0, -6.5, 3.4, 0, T); c.fill(); c.fillRect(-8, -2.6, 16, 2.2); c.beginPath(); c.moveTo(0, -2); c.lineTo(7, 10); c.lineTo(-7, 10); c.fill(); },
  crescent: (c, P) => { c.fillStyle = P.ink; c.beginPath(); c.arc(0, 0, 10, .5, Math.PI - .5); c.arc(0, -5, 9.6, Math.PI - .35, .35, true); c.fill(); },
  ball: (c, P) => { c.fillStyle = P.ink; for (let i = 0; i < 3; i++) { const a = i / 3 * T - T / 4; c.beginPath(); c.arc(Math.cos(a) * 7.4, Math.sin(a) * 7.4, 4, 0, T); c.fill(); } },
  bull: (c, P) => { c.fillStyle = P.ink; c.beginPath(); c.ellipse(0, 3, 4.4, 8, 0, 0, T); c.fill(); c.strokeStyle = P.ink; c.lineWidth = 2.6; c.beginPath(); c.arc(0, -10, 8.4, .35, Math.PI - .35); c.stroke(); },
};
function shield(c, P, x, y, r, sq, kit) {
  c.save(); c.translate(x, y); c.scale(sq, 1); c.fillStyle = P.ink; c.beginPath(); c.arc(0, 0, r + 1.6, 0, T); c.fill(); c.fillStyle = kit.shield === 'white' ? P.white : kit.shield === 'red' ? P.red : P.ink; c.beginPath(); c.arc(0, 0, r - 1.4, 0, T); c.fill(); c.strokeStyle = kit.shield === 'white' ? P.ink : P.cut; c.lineWidth = 1; c.beginPath(); c.arc(0, 0, r - 4, 0, T); c.stroke(); c.scale(r / 20, r / 20); EMB[kit.emb](c, P); c.restore();
}
function head(c, P, x, y, tilt, kit) {
  c.save(); c.translate(x, y); c.rotate(tilt); c.fillStyle = P.ink;
  if (kit.helm === 'none') {
    c.beginPath(); c.ellipse(0, -8, 7.4, 8.4, 0, 0, T); c.fill(); c.beginPath(); c.moveTo(5, -12); c.lineTo(10, -7.4); c.lineTo(6, -5); c.lineTo(5.6, -1); c.lineTo(0, 0); c.fill();
    if (kit.beard) { c.beginPath(); c.moveTo(-2, -3); c.lineTo(8, -4); c.lineTo(7, 6); c.lineTo(1, 4); c.fill(); }
    c.fillStyle = P.white; c.beginPath(); c.ellipse(3.6, -9.6, 2, 1.1, 0, 0, T); c.fill(); if (kit.band) { c.strokeStyle = P[kit.band] || P.red; c.lineWidth = 2.4; c.beginPath(); c.arc(0, -8, 8, -2.9, -.4); c.stroke(); }
  } else {
    // Crest first, so the helmet sits over its foot.
    const h = kit.crestH || 9; c.fillStyle = P[kit.crest] || P.ink; c.beginPath(); c.moveTo(8, -17); c.quadraticCurveTo(4, -19 - h * 1.5, -8, -15 - h); c.quadraticCurveTo(-20, -11, -17, 9); c.quadraticCurveTo(-13, 4, -11.5, -4); c.quadraticCurveTo(-10, -15, 0, -18); c.fill(); c.strokeStyle = P.ink; c.lineWidth = 1.4; c.stroke();
    c.fillStyle = P.ink; c.beginPath(); c.moveTo(-8, 1); c.quadraticCurveTo(-11, -18, 1, -18.6); c.quadraticCurveTo(9, -18, 9.6, -9); c.lineTo(10, -2); c.lineTo(6.6, 3); c.lineTo(4, -4); c.quadraticCurveTo(-2, -2, -3, 3.4); c.fill();
    c.fillStyle = P.white; c.beginPath(); c.ellipse(4.6, -8, 2.7, 1.5, -.1, 0, T); c.fill(); c.fillStyle = P.ink; c.beginPath(); c.arc(5.2, -8, .9, 0, T); c.fill();
    c.strokeStyle = P.cut; c.lineWidth = .9; c.beginPath(); c.arc(-1, -8, 8, -2.6, -.6); c.stroke(); if (kit.gold) { c.strokeStyle = P.white; c.lineWidth = 1.8; c.beginPath(); c.arc(0, -9, 9.4, -2.7, -.3); c.stroke(); }
  } c.restore();
}
// pose: h hip, l lean, f [backx,backy,frontx,fronty], a spear hand, s spear angle, sh shield offset
export function man(c, P, p, kit) {
  const [hx, hy] = p.h, lean = p.l, sx = hx + Math.sin(lean) * 25, sy = hy - Math.cos(lean) * 25, nx = hx + Math.sin(lean) * 31, ny = hy - Math.cos(lean) * 31;
  const spear = q => { if (p.a == null || kit.spear === 0) return; c.save(); c.translate(p.a[0], p.a[1]); c.rotate(p.s); const L = kit.spear || 66, B = kit.butt || 34; c.strokeStyle = P.ink; c.lineWidth = 2.2; c.beginPath(); c.moveTo(-B, 0); c.lineTo(L, 0); c.stroke(); c.fillStyle = P.ink; c.beginPath(); c.moveTo(L + 13, 0); c.lineTo(L + 1, -3.4); c.lineTo(L - 3, 0); c.lineTo(L + 1, 3.4); c.fill(); c.restore(); };
  if (kit.cloak) { c.fillStyle = P[kit.cloak]; c.beginPath(); c.moveTo(nx + 2, ny + 1); c.quadraticCurveTo(nx - 20, ny + 6, hx - 24 - (p.w || 0), hy + 20); c.lineTo(hx - 13, hy + 17); c.lineTo(hx - 9, hy + 24); c.lineTo(hx + 1, hy + 4); c.fill(); c.strokeStyle = P.ink; c.lineWidth = 1.3; c.stroke(); }
  leg(c, P, hx - 1, hy + 1, p.f[0], p.f[1], 1, kit.bare); spear();
  leg(c, P, hx + 1, hy + 1, p.f[2], p.f[3], 0, kit.bare);
  // Kilt and corselet.
  c.save(); c.translate(hx, hy); c.rotate(lean); c.fillStyle = P.ink; c.beginPath(); c.moveTo(-8, -9); c.lineTo(8, -9); c.quadraticCurveTo(12, 3, 14, 12); c.lineTo(-12, 13); c.quadraticCurveTo(-11, 2, -8, -9); c.fill();
  c.fillStyle = P[kit.kilt] || P.red; for (let i = 0; i < 3; i++) { c.beginPath(); c.moveTo(-6 + i * 5, -3); c.lineTo(-3 + i * 5, -3); c.lineTo(-3.6 + i * 6.4, 10.6); c.lineTo(-8 + i * 6.4, 10.6); c.fill(); }
  c.fillStyle = P.ink; c.beginPath(); c.moveTo(-8, -7); c.quadraticCurveTo(-13, -20, -8, -29); c.lineTo(7, -29.5); c.quadraticCurveTo(13, -20, 8, -7); c.fill();
  c.strokeStyle = P.cut; c.lineWidth = 1.1; c.beginPath(); c.moveTo(-8, -8); c.lineTo(8, -8); c.stroke(); c.beginPath(); c.arc(3, -18, 6, .2, 2.4); c.stroke(); c.beginPath(); c.arc(-4, -18, 5, .7, 2.6); c.stroke(); c.restore();
  if (p.a) { const [ex, ey, wx, wy] = ik(sx - 2, sy + 1, p.a[0], p.a[1], 16, 16, -1); c.fillStyle = P.ink; limb(c, sx - 2, sy + 1, ex, ey, 5, 3.6, .8); limb(c, ex, ey, wx, wy, 3.4, 2.4, .5); c.beginPath(); c.arc(wx, wy, 3.2, 0, T); c.fill(); }
  head(c, P, nx + 1, ny, lean * .4 + (p.hd || 0), kit);
  if (p.sh) shield(c, P, hx + p.sh[0], hy + p.sh[1], kit.sr || 19, p.sh[2] || .8, kit);
}
const S = Math.sin, C = Math.cos;
export const POSE = {
  walk: k => { const a = k * T, b = S(a) * 15; return { h: [0, -48 - Math.abs(C(a)) * 2], l: .1, f: [-b, -Math.max(0, C(a)) * 7, b, -Math.max(0, -C(a)) * 7], a: [-8, -62], s: -.12, sh: [11, -14, .78] }; },
  brace: k => ({ h: [-2, -43 + S(k * T) * .8], l: .2, f: [-19, 0, 15, 0], a: [-7, -64 + S(k * T)], s: .02, sh: [15, -15, .72] }),
  lean: k => ({ h: [2, -40 + S(k * T) * 1.2], l: .5, f: [-27 + S(k * T) * 2, 0, 12, 0], a: [0, -59], s: .08, sh: [23, -15, .62] }),
  thrust: k => { const e = k < .4 ? -k * 18 : -7 + Math.sin((k - .4) / .6 * Math.PI) * 27; return { h: [e * .25, -42], l: .2 + e * .012, f: [-20, 0, 17, 0], a: [-6 + e, -66 + e * .25], s: .06, sh: [16, -14, .72] }; },
  run: k => { const a = k * T, b = S(a) * 21; return { h: [0, -48 - Math.abs(S(a)) * 4], l: .32, f: [-b - 3, -Math.max(0, C(a)) * 15, b + 2, -Math.max(0, -C(a)) * 15], a: [12 + b * .5, -66], s: 0, sh: null, hd: -.5 }; },
  fall: k => { const q = Math.min(1, k); return { h: [-6 * q, -44 + 36 * q * q], l: -.2 - 1.32 * q * q, f: [-4 + 6 * q, 0, 13 + 14 * q, -2 * q], a: [-16 - 16 * q, -66 + 58 * q * q], s: -.4 - q * .9, sh: q > .55 ? null : [12, -14 + q * 14, .8] }; },
  stand: k => ({ h: [0, -48 + S(k * T) * .5], l: .02, f: [-6, 0, 7, 0], a: [16, -58], s: -T / 4, sh: [-3, -14, .9] }),
};
export const KIT = {
  menon: { shield: 'red', emb: 'star', crest: 'red', crestH: 15, kilt: 'white', cloak: 'white', helm: 1, spear: 74, butt: 40 },
  mine2: { shield: 'red', emb: 'star', crest: 'ink', kilt: 'red', helm: 1, spear: 74, butt: 40 },
  punic: { shield: 'white', emb: 'tanit', crest: 'white', kilt: 'white', helm: 1, spear: 52 },
  libyan: { shield: 'white', emb: 'crescent', crest: 'ink', kilt: 'white', helm: 1, spear: 52 },
  elym: { shield: 'white', emb: 'ball', crest: 'white', kilt: 'red', helm: 'none', band: 'white', bare: 1, beard: 1, spear: 48 },
  tribe: { shield: 'white', emb: 'bull', crest: 'ink', kilt: 'white', helm: 'none', band: 'white', bare: 1, spear: 44, sr: 14 },
  band: { shield: 'white', emb: 'tanit', crest: 'red', crestH: 14, kilt: 'white', helm: 1, gold: 1, cloak: 'white', spear: 58 },
  rider: { shield: 'white', emb: 'ball', crest: 'ink', kilt: 'white', helm: 'none', band: 'white', bare: 1, spear: 50 },
  king: { shield: 'white', emb: 'star', crest: 'white', crestH: 16, kilt: 'white', helm: 1, gold: 1, cloak: 'red', spear: 80, butt: 40 },
  capt: { shield: 'white', emb: 'bull', crest: 'red', crestH: 18, kilt: 'red', helm: 1, gold: 1, cloak: 'white', spear: 56 },
};

function horse(c, P, k, kit, col = 'ink') {
  const a = k * T; c.fillStyle = P[col]; const L = (x, f, back) => { const s = S(a + f) * 26, u = Math.max(0, C(a + f)) * 14; const [kx, ky, ax, ay] = ik(x, -46, x + s, -4 - u, 22, 24, back ? -1 : 1); limb(c, x, -48, kx, ky, 8, 4, 1); limb(c, kx, ky, ax, ay, 3.6, 2, .4); c.beginPath(); c.ellipse(ax + 2, ay + 2, 4, 2.6, 0, 0, T); c.fill(); };
  L(-28, 0, 1); L(26, 2.4, 0); L(-23, .8, 1); L(31, 3.2, 0);
  c.beginPath(); c.moveTo(-38, -58); c.quadraticCurveTo(-34, -74, -8, -68); c.quadraticCurveTo(14, -66, 24, -74); c.quadraticCurveTo(32, -94, 44, -100); c.lineTo(46, -106); c.lineTo(50, -100); c.lineTo(66, -84); c.lineTo(62, -78); c.lineTo(50, -84); c.quadraticCurveTo(46, -64, 36, -50); c.quadraticCurveTo(20, -40, -10, -44); c.quadraticCurveTo(-38, -38, -38, -58); c.fill();
  c.strokeStyle = P[col]; c.lineWidth = 5; c.lineCap = 'round'; c.beginPath(); c.moveTo(-36, -64); c.quadraticCurveTo(-54, -66, -58, -40 + S(a) * 5); c.stroke();
  c.strokeStyle = P.red; c.lineWidth = 3.4; c.beginPath(); c.moveTo(42, -102); c.quadraticCurveTo(28, -92, 24, -74); c.stroke(); c.strokeStyle = P.cut; c.lineWidth = 1.1; c.beginPath(); c.moveTo(52, -98); c.lineTo(56, -80); c.moveTo(30, -56); c.quadraticCurveTo(22, -62, 24, -72); c.stroke(); c.fillStyle = P.white; c.beginPath(); c.arc(52, -94, 1.6, 0, T); c.fill();
  if (kit) { c.save(); c.translate(-6, -22); man(c, P, { h: [0, -46], l: .22, f: [4, -14, 13, -17], a: [-4, -62], s: .08, sh: null, w: 14 }, kit); c.restore(); }
}
function elephant(c, P, k, mad) {
  const a = k * T; const L = (x, f) => { const s = S(a + f) * 11, u = Math.max(0, C(a + f)) * 7; c.fillStyle = P.ink; limb(c, x, -56, x + s * .5, -28 - u * .5, 17, 12); limb(c, x + s * .5, -30 - u * .5, x + s, -9 - u, 12, 10.5); c.beginPath(); c.ellipse(x + s + 1, -5 - u, 13, 5.5, 0, 0, T); c.fill(); c.strokeStyle = P.cut; c.lineWidth = 1.2; for (let i = 0; i < 3; i++) { c.beginPath(); c.arc(x + s + 9 - i * 6, -2 - u, 2.6, Math.PI, 0); c.stroke(); } };
  L(-38, 0); L(30, 2.1); c.fillStyle = P.ink; c.beginPath(); c.moveTo(-66, -72); c.bezierCurveTo(-66, -128, 0, -132, 34, -116); c.bezierCurveTo(52, -106, 48, -62, 34, -48); c.bezierCurveTo(4, -38, -40, -38, -58, -50); c.fill(); L(-52, 3.3); L(18, 5.2);
  const up = mad ? -1 : S(a) * .25; c.fillStyle = P.ink; c.beginPath(); c.ellipse(52, -104, 27, 29, .2, 0, T); c.fill();
  c.strokeStyle = P.ink; c.lineCap = 'round'; const tr = mad ? [[70, -96], [96, -84], [104, -120], [92, -140]] : [[70, -92], [88, -70], [80, -40], [92 + up * 14, -24]]; for (let i = 0; i <= 14; i++) { const t = i / 14, u = 1 - t, x = u * u * u * tr[0][0] + 3 * u * u * t * tr[1][0] + 3 * u * t * t * tr[2][0] + t * t * t * tr[3][0], y = u * u * u * tr[0][1] + 3 * u * u * t * tr[1][1] + 3 * u * t * t * tr[2][1] + t * t * t * tr[3][1]; c.beginPath(); c.arc(x, y, 11 - t * 7.5, 0, T); c.fill(); }
  c.fillStyle = P.white; c.strokeStyle = P.ink; c.lineWidth = 1; c.beginPath(); c.moveTo(66, -84); c.quadraticCurveTo(86, -62, 108, -76); c.quadraticCurveTo(90, -54, 63, -74); c.fill(); c.stroke();
  c.strokeStyle = P.cut; c.lineWidth = 1.5; c.beginPath(); c.moveTo(36, -124); c.bezierCurveTo(12, -124, 6, -84, 26, -70); c.bezierCurveTo(40, -72, 48, -92, 44, -116); c.stroke(); c.beginPath(); c.moveTo(-40, -60); c.quadraticCurveTo(-30, -80, -44, -96); c.stroke(); c.fillStyle = P.white; c.beginPath(); c.ellipse(63, -110, 3.4, 2, 0, 0, T); c.fill(); c.fillStyle = P.ink; c.beginPath(); c.arc(63.6, -110, 1.1, 0, T); c.fill();
  c.strokeStyle = P.ink; c.lineWidth = 3; c.beginPath(); c.moveTo(-65, -84); c.quadraticCurveTo(-78, -66, -72, -44 + up * 6); c.stroke();
  // Cloth, tower, two men in it.
  c.fillStyle = P.red; c.beginPath(); c.moveTo(-44, -116); c.lineTo(8, -122); c.lineTo(12, -72); c.lineTo(-40, -70); c.fill(); c.strokeStyle = P.white; c.lineWidth = 2.4; c.beginPath(); c.moveTo(-39, -76); c.lineTo(11, -78); c.stroke(); c.fillStyle = P.white; c.save(); c.translate(-15, -94); star(c, 9, 8); c.restore();
  for (const x of [-32, -8]) { c.save(); c.translate(x, -124); c.scale(.62, .62); if (!mad || x < -20) man(c, P, { h: [0, -18], l: .1, f: [-3, 6, 5, 6], a: [-10, -44], s: -.2, sh: null }, KIT.libyan); c.restore(); }
  c.fillStyle = P.ink; c.fillRect(-46, -146, 54, 28); c.strokeStyle = P.cut; c.lineWidth = 1.2; for (let i = 0; i < 4; i++) c.strokeRect(-44 + i * 13, -143, 11, 22);
}
function lion(c, P, k) {
  const a = k * T, body = q => { const L = (x, f, b) => { const s = S(a + f) * 18; const [kx, ky, ax, ay] = ik(x, -34, x + s, -4 - Math.max(0, C(a + f)) * 8, 17, 17, b ? -1 : 1); limb(c, x, -34, kx, ky, 8 + q, 4.4 + q, 1); limb(c, kx, ky, ax, ay, 4 + q, 3 + q, 0); c.beginPath(); c.ellipse(ax + 4, ay + 2, 7 + q, 3 + q, 0, 0, T); c.fill(); };
    L(-32, 0, 1); L(24, 2.6); L(-26, 3.1, 1); L(31, 5.4); c.beginPath(); c.moveTo(-42, -44); c.bezierCurveTo(-36, -62, 0, -50, 28, -60); c.lineTo(34, -32); c.bezierCurveTo(6, -22, -10, -38, -34, -28); c.closePath(); c.fill(); if (q) c.stroke();
    c.save(); c.strokeStyle = c.fillStyle; c.lineWidth = 3.4 + q * 2; c.lineCap = 'round'; c.beginPath(); c.moveTo(-40, -44); c.bezierCurveTo(-66, -40, -52, -78, -70, -76 + S(a) * 4); c.stroke(); c.restore(); c.beginPath(); c.arc(-71, -77 + S(a) * 4, 4.4 + q, 0, T); c.fill(); };
  c.fillStyle = c.strokeStyle = P.ink; c.lineWidth = 5; body(2.6); c.fillStyle = P.white; body(0);
  c.fillStyle = P.red; c.strokeStyle = P.ink; c.lineWidth = 1.4; for (let i = 0; i < 13; i++) { const b = i / 13 * T; c.beginPath(); c.moveTo(34 + C(b) * 10, -56 + S(b) * 10); c.quadraticCurveTo(34 + C(b + .1) * 26, -56 + S(b + .1) * 26, 34 + C(b + .42) * 28, -56 + S(b + .42) * 28); c.lineTo(34 + C(b + .5) * 10, -56 + S(b + .5) * 10); c.fill(); c.stroke(); }
  c.fillStyle = P.white; c.beginPath(); c.arc(40, -56, 13, 0, T); c.fill(); c.beginPath(); c.moveTo(46, -67); c.lineTo(64, -57); c.lineTo(62, -52); c.lineTo(50, -51); c.lineTo(61, -44); c.lineTo(50, -41); c.lineTo(38, -46); c.fill(); c.stroke(); c.fillStyle = P.ink; c.beginPath(); c.arc(48, -60, 2, 0, T); c.fill(); c.beginPath(); c.arc(63, -56, 2.4, 0, T); c.fill(); c.lineWidth = 1.4; c.beginPath(); c.moveTo(-28, -38); c.quadraticCurveTo(-22, -46, -28, -52); c.moveTo(14, -34); c.quadraticCurveTo(8, -44, 14, -52); c.stroke();
}
function ox(c, P, k) {
  const a = k * T; const L = (x, f) => { const s = S(a + f) * 8; c.fillStyle = P.ink; limb(c, x, -36, x + s * .4, -18, 7, 4); limb(c, x + s * .4, -18, x + s, -4, 3.8, 3); c.beginPath(); c.ellipse(x + s + 2, -2.4, 5, 2.8, 0, 0, T); c.fill(); };
  L(-26, 0); L(22, 2); c.fillStyle = P.white; c.strokeStyle = P.ink; c.lineWidth = 1.8; c.beginPath(); c.moveTo(-36, -52); c.bezierCurveTo(-30, -66, 6, -58, 24, -68); c.bezierCurveTo(42, -64, 42, -40, 28, -32); c.bezierCurveTo(8, -24, -18, -26, -34, -32); c.closePath(); c.fill(); c.stroke(); L(-31, 3); L(28, 5);
  c.fillStyle = P.white; c.beginPath(); c.moveTo(32, -66); c.lineTo(48, -62); c.lineTo(58, -42); c.lineTo(50, -38); c.lineTo(38, -46); c.closePath(); c.fill(); c.stroke(); c.lineWidth = 3; c.lineCap = 'round'; c.beginPath(); c.moveTo(44, -64); c.quadraticCurveTo(50, -80, 62, -74); c.stroke(); c.fillStyle = P.ink; c.beginPath(); c.arc(46, -56, 1.9, 0, T); c.fill(); c.beginPath(); c.moveTo(-36, -50); c.quadraticCurveTo(-46, -40, -42, -22); c.lineWidth = 2.4; c.stroke(); c.fillStyle = P.red; c.beginPath(); c.arc(-4, -48, 5, 0, T); c.fill();
}
function chariot(c, P, k) { c.save(); c.translate(52, 0); c.scale(.92, .92); horse(c, P, k); c.translate(-5, -5); horse(c, P, k + .35, null, 'white'); c.restore(); c.save(); c.translate(-54, -28); c.save(); c.translate(-2, -4); man(c, P, { h: [0, -34], l: .24, f: [-6, -2, 9, -2], a: [20, -52], s: -.5, sh: null, w: 8 }, { ...KIT.capt, spear: 30 }); c.restore(); c.fillStyle = P.ink; c.beginPath(); c.moveTo(-20, 2); c.quadraticCurveTo(20, 4, 22, -30); c.lineTo(17, -30); c.quadraticCurveTo(14, -4, -20, -4); c.fill(); c.strokeStyle = P.ink; c.lineWidth = 3; c.beginPath(); c.moveTo(10, 0); c.lineTo(86, -28); c.stroke(); c.lineWidth = 3.4; c.beginPath(); c.arc(0, 8, 19, 0, T); c.stroke(); c.lineWidth = 2; for (let i = 0; i < 4; i++) { const b = k * T * -1 + i * T / 8; c.beginPath(); c.moveTo(C(b) * 19, 8 + S(b) * 19); c.lineTo(-C(b) * 19, 8 - S(b) * 19); c.stroke(); } c.fillStyle = P.white; c.beginPath(); c.moveTo(0, 5); c.lineTo(34 * C(k * T), 8 + 6 * S(k * T)); c.lineTo(0, 11); c.fill(); c.restore(); }
export const BEAST = { elephant, lion, ox, chariot, horse };

export function ship(c, P, k = 0, fire = 0) { // about 200 wide, water line y = 0
  c.fillStyle = P.ink; c.beginPath(); c.moveTo(-98, -14); c.quadraticCurveTo(-112, -40, -88, -56); c.quadraticCurveTo(-96, -34, -76, -20); c.lineTo(78, -18); c.lineTo(88, -36); c.lineTo(94, -34); c.lineTo(92, -12); c.lineTo(112, -6); c.lineTo(92, 0); c.lineTo(-80, 0); c.fill(); c.fillStyle = P.white; c.beginPath(); c.ellipse(80, -9, 6, 3.4, 0, 0, T); c.fill(); c.fillStyle = P.ink; c.beginPath(); c.arc(81, -9, 1.8, 0, T); c.fill(); c.strokeStyle = P.cut; c.lineWidth = 1.4; c.beginPath(); c.moveTo(-84, -12); c.lineTo(70, -11); c.stroke();
  c.strokeStyle = P.ink; c.lineWidth = 1.8; for (let i = 0; i < 12; i++) { const b = S(k * T) * 7; c.beginPath(); c.moveTo(-66 + i * 11, -4); c.lineTo(-76 + i * 11 + b, 13); c.stroke(); }
  c.lineWidth = 3; c.beginPath(); c.moveTo(-4, -16); c.lineTo(-4, -92); c.stroke(); if (!fire) { c.fillStyle = P.white; c.strokeStyle = P.ink; c.lineWidth = 1.6; c.beginPath(); c.moveTo(-42, -86); c.lineTo(36, -86); c.quadraticCurveTo(52, -58, 32, -32); c.lineTo(-44, -32); c.quadraticCurveTo(-26, -58, -42, -86); c.fill(); c.stroke(); c.fillStyle = P.red; c.save(); c.translate(2, -59); star(c, 15, 8); c.restore(); } else for (let i = 0; i < 9; i++) { const x = -70 + i * 17, h = 34 + S(k * T * 2 + i * 2) * 13 + (i % 3) * 9; c.fillStyle = i & 1 ? P.red : P.white; c.beginPath(); c.moveTo(x - 9, -16); c.quadraticCurveTo(x - 10, -h * .7, x + 3 + S(k * T + i) * 4, -20 - h); c.quadraticCurveTo(x + 11, -h * .5, x + 9, -16); c.fill(); }
}

// Painters wrote names beside their figures. These letters are strokes, so no Greek font has to load.
const G = { Α: [[0, 10, 3.5, 0, 7, 10], [1.4, 6.6, 5.6, 6.6]], Β: [[0, 0, 0, 10, 4, 9.6, 5.6, 7.4, 4, 5, 0, 4.8, 4, 4.6, 5, 2.4, 3.6, .2, 0, 0]], Γ: [[0, 10, 0, 0, 5, 0]], Δ: [[0, 10, 3.5, 0, 7, 10, 0, 10]], Ε: [[5, 0, 0, 0, 0, 10, 5, 10], [0, 5, 4, 5]], Η: [[0, 0, 0, 10], [6, 0, 6, 10], [0, 5, 6, 5]], Θ: [[3, 0, 0, 5, 3, 10, 6, 5, 3, 0], [3, 4.6, 3, 5.4]], Ι: [[1, 0, 1, 10]], Κ: [[0, 0, 0, 10], [5.4, 0, 0, 5, 5.6, 10]], Λ: [[0, 10, 3.5, 0, 7, 10]], Μ: [[0, 10, 1, 0, 4, 6, 7, 0, 8, 10]], Ν: [[0, 10, 0, 0, 6, 10, 6, 0]], Ξ: [[0, 0, 6, 0], [1, 5, 5, 5], [0, 10, 6, 10]], Ο: [[3, 1, 0, 5, 3, 9.6, 6, 5, 3, 1]], Π: [[0, 10, 0, 0, 6, 0, 6, 10]], Ρ: [[0, 10, 0, 0, 5, .6, 5, 4.4, 0, 5]], Σ: [[5.4, 0, 0, 0, 3.4, 5, 0, 10, 5.4, 10]], Τ: [[0, 0, 6, 0], [3, 0, 3, 10]], Υ: [[0, 0, 3, 5, 6, 0], [3, 5, 3, 10]], Φ: [[3, 0, 3, 10], [3, 2, 0, 5, 3, 8, 6, 5, 3, 2]], Χ: [[0, 0, 6, 10], [6, 0, 0, 10]], Ω: [[0, 10, 2, 9, 0, 4, 3.4, 0, 7, 4, 5, 9, 7, 10]] };
export function greek(c, s, x, y, h, col, gap = 1.5) { c.save(); c.translate(x, y); c.scale(h / 10, h / 10); c.strokeStyle = col; c.lineWidth = 1.5; c.lineCap = c.lineJoin = 'round'; let px = 0; for (const ch of s) { if (ch === ' ') { px += 5; continue; } let w = 0; for (const l of G[ch] || []) { c.beginPath(); for (let i = 0; i < l.length; i += 2) { c.lineTo(px + l[i], l[i + 1]); w = Math.max(w, l[i]); } c.stroke(); } px += w + gap; } c.restore(); return px * h / 10; }
export function greekW(s, h, gap = 1.5) { let px = 0; for (const ch of s) { if (ch === ' ') { px += 5; continue; } let w = 0; for (const l of G[ch] || []) for (let i = 0; i < l.length; i += 2) w = Math.max(w, l[i]); px += w + gap; } return px * h / 10; }

export function meander(c, x, y, w, h, fg, bg) { c.fillStyle = bg; c.fillRect(x, y, w, h); const u = (h - 4) / 5, n = Math.max(1, Math.round(w / (u * 6))), k = w / (n * 6 * u); c.save(); c.translate(x, y + 2); c.scale(k, 1); c.fillStyle = fg; for (let i = 0; i < n; i++) { const a = i * 6 * u; c.fillRect(a, 0, u, 5 * u); c.fillRect(a, 0, 5 * u, u); c.fillRect(a + 4 * u, 0, u, 4 * u); c.fillRect(a + 2 * u, 3 * u, 3 * u, u); c.fillRect(a + 2 * u, 2 * u, u, u); c.fillRect(a, 4 * u + u * .0, u, u); c.fillRect(a + 5 * u, 4.2 * u, u, .8 * u); c.fillRect(a, 4.2 * u, 6 * u, .8 * u); } c.restore(); }
export function tongues(c, x, y, w, h, P) { const n = Math.round(w / (h * .62)), u = w / n; for (let i = 0; i < n; i++) { c.fillStyle = i % 2 ? P.red : P.ink; c.beginPath(); c.moveTo(x + i * u + 1, y); c.lineTo(x + (i + 1) * u - 1, y); c.lineTo(x + (i + 1) * u - 1, y + h * .55); c.arc(x + (i + .5) * u, y + h * .55, u / 2 - 1, 0, Math.PI); c.fill(); } }
export function rays(c, x, y, w, h, col) { const n = Math.round(w / (h * .5)), u = w / n; c.fillStyle = col; for (let i = 0; i < n; i++) { c.beginPath(); c.moveTo(x + i * u, y + h); c.lineTo(x + (i + .5) * u, y); c.lineTo(x + (i + 1) * u, y + h); c.fill(); } }
export function palmette(c, x, y, r, P) { c.save(); c.translate(x, y); for (let i = -4; i <= 4; i++) { c.save(); c.rotate(i * .33); c.fillStyle = i & 1 ? P.red : P.ink; c.beginPath(); c.ellipse(0, -r * (.68 - Math.abs(i) * .035), r * .1, r * .36, 0, 0, T); c.fill(); c.restore(); } c.fillStyle = P.ink; c.beginPath(); c.arc(0, 0, r * .2, Math.PI, 0); c.fill(); c.restore(); }
