// The room, in red-figure. Faces about 100 units square, looking right.
import { NIGHT } from './fig.js';
const C = NIGHT.ink, K = NIGHT.clay, W = NIGHT.white, R = '#a63a3f', T = Math.PI * 2;
const NOSE = { menon: [30, 7], korax: [22, -2], philinna: [25, 0], dexias: [28, 3], arishat: [27, 2], alex: [26, 1] };
export function bust(c, who, o = {}) { // o: talk 0..1, eye 0..2, lean -1..1, blink
  const [nx, drop] = NOSE[who], j = (o.talk || 0) * 4; c.save(); c.translate(50, 60); c.rotate((o.lean || 0) * .12); c.lineCap = c.lineJoin = 'round';
  // Shoulders and cloak.
  c.fillStyle = C; c.beginPath(); c.moveTo(-10, 14); c.lineTo(12, 16); c.quadraticCurveTo(14, 26, 32, 32); c.lineTo(38, 46); c.lineTo(-42, 46); c.quadraticCurveTo(-36, 28, -12, 24); c.fill();
  c.strokeStyle = K; c.lineWidth = 1.7; for (let i = 0; i < 4; i++) { c.beginPath(); c.moveTo(-26 + i * 12, 29 + (i & 1) * 3); c.quadraticCurveTo(-20 + i * 13, 38, -30 + i * 17, 47); c.stroke(); }
  if (who === 'menon' || who === 'arishat') { c.fillStyle = R; c.beginPath(); c.moveTo(-13, 23); c.quadraticCurveTo(4, 32, 13, 21); c.lineTo(18, 28); c.quadraticCurveTo(2, 41, -18, 29); c.fill(); }
  const hairBack = () => { c.fillStyle = who === 'menon' ? W : K; c.strokeStyle = C; c.lineWidth = 1.5;
    if (who === 'korax') { for (let i = 0; i < 13; i++) { const a = -3.5 + i * .23; c.beginPath(); c.arc(Math.cos(a) * 25 - 3, Math.sin(a) * 26 - 12, 7, 0, T); c.fill(); c.stroke(); } c.beginPath(); c.arc(-4, -13, 24, 0, T); c.fill(); }
    if (who === 'arishat') { c.beginPath(); c.moveTo(12, -36); c.bezierCurveTo(-28, -50, -40, -12, -30, 34); c.lineTo(-8, 30); c.lineTo(-6, -8); c.fill(); c.stroke(); }
    if (who === 'philinna') { c.beginPath(); c.arc(-28, -22, 13, 0, T); c.fill(); c.stroke(); c.beginPath(); c.arc(-4, -14, 25, 0, T); c.fill(); c.stroke(); }
    if (who === 'dexias') { c.beginPath(); c.arc(-5, -11, 25, 1.6, 5.2); c.fill(); c.stroke(); } };
  hairBack();
  // Face.
  c.fillStyle = C; c.beginPath(); c.moveTo(-14, 18); c.quadraticCurveTo(-24, -2, -20, -18); c.quadraticCurveTo(-16, -37, 4, -37); c.quadraticCurveTo(17, -36, 18, -22); c.lineTo(19, -17); c.lineTo(nx, -7 + drop); c.quadraticCurveTo(nx - 1, -1 + drop * .5, 19, -1); c.lineTo(22, 3); c.lineTo(18, 5.5); c.lineTo(21.4, 8.5 + j); c.lineTo(17, 11 + j); c.quadraticCurveTo(21, 19 + j, 12, 20 + j); c.quadraticCurveTo(4, 21, 11, 26); c.lineTo(-14, 26); c.fill();
  c.strokeStyle = K; c.lineWidth = 1.6; c.beginPath(); c.moveTo(18, 5.8 + j * .4); c.lineTo(12.5, 6 + j * .5); c.stroke(); if (j > 1) { c.fillStyle = K; c.beginPath(); c.ellipse(17, 6 + j * .5, 3.6, j * .55, 0, 0, T); c.fill(); }
  c.beginPath(); c.arc(17.4, -2.4, 2.6, 1.2, 3.2); c.stroke();
  // Ear, eye, brow.
  c.beginPath(); c.arc(-8, -7, 4.6, 1.2, 5.6); c.stroke();
  const e = o.blink ? 0 : (o.eye ?? 1); c.fillStyle = W; c.beginPath(); c.ellipse(10, -14, 6, Math.max(.4, 3 * e), -.08, 0, T); c.fill(); c.stroke(); if (e > .2) { c.fillStyle = K; c.beginPath(); c.arc(12, -14, 2 + (e > 1.3 ? -.4 : 0), 0, T); c.fill(); }
  c.lineWidth = 2.3; c.beginPath(); c.moveTo(1.5, -20 - e * 1.6); c.quadraticCurveTo(10, -25 - e * 2.6, 18, -20.4 - e * 1.4); c.stroke(); c.lineWidth = 1.5;
  if (who === 'menon') {
    c.fillStyle = W; c.beginPath(); c.moveTo(-9, 1); c.quadraticCurveTo(2, 6, 11, 0); c.lineTo(20, 1.6); c.lineTo(15, 5); c.lineTo(13, 7 + j * .6); c.lineTo(19, 11 + j); c.quadraticCurveTo(24, 28 + j, 9, 38 + j * .6); c.quadraticCurveTo(-9, 32, -12, 6); c.fill(); c.strokeStyle = K; for (let i = 0; i < 5; i++) { c.beginPath(); c.moveTo(-6 + i * 5, 9 + i * .6); c.quadraticCurveTo(-4 + i * 5, 20, 1 + i * 3, 31); c.stroke(); }
    c.fillStyle = W; c.beginPath(); c.moveTo(-12, 0); c.quadraticCurveTo(-29, 2, -26, -20); c.quadraticCurveTo(-20, -24, -15, -20); c.quadraticCurveTo(-16, -8, -9, -12); c.fill(); c.stroke(); c.beginPath(); c.moveTo(5, -30); c.quadraticCurveTo(12, -32, 16, -28); c.moveTo(6, -26.6); c.quadraticCurveTo(12, -28, 17, -25); c.stroke(); c.strokeStyle = R; c.lineWidth = 2; c.beginPath(); c.moveTo(-3, -33); c.lineTo(6, -9); c.stroke();
  } else if (who === 'dexias') {
    c.fillStyle = K; c.strokeStyle = C; c.beginPath(); c.moveTo(-14, -3); c.quadraticCurveTo(0, 6, 10, .6); c.lineTo(19, 2); c.lineTo(13, 6); c.lineTo(18, 10 + j); c.quadraticCurveTo(25, 26 + j, 13, 34 + j * .5); c.quadraticCurveTo(-8, 26, -16, -3); c.fill(); c.stroke(); for (let i = 0; i < 4; i++) { c.beginPath(); c.moveTo(-3 + i * 5, 10); c.lineTo(3 + i * 4, 27); c.stroke(); }
    c.fillStyle = W; c.strokeStyle = K; c.beginPath(); c.moveTo(-31, -19); c.quadraticCurveTo(-22, -56, 2, -58); c.quadraticCurveTo(20, -46, 23, -24); c.quadraticCurveTo(-4, -34, -31, -19); c.fill(); c.stroke(); c.beginPath(); c.moveTo(-27, -26); c.quadraticCurveTo(-4, -40, 21, -30); c.stroke();
  } else if (who === 'philinna') {
    c.fillStyle = K; c.strokeStyle = C; c.beginPath(); c.moveTo(17, -28); c.quadraticCurveTo(12, -43, -6, -40); c.quadraticCurveTo(-30, -34, -24, -8); c.quadraticCurveTo(-16, -14, -8, -14); c.quadraticCurveTo(2, -28, 17, -28); c.fill(); c.stroke(); c.strokeStyle = W; c.lineWidth = 3.6; c.beginPath(); c.moveTo(15, -32); c.quadraticCurveTo(-6, -34, -20, -14); c.stroke(); c.strokeStyle = R; c.lineWidth = 1.6; c.beginPath(); c.moveTo(12, -31); c.quadraticCurveTo(-6, -32, -18, -16); c.stroke(); c.fillStyle = W; c.beginPath(); c.arc(-8, 2, 2.8, 0, T); c.fill();
  } else if (who === 'korax') {
    c.fillStyle = K; c.strokeStyle = C; for (let i = 0; i < 8; i++) { const a = -2.9 + i * .31; c.beginPath(); c.arc(Math.cos(a) * 20 + 1, Math.sin(a) * 19 - 16, 6.6, 0, T); c.fill(); c.stroke(); } c.strokeStyle = K; c.lineWidth = 1; for (const [x, y] of [[13, -5], [9, -3], [15, -8]]) { c.beginPath(); c.arc(x, y, .6, 0, T); c.stroke(); }
  } else if (who === 'alex') { c.fillStyle = K; c.strokeStyle = C; c.lineWidth = 1.5; for (const [x, y, a, z] of [[-24, 6, .3, 9], [-28, -6, 0, 10], [-27, -20, -.4, 10], [-19, -32, -.8, 10], [-6, -39, -1.2, 10], [8, -41, -1.7, 9], [15, -35, -2.3, 8], [-14, -16, -.5, 10], [-8, -27, -1, 10], [4, -31, -1.6, 8], [-17, -3, .1, 9]]) { c.save(); c.translate(x, y); c.rotate(a); c.beginPath(); c.moveTo(z, -5); c.quadraticCurveTo(-z, -9, -z - 3, 3); c.quadraticCurveTo(-2, 0, 2, 8); c.quadraticCurveTo(z + 2, 5, z, -5); c.fill(); c.stroke(); c.restore(); }
  } else if (who === 'arishat') {
    c.fillStyle = K; c.strokeStyle = C; c.beginPath(); c.moveTo(18, -26); c.quadraticCurveTo(12, -45, -8, -41); c.quadraticCurveTo(-30, -34, -26, 8); c.quadraticCurveTo(-12, 4, -12, -14); c.quadraticCurveTo(0, -30, 18, -26); c.fill(); c.stroke(); c.fillStyle = R; c.beginPath(); c.moveTo(16, -33); c.quadraticCurveTo(6, -52, -14, -46); c.quadraticCurveTo(-42, -38, -38, 30); c.lineTo(-29, 34); c.quadraticCurveTo(-32, -24, -8, -37); c.quadraticCurveTo(8, -40, 16, -33); c.fill(); c.strokeStyle = K; c.stroke(); c.fillStyle = W; for (let i = 0; i < 4; i++) { c.beginPath(); c.arc(-8, 1 + i * 4.6, 2.5 - i * .3, 0, T); c.fill(); }
  }
  c.restore();
}
// A two-handled cup. fill 0..1
export function cup(c, fill, t = 0, n = 12) {
  c.save(); c.translate(50, 44); c.lineCap = 'round'; c.strokeStyle = C; c.lineWidth = 4.4; for (const s of [-1, 1]) { c.beginPath(); c.moveTo(s * 33, -4); c.bezierCurveTo(s * 55, -22, s * 52, 6, s * 26, 12); c.stroke(); }
  const bowl = () => { c.beginPath(); c.moveTo(-37, -17); c.lineTo(37, -17); c.bezierCurveTo(34, 14, 12, 21, 0, 21); c.bezierCurveTo(-12, 21, -34, 14, -37, -17); }; c.fillStyle = '#3a2218'; bowl(); c.fill(); c.save(); bowl(); c.clip(); const y = 21 - fill * 37; c.fillStyle = '#8a1f38'; c.beginPath(); c.moveTo(-40, 24); for (let x = -40; x <= 40; x += 5) c.lineTo(x, y + Math.sin(x * .14 + t * 3) * 1.4); c.lineTo(40, 24); c.fill(); c.strokeStyle = 'rgba(243,228,196,.5)'; c.lineWidth = 1.4; c.beginPath(); for (let x = -40; x <= 40; x += 5) c.lineTo(x, y + Math.sin(x * .14 + t * 3) * 1.4); c.stroke(); c.restore();
  c.strokeStyle = C; c.lineWidth = 3; bowl(); c.closePath(); c.stroke(); c.fillStyle = C; c.beginPath(); c.moveTo(-5, 21); c.lineTo(5, 21); c.lineTo(5, 33); c.quadraticCurveTo(20, 35, 21, 40); c.lineTo(-21, 40); c.quadraticCurveTo(-20, 35, -5, 33); c.fill(); c.restore();
}
