// ===== materials: painted-emblem atlas, image-based lighting, skeletal figure shader, shared world patches =====
// ---- emblem atlas (8x8 cells of 128px). Cell 0 is transparent: the vertex colour shows through. ----
const ATL = { n: 8, px: 128, cell: {} };
function drawAtlas() {
  const S = ATL.px, N = ATL.n, cv = document.createElement('canvas'); cv.width = cv.height = S * N; const g = cv.getContext('2d');
  const at = (i, fn) => { g.save(); g.translate((i % N) * S + S / 2, Math.floor(i / N) * S + S / 2); g.beginPath(); g.rect(-S / 2, -S / 2, S, S); g.clip(); fn(g, S / 2); g.restore(); };
  const ring = (g, r, w, c) => { g.beginPath(); g.arc(0, 0, r, 0, TAU); g.lineWidth = w; g.strokeStyle = c; g.stroke(); };
  const star = (g, R, n, inner, c) => { g.beginPath(); for (let k = 0; k < n * 2; k++) { const a = k / (n * 2) * TAU - Math.PI / 2, r = k % 2 ? R * inner : R; g.lineTo(Math.cos(a) * r, Math.sin(a) * r); } g.closePath(); g.fillStyle = c; g.fill(); };
  const names = ['none', 'macStar', 'macStarS', 'tanit', 'crescent', 'pegasus', 'gorgon', 'dove', 'triskele', 'thunder', 'iberian', 'lion', 'club', 'palm', 'trinacria', 'boar', 'wolf', 'eagle', 'eye', 'meander', 'bannerMac', 'bannerCar', 'bannerRom', 'bannerGrk', 'wave', 'checker', 'oxhide', 'scutum', 'rosette', 'horse', 'scutumBolt'];
  names.forEach((n, i) => ATL.cell[n] = i);
  // 1 Macedonian star: sixteen rays inside two rings, gold leaf on a bronze face
  at(1, (g, r) => { ring(g, r * 0.93, r * 0.07, '#f3d27a'); ring(g, r * 0.8, r * 0.025, '#7a4f1e'); star(g, r * 0.62, 16, 0.42, '#f6d36b'); g.beginPath(); g.arc(0, 0, r * 0.12, 0, TAU); g.fillStyle = '#fff1b8'; g.fill(); for (let k = 0; k < 16; k++) { const a = k / 16 * TAU; g.beginPath(); g.arc(Math.cos(a) * r * 0.86, Math.sin(a) * r * 0.86, r * 0.035, 0, TAU); g.fillStyle = '#f3d27a'; g.fill(); } });
  at(2, (g, r) => { ring(g, r * 0.93, r * 0.07, '#f4f6fa'); ring(g, r * 0.8, r * 0.025, '#6c7380'); star(g, r * 0.62, 16, 0.42, '#eef1f6'); g.beginPath(); g.arc(0, 0, r * 0.12, 0, TAU); g.fillStyle = '#ffffff'; g.fill(); });
  // 3 sign of Tanit: triangle, bar, disc
  at(3, (g, r) => { ring(g, r * 0.9, r * 0.09, '#9c1b26'); g.fillStyle = '#7d121c'; g.beginPath(); g.moveTo(0, -r * 0.18); g.lineTo(r * 0.36, r * 0.62); g.lineTo(-r * 0.36, r * 0.62); g.closePath(); g.fill(); g.fillRect(-r * 0.46, -r * 0.2, r * 0.92, r * 0.1); g.beginPath(); g.arc(0, -r * 0.4, r * 0.17, 0, TAU); g.fill(); g.fillRect(-r * 0.5, -r * 0.24, r * 0.08, -r * 0.16); g.fillRect(r * 0.42, -r * 0.24, r * 0.08, -r * 0.16); });
  // 4 crescent and disc
  at(4, (g, r) => { g.fillStyle = '#f2cf6d'; g.beginPath(); g.arc(0, r * 0.05, r * 0.5, 0, TAU); g.fill(); g.globalCompositeOperation = 'destination-out'; g.beginPath(); g.arc(0, -r * 0.12, r * 0.44, 0, TAU); g.fill(); g.globalCompositeOperation = 'source-over'; g.beginPath(); g.arc(0, -r * 0.18, r * 0.18, 0, TAU); g.fill(); ring(g, r * 0.9, r * 0.06, '#f2cf6d'); });
  // 5 Pegasus of Syracuse and Corinth
  at(5, (g, r) => { g.fillStyle = '#1d1a19'; g.beginPath(); g.ellipse(0, r * 0.1, r * 0.38, r * 0.17, 0, 0, TAU); g.fill(); g.beginPath(); g.moveTo(r * 0.3, 0); g.lineTo(r * 0.55, -r * 0.42); g.lineTo(r * 0.68, -r * 0.38); g.lineTo(r * 0.45, r * 0.05); g.fill(); g.beginPath(); g.ellipse(r * 0.66, -r * 0.42, r * 0.11, r * 0.06, -0.5, 0, TAU); g.fill();
    for (const [x0, a] of [[-0.28, 0.35], [-0.18, 0.1], [0.2, -0.2], [0.3, 0.25]]) { g.save(); g.translate(x0 * r, r * 0.2); g.rotate(a); g.fillRect(-r * 0.03, 0, r * 0.06, r * 0.42); g.restore(); }
    g.beginPath(); g.moveTo(-r * 0.05, -r * 0.02); g.quadraticCurveTo(-r * 0.4, -r * 0.9, -r * 0.7, -r * 0.55); g.quadraticCurveTo(-r * 0.4, -r * 0.45, -r * 0.3, -r * 0.05); g.fill(); g.beginPath(); g.moveTo(-r * 0.36, r * 0.05); g.quadraticCurveTo(-r * 0.6, r * 0.2, -r * 0.62, r * 0.45); g.lineTo(-r * 0.5, r * 0.15); g.fill(); });
  // 6 gorgoneion
  at(6, (g, r) => { g.fillStyle = '#e9d7b8'; g.beginPath(); g.arc(0, 0, r * 0.42, 0, TAU); g.fill(); g.strokeStyle = '#2a1a12'; g.lineWidth = r * 0.06; for (let k = 0; k < 12; k++) { const a = k / 12 * TAU; g.beginPath(); g.moveTo(Math.cos(a) * r * 0.42, Math.sin(a) * r * 0.42); g.quadraticCurveTo(Math.cos(a + 0.3) * r * 0.62, Math.sin(a + 0.3) * r * 0.62, Math.cos(a) * r * 0.78, Math.sin(a) * r * 0.78); g.stroke(); }
    g.fillStyle = '#2a1a12'; for (const s of [-1, 1]) { g.beginPath(); g.arc(s * r * 0.16, -r * 0.08, r * 0.07, 0, TAU); g.fill(); } g.fillStyle = '#9c1b26'; g.beginPath(); g.ellipse(0, r * 0.2, r * 0.16, r * 0.08, 0, 0, TAU); g.fill(); g.fillStyle = '#fff'; g.fillRect(-r * 0.1, r * 0.16, r * 0.2, r * 0.04); });
  // 7 dove of Aphrodite Erycina
  at(7, (g, r) => { g.fillStyle = '#f7f3ea'; g.beginPath(); g.ellipse(0, r * 0.08, r * 0.36, r * 0.16, -0.15, 0, TAU); g.fill(); g.beginPath(); g.arc(r * 0.34, -r * 0.06, r * 0.12, 0, TAU); g.fill(); g.beginPath(); g.moveTo(-r * 0.1, 0); g.quadraticCurveTo(-r * 0.2, -r * 0.7, r * 0.15, -r * 0.62); g.quadraticCurveTo(r * 0.05, -r * 0.2, r * 0.12, 0); g.fill(); g.beginPath(); g.moveTo(-r * 0.3, r * 0.08); g.lineTo(-r * 0.72, -r * 0.02); g.lineTo(-r * 0.66, r * 0.26); g.fill(); g.fillStyle = '#c98a3a'; g.beginPath(); g.moveTo(r * 0.45, -r * 0.08); g.lineTo(r * 0.56, -r * 0.04); g.lineTo(r * 0.45, -r * 0.0); g.fill(); ring(g, r * 0.9, r * 0.05, '#f7f3ea'); });
  // 8 La Tene triskele
  at(8, (g, r) => { g.strokeStyle = '#1b1411'; g.lineWidth = r * 0.12; g.lineCap = 'round'; for (let k = 0; k < 3; k++) { g.save(); g.rotate(k / 3 * TAU); g.beginPath(); g.arc(r * 0.2, 0, r * 0.32, Math.PI, Math.PI * 2.4); g.stroke(); g.restore(); } g.fillStyle = '#b8322a'; g.beginPath(); g.arc(0, 0, r * 0.12, 0, TAU); g.fill(); ring(g, r * 0.88, r * 0.07, '#1b1411'); });
  // 9 winged thunderbolt
  at(9, (g, r) => { g.fillStyle = '#f2cf6d'; g.save(); g.rotate(-0.9); for (const s of [-1, 1]) { g.beginPath(); g.moveTo(0, 0); g.lineTo(s * r * 0.15, s * r * 0.2); g.lineTo(s * r * 0.04, s * r * 0.24); g.lineTo(s * r * 0.2, s * r * 0.6); g.lineTo(-s * r * 0.04, s * r * 0.3); g.lineTo(s * r * 0.06, s * r * 0.26); g.lineTo(-s * r * 0.08, 0); g.fill(); } g.restore(); for (const s of [-1, 1]) { g.beginPath(); g.moveTo(0, 0); g.quadraticCurveTo(s * r * 0.4, -r * 0.5, s * r * 0.8, -r * 0.2); g.quadraticCurveTo(s * r * 0.45, -r * 0.05, 0, r * 0.06); g.fill(); } });
  // 10 Iberian concentric discs
  at(10, (g, r) => { ring(g, r * 0.85, r * 0.1, '#8d1f20'); ring(g, r * 0.6, r * 0.06, '#1b1411'); ring(g, r * 0.4, r * 0.06, '#8d1f20'); for (let k = 0; k < 8; k++) { const a = k / 8 * TAU; g.beginPath(); g.moveTo(Math.cos(a) * r * 0.45, Math.sin(a) * r * 0.45); g.lineTo(Math.cos(a) * r * 0.55, Math.sin(a) * r * 0.55); g.lineWidth = r * 0.05; g.strokeStyle = '#1b1411'; g.stroke(); } });
  // 11 lion
  at(11, (g, r) => { g.fillStyle = '#6e1015'; g.beginPath(); g.ellipse(0, r * 0.12, r * 0.42, r * 0.17, 0, 0, TAU); g.fill(); g.beginPath(); g.arc(r * 0.4, -r * 0.1, r * 0.22, 0, TAU); g.fill(); for (const [x, a] of [[-0.3, 0.2], [-0.15, -0.1], [0.18, 0.1], [0.32, -0.15]]) { g.save(); g.translate(x * r, r * 0.22); g.rotate(a); g.fillRect(-r * 0.04, 0, r * 0.08, r * 0.38); g.restore(); } g.beginPath(); g.moveTo(-r * 0.4, r * 0.05); g.quadraticCurveTo(-r * 0.8, -r * 0.3, -r * 0.6, -r * 0.6); g.lineWidth = r * 0.05; g.strokeStyle = '#6e1015'; g.stroke(); ring(g, r * 0.88, r * 0.05, '#6e1015'); });
  // 12 club of Heracles
  at(12, (g, r) => { g.fillStyle = '#2b2018'; g.save(); g.rotate(0.7); g.beginPath(); g.moveTo(-r * 0.06, r * 0.6); g.lineTo(-r * 0.16, -r * 0.55); g.quadraticCurveTo(0, -r * 0.75, r * 0.16, -r * 0.55); g.lineTo(r * 0.06, r * 0.6); g.fill(); for (let k = 0; k < 5; k++) { g.beginPath(); g.arc((k % 2 ? 1 : -1) * r * 0.15, -r * 0.45 + k * r * 0.2, r * 0.05, 0, TAU); g.fill(); } g.restore(); });
  // 13 palm tree of Carthage
  at(13, (g, r) => { g.strokeStyle = '#f2cf6d'; g.lineWidth = r * 0.08; g.beginPath(); g.moveTo(0, r * 0.75); g.quadraticCurveTo(r * 0.08, 0, 0, -r * 0.35); g.stroke(); g.lineWidth = r * 0.06; for (let k = 0; k < 7; k++) { const a = -Math.PI + 0.2 + k / 6 * (Math.PI - 0.4); g.beginPath(); g.moveTo(0, -r * 0.35); g.quadraticCurveTo(Math.cos(a) * r * 0.3, -r * 0.35 + Math.sin(a) * r * 0.42, Math.cos(a) * r * 0.62, -r * 0.2 + Math.sin(a) * r * 0.3); g.stroke(); } });
  // 14 trinacria of Sicily (Agathocles' coins)
  at(14, (g, r) => { g.fillStyle = '#2a1d16'; g.beginPath(); g.arc(0, 0, r * 0.14, 0, TAU); g.fill(); for (let k = 0; k < 3; k++) { g.save(); g.rotate(k / 3 * TAU); g.fillRect(-r * 0.06, -r * 0.1, r * 0.12, -r * 0.48); g.save(); g.translate(0, -r * 0.55); g.rotate(1.2); g.fillRect(-r * 0.05, 0, r * 0.1, -r * 0.32); g.fillRect(-r * 0.05, -r * 0.32, r * 0.16, r * 0.06); g.restore(); g.restore(); } ring(g, r * 0.88, r * 0.05, '#2a1d16'); });
  // 15 boar (Oscan Campania)
  at(15, (g, r) => { g.fillStyle = '#231915'; g.beginPath(); g.ellipse(0, 0, r * 0.45, r * 0.22, 0, 0, TAU); g.fill(); g.beginPath(); g.moveTo(r * 0.35, -r * 0.1); g.lineTo(r * 0.68, r * 0.0); g.lineTo(r * 0.35, r * 0.15); g.fill(); for (const x of [-0.3, -0.12, 0.12, 0.28]) g.fillRect(x * r, r * 0.12, r * 0.07, r * 0.3); for (let k = 0; k < 7; k++) { g.beginPath(); g.moveTo(-r * 0.3 + k * r * 0.1, -r * 0.18); g.lineTo(-r * 0.27 + k * r * 0.1, -r * 0.34); g.lineTo(-r * 0.24 + k * r * 0.1, -r * 0.18); g.fill(); } });
  // 16 wolf
  at(16, (g, r) => { g.fillStyle = '#2a1d16'; g.beginPath(); g.ellipse(0, 0, r * 0.42, r * 0.16, 0, 0, TAU); g.fill(); g.beginPath(); g.moveTo(r * 0.3, -r * 0.08); g.lineTo(r * 0.5, -r * 0.4); g.lineTo(r * 0.72, -r * 0.18); g.lineTo(r * 0.42, r * 0.04); g.fill(); for (const x of [-0.32, -0.16, 0.14, 0.3]) g.fillRect(x * r, r * 0.08, r * 0.06, r * 0.36); g.beginPath(); g.moveTo(-r * 0.4, -r * 0.04); g.quadraticCurveTo(-r * 0.7, r * 0.1, -r * 0.75, r * 0.4); g.lineWidth = r * 0.06; g.strokeStyle = '#2a1d16'; g.stroke(); });
  // 17 eagle
  at(17, (g, r) => { g.fillStyle = '#f2cf6d'; g.beginPath(); g.ellipse(0, r * 0.05, r * 0.12, r * 0.3, 0, 0, TAU); g.fill(); g.beginPath(); g.arc(0, -r * 0.3, r * 0.1, 0, TAU); g.fill(); for (const s of [-1, 1]) { g.beginPath(); g.moveTo(0, -r * 0.05); g.quadraticCurveTo(s * r * 0.5, -r * 0.6, s * r * 0.8, -r * 0.25); g.lineTo(s * r * 0.55, -r * 0.15); g.lineTo(s * r * 0.7, 0); g.lineTo(s * r * 0.35, 0.02 * r); g.fill(); } g.beginPath(); g.moveTo(-r * 0.15, r * 0.3); g.lineTo(0, r * 0.55); g.lineTo(r * 0.15, r * 0.3); g.fill(); });
  // 18 painted ship's eye
  at(18, (g, r) => { g.fillStyle = '#f6f0e2'; g.beginPath(); g.ellipse(0, 0, r * 0.75, r * 0.38, 0, 0, TAU); g.fill(); g.fillStyle = '#1b1411'; g.beginPath(); g.arc(r * 0.08, 0, r * 0.26, 0, TAU); g.fill(); g.fillStyle = '#b8322a'; g.lineWidth = r * 0.08; g.strokeStyle = '#b8322a'; g.beginPath(); g.ellipse(0, 0, r * 0.78, r * 0.41, 0, 0, TAU); g.stroke(); });
  // 19 meander band (Greek key), tiles horizontally
  at(19, (g, r) => { g.fillStyle = '#efe6d2'; g.fillRect(-r, -r, 2 * r, 2 * r); g.fillStyle = '#1e3a6e'; g.fillRect(-r, -r * 0.62, 2 * r, r * 1.24); g.strokeStyle = '#efe6d2'; g.lineWidth = r * 0.12; const u = r / 2; g.beginPath(); for (let k = -2; k < 2; k++) { const x = k * u; g.moveTo(x, r * 0.45); g.lineTo(x, -r * 0.45); g.lineTo(x + u * 0.8, -r * 0.45); g.lineTo(x + u * 0.8, r * 0.15); g.lineTo(x + u * 0.35, r * 0.15); g.lineTo(x + u * 0.35, -r * 0.1); } g.stroke(); });
  // 20-23 banners
  at(20, (g, r) => { star(g, r * 0.5, 16, 0.42, '#f6d36b'); g.beginPath(); g.arc(0, 0, r * 0.1, 0, TAU); g.fillStyle = '#fff1b8'; g.fill(); g.fillStyle = '#f6d36b'; g.fillRect(-r, r * 0.78, 2 * r, r * 0.1); g.fillRect(-r, -r * 0.88, 2 * r, r * 0.1); });
  at(21, (g, r) => { g.fillStyle = '#f2cf6d'; g.beginPath(); g.arc(0, -r * 0.35, r * 0.15, 0, TAU); g.fill(); g.beginPath(); g.moveTo(0, -r * 0.18); g.lineTo(r * 0.3, r * 0.45); g.lineTo(-r * 0.3, r * 0.45); g.fill(); g.fillRect(-r * 0.4, -r * 0.2, r * 0.8, r * 0.08); g.fillRect(-r, r * 0.78, 2 * r, r * 0.1); });
  at(22, (g, r) => { g.fillStyle = '#f2cf6d'; g.fillRect(-r * 0.05, -r * 0.6, r * 0.1, r * 1.2); g.beginPath(); g.moveTo(-r * 0.4, -r * 0.3); g.lineTo(r * 0.4, -r * 0.3); g.lineTo(0, r * 0.2); g.fill(); g.font = `bold ${r * 0.42}px serif`; g.textAlign = 'center'; g.fillText('SPQR', 0, r * 0.7); });
  at(23, (g, r) => { g.fillStyle = '#f2cf6d'; for (let k = 0; k < 3; k++) { g.save(); g.rotate(k / 3 * TAU); g.fillRect(-r * 0.05, -r * 0.05, r * 0.1, -r * 0.5); g.restore(); } g.beginPath(); g.arc(0, 0, r * 0.12, 0, TAU); g.fill(); });
  // 24 painted wave band (Punic and Greek ceramics, ship strakes)
  at(24, (g, r) => { g.fillStyle = '#efe6d2'; g.fillRect(-r, -r, 2 * r, 2 * r); g.fillStyle = '#8d2a1e'; g.beginPath(); g.moveTo(-r, r); for (let x = -r; x <= r; x += r / 16) g.lineTo(x, -r * 0.1 + Math.sin(x / r * Math.PI * 2) * r * 0.3); g.lineTo(r, r); g.fill(); });
  // 25 checked cloth (Celtic trousers)
  at(25, (g, r) => { for (let i = 0; i < 8; i++) for (let j = 0; j < 8; j++) { g.fillStyle = (i + j) % 2 ? 'rgba(40,30,20,0.55)' : 'rgba(0,0,0,0)'; g.fillRect(-r + i * r / 4, -r + j * r / 4, r / 4, r / 4); } g.fillStyle = 'rgba(160,40,30,0.5)'; for (let i = 0; i < 8; i += 3) { g.fillRect(-r + i * r / 4, -r, r / 16, 2 * r); g.fillRect(-r, -r + i * r / 4, 2 * r, r / 16); } });
  // 26 ox-hide pattern (Libyan shields)
  at(26, (g, r) => { g.fillStyle = 'rgba(40,24,14,0.85)'; for (let k = 0; k < 9; k++) { g.beginPath(); g.ellipse(Math.sin(k * 7.1) * r * 0.55, Math.cos(k * 3.7) * r * 0.55, r * (0.12 + (k % 3) * 0.06), r * (0.09 + (k % 2) * 0.07), k, 0, TAU); g.fill(); } });
  // 27 scutum face: spina and boss painted with a border
  at(27, (g, r) => { g.strokeStyle = '#efe0b8'; g.lineWidth = r * 0.06; g.strokeRect(-r * 0.82, -r * 0.88, r * 1.64, r * 1.76); g.fillStyle = '#7a4f1e'; g.fillRect(-r * 0.05, -r * 0.85, r * 0.1, r * 1.7); g.beginPath(); g.ellipse(0, 0, r * 0.2, r * 0.26, 0, 0, TAU); g.fill(); });
  // 28 rosette (Sicel, Elymian)
  at(28, (g, r) => { for (let k = 0; k < 8; k++) { g.save(); g.rotate(k / 8 * TAU); g.fillStyle = k % 2 ? '#1b1411' : '#a83a22'; g.beginPath(); g.ellipse(0, -r * 0.35, r * 0.12, r * 0.28, 0, 0, TAU); g.fill(); g.restore(); } g.beginPath(); g.arc(0, 0, r * 0.12, 0, TAU); g.fillStyle = '#f2cf6d'; g.fill(); ring(g, r * 0.88, r * 0.05, '#1b1411'); });
  // 29 horse head (Carthaginian coinage)
  at(29, (g, r) => { g.fillStyle = '#f2cf6d'; g.beginPath(); g.moveTo(-r * 0.3, r * 0.6); g.quadraticCurveTo(-r * 0.4, -r * 0.1, r * 0.05, -r * 0.5); g.lineTo(r * 0.12, -r * 0.7); g.lineTo(r * 0.2, -r * 0.48); g.quadraticCurveTo(r * 0.55, -r * 0.2, r * 0.6, r * 0.05); g.lineTo(r * 0.35, r * 0.1); g.quadraticCurveTo(r * 0.1, r * 0.1, r * 0.2, r * 0.6); g.fill(); });
  // 30 scutum painted with Jupiter's winged thunderbolt between the spine and a pale border
  at(30, (g, r) => { g.strokeStyle = '#efe0b8'; g.lineWidth = r * 0.06; g.strokeRect(-r * 0.82, -r * 0.88, r * 1.64, r * 1.76); g.save(); g.scale(0.95, 1.25); g.fillStyle = '#f2cf6d';
    g.save(); g.rotate(-0.9); for (const s of [-1, 1]) { g.beginPath(); g.moveTo(0, 0); g.lineTo(s * r * 0.15, s * r * 0.2); g.lineTo(s * r * 0.04, s * r * 0.24); g.lineTo(s * r * 0.2, s * r * 0.6); g.lineTo(-s * r * 0.04, s * r * 0.3); g.lineTo(s * r * 0.06, s * r * 0.26); g.lineTo(-s * r * 0.08, 0); g.fill(); } g.restore();
    for (const s of [-1, 1]) { g.beginPath(); g.moveTo(0, 0); g.quadraticCurveTo(s * r * 0.4, -r * 0.5, s * r * 0.78, -r * 0.2); g.quadraticCurveTo(s * r * 0.45, -r * 0.05, 0, r * 0.06); g.fill(); } g.restore();
    g.fillStyle = '#7a4f1e'; g.fillRect(-r * 0.04, -r * 0.85, r * 0.08, r * 0.5); g.fillRect(-r * 0.04, r * 0.35, r * 0.08, r * 0.5); });
  const tex = new THREE.CanvasTexture(cv); tex.encoding = THREE.sRGBEncoding; tex.anisotropy = 4; tex.flipY = false; return tex;
}
// geometry helper: point a geometry's uvs at an atlas cell (or the transparent cell)
function uvCell(g, cell, fit = true) {
  const n = g.attributes.position.count; let uv = g.attributes.uv; if (!uv) { uv = new THREE.BufferAttribute(new Float32Array(n * 2), 2); g.setAttribute('uv', uv); }
  const N = ATL.n, cx = cell % N, cy = Math.floor(cell / N), m = 0.004;
  for (let i = 0; i < n; i++) { let u = fit ? uv.getX(i) : 0.5, v = fit ? uv.getY(i) : 0.5; if (!cell) { u = 0.5; v = 0.5; } uv.setXY(i, (cx + m + u * (1 - 2 * m)) / N, (cy + m + (1 - v) * (1 - 2 * m)) / N); }
  return g;
}
// ---- image based lighting from the procedural sky ----
let ENV = null, PMREM = null; const ENVS = new THREE.Scene();
function updateEnv() {
  if (!renderer) return; if (!PMREM) { PMREM = new THREE.PMREMGenerator(renderer); }
  // a soft gradient sky with a sun glow, built from the time-of-day palette (no hot sun disc: that would blow out the reflections)
  ENVS.clear(); const t = CUR_TOD, lit = t.lit || 1;
  const g = new THREE.SphereGeometry(50, 32, 16), p = g.attributes.position, col = new Float32Array(p.count * 3), zc = new THREE.Color(t.zen), hc = new THREE.Color(t.hor), gc = new THREE.Color(t.hg).lerp(new THREE.Color(0x9c8c6c), 0.35).multiplyScalar(0.55 * lit), sc = new THREE.Color(t.sc), sd = new THREE.Vector3(...t.sun).normalize(), v = new THREE.Vector3(), c = new THREE.Color();
  for (let i = 0; i < p.count; i++) { v.set(p.getX(i), p.getY(i), p.getZ(i)).normalize(); const y = v.y; if (y >= 0) c.copy(hc).lerp(zc, Math.pow(y, 0.55)); else c.copy(hc).lerp(gc, Math.min(1, -y * 4)); const s2 = Math.max(0, v.dot(sd)); c.r += sc.r * Math.pow(s2, 8) * 0.6; c.g += sc.g * Math.pow(s2, 8) * 0.6; c.b += sc.b * Math.pow(s2, 8) * 0.6; c.multiplyScalar(0.85); col[i * 3] = c.r; col[i * 3 + 1] = c.g; col[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); ENVS.add(new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide })));
  const old = ENV; ENV = PMREM.fromScene(ENVS, 0.03, 0.1, 100).texture; if (old) old.dispose(); g.dispose();
  for (const k of ['fig', 'bld']) if (MAT[k]) { MAT[k].envMap = ENV; MAT[k].needsUpdate = true; }
  if (terrMat && terrMat.isMeshStandardMaterial) { terrMat.envMap = ENV; terrMat.needsUpdate = true; }
}
// ---- shared GLSL: noise, cloud shadows, aerial fog ----
const GLSL_NOISE = `
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm3(vec2 p){ return vn(p) * 0.55 + vn(p * 2.03 + 7.1) * 0.3 + vn(p * 4.1 + 3.3) * 0.15; }
uniform float uCloud; uniform float uTm;
float cloudShade(vec3 w){ vec2 p = w.xz * 0.012 + vec2(uTm * 0.006, uTm * 0.0035); float c = fbm3(p) * 0.75 + vn(p * 3.1) * 0.25; return mix(1.0, 0.58, smoothstep(0.52, 0.72, c) * uCloud); }`;
let TORCH_SH = false; // torchlight code is compiled into world shaders only while a night map has torches
const U_TORCH = { value: Array.from({ length: 12 }, () => new THREE.Vector4()) }, U_TORCHN = { value: 0 };
const U_CLOUD = { value: 0.8 }, U_WET = { value: 0 }, U_SUND = { value: new THREE.Vector3(0, 1, 0) }, U_SUNC = { value: new THREE.Color(1, 1, 1) };
// aerial perspective: past the battlefield the land fades into the horizon's haze, warmer toward the sun
const GLSL_AERIAL = `
      #ifdef USE_FOG
      { vec3 av = vWP - cameraPosition; float ad = length(av); float aer = (1.0 - exp(-max(ad - 95.0, 0.0) * 0.0032)) * 0.6;
        float fw = pow(max(dot(av / ad, uSunD), 0.0), 5.0); gl_FragColor.rgb = mix(gl_FragColor.rgb, fogColor + uSunC * fw * 0.22, aer); }
      #endif`;
