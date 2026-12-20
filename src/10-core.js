// ===== core: math, hex grid, data =====
const TAU = Math.PI * 2, SQ3 = Math.sqrt(3);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const lerp = (a, b, t) => a + (b - a) * t;
const smoothstep = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const smooth = (e0, e1, x) => { const t = clamp((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t); };
const ease = t => t < 0.5 ? 2 * t * t : 1 - (-2 * t + 2) ** 2 / 2;
function mulberry32(a) { return function () { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
let rnd = mulberry32(322);
const rr = (a, b) => a + (b - a) * rnd();
const ri = (a, b) => Math.floor(rr(a, b + 1));
const pick = a => a[Math.floor(rnd() * a.length)];
const NP = new Uint8Array(512);
{ const p = []; for (let i = 0; i < 256; i++) p.push(i); const r = mulberry32(7); for (let i = 255; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [p[i], p[j]] = [p[j], p[i]]; } for (let i = 0; i < 512; i++) NP[i] = p[i & 255]; }
function grd(h, x, y) { switch (h & 7) { case 0: return x + y; case 1: return -x + y; case 2: return x - y; case 3: return -x - y; case 4: return x; case 5: return -x; case 6: return y; default: return -y; } }
function perlin(x, y) { const fx = Math.floor(x), fy = Math.floor(y), X = fx & 255, Y = fy & 255; x -= fx; y -= fy; const u = x * x * x * (x * (x * 6 - 15) + 10), v = y * y * y * (y * (y * 6 - 15) + 10), a = NP[X] + Y, b = NP[X + 1] + Y; return lerp(lerp(grd(NP[a], x, y), grd(NP[b], x - 1, y), u), lerp(grd(NP[a + 1], x, y - 1), grd(NP[b + 1], x - 1, y - 1), u), v); }
function fbm(x, y, o) { let s = 0, a = 0.5, f = 1; for (let i = 0; i < o; i++) { s += a * perlin(x * f, y * f); f *= 2.03; a *= 0.5; } return s; }
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const COARSE = matchMedia('(pointer:coarse)').matches;
const sleep = ms => new Promise(r => setTimeout(r, ms));

// ---- hex grid (pointy-top, axial q,r; storage odd-r offset) ----
const HR = 2.6, HW = SQ3 * HR;
const DIRS = [[1, 0], [1, -1], [0, -1], [-1, 0], [-1, 1], [0, 1]];
const axW = (q, r) => [HW * (q + r / 2), 1.5 * HR * r];
const DIRANG = DIRS.map(([dq, dr]) => { const [x, z] = axW(dq, dr); return Math.atan2(x, z); });
function axRound(q, r) { let x = q, z = r, y = -x - z, rx = Math.round(x), ry = Math.round(y), rz = Math.round(z); const dx = Math.abs(rx - x), dy = Math.abs(ry - y), dz = Math.abs(rz - z); if (dx > dy && dx > dz) rx = -ry - rz; else if (dy > dz) ry = -rx - rz; else rz = -rx - ry; return [rx, rz]; }
const wAx = (x, z) => axRound((SQ3 / 3 * x - z / 3) / HR, (2 / 3 * z) / HR);
const hdist = (a, b) => (Math.abs(a.q - b.q) + Math.abs(a.q + a.r - b.q - b.r) + Math.abs(a.r - b.r)) / 2;
function dirTo(a, b) { const [ax, az] = axW(a.q, a.r), [bx, bz] = axW(b.q, b.r), ang = Math.atan2(bx - ax, bz - az); let best = 0, bd = 9; DIRANG.forEach((d, i) => { let k = Math.abs(((ang - d + Math.PI * 3) % TAU) - Math.PI); if (k < bd) { bd = k; best = i; } }); return best; }

// ---- terrain ----
const TER = {
  plain: { n: 'Plain', c: 2, def: 0, h: 0.9, col: 0xbb9a69, grass: 1 },
  meadow: { n: 'Meadow', c: 2, def: 0, h: 0.8, col: 0x8f9a5c, grass: 1.3 },
  farm: { n: 'Wheat field', c: 2, def: 0, h: 0.75, col: 0xcdab58 },
  forest: { n: 'Forest', c: 4, def: 0.2, h: 1.1, col: 0x737a44, cover: 1 },
  hill: { n: 'Hill', c: 4, def: 0.25, h: 3.1, col: 0xb19a6e, high: 1, grass: 0.6 },
  mount: { n: 'Mountain', c: 99, def: 0.4, h: 7.6, col: 0xa69b87 },
  river: { n: 'River', c: 6, def: -0.2, h: -1.0, col: 0x7b7a56, water: 1 },
  ford: { n: 'Ford', c: 3, def: -0.1, h: -0.3, col: 0xb3a587, water: 1 },
  sea: { n: 'Sea', c: 99, def: 0, h: -3.8, col: 0xc9b98a, water: 1 },
  sand: { n: 'Beach', c: 2, def: -0.05, h: 0.4, col: 0xe3d0a2 },
  marsh: { n: 'Salt marsh', c: 5, def: -0.1, h: 0.12, col: 0x8e9671 },
  road: { n: 'Road', c: 1, def: 0, h: 0.85, col: 0xc9ab7c },
  town: { n: 'Town', c: 2, def: 0.2, h: 0.95, col: 0xc7b48c, heal: 20 },
  fort: { n: 'Fort', c: 2, def: 0.4, h: 1.05, col: 0xc4b28d, heal: 10 },
  temple: { n: 'Sanctuary', c: 2, def: 0.3, h: 1.1, col: 0xd2c6a8, heal: 15 },
  camp: { n: 'Camp', c: 2, def: 0.15, h: 0.9, col: 0xb9a07a, heal: 15 },
  wall: { n: 'Wall', c: 99, def: 0.5, h: 1.0, col: 0xbfae8a },
  gate: { n: 'Gate', c: 99, def: 0.5, h: 1.0, col: 0xbfae8a },
  ruin: { n: 'Ruins', c: 3, def: 0.25, h: 1.0, col: 0xbcae8e },
};
for (const k in TER) TER[k].k = k;

// ---- factions ----
const FAC = {
  mac: { n: 'Macedon', col: 0x7b4fe3, css: '#9a74ff' },
  car: { n: 'Carthage', col: 0xb8243a, css: '#e0475a' },
  ely: { n: 'Elymians', col: 0x86a63a, css: '#a6c450' },
  cam: { n: 'Campanians', col: 0xe0892a, css: '#f0a046' },
  syr: { n: 'Syracuse', col: 0x2aa6c8, css: '#45c0e0' },
  rom: { n: 'Rome', col: 0xd8452c, css: '#f2643f' },
  reb: { n: 'Elymian rebels', col: 0x5f7a2a, css: '#8fae3c' },
  neu: { n: 'Sicel militia', col: 0x9a8a6a, css: '#c2ae86' },
};
// ---- class counters: attacker -> defender -> multiplier ----
const CLS = { heavy: 'Heavy infantry', spear: 'Spearmen', pike: 'Phalanx', skirm: 'Skirmishers', missile: 'Archers', cav: 'Cavalry', lcav: 'Light cavalry', ele: 'Elephants', chariot: 'Chariots', siege: 'Siege engine', hero: 'Officer' };
const TRI = {
  pike: { cav: 1.5, lcav: 1.5, chariot: 1.6, ele: 1.45 }, spear: { cav: 1.35, lcav: 1.35, chariot: 1.45, ele: 1.2 },
  cav: { missile: 1.5, skirm: 1.35, siege: 2, pike: 0.6, ele: 0.6 }, lcav: { missile: 1.4, siege: 1.8, pike: 0.6, ele: 0.7, skirm: 1.15 },
  missile: { pike: 1.3, spear: 1.15, ele: 1.25, heavy: 0.85 }, skirm: { ele: 1.6, chariot: 1.5, pike: 1.2, heavy: 0.85 },
  heavy: { spear: 1.15, pike: 1.15, skirm: 1.2, missile: 1.15 }, ele: { heavy: 1.3, spear: 1.25, pike: 1.1, missile: 1.4, skirm: 1.2, cav: 1.35, lcav: 1.35 },
  chariot: { heavy: 1.2, spear: 1.05, missile: 1.5, skirm: 1.3 }, hero: { cav: 1.1 }, siege: {},
};
// ---- unit types ----
// mv = movement in half-steps (2 = one plain hex); r = [min,max] range; N = figures; a = attack animation (0 thrust,1 chop,2 bow,3 throw); gr = growth chances (hp, atk, def) in %
const UT = {
  hero: { n: 'Menon', cls: 'hero', hp: 100, atk: 26, def: 18, mv: 10, r: [1, 1], mor: 100, N: 1, m: 'hero', a: 1, gr: [70, 60, 50], desc: 'A file leader of the hypaspists. The king noticed him at the Hydaspes.' },
  hypaspist: { n: 'Hypaspists', f: 'mac', cls: 'heavy', hp: 100, atk: 22, def: 14, mv: 8, r: [1, 1], mor: 90, N: 6, m: 'hypaspist', a: 0, cost: 120, gr: [55, 45, 45], promo: ['argyraspid', 'agema'], ab: 'rush', desc: 'The king\u2019s foot guard. They have fought in every battle since the Granicus.' },
  argyraspid: { n: 'Silver Shields', f: 'mac', cls: 'heavy', hp: 118, atk: 24, def: 20, mv: 8, r: [1, 1], mor: 100, N: 6, m: 'argyraspid', a: 0, cost: 210, gr: [55, 40, 60], ab: 'rush', promoted: 1, desc: 'Hypaspists who came back from India. Their shields are plated with silver.' },
  agema: { n: 'Royal Agema', f: 'mac', cls: 'heavy', hp: 108, atk: 29, def: 16, mv: 8, r: [1, 1], mor: 100, N: 6, m: 'agema', a: 1, gr: [50, 60, 40], ab: 'rush', promoted: 1, desc: 'The senior company of the hypaspists, the king\u2019s guard on foot.' },
  phalanx: { n: 'Pezhetairoi', f: 'mac', cls: 'pike', hp: 110, atk: 20, def: 12, mv: 6, r: [1, 1], mor: 85, N: 6, m: 'phalangite', a: 0, cost: 100, gr: [60, 40, 45], promo: ['asthetairoi'], ab: 'brace', front: 1, desc: 'Foot Companions with the six-metre sarissa. +30% defence to the front on open ground. Weak on the flanks.' },
  asthetairoi: { n: 'Asthetairoi', f: 'mac', cls: 'pike', hp: 126, atk: 24, def: 15, mv: 6, r: [1, 1], mor: 95, N: 6, m: 'asthetairoi', a: 0, gr: [60, 45, 50], ab: 'brace', front: 1, promoted: 1, desc: 'Elite pike battalions from Upper Macedonia.' },
  agrianian: { n: 'Agrianians', f: 'mac', cls: 'skirm', hp: 70, atk: 15, def: 7, mv: 10, r: [1, 2], mor: 75, N: 5, m: 'agrianian', a: 3, ab: 'volley', cost: 80, gr: [45, 50, 30], forest: 1, promo: ['agrhunter'], desc: 'Thracian hill javelinmen. Forest costs them no more than open ground.' },
  agrhunter: { n: 'Agrianian Hunters', f: 'mac', cls: 'skirm', hp: 82, atk: 19, def: 9, mv: 12, r: [1, 2], mor: 85, N: 5, m: 'agrianian', a: 3, ab: 'volley', gr: [45, 55, 35], forest: 1, promoted: 1, desc: 'Agrianians who fought at the Persian Gates. They move farther and throw harder than the rest.' },
  archer: { n: 'Cretan Archers', f: 'mac', cls: 'missile', hp: 65, atk: 16, def: 5, mv: 8, r: [2, 3], mor: 70, N: 5, m: 'archer', a: 2, cost: 90, gr: [40, 55, 25], ab: 'fire', promo: ['cretanmaster'], desc: 'Hired bowmen from Crete. They can\u2019t strike back at anyone next to them.' },
  cretanmaster: { n: 'Cretan Masters', f: 'mac', cls: 'missile', hp: 76, atk: 20, def: 7, mv: 8, r: [2, 4], mor: 80, N: 5, m: 'archer', a: 2, gr: [40, 60, 30], ab: 'fire', promoted: 1, desc: 'Cretan veterans. They shoot out to four hexes.' },
  companion: { n: 'Companion Cavalry', f: 'mac', cls: 'cav', hp: 90, atk: 26, def: 12, mv: 12, r: [1, 1], mor: 95, N: 4, m: 'companion', a: 0, ab: 'wedge', cost: 180, gr: [50, 60, 40], charge: 1, promo: ['royalile'], desc: 'The Hetairoi. Move three hexes or more before attacking and the charge does 30% more.' },
  royalile: { n: 'Royal Ile', f: 'mac', cls: 'cav', hp: 104, atk: 31, def: 15, mv: 12, r: [1, 1], mor: 100, N: 4, m: 'royalile', a: 0, ab: 'wedge', gr: [50, 65, 40], charge: 1, promoted: 1, desc: 'The first squadron of the Companions. It rides next to the king.' },
  prodromoi: { n: 'Prodromoi', f: 'mac', cls: 'lcav', hp: 75, atk: 18, def: 8, mv: 14, r: [1, 1], mor: 80, N: 4, m: 'prodromos', a: 0, ab: 'wedge', cost: 110, gr: [45, 50, 35], desc: 'Scouts with lances. Seven hexes a turn, good for hunting slingers and engines.' },
  lithobolos: { n: 'Stone-throwers', f: 'mac', cls: 'siege', hp: 60, atk: 30, def: 4, mv: 4, r: [2, 4], mor: 60, N: 1, m: 'lithobolos', a: 0, cost: 160, gr: [40, 50, 20], noCounter: 1, struct: 2.5, desc: 'Torsion engines built by Diades. Triple damage to walls and gates. They can\u2019t move and shoot in the same turn.' },
  elephantM: { n: 'Indian Elephants', f: 'mac', cls: 'ele', hp: 140, atk: 30, def: 14, mv: 8, r: [1, 1], mor: 70, N: 2, m: 'elephantM', a: 0, ab: 'trample', cost: 260, gr: [60, 45, 40], desc: 'Alexander brought them west from India. Cavalry does 40% less damage to them.' },
  peltast: { n: 'Syracusan Peltasts', f: 'syr', cls: 'skirm', hp: 70, atk: 15, def: 8, mv: 10, r: [1, 2], mor: 75, N: 5, m: 'agrianian', a: 3, ab: 'volley', cost: 80, gr: [45, 50, 30], forest: 1, desc: 'A light shield and a bundle of javelins. They throw from two hexes away.' },
  syrcav: { n: 'Syracusan Horse', f: 'syr', cls: 'cav', hp: 85, atk: 21, def: 11, mv: 12, r: [1, 1], mor: 85, N: 4, m: 'prodromos', a: 0, ab: 'wedge', cost: 150, gr: [45, 45, 35], desc: 'Rich men of Syracuse on Sicilian horses. Many of them sit in the Six Hundred.' },
  hoplite: { n: 'Syracusan Hoplites', f: 'syr', cls: 'spear', hp: 105, atk: 19, def: 15, mv: 8, r: [1, 1], mor: 85, N: 6, m: 'hoplite', a: 0, cost: 110, gr: [50, 40, 50], desc: 'Citizen spearmen of Syracuse.' },
  elymian: { n: 'Elymian Javelins', f: 'ely', cls: 'skirm', hp: 72, atk: 15, def: 8, mv: 10, r: [1, 2], mor: 80, N: 5, m: 'elymian', a: 3, ab: 'volley', cost: 85, gr: [45, 50, 35], forest: 1, desc: 'Javelin men from the hills around Eryx. Forest costs them no more than open ground.' },
  campanian: { n: 'Campanian Swords', f: 'cam', cls: 'heavy', hp: 100, atk: 24, def: 11, mv: 8, r: [1, 1], mor: 75, N: 6, m: 'campanian', a: 1, cost: 130, gr: [50, 55, 35], desc: 'Oscan swordsmen from Campania, hired by whoever pays.' },
  agathocles: { n: 'Agathocles', f: 'syr', cls: 'hero', hp: 95, atk: 28, def: 15, mv: 10, r: [1, 1], mor: 100, N: 1, m: 'agathocles', a: 1, gr: [60, 60, 40], desc: 'A potter\u2019s son from Syracuse, living in exile. He wants Sicily for himself.' },
  militia: { n: 'Sicel Militia', f: 'neu', cls: 'spear', hp: 85, atk: 15, def: 11, mv: 8, r: [1, 1], mor: 70, N: 5, m: 'militia', a: 0, gr: [40, 40, 40], desc: 'Hill farmers defending their own town.' },
  libyan: { n: 'Libyan Spearmen', f: 'car', cls: 'spear', hp: 100, atk: 18, def: 13, mv: 8, r: [1, 1], mor: 80, N: 6, m: 'libyan', a: 0, cost: 100, gr: [50, 40, 45], desc: 'Spearmen from the Libyan villages Carthage rules. Cheap and steady.' },
  sacred: { n: 'Sacred Band', f: 'car', cls: 'heavy', hp: 110, atk: 23, def: 17, mv: 8, r: [1, 1], mor: 95, N: 6, m: 'sacred', a: 0, cost: 150, gr: [55, 45, 55], desc: 'Citizens of Carthage with white shields and the best armour in the army.' },
  slinger: { n: 'Balearic Slingers', f: 'car', cls: 'missile', hp: 60, atk: 17, def: 4, mv: 8, r: [2, 3], mor: 70, N: 5, m: 'slinger', a: 3, cost: 80, gr: [40, 55, 25], desc: 'Slingers from Mallorca and Menorca. They shoot two to three hexes.' },
  numidian: { n: 'Numidian Riders', f: 'car', cls: 'lcav', hp: 75, atk: 16, def: 8, mv: 14, r: [1, 2], mor: 75, N: 4, m: 'numidian', a: 3, cost: 110, gr: [45, 50, 35], desc: 'Javelin horsemen. They throw from two hexes and move seven.' },
  punicCav: { n: 'Punic Cavalry', f: 'car', cls: 'cav', hp: 90, atk: 22, def: 12, mv: 12, r: [1, 1], mor: 85, N: 4, m: 'punicCav', a: 0, ab: 'wedge', cost: 160, gr: [50, 50, 40], charge: 1, desc: 'Citizen horsemen of Carthage.' },
  chariot: { n: 'War Chariots', f: 'car', cls: 'chariot', hp: 90, atk: 28, def: 10, mv: 12, r: [1, 1], mor: 80, N: 2, m: 'chariot', a: 0, cost: 170, gr: [45, 55, 30], open: 1, desc: 'Four-horse chariots. +15% attack on plain and road. They can\u2019t enter forest, hills or marsh.' },
  iberian: { n: 'Iberian Scutarii', f: 'car', cls: 'heavy', hp: 95, atk: 21, def: 12, mv: 8, r: [1, 1], mor: 80, N: 6, m: 'iberian', a: 1, cost: 120, gr: [50, 50, 40], desc: 'Hired swordsmen from Spain with the falcata.' },
  celt: { n: 'Gallic Warband', f: 'car', cls: 'heavy', hp: 100, atk: 26, def: 8, mv: 8, r: [1, 1], mor: 70, N: 6, m: 'celt', a: 1, cost: 115, gr: [55, 60, 25], shock: 1, desc: 'Gallic mercenaries. Their first hit in a battle costs the enemy 15 more morale.' },
  elephant: { n: 'War Elephants', f: 'car', cls: 'ele', hp: 150, atk: 32, def: 14, mv: 8, r: [1, 1], mor: 70, N: 2, m: 'elephant', a: 0, ab: 'trample', cost: 260, gr: [60, 45, 40], desc: 'Forest elephants from the Atlas. Carthage caught them when it heard about Alexander\u2019s.' },
  hastati: { n: 'Hastati', f: 'rom', cls: 'heavy', hp: 95, atk: 21, def: 13, mv: 8, r: [1, 1], mor: 80, N: 6, m: 'hastatus', a: 1, cost: 100, gr: [50, 50, 40], desc: 'Young Roman legionaries with the long scutum.' },
  principes: { n: 'Principes', f: 'rom', cls: 'heavy', hp: 105, atk: 23, def: 15, mv: 8, r: [1, 1], mor: 90, N: 6, m: 'princeps', a: 1, cost: 130, gr: [50, 50, 45], desc: 'The second line of the legion, men in their prime.' },
  triarii: { n: 'Triarii', f: 'rom', cls: 'spear', hp: 110, atk: 20, def: 18, mv: 6, r: [1, 1], mor: 100, N: 6, m: 'triarius', a: 0, cost: 140, gr: [55, 40, 55], desc: 'Veteran spearmen who kneel in the legion\u2019s third line.' },
  velites: { n: 'Velites', f: 'rom', cls: 'skirm', hp: 65, atk: 15, def: 6, mv: 10, r: [1, 2], mor: 70, N: 5, m: 'velite', a: 3, cost: 70, gr: [40, 50, 30], desc: 'Light skirmishers in wolf-skin caps.' },
  equites: { n: 'Equites', f: 'rom', cls: 'cav', hp: 85, atk: 20, def: 12, mv: 12, r: [1, 1], mor: 85, N: 4, m: 'eques', a: 0, ab: 'wedge', cost: 150, gr: [45, 50, 40], charge: 1, desc: 'Roman citizen cavalry.' },
};
for (const k in UT) { const u = UT[k]; u.k = k; u.cost = u.cost || 0; u.f = u.f || 'mac'; }
// ---- bosses (generals) ----
const BOSS = {
  bostar: { cry: 'The Sea-Gate holds!', base: 'sacred', n: 'Bostar', title: 'Captain of the Sea-Gate', fac: 'car', hp: 190, atk: 24, def: 18, mv: 8, N: 3, m: 'sacred', port: 'bostar', abil: ['oath', 'ships'], tells: { strike: 'Bostar lowers his spear and leans in.', feint: 'Bostar\u2019s eyes flick to your shield arm.', guard: 'Bostar plants his feet behind his shield.' }, deceive: 0.2 },
  ailymas: { cry: 'Ride them into the dust!', base: 'numidian', n: 'Ailymas', title: 'Prince of the Numidians', fac: 'car', hp: 260, atk: 24, def: 13, mv: 16, r: [1, 2], N: 3, m: 'numidian', port: 'ailymas', abil: ['storm', 'twice'], tells: { strike: 'Ailymas spurs his horse straight at you.', feint: 'Ailymas wheels his horse, smiling.', guard: 'Ailymas reins in and raises his little shield.' }, deceive: 0.3 },
  entellos: { cry: 'The goddess sees you!', base: 'elymian', n: 'Entellos', title: 'Warden of Eryx', fac: 'reb', hp: 280, atk: 26, def: 18, mv: 8, N: 3, m: 'elymianLord', port: 'entellos', abil: ['favor', 'rocks'], tells: { strike: 'Entellos raises the old boxing gauntlets of his namesake.', feint: 'Entellos mutters a prayer and sidesteps.', guard: 'Entellos sets his back to the temple wall.' }, deceive: 0.15 },
  gisgo: { cry: 'Wheels and blood!', base: 'chariot', n: 'Gisgo', title: 'Master of Chariots', fac: 'car', hp: 290, atk: 30, def: 16, mv: 12, N: 2, m: 'chariot', port: 'gisgo', abil: ['scythe', 'whip'], tells: { strike: 'Gisgo cracks his whip over the team.', feint: 'Gisgo hauls the reins left.', guard: 'Gisgo\u2019s driver crouches behind the rail.' }, deceive: 0.25 },
  hamilcar: { cry: 'Carthage does not kneel!', base: 'sacred', n: 'Hamilcar', title: 'Governor of Punic Sicily', fac: 'car', hp: 360, atk: 30, def: 21, mv: 8, N: 3, m: 'hamilcar', port: 'hamilcar', abil: ['fire', 'oath', 'reserves'], tells: { strike: 'Hamilcar draws the bronze sword of his fathers.', feint: 'Hamilcar laughs and lets his guard drop.', guard: 'Hamilcar\u2019s bodyguards close their shields around him.' }, deceive: 0.3 },
  hanno: { cry: 'Trample them!', base: 'elephant', n: 'Hanno', title: 'General of Carthage', fac: 'car', hp: 340, atk: 34, def: 16, mv: 8, N: 2, m: 'elephant', port: 'hanno', abil: ['stampede', 'reserves'], tells: { strike: 'Hanno\u2019s elephant lowers its tusks.', feint: 'The great beast sways, trumpeting.', guard: 'Hanno\u2019s guards ring the elephant with shields.' }, deceive: 0.2 },
  bomilcar: { cry: 'For the Council!', base: 'punicCav', n: 'Bomilcar', title: 'General of Carthage', fac: 'car', hp: 250, atk: 28, def: 15, mv: 12, N: 3, m: 'punicCav', port: 'bomilcar', abil: ['reserves'], tells: { strike: 'Bomilcar couches his lance.', feint: 'Bomilcar glances back toward the city.', guard: 'Bomilcar raises his shield and waits.' }, deceive: 0.35 },
  sosistratus: { cry: 'For the Six Hundred!', base: 'hoplite', n: 'Sosistratus', title: 'First of the Six Hundred', fac: 'syr', hp: 290, atk: 27, def: 21, mv: 8, N: 3, m: 'hoplite', port: 'sosistratus', abil: ['oath', 'reserves'], tells: { strike: 'Sosistratus lowers his spear over the rim of his shield.', feint: 'Sosistratus calls to his mercenaries in Oscan.', guard: 'Sosistratus sinks behind his aspis.' }, deceive: 0.3 },
  ptolemy: { cry: 'Macedonians, with me!', base: 'companion', n: 'Ptolemy', title: 'Bodyguard of the King', fac: 'mac', hp: 310, atk: 29, def: 18, mv: 12, N: 3, m: 'companion', port: 'ptolemy', abil: ['oath', 'reserves'], tells: { strike: 'Ptolemy couches his lance.', feint: 'Ptolemy wheels his horse as if to ride away.', guard: 'The Companions close up around Ptolemy.' }, deceive: 0.3 },
  postumius: { cry: 'Romans, stand fast!', base: 'principes', n: 'Sp. Postumius', title: 'Consul of Rome', fac: 'rom', hp: 300, atk: 29, def: 20, mv: 8, N: 3, m: 'consul', port: 'postumius', abil: ['oath', 'reserves'], tells: { strike: 'The consul draws his gladius.', feint: 'The consul calls an order to the triarii.', guard: 'The lictors close around the consul.' }, deceive: 0.25 },
};
// ---- hero ranks & skill tree ----
const RANKS = [
  { lvl: 1, n: 'Lochagos', d: 'File leader', cp: 3, rad: 2 },
  { lvl: 3, n: 'Pentakosiarchos', d: 'Commander of five hundred', cp: 4, rad: 3 },
  { lvl: 6, n: 'Chiliarchos', d: 'Commander of a thousand. He gets a horse.', cp: 5, rad: 3, mounted: 1 },
  { lvl: 9, n: 'Strategos', d: 'General of the army', cp: 6, rad: 4, mounted: 1 },
];
const SKILLS = {
  v1: { b: 0, n: 'Shield Drill', d: 'Menon gains +3 defence.', req: [] },
  v2: { b: 0, n: 'Riposte', d: 'When Menon is attacked up close he strikes first.', req: ['v1'] },
  v3: { b: 0, n: 'Lion\u2019s Leap', d: 'When Menon destroys a company he can move again.', req: ['v2'] },
  v4: { b: 0, n: 'Duelist', d: 'In a duel you read the general\u2019s stance 9 times in 10. Winning blows do 30% more damage.', req: ['v2'] },
  v5: { b: 0, n: 'Spear of Opis', d: 'Menon ignores half of enemy defence. Each of his kills restores 20 morale nearby.', req: ['v3', 'v4'], cap: 1 },
  c1: { b: 1, n: 'Carrying Voice', d: 'The command circle grows by 1 hex.', req: [] },
  c2: { b: 1, n: 'Paean', d: 'Active. 2 momentum. Companies in the command circle get +25% attack until your next turn.', req: ['c1'], act: 'paean', cost: 2 },
  c3: { b: 1, n: 'Rally', d: 'Active. 2 momentum. Companies in the command circle get 40 morale back. Routed companies return to the line but can\u2019t act this turn.', req: ['c1'], act: 'rally', cost: 2 },
  c4: { b: 1, n: 'Oblique Order', d: '+1 command point every turn.', req: ['c2', 'c3'] },
  c5: { b: 1, n: 'Hammer and Anvil', d: 'Your cavalry does 40% more damage to an enemy your infantry is already touching.', req: ['c4'], cap: 1 },
  s1: { b: 2, n: 'Forced March', d: 'Companies that start the turn in the command circle move one hex farther.', req: [] },
  s2: { b: 2, n: 'Supply Lines', d: 'Companies in the command circle heal 10 strength at the start of each turn.', req: ['s1'] },
  s3: { b: 2, n: 'Diades\u2019 Engineers', d: 'Siege engines +1 range. Walls and gates take double damage.', req: ['s1'] },
  s4: { b: 2, n: 'Ambush', d: 'Companies that start the turn in forest do 30% more damage.', req: ['s2'] },
  t1: { b: 3, n: 'Royal Treasurer', d: 'Towns pay 15% more. In the campaign, battles pay 20% more.', req: [] },
  t2: { b: 3, n: 'Founder of Cities', d: 'New cities cost 30% less and start as towns.', req: ['t1'] },
  t3: { b: 3, n: 'Recruiting Officer', d: 'Companies cost 15% less to raise, in camp and in war.', req: ['t1'] },
  t4: { b: 3, n: 'Logistics of Philip', d: 'Wages 25% lower. In the campaign, companies learn 15% faster.', req: ['t2', 't3'] },
  t5: { b: 3, n: 'Friend of the King', d: 'In the campaign, one more company can march. In War, every town pays 100 drachmae more a turn.', req: ['t4'], cap: 1 },
  s5: { b: 2, n: 'Feigned Retreat', d: 'Active. 3 momentum. Every company in the command circle that has already acted can act again.', req: ['s3', 's4'], act: 'feign', cost: 3, cap: 1 },
};
const BRANCH = ['Valor', 'Command', 'Strategy', 'Statecraft'];
const ORDERS = { follow: { n: 'Follow', d: 'Keep near Menon and fight what comes close.' }, advance: { n: 'Advance', d: 'March on the nearest enemy and attack.' }, hold: { n: 'Hold', d: 'Stay put. Strike enemies in reach.' }, skirmish: { n: 'Skirmish', d: 'Stay back and shoot or throw from range.' } };
const defOrder = d => d.cls === 'missile' || d.cls === 'skirm' ? 'skirmish' : d.cls === 'siege' ? 'advance' : d.cls === 'cav' || d.cls === 'lcav' ? 'advance' : 'follow';
const xpNeed = lvl => 100;
const SAVEKEY = 'spearwon-tactics-v1';
const store = { get(k) { try { return JSON.parse(localStorage.getItem(k)); } catch (e) { return null; } }, set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} } };