// patch a three.js material: world position varying, cloud shadows on direct light, model-height ambient occlusion
function worldPatch(mat, opts = {}) {
  const prev = mat.onBeforeCompile;
  mat.onBeforeCompile = (sh, r) => {
    if (prev) prev(sh, r);
    sh.uniforms.uCloud = U_CLOUD; sh.uniforms.uTm = U_TIME; sh.uniforms.uWet = U_WET; sh.uniforms.uSunD = U_SUND; sh.uniforms.uSunC = U_SUNC; sh.uniforms.uTorch = U_TORCH; sh.uniforms.uTorchN = U_TORCHN;
    if (!/varying vec3 vWP;/.test(sh.vertexShader)) {
      sh.vertexShader = 'varying vec3 vWP; varying float vLH;\n' + sh.vertexShader.replace('#include <project_vertex>', `#include <project_vertex>
        { vec4 wp4 = vec4(transformed, 1.0);
          #ifdef USE_INSTANCING
          wp4 = instanceMatrix * wp4;
          #endif
          vWP = (modelMatrix * wp4).xyz; vLH = position.y; }`);
    }
    let fs = sh.fragmentShader;
    // rain: ground and stone darken, and puddles in the hollows turn glossy and catch the light
    if (opts.wet && /roughnessmap_fragment/.test(fs)) fs = fs.replace('#include <roughnessmap_fragment>', `#include <roughnessmap_fragment>
      float pud = smoothstep(0.52, 0.66, vn(vWP.xz * 0.21) * 0.7 + vn(vWP.xz * 0.9) * 0.3) * ${opts.wet === 2 ? '0.0' : '1.0'};
      diffuseColor.rgb *= mix(1.0, mix(0.7, 0.5, pud), uWet); roughnessFactor = mix(roughnessFactor, mix(0.55, 0.12, pud), uWet);
      #ifdef USE_FOG
      totalEmissiveRadiance += fogColor * pud * uWet * (0.16 + 0.1 * vn(vWP.xz * 2.0 + uTm * 0.6));
      #endif`);
    fs = fs.replace('#include <fog_fragment>', GLSL_AERIAL + '\n      #include <fog_fragment>');
    sh.fragmentShader = (TORCH_SH ? '#define SW_TORCH\n' : '') + 'uniform float uWet; uniform vec3 uSunD, uSunC;\n#ifdef SW_TORCH\nuniform vec4 uTorch[12]; uniform float uTorchN;\n#endif\nvarying vec3 vWP; varying float vLH;\n' + GLSL_NOISE + '\n' + fs.replace('#include <aomap_fragment>', `#include <aomap_fragment>
      { float cs = cloudShade(vWP); reflectedLight.directDiffuse *= cs; reflectedLight.directSpecular *= cs;
        float ao = ${opts.ao ? `mix(${opts.ao[0].toFixed(2)}, 1.0, smoothstep(${opts.ao[1].toFixed(2)}, ${opts.ao[2].toFixed(2)}, vLH))` : '1.0'};
        reflectedLight.indirectDiffuse *= ao; reflectedLight.directDiffuse *= mix(1.0, ao, 0.5);
        // torchlight at night: warm pools on the ground and the walls round each torch (no lights in the scene, so no extra passes)
        #ifdef SW_TORCH
        float tl = 0.0; for (int i = 0; i < 12; i++) { if (float(i) >= uTorchN) break; vec3 d = vWP - uTorch[i].xyz; float q = dot(d, d); tl += uTorch[i].w / (1.0 + q * 0.14) * (1.0 - smoothstep(25.0, 80.0, q)); }
        reflectedLight.directDiffuse += diffuseColor.rgb * vec3(1.0, 0.56, 0.24) * tl * (0.9 + 0.1 * sin(uTm * 11.0 + vWP.x));
        #endif
        }`);
  };
  mat.customProgramCacheKey = () => (opts.key || 'w') + (mat.type || '') + (TORCH_SH ? 't' : '');
  return mat;
}
// ---- skeletal figure shader: bones are part ids, pivots are constants of the shared human rig ----
const RIG_DECL = `
attribute float aPM; attribute vec3 aPivot; attribute vec3 aAux;
attribute vec4 aA; attribute vec4 aB; attribute vec4 aC;
uniform float uT; varying float vMat; varying float vH; varying float vVar; varying vec3 vIC;
mat3 rX(float a){ float c = cos(a), s = sin(a); return mat3(1.,0.,0., 0.,c,s, 0.,-s,c); }
mat3 rY(float a){ float c = cos(a), s = sin(a); return mat3(c,0.,-s, 0.,1.,0., s,0.,c); }
mat3 rZ(float a){ float c = cos(a), s = sin(a); return mat3(c,s,0., -s,c,0., 0.,0.,1.); }
mat3 E(vec3 e){ return rY(e.y) * rX(e.x) * rZ(e.z); }
void apply(inout vec3 p, inout vec3 n, mat3 R, vec3 pv){ p = R * (p - pv) + pv; n = R * n; }
float sm(float a, float b, float x){ return smoothstep(a, b, x); }
float bump(float t, float a, float b, float c, float d){ return sm(a, b, t) * (1.0 - sm(c, d, t)); }
// kit variants: parts tagged 1-4 show on only some men of a company (rolled from the figure's own random number)
bool kitShown(){
  float vr = floor((aPM + 0.5) / 1024.0); if (vr < 0.5) return true;
  float k1 = aB.w < 0.0 ? 0.25 : fract(aB.w * 7.31 + 0.13), k2 = aB.w < 0.0 ? 0.25 : fract(aB.w * 13.7 + 0.51);
  return vr < 1.5 ? k1 < 0.5 : vr < 2.5 ? k1 >= 0.5 : vr < 3.5 ? k2 < 0.55 : k2 >= 0.55;
}
void rig(inout vec3 p, inout vec3 n){
  if (!kitShown()) { p = vec3(0.0); return; }
  int b = int(mod(aPM + 0.5, 64.0)); if (b == 0) return;
  if (b == 29) { // banner cloth: travelling wave from the pole, then carried by the standard-bearer's arm
    float d = max(0.0, p.x - aPivot.x); float w = sin(uT * 5.0 + aC.z * 3.0 - d * 3.4) * 0.12 * d + sin(uT * 2.0 + d * 1.7) * 0.05 * d;
    p.z += w * (1.0 + aC.x * aA.y); n = normalize(n + vec3(0.0, 0.0, cos(uT * 5.0 - d * 3.4) * 0.5)); b = 27;
  }
  if (b == 30) { apply(p, n, rX(-aA.x * 0.9), aPivot); return; } // chariot wheels roll
  float sty = floor(aA.z * 0.5 + 0.0001), hk = floor(aB.x * 0.5 + 0.0001); float ph = aA.x, wk = aA.y, at = aA.z - 2.0 * sty, ty = floor(aA.w + 0.001), lean = fract(aA.w + 0.001) / 0.9, hit = aB.x - 2.0 * hk, ch = aB.y, dt = aB.z, gait = aC.x, lvl = aC.y, seed = fract(aC.z), guard = aC.w, rank = floor(aC.z) / 3.0;
  float idle = uT * 1.3 + seed * 6.283; float dead = sm(0.0, 0.55, dt); float alive = 1.0 - dead;
  vec3 O = aAux;
  vec3 HIP_L = vec3(0.1, 0.95, 0.0) + O, HIP_R = vec3(-0.1, 0.95, 0.0) + O, KNEE_L = vec3(0.1, 0.52, 0.03) + O, KNEE_R = vec3(-0.1, 0.52, 0.03) + O;
  vec3 WAIST = vec3(0.0, 1.02, 0.0) + O, NECK = vec3(0.0, 1.61, 0.0) + O, SH_L = vec3(0.225, 1.53, 0.0) + O, SH_R = vec3(-0.225, 1.53, 0.0) + O, EL_L = vec3(0.255, 1.25, 0.03) + O, EL_R = vec3(-0.255, 1.25, 0.03) + O;
  float run = mix(0.55, 0.9, gait);
  float wind = bump(at, 0.0, 0.32, 0.34, 0.46), strike = bump(at, 0.32, 0.48, 0.72, 0.98), hold = bump(at, 0.0, 0.2, 0.85, 1.0);
  // attack style 1: the shield punches out first, then the blow; hit kinds: 1 stagger, 2 down on one knee, 3 thrown
  float bash = sty > 0.5 ? bump(at, 0.08, 0.26, 0.36, 0.5) * alive : 0.0;
  float stg = hk > 0.5 && hk < 1.5 ? hit * alive : 0.0, kneel = hk > 1.5 && hk < 2.5 ? sm(0.0, 0.3, hit) * alive : 0.0, thrown = hk > 2.5 ? hit * alive : 0.0, hf = hk > 1.5 && hk < 2.5 ? 0.0 : hit;
  float lvP = lvl * (1.0 - rank * 0.85 * (1.0 - lean * 0.75)), pth = ty > 4.5 && ty < 5.5 ? lvP : 0.0; // the levelled sarissa drives forward with both arms
  // ---------------- legs ----------------
  if (b >= 1 && b <= 4) {
    bool L = (b == 1 || b == 3); float pp = ph + (L ? 0.0 : 3.14159);
    float stance = lvl * 0.9 * alive;
    float th = sin(pp) * run * wk + (L ? 0.32 : -0.18) * stance - 0.12 * hf + 0.18 * lean * (L ? 1.0 : -0.4) + (L ? 0.45 : -0.2) * bash + (L ? 0.15 : -0.5) * stg + 0.7 * thrown;
    float kn = (0.15 + 0.85 * max(0.0, sin(pp + 1.4))) * wk * (0.7 + 0.6 * gait) + 0.32 * stance + 0.1 * sin(idle * 0.4) * (1.0 - wk) * 0.0;
    kn += (L ? 0.35 : 0.15) * stg + 0.5 * thrown; th = mix(th, L ? 1.4 : -0.12, kneel); kn = mix(kn, L ? 1.45 : 1.55, kneel);
    th = mix(th, -1.25, dead); kn = mix(kn, 1.9, dead);
    if (b == 3 || b == 4) { apply(p, n, rX(kn), L ? KNEE_L : KNEE_R); }
    apply(p, n, rX(-th), L ? HIP_L : HIP_R);
    return;
  }
  // ---------------- upper body chain ----------------
  if ((b >= 5 && b <= 12) || b == 27) { // 27: the weapon (and a carried banner) rides the right arm
    float breathe = sin(idle) * 0.5 + 0.5;
    // local joint first
    if (b == 6 || b == 12) { // head (and crest)
      vec3 hr = vec3(-0.06 * wk * gait + 0.15 * hf + 0.1 * stg + 0.22 * kneel - 0.4 * thrown + 0.5 * dead - 0.25 * ch, sin(idle * 0.23 + seed * 3.0) * 0.35 * (1.0 - wk) * alive * (1.0 - lvl * 0.7), 0.0);
      if (b == 12) { // crest and plume: the horsehair tail lifts and flicks more than the root
        float tl = max(0.0, (NECK.y + 0.3 - p.y) * 0.5 - (p.z - O.z)) ; p.x += sin(uT * 4.3 + seed * 9.0 + p.y * 9.0) * 0.06 * tl * alive; p.z -= tl * (0.15 * wk + 0.25 * gait * wk) * alive;
        apply(p, n, rX(sin(uT * 3.0 + seed * 9.0) * 0.06 + wk * 0.12 * sin(ph * 2.0) + gait * 0.2), NECK + vec3(0.0, 0.32, 0.0)); }
      apply(p, n, E(hr), NECK);
    }
    if (b == 7 || b == 8) { // shield arm
      vec3 ua = vec3(-0.55 - sin(ph) * 0.25 * wk * (1.0 - lvl) - 0.25 * lvl - 1.05 * guard - 0.35 * strike * step(ty, 0.5) + 0.55 * dead, 0.0, 0.22 + 0.25 * dead + 0.15 * guard);
      float fa = -0.95 - 0.25 * lvl + 0.45 * guard + 0.6 * dead, fy = -0.85 * alive; // the forearm runs across the body, through the shield's armband
      if (ty > 1.5 && ty < 2.5) { ua = vec3(-1.45 * hold - 0.35, -0.2 * hold, 0.12); fa = -0.1 * hold - 0.3; fy = 0.0; } // bow arm extended
      if (ty > 4.5 && ty < 5.5) { ua = vec3(-0.85 - 0.3 * lvl + (0.3 * wind - 0.65 * strike) * pth, 0.0, 0.1); fa = -0.7 + 0.35 * strike * pth; fy = 0.0; } // second hand on the sarissa
      ua.x -= 0.95 * bash + 1.2 * thrown; fa += 0.4 * bash; ua.z += 0.5 * stg + 0.6 * thrown;
      if (b == 8) apply(p, n, E(vec3(fa, fy, 0.0)), EL_L);
      apply(p, n, E(vec3(ua.x, -ua.y, -ua.z)), SH_L);
    }
    if (b == 9 || b == 10 || b == 27) { // weapon arm (27 = the weapon itself, child of the forearm)
      float sw = sin(ph) * 0.3 * wk * (1.0 - lvl);
      vec3 ua = vec3(-0.25 + sw, 0.0, -0.12); float fa = -0.75;
      if (ty < 0.5) { // spear: overhand when levelled
        ua = vec3(-0.25 + sw - 1.15 * lvl + 0.6 * wind - 0.9 * strike, 0.0, -0.12 - 0.2 * lvl); fa = -0.75 + 0.55 * lvl - 0.35 * wind + 0.9 * strike;
      } else if (ty < 1.5) { // sword: raise and cut
        float up = bump(at, 0.0, 0.3, 0.38, 0.52); ua = vec3(-0.35 + sw - 0.3 * lvl - 2.4 * up - 0.5 * strike, 0.0, -0.15 - 0.5 * up + 0.4 * strike); fa = -0.85 + 0.6 * up + 0.5 * strike;
      } else if (ty < 2.5) { // bow: draw to the ear
        ua = vec3(-1.4 * hold - 0.2, 0.55 * hold, -0.4 * hold); fa = -1.9 * hold + 1.6 * strike * 0.0 - 0.5;
      } else if (ty < 3.5) { // javelin: back, then hurl
        float bk = bump(at, 0.0, 0.3, 0.34, 0.48); ua = vec3(-0.4 + sw - 2.2 * bk - 2.0 * strike * (1.0 - bk), 0.0, -0.25); fa = -0.6 + 0.4 * bk;
      } else if (ty < 4.5) { // sling: whirl overhead
        float wh = hold; float a = uT * 22.0; ua = vec3(-2.6 * wh + 0.3 * sin(a) * wh - 0.3, 0.3 * cos(a) * wh, -0.2); fa = -0.2 - 0.3 * wh;
      } else if (ty < 5.5) { // sarissa held low with both hands: rear ranks keep the pike upright
        float lv = lvP; ua = vec3(-0.55 - 0.35 * lv + (0.3 * wind - 0.65 * strike) * lv - 0.1 * strike, 0.0, -0.1); fa = -0.85 + 0.3 * lv + 0.35 * strike * lv;
      }
      ua.x = mix(ua.x, -2.7 + 0.15 * sin(uT * 11.0 + seed * 5.0), ch * alive); ua.z = mix(ua.z, -0.25, ch);
      ua.x += 0.3 * stg; ua.z -= 0.45 * stg + 0.5 * thrown; ua.x = mix(ua.x, -2.0, 0.7 * thrown);
      ua = mix(ua, vec3(0.55, 0.0, -0.4), dead); fa = mix(fa, -0.2, dead);
      if (b == 27) {
        // weapons are modelled upright in the fist and pivot about the hand. wd is the angle the weapon should
        // make with the body (0 upright, + tip forward); the arm's own swing is taken back out so it holds that angle.
        vec3 HAND = EL_R + vec3(0.0, -0.26, 0.04);
        float wd = 0.04;
        if (ty > 4.5 && ty < 5.5) wd = 0.04 + 1.52 * lvP + 0.05 * strike + 0.06 * sin(idle * 0.7) * (1.0 - lvP); // sarissa: level in the front ranks
        else if (ty < 0.5) wd = 0.1 + 1.5 * lvl + 0.12 * strike; // spear: overhand and level when it is used
        else if (ty < 1.5) { float up = bump(at, 0.0, 0.3, 0.38, 0.52); wd = 0.25 + 0.3 * lvl - 0.9 * up + 1.4 * strike; } // sword: up and back, then the cut
        else if (ty > 2.5 && ty < 3.5) wd = 0.15 + 0.25 * lvl + 1.3 * max(bump(at, 0.0, 0.3, 0.34, 0.48), strike); // javelin: aimed over the shoulder
        wd = mix(wd, -0.15, ch * alive); wd = mix(wd, 1.3, dead);
        apply(p, n, rX(wd - ua.x - fa), HAND);
      }
      if (b == 10 || b == 27) apply(p, n, rX(fa), EL_R);
      apply(p, n, E(vec3(ua.x, -ua.y, -ua.z)), SH_R);
    }
    if (b == 11) { // cloak streams back with speed, ripples along its hem and sways with the wind
      float dn = max(0.0, NECK.y - 0.08 - p.y); float wv = sin(uT * 3.1 + seed * 6.0 + p.x * 7.0 - dn * 5.0);
      p.z -= dn * (0.035 + 0.09 * wk) * (0.6 + 0.4 * wv) * alive; p.x += dn * 0.025 * sin(uT * 1.7 + seed * 3.0 + dn * 3.0) * alive; n = normalize(n + vec3(0.0, 0.0, -0.3 * wv * dn));
      apply(p, n, rX(0.08 + 0.12 * wk + 0.45 * gait * wk + 0.05 * sin(uT * 2.1 + seed * 4.0)), NECK + vec3(0.0, -0.05, -0.12));
    }
    // torso about the waist: lean, breathing, twist with the stride, recoil, slump
    vec3 tr = vec3(0.06 * wk + 0.2 * gait * wk + 0.28 * lean + 0.18 * lvl + 0.025 * breathe - 0.3 * hf - 0.25 * stg + 0.25 * kneel - 0.45 * thrown + 0.3 * bash + 0.18 * strike * pth + 0.55 * dead + 0.2 * strike * step(ty, 1.5) - 0.12 * ch,
                   sin(ph) * 0.12 * wk + (ty > 2.5 && ty < 3.5 ? 0.6 * bump(at, 0.0, 0.3, 0.34, 0.48) - 0.4 * strike : 0.0) + (ty > 1.5 && ty < 2.5 ? -0.5 * hold : 0.0) - 0.35 * bash, (seed > 0.5 ? 0.16 : -0.16) * stg);
    apply(p, n, E(tr), WAIST);
    return;
  }
  // ---------------- horses, elephants, engines, banners (per-vertex pivots) ----------------
  if (b >= 13 && b <= 20) { // legs: 13-16 upper, 17-20 lower (knee/hock)
    int k = b <= 16 ? b - 13 : b - 17; float off = k == 0 ? 0.0 : k == 1 ? 0.55 : k == 2 ? 3.3 : 3.85;
    float trot = k == 0 ? 0.0 : k == 1 ? 3.14159 : k == 2 ? 3.14159 : 0.0; off = mix(trot, off, gait);
    float spd = wk; float s = sin(ph * 0.9 + off);
    float up = s * (0.38 + 0.32 * gait) * spd;
    float low = max(0.0, sin(ph * 0.9 + off + 1.3)) * (0.7 + 0.6 * gait) * spd * (k < 2 ? -1.0 : 1.0);
    up = mix(up, (k < 2 ? -0.9 : 0.9), dead); low = mix(low, (k < 2 ? -1.2 : 1.4), dead);
    if (b >= 17) apply(p, n, rX(low), aPivot);
    apply(p, n, rX(up), b >= 17 ? aAux : aPivot);
    return;
  }
  if (b == 21) { apply(p, n, rX(sin(ph * 1.8) * 0.12 * wk * gait + sin(uT * 0.6 + seed * 7.0) * 0.08 * (1.0 - wk) + 0.25 * strike + 0.5 * dead), aPivot); return; } // horse neck
  if (b == 22) { apply(p, n, E(vec3(-0.4 * gait * wk + 0.08 * sin(uT * 1.7 + seed), sin(uT * 2.3 + seed * 3.0) * 0.35, 0.0)), aPivot); return; } // tail
  if (b == 23) { float c = sin(uT * 1.1 + seed * 4.0) * 0.25 - 1.0 * strike - 0.6 * ch; apply(p, n, rX(c), aPivot); return; } // trunk
  if (b == 24 || b == 25) { apply(p, n, rY((b == 24 ? 1.0 : -1.0) * (0.18 + 0.2 * sin(uT * 2.6 + seed)) + (b == 24 ? 0.4 : -0.4) * strike), aPivot); return; } // ears
  if (b == 26) { apply(p, n, rX(-2.2 * strike + 0.6 * wind), aPivot); return; } // engine throwing arm
}
// no two men of a company quite the same size: a little taller or shorter, a little broader or slighter
vec3 figBuild(){ if (aB.w < 0.0) return vec3(1.0); float s = fract(aC.z); return vec3(1.0 + (fract(s * 5.3) - 0.5) * 0.07, 1.0 + (fract(s * 3.7) - 0.5) * 0.09, 1.0 + (fract(s * 5.3) - 0.5) * 0.07); }`;
function figMaterial() {
  const m = new THREE.MeshStandardMaterial({ vertexColors: true, map: ATL.tex, roughness: 0.8, metalness: 0.0, envMapIntensity: 0.5 });
  m.onBeforeCompile = sh => {
    sh.uniforms.uT = U_TIME;
    sh.vertexShader = RIG_DECL + '\n' + sh.vertexShader
      .replace('#include <beginnormal_vertex>', 'vec3 objectNormal = vec3(normal); vec3 rp = vec3(position); rig(rp, objectNormal); rp *= figBuild(); vMat = floor(mod(aPM + 0.5, 1024.0) / 64.0); vH = position.y - aAux.y; vVar = aB.w;\n #ifdef USE_INSTANCING_COLOR\n vIC = instanceColor;\n #else\n vIC = vec3(1.0);\n #endif\n')
      .replace('#include <begin_vertex>', 'vec3 transformed = rp;');
    sh.fragmentShader = 'varying float vMat; varying float vH; varying float vVar; varying vec3 vIC;\n' + sh.fragmentShader
      .replace('#include <map_fragment>', '#ifdef USE_MAP\n vec4 tx = texture2D(map, vUv);\n #endif')
      .replace('#include <color_fragment>', `#ifdef USE_COLOR
 diffuseColor.rgb *= vColor;
 #endif
 { float mk0 = vMat; float vv = abs(vVar); if (mk0 > 8.5 && mk0 < 9.5) { vec3 c0 = vec3(0.15, 0.06, 0.022), c1 = vec3(0.22, 0.085, 0.035), c2 = vec3(0.04, 0.025, 0.016), c3 = vec3(0.4, 0.38, 0.35), c4 = vec3(0.28, 0.18, 0.08); float v = vv * 5.0; v = v > 3.0 && v < 4.0 ? (v < 3.6 ? 3.5 : 0.5) : v; vec3 cc = v < 1.0 ? c0 : v < 2.0 ? c1 : v < 3.0 ? c2 : v < 4.0 ? c3 : c4; if (vVar >= 0.0) diffuseColor.rgb = mix(diffuseColor.rgb, cc * vIC, 0.8); diffuseColor.rgb *= mix(0.88, 1.12, fract(vv * 7.3)); }
   else if (mk0 > 5.5 && mk0 < 6.5) diffuseColor.rgb *= mix(0.86, 1.1, vv);
   else if (mk0 > 7.5 && mk0 < 8.5) diffuseColor.rgb *= mix(0.7, 1.25, fract(vv * 3.7));
   else if (mk0 > 9.5 && mk0 < 10.5) { // tunic: the kit colour on most men, other plant and earth dyes on the rest, all of it washed and faded
     float r = vVar < 0.0 ? 0.99 : fract(vv * 11.3 + 0.37); vec3 pc = r < 0.12 ? vec3(0.36, 0.05, 0.025) : r < 0.22 ? vec3(0.45, 0.26, 0.07) : r < 0.32 ? vec3(0.62, 0.55, 0.42) : r < 0.39 ? vec3(0.13, 0.19, 0.27) : r < 0.45 ? vec3(0.2, 0.11, 0.05) : diffuseColor.rgb;
     diffuseColor.rgb = (r < 0.45 ? pc * vIC : pc) * mix(0.84, 1.08, fract(vv * 5.1)); }
   else if (mk0 > 10.5 && mk0 < 11.5) { // the side's colour, as wool dyed in it: a little duller and darker than the marker rings, no two batches alike
     float d = max(max(vIC.r, vIC.g), vIC.b) + 1e-4; vec3 h = vIC / d; float vt = dot(diffuseColor.rgb, vec3(1.0)) / (dot(vIC, vec3(1.0)) + 1e-4);
     vec3 dy = pow(h, vec3(1.4)) * d; diffuseColor.rgb = mix(vec3(dot(dy, vec3(0.3, 0.59, 0.11))), dy, 0.82) * vt * mix(0.52, 0.66, fract(vv * 3.1)); }
   else if (mk0 > 11.5 && mk0 < 12.5) diffuseColor.rgb *= mix(vec3(1.0, 0.99, 0.96), vec3(0.86, 0.79, 0.64), fract(vv * 4.3)); // linen, bleached or yellowed
   else if (mk0 > 0.5 && mk0 < 1.5) diffuseColor.rgb *= mix(vec3(0.72, 0.66, 0.6), vec3(1.0), fract(vv * 2.9 + 0.2)); } // bronze: some polished, some dull
 #ifdef USE_MAP\n diffuseColor.rgb = mix(diffuseColor.rgb, tx.rgb, tx.a);
 #endif`)
      .replace('#include <roughnessmap_fragment>', `float roughnessFactor = roughness; float mk = vMat;
        if (mk > 0.5 && mk < 1.5) roughnessFactor = 0.34; else if (mk < 2.5 && mk > 1.5) roughnessFactor = 0.42; else if (mk > 2.5 && mk < 3.5) roughnessFactor = 0.26; else if (mk > 3.5 && mk < 4.5) roughnessFactor = 0.22; else if (mk > 4.5 && mk < 5.5) roughnessFactor = 0.55; else if (mk > 5.5 && mk < 6.5) roughnessFactor = 0.6; else if (mk > 6.5 && mk < 7.5) roughnessFactor = 0.72; else if (mk > 7.5 && mk < 8.5) roughnessFactor = 0.62; else if (mk > 8.5 && mk < 9.5) roughnessFactor = 0.5; else if (mk > 9.5) roughnessFactor = 0.86;`)
      .replace('#include <metalnessmap_fragment>', 'float metalnessFactor = (mk > 0.5 && mk < 4.5) ? 0.92 : 0.0;')
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
        { vec3 vd = normalize(vViewPosition); float rim = pow(1.0 - clamp(dot(normal, -vd), 0.0, 1.0), 3.0); totalEmissiveRadiance += diffuseColor.rgb * rim * 0.1; }`)
      .replace('#include <aomap_fragment>', '#include <aomap_fragment>\n { float ao = mix(0.55, 1.0, smoothstep(0.0, 0.7, vH)); reflectedLight.indirectDiffuse *= ao; reflectedLight.directDiffuse *= mix(1.0, ao, 0.35); }');
  };
  worldPatch(m, { key: 'fig' });
  return m;
}
function figDepthMaterial() {
  const m = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking });
  m.onBeforeCompile = sh => {
    sh.uniforms.uT = U_TIME;
    sh.vertexShader = RIG_DECL + '\n' + sh.vertexShader.replace('#include <begin_vertex>', 'vec3 transformed = vec3(position); vec3 nn = vec3(0.0, 1.0, 0.0); rig(transformed, nn); transformed *= figBuild(); vMat = 0.0; vH = 0.0; vVar = 0.0;');
    sh.fragmentShader = 'varying float vMat; varying float vH; varying float vVar;\n' + sh.fragmentShader;
  };
  return m;
}
