// ===== WAR MODE: the struggle for Sicily =====
// Money is counted in drachmae (a talent was 6,000 of them). Internal sums are tens of drachmae; DR() shows the real figure.
const DR = n => (Math.round(n) * 10).toLocaleString('en-US');
const COIN = '<i class="coin"></i>';
const TOWNS = ['Selinus', 'Akragas', 'Entella', 'Segesta', 'Halicyae', 'Heraclea Minoa', 'Motya', 'Panormus', 'Solus', 'Himera', 'Gela', 'Kamarina', 'Leontini', 'Herbita', 'Morgantina', 'Agyrion', 'Henna', 'Thermae', 'Hippana', 'Iaitas', 'Makella', 'Kentoripa', 'Tauromenion', 'Kale Akte'];
const NEWCITY = { mac: ['Alexandreia Sikelike', 'Philippoi', 'Nikaia', 'Eurydikeia', 'Pella Nea', 'Aigai Sikelike', 'Hephaisteia', 'Kassandreia'], car: ['Qart-Hadasht Sikelit', 'Rus-Melqart', 'Ziz Hadasht', 'Mahanet', 'Bet-Tanit'], rom: ['Colonia Fregellana', 'Latina Nova', 'Castra Sicula', 'Forum Siculum'], syr: ['Dionysias', 'Timoleonteion', 'Neapolis', 'Akrai Nea'] };
// ---- the four powers, from what they were actually good and bad at ----
const WFAC = {
  mac: { n: 'Macedon', motto: 'Spear-won land', hall: 'Bouleuterion', temple: 'Temple of Heracles', inc: 1.1, chest: 1.5, found: 0.7, pike: 0.8, unique: ['gymnasion'], boss: 'ptolemy',
    plus: ['Persian gold: the war chest starts 50% fuller and income is 10% higher.', 'Companion cavalry and the pike phalanx. The pikemen are Macedonian levies and cost 20% less to raise and to keep.', 'Founder of cities: new cities cost 30% less and start with a wall.', 'Gymnasion: recruits trained here start a level higher.', 'Diades\u2019 engineers: stone-throwers hit walls and gates three times as hard.'],
    minus: ['Elite companies are expensive to raise and to pay.', 'A long way from home: no harbours and no mercenary market.'],
    hist: 'Philip II built the army; his son took it to the Indus. By 322 BC the veterans are old, rich and far from Macedonia, and the king is looking west.' },
  car: { n: 'Carthage', motto: 'Queen of the sea', hall: 'Hall of the Suffetes', temple: 'Temple of Melqart', inc: 1.25, found: 1.0, unique: ['harbour', 'mercs'], boss: 'hamilcar', merc: 1.4,
    plus: ['The richest city in the west: income is 25% higher.', 'Harbours in coastal towns pay more every level.', 'Mercenary market: hire Iberians, Gauls and Balearic slingers without barracks.', 'Chariots, and (in this telling) war elephants caught in the Atlas.'],
    minus: ['Mercenaries cost 40% more to keep, and grumble when pay is late.', 'Few citizens fight; the Sacred Band is small and slow to replace.'],
    hist: 'A Phoenician city grown into an empire of trade, ruled by suffetes and a council of rich families. It fights with hired armies and a famous navy.' },
  rom: { n: 'Rome', motto: 'Citizens in arms', hall: 'Curia', temple: 'Temple of Mars', inc: 1.0, found: 0.75, unique: ['forum'], boss: 'postumius', levy: 0.85, levyPay: 0.8,
    plus: ['Citizen levies: legionaries cost 15% less to raise and 20% less to keep.', 'Stubborn: broken companies rally at the start of their turn if no enemy is touching them.', 'Scutum: hastati, principes and triarii take 15% less from missiles.', 'Colonies: new cities cost 25% less.'],
    minus: ['Weak horse: equites only, no elephants or heavy cavalry.', 'In 322 BC the legion is still learning; few veterans.'],
    hist: 'A republic of farmers in the middle of a twenty-year war with the Samnites. In 321 BC a whole Roman army will surrender at the Caudine Forks. In this war, Rome has crossed to Sicily early.' },
  syr: { n: 'Syracuse', motto: 'City of Dionysius', hall: 'Bouleuterion', temple: 'Temple of Athena', inc: 1.1, found: 1.0, unique: ['arsenal'], boss: 'sosistratus', walls: 0.7,
    plus: ['The great harbour and the richest farmland in Sicily: income is 10% higher.', 'Walls cost 30% less: Syracuse is the best-fortified city of the Greeks.', 'Arsenal of Dionysius: siege engines cost 30% less and start a level higher. The catapult was invented here in 399 BC.', 'Hoplites, peltasts and Syracusan horse.'],
    minus: ['Stasis: the oligarchs of the Six Hundred are hated, and towns may revolt.', 'No elephants, few elite troops.'],
    hist: 'The greatest Greek city in the west. Timoleon freed it from tyrants; now the oligarchs of the Six Hundred rule, and the exile Agathocles waits his chance.' },
};
// ---- each power's seat, first army and general ----
const WSEAT = { mac: 'Heraclea', car: 'Lilybaeum', rom: 'Messana', syr: 'Syracuse' };
const WEST = { car: 0, mac: 1, syr: 2, rom: 3 }; // the more westerly power starts on the west of the map
const WARMY = { mac: ['hypaspist', 'phalanx', 'agrianian', 'archer'], car: ['libyan', 'libyan', 'slinger', 'numidian'], rom: ['hastati', 'hastati', 'velites', 'equites'], syr: ['hoplite', 'hoplite', 'peltast', 'syrcav'] };
// who leads you when you play a power other than Macedon (Macedon is led by the officer named on the title screen)
const WLEAD = { mac: null, car: 'hamilcar', rom: 'postumius', syr: 'sosistratus' };
const WLEAD_DESC = {
  car: 'He governs the Punic towns of the west for the Council, and would like to govern the rest of the island too.',
  rom: 'A consul with one year in office and an army that is his only for as long as the year lasts.',
  syr: 'First of the Six Hundred, the rich men who rule Syracuse. Half the city would like to see him fall.',
};
const WNAME = { home: null }; // the title screen's officer name, kept while another power's general stands in for him
function warNameBack() { if (WNAME.home != null) { GS.heroName = WNAME.home; WNAME.home = null; } }
// what each commander says when your general comes for him, when you are not Macedon
const WMEET = { sosistratus: 'Syracuse has outlived better armies than yours. Come, then.', postumius: 'Rome makes no bargains. Draw your sword.', ptolemy: 'I followed the king from the Danube to the Indus. I did not come all that way to die in Sicily.' };
const WAR_UNITS = {
  mac: [['phalanx', [{ barracks: 1 }]], ['agrianian', [{ barracks: 1 }]], ['archer', [{ barracks: 2 }]], ['hypaspist', [{ barracks: 2 }]], ['argyraspid', [{ barracks: 3, gymnasion: 1 }]], ['prodromoi', [{ stables: 1 }]], ['companion', [{ stables: 2 }]], ['lithobolos', [{ workshop: 1 }]], ['elephantM', [{ stables: 2, barracks: 3 }]]],
  car: [['libyan', [{ barracks: 1 }]], ['slinger', [{ barracks: 1 }, { mercs: 1 }]], ['numidian', [{ stables: 1 }]], ['iberian', [{ barracks: 2 }, { mercs: 1 }]], ['celt', [{ barracks: 2 }, { mercs: 1 }]], ['punicCav', [{ stables: 2 }]], ['chariot', [{ stables: 2 }]], ['sacred', [{ barracks: 3 }]], ['elephant', [{ stables: 2, barracks: 3 }]]],
  rom: [['hastati', [{ barracks: 1 }]], ['velites', [{ barracks: 1 }]], ['principes', [{ barracks: 2 }]], ['campanian', [{ barracks: 2 }]], ['triarii', [{ barracks: 3 }]], ['equites', [{ stables: 1 }]], ['lithobolos', [{ workshop: 1 }]]],
  syr: [['hoplite', [{ barracks: 1 }]], ['peltast', [{ barracks: 1 }]], ['archer', [{ barracks: 2 }]], ['campanian', [{ barracks: 2 }]], ['syrcav', [{ stables: 1 }]], ['lithobolos', [{ workshop: 1 }, { arsenal: 1 }]]],
};
const MERCS = new Set(['iberian', 'celt', 'slinger', 'numidian', 'campanian', 'archer']), LEVY = new Set(['hastati', 'velites', 'principes', 'triarii']);
// ---- buildings ----
const BLD = {
  hall: { n: 'Council house', cost: [0, 0, 300, 650], d: 'Village, then Town, then City. Each tier pays more and lets every other building rise one level higher.', lv: ['Village', 'Town', 'City'] },
  market: { n: 'Agora', cost: [0, 100, 220], d: '+15 a turn for each level.', cap: 1 },
  barracks: { n: 'Barracks', cost: [0, 100, 200, 350], d: 'Each level unlocks a better tier of infantry.', cap: 1 },
  stables: { n: 'Stables', cost: [0, 160, 300], d: 'Unlocks cavalry, then heavy horse and elephants.', cap: 1 },
  workshop: { n: 'Siege workshop', cost: [0, 250], d: 'Builds stone-throwers.' },
  walls: { n: 'Walls', cost: [0, 120, 240], d: 'Your troops in the town defend 12% better for each level.' },
  temple: { n: 'Temple', cost: [0, 150], d: 'Companies here heal 15 more and regain 15 morale each turn.' },
  gymnasion: { n: 'Gymnasion', fac: 'mac', cost: [0, 220], d: 'Recruits trained here start one level higher. Unlocks the Silver Shields with level 3 barracks.' },
  harbour: { n: 'Harbour', fac: 'car', coast: 1, cost: [0, 180, 320], d: '+20 a turn for each level. Coastal towns only.' },
  mercs: { n: 'Mercenary market', fac: 'car', cost: [0, 200], d: 'Hire Iberians, Gauls and Balearic slingers here without barracks.' },
  forum: { n: 'Forum', fac: 'rom', cost: [0, 160], d: '+20 a turn. Companies starting a turn here regain 20 morale.' },
  arsenal: { n: 'Arsenal of Dionysius', fac: 'syr', cost: [0, 200], d: 'Siege engines cost 30% less here and start a level higher.' },
};
const FOUND_COST = 400;
function bldName(k, fac) { return k === 'hall' ? WFAC[fac].hall : k === 'temple' ? WFAC[fac].temple : BLD[k].n; }
function bldCost(k, lv, fac) { let c = BLD[k].cost[lv]; if (k === 'walls' && WFAC[fac].walls) c *= WFAC[fac].walls; return Math.round(c); }
function bldAllowed(k, fac, h) { const B = BLD[k]; if (B.fac && B.fac !== fac) return false; if (B.coast && !isCoast(h)) return false; return true; }
function bldMax(k, b) { const m = BLD[k].cost.length - 1; return BLD[k].cap ? Math.min(m, (b.hall || 1) + (k === 'barracks' ? 0 : 0)) : m; }
function isCoast(h) { return h.col <= 2 || h.row <= 1 || h.col >= MAP.cols - 3 || h.row >= MAP.rows - 2; }
function unitCost(k, fac, b) { let c = UT[k].cost || 100; if (fac === 'rom' && LEVY.has(k)) c *= WFAC.rom.levy; if (fac === 'mac' && k === 'phalanx') c *= WFAC.mac.pike; if (UT[k].cls === 'siege' && b && b.arsenal) c *= 0.7; return Math.round(c * (fac === GS.war?.pfac && hasSkill('t3') ? 0.85 : 1)); }
function wageOf(k, fac, side) { let c = Math.ceil((UT[k].cost || 100) * 0.06); if (fac === 'car' && MERCS.has(k)) c *= WFAC.car.merc; if (fac === 'rom' && LEVY.has(k)) c *= WFAC.rom.levyPay; if (fac === 'mac' && k === 'phalanx') c *= WFAC.mac.pike; if (side === 'A' && hasSkill('t4')) c *= 0.75; return c; }
function upkeepOf(u) { if (u.hero || u.boss || !GS.war) return 0; return wageOf(u.t, u.fac || (u.side === 'A' ? GS.war.pfac : GS.war.foe), u.side); }
function warUpkeep(side) { return sideUnits(side).reduce((s, u) => s + upkeepOf(u), 0); }
function townIncome(t) { const W = GS.war, b = W.bld[t.i], fac = t.side === 'A' ? W.pfac : W.foe; let g = [0, 15, 30, 50][b.hall || 1] + (t.cap ? 25 : 0) + 15 * (b.market || 0) + 20 * (b.harbour || 0) + 20 * (b.forum || 0); g *= WFAC[fac].inc; if (t.side === 'A' && hasSkill('t1')) g *= 1.15; if (t.side === 'A' && hasSkill('t5')) g += 10; return Math.round(g); }
function warIncome(side) { let g = 0; for (const t of GS.war.towns) if (t.side === side) g += townIncome(t); return g; }
// the computer's treasury bonus: the difficulty, evened out between commanders whose armies cost more to field
function aiIncK() { const d = GS.diff || 1; return (d > 1 ? 1.2 : d * 1.2) * ((PERS[GS.war.foe] || {}).inc || 1); } // Companion leans on the enemy's better recruits more than on his gold
function netIncome(side) { return Math.round(warIncome(side) * (side === 'B' ? aiIncK() : 1)) - Math.round(warUpkeep(side)); }
function reqMet(reqs, b) { return reqs.some(r => Object.entries(r).every(([bk, lv]) => (b[bk] || 0) >= lv)); }
function warCanRecruit(fac, b) { return (WAR_UNITS[fac] || []).filter(([k, reqs]) => reqMet(reqs, b)); }
function warLocked(fac, b) { return (WAR_UNITS[fac] || []).filter(([k, reqs]) => !reqMet(reqs, b)); }
function reqText(reqs, fac) { return reqs.map(r => Object.entries(r).map(([k, lv]) => `${bldName(k, fac)} ${lv}`).join(' + ')).join(' or '); }

// ---- setup ----
// skills and orders name the officer you actually have, and other powers' generals get their own titles for Macedonian ones
for (const o of [SKILLS.v1, SKILLS.v2, SKILLS.v3, SKILLS.v5, ORDERS.follow]) { const base = o.d; Object.defineProperty(o, 'd', { get: () => base.replace(/Menon/g, () => esc(GS.heroName || 'Menon')), enumerable: true }); }
const WSKILL = { s3: 'Master Engineers', t1: 'Treasurer', t4: 'The Paymaster\u2019s Books', t5: { car: 'Friend of the Council', rom: 'Friend of the Senate', syr: 'Friend of the Six Hundred' } };
for (const k in WSKILL) { const base = SKILLS[k].n; Object.defineProperty(SKILLS[k], 'n', { get: () => { const W = GS.war, v = WSKILL[k]; return !W || !W.lead ? base : typeof v === 'string' ? v : v[W.pfac] || base; }, enumerable: true }); }
const WSET = { pfac: 'mac', foe: 'car', size: 'm' };
function warLeadName(p) { return WLEAD[p] ? BOSS[WLEAD[p]].n : GS.heroName || 'Menon'; }
function warSetupIntro() { const p = WSET.pfac; return `You hold ${WSEAT[p]}${WSEAT[p] === WFAC[p].n ? '' : ` for ${WFAC[p].n}`}. Take the enemy capital, hold three quarters of the island\u2019s towns for three turns, or destroy the enemy army to the last company, and Sicily is yours. Towns pay drachmae every turn; every company in the field costs pay. ${esc(warLeadName(p))} can found new cities on open ground.`; }
function warCard(k, mine) { const F = WFAC[k], tag = mine ? 'div' : 'button'; return `<${tag} class="fcard" data-f="${k}"${mine ? '' : ` aria-pressed="${WSET.foe === k}"`}><b style="color:${FAC[k].css}">${F.n}</b><i>${F.motto} \u00b7 ${WSEAT[k]}</i><ul>${F.plus.map(x => `<li class="up">${x}</li>`).join('')}${F.minus.map(x => `<li class="dn">${x}</li>`).join('')}</ul></${tag}>`; }
function warFoes() { return ['mac', 'car', 'rom', 'syr'].filter(k => k !== WSET.pfac); }
async function openWarSetup() {
  if (WSET.foe === WSET.pfac) WSET.foe = warFoes()[0];
  const i = await modal(`<h3>War for Sicily</h3><p id="wIntro">${warSetupIntro()}</p><p style="color:var(--cream);margin:10px 0 4px">Play as</p><div class="seg" id="wMe">${['mac', 'car', 'rom', 'syr'].map(k => `<button data-p="${k}" aria-pressed="${WSET.pfac === k}">${WFAC[k].n}</button>`).join('')}</div><div class="fmine" id="wMine" style="margin-top:8px">${warCard(WSET.pfac, true)}</div><p style="color:var(--cream);margin:10px 0 4px">Choose your enemy</p><div class="fcards" id="wFoe">${warFoes().map(k => warCard(k)).join('')}</div><p style="margin-top:10px">Island size</p><div class="seg" id="wSize"><button data-z="s" aria-pressed="${WSET.size === 's'}">Small</button><button data-z="m" aria-pressed="${WSET.size === 'm'}">Medium</button><button data-z="l" aria-pressed="${WSET.size === 'l'}">Large</button></div>`, [{ t: 'Back' }, { t: 'Begin the war', c: 'gold' }]);
  if (i !== 1) return;
  startWar(WSET.foe, WSET.size, WSET.pfac);
}
document.addEventListener('click', e => {
  const m = e.target.closest('#wMe [data-p]');
  if (m) { WSET.pfac = m.dataset.p; if (WSET.foe === WSET.pfac) WSET.foe = warFoes()[0]; for (const x of m.parentElement.children) x.setAttribute('aria-pressed', x === m); $('wMine').innerHTML = warCard(WSET.pfac, true); $('wFoe').innerHTML = warFoes().map(k => warCard(k)).join(''); $('wIntro').innerHTML = warSetupIntro(); sfx('click'); return; }
  const b = e.target.closest('#wFoe [data-f],#wSize [data-z]'); if (!b) return; if (b.dataset.f) WSET.foe = b.dataset.f; if (b.dataset.z) WSET.size = b.dataset.z; for (const x of b.parentElement.children) x.setAttribute('aria-pressed', x === b); sfx('click');
});

function genWarMap(foe, size, pfac = 'mac') {
  const [C, R] = size === 's' ? [18, 12] : size === 'l' ? [30, 20] : [24, 16]; const seed = (Math.random() * 1e6) | 0; const rng = mulberry32(seed), rv = (a, b) => a + (b - a) * rng();
  const rows = []; const ox = rv(0, 100), oz = rv(0, 100);
  for (let r = 0; r < R; r++) { let line = ''; for (let c = 0; c < C; c++) { const n = fbm(c * 0.22 + ox, r * 0.22 + oz, 3), m = fbm(c * 0.35 + oz, r * 0.35 + ox, 2); let t = n > 0.28 ? 'M' : n > 0.14 ? 'h' : m > 0.18 ? 'f' : m < -0.25 ? ',' : '.'; if ((c === 0 || r === 0 || c === C - 1 || r === R - 1) && rng() < 0.5 && t === '.') t = 'f'; line += t; } rows.push(line.split('')); }
  let rc = Math.floor(C / 2 + rv(-3, 3)); const fords = [Math.floor(R * 0.3), Math.floor(R * 0.7)];
  for (let r = 0; r < R; r++) { rows[r][rc] = fords.includes(r) ? '=' : '~'; if (rng() < 0.35 && r < R - 1) { const nc = clamp(rc + (rng() < 0.5 ? -1 : 1), 3, C - 4); rows[r][nc] = fords.includes(r) ? '=' : '~'; rc = nc; } }
  // wet ground along the rivers and old ruins in the open: ground worth fighting over
  for (let r = 1; r < R - 1; r++) for (let c = 1; c < C - 1; c++) { if (!'.,'.includes(rows[r][c])) continue; const nearRiver = [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [-1, -1]].some(([dc, dr]) => rows[r + dr] && rows[r + dr][c + dc] === '~'); const wet = fbm(c * 0.4 + oz * 2, r * 0.4 + ox * 2, 2); if (nearRiver && wet > 0.05 && rng() < 0.45) rows[r][c] = 'm'; }
  for (let k = 0, n = size === 's' ? 2 : size === 'l' ? 5 : 3, tries = 0; k < n && tries < 200; tries++) { const c = Math.floor(rv(3, C - 3)), r = Math.floor(rv(1, R - 1)); if (rows[r][c] === '.' || rows[r][c] === ',') { rows[r][c] = 'R'; k++; } }
  parseMap(rows.map(r => r.join('')), seed, 'war');
  const westA = WEST[pfac] < WEST[foe], capA = at(westA ? 2 : C - 3, Math.floor(R / 2)), capB = at(westA ? C - 3 : 2, Math.floor(R / 2));
  const towns = [capA, capB]; let tries = 0;
  while (towns.length < (size === 's' ? 6 : size === 'l' ? 12 : 9) && tries++ < 500) { const h = at(Math.floor(rv(2, C - 2)), Math.floor(rv(1, R - 1))); if (TER[h.t].water || h.t === 'mount') continue; if (towns.some(t => hdist(t, h) < 5)) continue; towns.push(h); }
  const roadable = h => !['mount', 'river', 'sea', 'town', 'ford'].includes(h.t);
  for (const a of towns) { const others = towns.filter(t => t !== a).sort((x, y) => hdist(a, x) - hdist(a, y)).slice(0, 2); for (const b of others) { let cur = a; for (let k = 0; k < 40 && cur !== b; k++) { let best = null, bd = 1e9; for (const n of neighbors(cur)) { if (n.t === 'mount') continue; const d = hdist(n, b) + (n.t === 'river' ? 3 : 0); if (d < bd) { bd = d; best = n; } } if (!best) break; if (best.t === 'river') best.t = 'ford'; else if (roadable(best) && best !== b) best.t = 'road'; cur = best; } } }
  const tn = pfac === 'mac' || foe === 'mac' ? TOWNS.filter(n => n !== 'Heraclea Minoa') : TOWNS; // Macedon's seat is already Heraclea
  towns.forEach((h, i) => { h.t = 'town'; h.name = i === 0 ? WSEAT[pfac] : i === 1 ? WSEAT[foe] : tn[(i * 7 + seed) % tn.length]; h.side = i === 0 ? 'A' : i === 1 ? 'B' : 'N'; h.own = i === 0 ? pfac : i === 1 ? foe : 'neu'; h.style = i < 2 ? (h.own === 'car' ? 'punic' : 'greek') : rng() < 0.4 ? 'punic' : 'greek'; h.cap = i < 2; for (const n of neighbors(h)) if ((n.t === 'plain' || n.t === 'meadow') && rng() < 0.5) n.t = 'farm'; for (const n of neighbors(h)) if (n.t === 'mount') n.t = 'hill'; });
  for (const h of [capA, capB]) for (const n of neighbors(h)) if (n.t === 'mount' || n.t === 'river') n.t = 'plain';
  return { towns, capA, capB, seed };
}
// your general: the officer named on the title screen for Macedon, the power's own leader for the others
function warHero(h) {
  const W = GS.war, L = W.lead ? BOSS[W.lead] : null;
  const u = mkUnit('hero', 'A', h.q, h.r, { hero: true, name: GS.heroName, rec: W.hero, fac: W.pfac, m: L ? L.m : undefined });
  if (L) { u.title = L.title; u.desc = WLEAD_DESC[W.pfac]; } return u;
}
function warNeed() { return Math.ceil(GS.war.towns.length * 0.75); }
function warHeld(side) { let n = 0; for (const t of GS.war.towns) if (t.side === side) n++; return n; }
// how the war ends: a capital taken, three quarters of the towns held at the start of three turns running, or an army destroyed to the last company
function warCheck() {
  const W = GS.war; if (!W) return null;
  if (W.capB.side === 'A') { W.why = 'cap'; return 'win'; }
  if (W.capA.side === 'B') { W.why = 'cap'; return 'lose'; }
  if (!sideUnits('B').length) { W.why = 'army'; return 'win'; }
  if (!sideUnits('A').length && !W.heroDown) { W.why = 'army'; return 'lose'; } // a general carried off comes back, so that is not the end
  if (W.hold.A >= 3) { W.why = 'towns'; return 'win'; }
  if (W.hold.B >= 3) { W.why = 'towns'; return 'lose'; }
  return null;
}
function warObj() {
  const W = GS.war; if (!W) return ''; const N = W.towns.length;
  if (W.hold.A) return `${warHeld('A')} of ${N} towns held: turn ${W.hold.A} of 3`;
  if (W.hold.B) return `${FAC[W.foe].n} holds ${warHeld('B')} of ${N} towns: turn ${W.hold.B} of 3`;
  return `Take ${W.capB.name}, or hold ${warNeed()} of ${N} towns`;
}
function startWar(foe, size, pfac = 'mac') {
  if (pfac === foe) foe = ['car', 'mac', 'rom', 'syr'].find(k => k !== pfac);
  GS.mode = 'war'; warNameBack(); GS.heroName = GS.heroName || 'Menon'; showScreen(null); $('title').classList.remove('on');
  beginBattle(); deselect(); const g = genWarMap(foe, size, pfac); buildBattlefield(); wxSet('clear'); setTOD(pick(['day', 'day', 'dawn', 'dusk']));
  GS.war = { foe, pfac, size, lead: WLEAD[pfac], gold: { A: Math.round(220 * (WFAC[pfac].chest || 1)), B: Math.round(330 * GS.diff * (WFAC[foe].chest || 1)) }, bld: {}, towns: g.towns, capA: g.capA, capB: g.capB, heroDown: 0, founded: 0, namesUsed: 0, hold: { A: 0, B: 0 }, why: null, hero: { lvl: 4, xp: 0, hp: 124, atk: 31, def: 21 }, log: [] };
  if (GS.war.lead) { WNAME.home = GS.heroName; GS.heroName = BOSS[GS.war.lead].n; }
  for (const t of g.towns) GS.war.bld[t.i] = { hall: t.cap ? 2 : 1 + (Math.random() < 0.35 ? 1 : 0), barracks: t.side === 'N' ? 0 : 1, stables: 0, workshop: 0, walls: t.cap ? 1 : 0, market: 0, temple: 0 };
  GS.skills = []; GS.sp = 3;
  const W = GS.war, A = g.capA, B = g.capB, nb = h => neighbors(h).filter(n => TER[n.t].c < 99);
  warHero(A); const na = nb(A);
  WARMY[pfac].forEach((t, i) => { const h = na[i]; if (h) mkUnit(t, 'A', h.q, h.r, { lvl: 2, fac: pfac }); });
  const bossK = WFAC[foe].boss; mkUnit(BOSS[bossK].base, 'B', B.q, B.r, { boss: bossK, fac: foe }); const nB = nb(B);
  WARMY[foe].forEach((t, i) => { const h = nB[i]; if (h) mkUnit(t, 'B', h.q, h.r, { lvl: 2, fac: foe }); });
  for (const t of g.towns) if (t.side === 'N') mkUnit('militia', 'N', t.q, t.r, { fac: 'neu', guard: 1, ai: 'hold', lvl: 2 });
  GS.battle = { obj: warObj, enemyName: FAC[foe].n + ' moves', check: warCheck, loseText: 'Your capital has fallen.', ch: { n: 'War' } };
  // look toward the enemy, less on a narrow phone so the army stays on screen
  const hero = heroOf('A'); CAM.tx = hero.vx + (A.col < MAP.cols / 2 ? 1 : -1) * 8 * Math.min(1, innerWidth / innerHeight / 1.4); CAM.tz = hero.vz; CAM.tdist = CAM.dist = 48; CAM.orbit = 0; CAM.pitch = 0.95; CAM.yaw = 0.25;
  $('hud').classList.add('on'); AU.bossLock = false; music('battle'); uiDirty = true;
  (async () => { await turnBanner('War for Sicily', `${g.capA.name} against ${g.capB.name}`, 'gold'); await startTurn('A'); })();
}
function warTurnStart(side) {
  const W = GS.war; if (side === 'N') return; const fac = side === 'A' ? W.pfac : W.foe; if (side === 'A') wxWarTurn();
  const inc = Math.round(warIncome(side) * (side === 'B' ? aiIncK() : 1)), up = Math.round(warUpkeep(side)); W.gold[side] += inc - up;
  if (side === 'A') {
    if (W.heroDown > 0) { W.heroDown--; if (!W.heroDown) { const h = freeNear(W.capA); if (h && W.capA.side === 'A') { warHero(h); bigBanner(GS.heroName + ' returns', 'gold'); } else W.heroDown = 1; } }
    floatTxt(W.capA.x, W.capA.y + 5, W.capA.z, `+${DR(inc)} \u2212${DR(up)} dr.`, 'big');
  }
  if (W.gold[side] < 0) { for (const u of sideUnits(side)) if (!u.hero && !u.boss) u.mor -= 12 + (fac === 'car' && MERCS.has(u.t) ? 10 : 0); if (side === 'A') bigBanner('The pay chest is empty. The men grumble.', 'red'); }
  for (const t of W.towns) if (t.side === side) { const b = W.bld[t.i], u = unitAt(t); if (u && u.side === side) { if (b.temple) { u.hp = Math.min(u.maxhp, u.hp + 15); u.mor = Math.min(u.morMax, u.mor + 15); } if (b.forum) u.mor = Math.min(u.morMax, u.mor + 20); if (b.gymnasion) u.hp = Math.min(u.maxhp, u.hp + 10); syncFigs(u); } }
  if (fac === 'rom') for (const u of sideUnits(side)) if (u.routed && !neighbors(hexOf(u)).some(n => { const o = unitAt(n); return o && o.side !== side; })) { u.routed = false; u.mor = Math.max(u.mor, 40); floatTxt(u.vx, u.hy + 3, u.vz, 'RALLIED', 'lv'); }
  if (fac === 'syr' && Math.random() < 0.05) { const ts = W.towns.filter(t => t.side === side && !t.cap && !unitAt(t)); if (ts.length) { const t = pick(ts); t.side = 'N'; t.own = 'neu'; makeStruct(t); mkUnit('militia', 'N', t.q, t.r, { fac: 'neu', guard: 1, ai: 'hold', lvl: 2 }); bigBanner(`Stasis in ${t.name}: the town throws out the oligarchs`, side === 'A' ? 'red' : 'gold'); W.log.push(`Turn ${GS.turn}: ${t.name} threw out the oligarchs`); } }
  // three quarters of the towns, counted after anything this turn start has changed
  { const was = W.hold[side]; W.hold[side] = warHeld(side) >= warNeed() ? was + 1 : 0; const mine = side === 'A';
    if (W.hold[side] && !was) { bigBanner(mine ? 'Three quarters of the island is yours' : `${FAC[W.foe].n} holds three quarters of the island`, mine ? 'gold' : 'red'); chron(mine ? `You hold ${warHeld('A')} of ${W.towns.length} towns. Keep them for three turns and the war is won.` : `${FAC[W.foe].n} holds ${warHeld('B')} of ${W.towns.length} towns. If it keeps them for three turns, the war is lost.`, mine ? 'good' : 'bad'); }
    else if (!W.hold[side] && was) chron(mine ? 'You no longer hold three quarters of the towns.' : `${FAC[W.foe].n} no longer holds three quarters of the towns.`, mine ? 'bad' : 'good'); }
  if (side === 'B') warAI();
  uiDirty = true;
}
function warRecruit(side, town, k) {
  const W = GS.war, fac = side === 'A' ? W.pfac : W.foe, b = W.bld[town.i], cost = unitCost(k, fac, b); if (W.gold[side] < cost) return null; const h = freeNear(town); if (!h) return null;
  W.gold[side] -= cost; const d = UT[k]; const lv = Math.max(1, 1 + (b.barracks >= 3 ? 1 : 0) + (b.gymnasion ? 1 : 0) + (d.cls === 'siege' && b.arsenal ? 1 : 0) + (side === 'B' ? Math.min(3, Math.floor(GS.turn / 7)) + (GS.diff > 1.1 ? 1 : GS.diff < 0.9 ? -1 : 0) : 0));
  const u = mkUnit(k, side, h.q, h.r, { fac, lvl: lv }); u.acted = true; u.order = side === 'A' ? (d.cls === 'missile' || d.cls === 'skirm' ? 'skirmish' : 'follow') : null; fxBurst(u.vx, u.hy + 1, u.vz, 16, 0xeabd45, 'gold', 1.4); return u;
}
// ---- founding cities ----
function foundCost(side) { const fac = side === 'A' ? GS.war.pfac : GS.war.foe; return Math.round(FOUND_COST * WFAC[fac].found * (side === 'A' && hasSkill('t2') ? 0.7 : 1)); }
function canFoundAt(h) { if (!GS.war || !h) return false; if (!['plain', 'meadow', 'farm', 'sand', 'road', 'hill'].includes(h.t)) return false; return !GS.war.towns.some(t => hdist(t, h) < 3) && neighbors(h).length >= 5; }
function foundCity(side, h) {
  const W = GS.war, fac = side === 'A' ? W.pfac : W.foe, cost = foundCost(side); if (W.gold[side] < cost || !canFoundAt(h)) return false;
  W.gold[side] -= cost; const names = NEWCITY[fac]; const used = new Set(W.towns.map(t => t.name)); if (W.pfac === 'mac' || W.foe === 'mac') used.add('Heraclea Minoa'); h.name = names.find(n => !used.has(n)) || (TOWNS.find(n => !used.has(n)) || 'Nea Polis');
  h.t = 'town'; h.side = side; h.own = fac; h.style = fac === 'car' ? 'punic' : 'greek'; h.cap = false; h.y = Math.max(h.y, 0.4); W.towns.push(h);
  W.bld[h.i] = { hall: side === 'A' && hasSkill('t2') ? 2 : 1, barracks: 0, stables: 0, workshop: 0, walls: fac === 'mac' ? 1 : 0, market: 0, temple: 0 };
  for (const n of neighbors(h)) if ((n.t === 'plain' || n.t === 'meadow') && Math.random() < 0.6) n.t = 'farm';
  if (MAP.typeTex) { const d = MAP.typeTex.image.data; for (const x of [h, ...neighbors(h)]) d[(x.row * MAP.cols + x.col) * 4] = TTYPE.indexOf(x.t); MAP.typeTex.needsUpdate = true; }
  makeStruct(h); fxBurst(h.x, h.y + 1.5, h.z, 40, 0xeabd45, 'gold', 2.5); sfx('horn'); W.founded++;
  bigBanner(`${h.name} is founded`, side === 'A' ? 'gold' : 'red'); W.log.push(`Turn ${GS.turn}: ${FAC[fac].n} founded ${h.name}`); uiDirty = true; return true;
}
// ---- the enemy treasury and its plans ----
// Each enemy commander plays to his own character and his city's habits.
const PERS = {
  // Hamilcar, a merchant-politician: builds wealth first, buys mercenaries and horse, gathers a big army before he strikes
  car: { first: ['market', 'harbour', 'mercs'], pref: { lcav: 1.6, cav: 1.3, ele: 1.8, missile: 1.0, chariot: 1.1 }, resK: 1.1, mass: 5, guards: 2, foundEvery: 5, inc: 0.95 },
  // Postumius, a stubborn consul: barracks first, floods the field with levies and never stops coming
  rom: { first: ['barracks', 'forum'], pref: { heavy: 0.9, spear: 0.9, skirm: 0.6 }, resK: 0.95, mass: 4, guards: 1, foundEvery: 4 },
  // Ptolemy, a careful Macedonian: barracks and market first, a strong phalanx with horse on the wings, and new cities as he goes
  mac: { first: ['barracks', 'market'], pref: { cav: 1.4, pike: 1.2, heavy: 1.0 }, resK: 1.0, mass: 4, guards: 1, foundEvery: 4, inc: 1.15 },
  // Sosistratus, an oligarch with enemies at home: a citizen army first, then walls and engines
  syr: { first: ['barracks', 'market', 'walls'], pref: { cav: 1.3, spear: 1.1, siege: 0.6 }, resK: 0.9, mass: 4, guards: 1, foundEvery: 6, inc: 1.15 },
};
function warAI() {
  const W = GS.war, fac = W.foe, mine = W.towns.filter(t => t.side === 'B'), P = PERS[fac] || PERS.car;
  const reserve = () => Math.max(0, warUpkeep('B') * 2 * P.resK);
  const wishlist = b => { const L = []; if (GS.turn <= 10) for (const k of P.first) L.push(k); if ((b.hall || 1) < 3) L.push('hall'); if ((b.market || 0) < bldMax('market', b)) L.push('market'); if ((b.barracks || 0) < bldMax('barracks', b)) L.push('barracks'); for (const k of WFAC[fac].unique) L.push(k); L.push('stables', 'walls', 'temple', 'workshop'); return L; };
  for (const t of mine.sort(() => Math.random() - 0.5)) {
    const b = W.bld[t.i];
    for (const k of wishlist(b)) { if (!bldAllowed(k, fac, t)) continue; const lv = b[k] || 0; if (lv >= bldMax(k, b)) continue; const c = bldCost(k, lv + 1, fac); if (W.gold.B - c > reserve() + 120 && Math.random() < 0.55) { W.gold.B -= c; b[k] = lv + 1; if (k === 'hall') makeStruct(t); } break; }
    const avail = warCanRecruit(fac, b); const cap = 7 + Math.floor(GS.turn / 2) + mine.length * 2; if (!avail.length || sideUnits('B').length >= cap) continue;
    if (netIncome('B') < -25 && W.gold.B < 300) continue;
    // weigh what the enemy fields: horse against archers, spears against horse
    const foes = sideUnits('A'), cav = foes.filter(u => u.cls === 'cav' || u.cls === 'lcav').length, foot = foes.length - cav;
    const score = ([k]) => { const d = UT[k]; let s = d.cost * 0.01 + Math.random() * 2 + (P.pref[d.cls] || 0); if (cav > foot / 2 && (d.cls === 'spear' || d.cls === 'pike')) s += 2; if (d.cls === 'ele') s += 1.2; return s; };
    // a full chest buys a second company in the same town, as long as the reserve for wages stays
    for (let n = 0; n < 2 && sideUnits('B').length < cap; n++) {
      const few = sideUnits('B').length < 6 + Math.floor(GS.turn / 4), keep = n ? reserve() : few ? 0 : reserve() * 0.5;
      const choice = avail.filter(([k]) => unitCost(k, fac, b) <= W.gold.B - keep).sort((x, y) => score(y) - score(x))[0]; if (!choice || !warRecruit('B', t, choice[0])) break;
    }
  }
  if (GS.turn >= 6 && GS.turn % P.foundEvery === 0 && W.gold.B > foundCost('B') + 300) { const spots = MAP.hex.filter(h => canFoundAt(h) && mine.some(t => hdist(t, h) <= 6) && !unitAt(h) && hdist(h, W.capA) > 6); if (spots.length) foundCity('B', pick(spots)); }
  const targets = W.towns.filter(t => t.side !== 'B');
  for (const u of sideUnits('B')) { if (u.boss) { u.goal = null; continue; } let best = null, bd = 1e9; for (const t of targets) { const d = hdist(u, t) + (t.cap ? -3 : 0) + (t.side === 'N' ? -1 : 0); if (d < bd) { bd = d; best = t; } } u.goal = best; }
  const guards = sideUnits('B').filter(u => !u.boss).sort((a, b) => hdist(a, W.capB) - hdist(b, W.capB)).slice(0, P.guards); for (const g of guards) { g.goal = null; g.ai = hdist(g, W.capB) <= 2 ? 'hold' : null; }
  // a cautious commander keeps his field army near home until it is big enough, unless his own towns are threatened
  const field = sideUnits('B').filter(u => !u.boss && !guards.includes(u)), threat = mine.some(t => sideUnits('A').some(a => hdist(a, t) <= 3));
  if (P.mass && field.length < P.mass && !threat && GS.turn > 2) for (const u of field) { const nt = W.towns.filter(t => t.side === 'N').sort((a, b) => hdist(a, u) - hdist(b, u))[0]; u.goal = nt || null; if (!nt) u.ai = 'hold'; }
  else for (const u of field) if (u.ai === 'hold' && !guards.includes(u)) u.ai = null;
}
function warOnMove(u, h) {
  if (h.t !== 'town' || h.side === u.side || u.side === 'N') return; const W = GS.war;
  h.side = u.side; h.own = u.side === 'A' ? W.pfac : W.foe; makeStruct(h); bigBanner(`${h.name} taken by ${u.side === 'A' ? FAC[W.pfac].n : FAC[W.foe].n}`, u.side === 'A' ? 'gold' : 'red'); sfx('horn');
  const b = W.bld[h.i]; for (const k of Object.keys(b)) if (BLD[k] && BLD[k].fac && BLD[k].fac !== h.own) b[k] = 0; // the conquerors pull down what they cannot use
  W.log.push(`Turn ${GS.turn}: ${h.name} taken by ${FAC[h.own].n}`); gainXP(u, 25);
}
function warOnDeath(d) { if (d.hero && d.side === 'A') { GS.war.heroDown = 3; Object.assign(GS.war.hero, { lvl: d.lvl, xp: d.xp, hp: d.maxhp, atk: d.atk, def: d.def }); bigBanner(GS.heroName + ' is carried from the field', 'red'); } }

// ---- town screen: build and recruit, with an explanation for whatever you point at ----
const TSEL = { k: null };
const TOWN_TREE = [['Civic', ['hall', 'market', 'harbour', 'forum']], ['Army', ['barracks', 'stables', 'gymnasion', 'mercs']], ['Defence', ['walls', 'workshop', 'arsenal']], ['Gods', ['temple']]];
function townHTML(h) {
  const W = GS.war, b = W.bld[h.i], fac = W.pfac, tier = BLD.hall.lv[(b.hall || 1) - 1];
  const inc = townIncome(h), net = netIncome('A');
  const rec = warCanRecruit(fac, b).map(([k]) => { const c = unitCost(k, fac, b); return `<button class="opt" data-rec="${k}" data-info="u:${k}" ${W.gold.A < c || !freeNear(h) ? 'aria-disabled="true"' : ''}><span class="oi">${clsGlyph(UT[k].cls)}</span><b>${UT[k].n}</b><small>${COIN}${DR(c)} · pay ${DR(wageOf(k, fac, 'A'))}/turn</small></button>`; }).join('');
  const lock = warLocked(fac, b).map(([k, reqs]) => `<button class="opt lockd" data-info="u:${k}" aria-disabled="true"><span class="oi">${clsGlyph(UT[k].cls)}</span><b>${UT[k].n}</b><small>Needs ${reqText(reqs, fac)}</small></button>`).join('');
  const node = k => { const lv = b[k] || 0, max = BLD[k].cost.length - 1, cap = bldMax(k, b); const c = lv < max ? bldCost(k, lv + 1, fac) : 0; const capped = lv >= cap && lv < max;
    const lvtxt = k === 'hall' ? BLD.hall.lv[(lv || 1) - 1] : lv ? `Level ${lv}` : 'Not built', pips = Array.from({ length: max }, (_, i) => `<i class="${i < lv ? 'on' : ''}"></i>`).join('');
    return `<button class="opt bld${lv ? ' has' : ''}" data-up="${k}" data-info="b:${k}" ${lv >= max || capped || W.gold.A < c ? 'aria-disabled="true"' : ''}><b>${bldName(k, fac)}</b><span class="bpips" aria-label="${lvtxt}">${pips}</span><small>${lv >= max ? 'Complete' : capped ? (k === 'hall' ? 'Needs a bigger town' : `Raise the ${bldName('hall', fac)} first`) : `${lvtxt} \u2192 ${COIN}${DR(c)}`}</small></button>`; };
  // buildings laid out as a tree of four branches, like the officer's skill tree
  const bl = `<div class="btree">${TOWN_TREE.map(([n, ks]) => { const L = ks.filter(k => BLD[k] && bldAllowed(k, fac, h)); return L.length ? `<div class="bcol"><h5>${n}</h5>${L.map(node).join('')}</div>` : ''; }).join('')}</div>`;
  return `<div class="town"><div class="thead"><h3>${esc(h.name)} <small>${tier}${h.cap ? ' · capital' : ''}</small></h3><div class="tmoney"><span>${COIN}<b>${DR(W.gold.A)}</b> in the chest</span><span>This town pays <b>${DR(inc)}</b> a turn</span><span>All towns ${DR(Math.round(warIncome('A')))} \u2212 wages ${DR(Math.round(warUpkeep('A')))} = <b style="color:${net >= 0 ? 'var(--ok)' : 'var(--bad)'}">${net >= 0 ? '+' : ''}${DR(net)}</b></span></div></div>
    <div class="tgrid"><div><p class="tl">Recruit</p><div class="opts">${rec || '<span class="small">Build barracks to recruit here.</span>'}${lock}</div><p class="tl">Build</p>${bl}</div><div class="tinfo" id="tInfo">${TSEL.k ? infoHTML(TSEL.k) : '<p class="small">Point at a company or a building to read about it. On a phone, tap it once to read and again to buy.</p>'}</div></div></div>`;
}
async function openTown(h) {
  if (!h || !GS.war || h.side !== 'A' || GS.phase !== 'player') return; UI.townHex = h; TSEL.k = null;
  await modal(townHTML(h), [{ t: 'Close', c: 'gold' }]); uiDirty = true;
}
function redrawTown() { const h = UI.townHex; if (!h) return; const el = $('modalIn'); const btns = el.querySelector('.row:last-child'); const keep = btns ? btns.outerHTML : ''; el.innerHTML = townHTML(h) + keep; }
document.addEventListener('click', e => {
  const b = e.target.closest('#modalIn [data-up],#modalIn [data-rec]'); if (!b || !GS.war || !UI.townHex) return; const k = b.dataset.info;
  if (COARSE && TSEL.k !== k) { TSEL.k = k; sfx('click'); redrawTown(); return; }
  TSEL.k = k; if (b.getAttribute('aria-disabled') === 'true') { sfx('click'); redrawTown(); return; }
  const h = UI.townHex, W = GS.war, bl = W.bld[h.i], fac = W.pfac;
  if (b.dataset.up) { const key = b.dataset.up, c = bldCost(key, (bl[key] || 0) + 1, fac); if (W.gold.A >= c) { W.gold.A -= c; bl[key] = (bl[key] || 0) + 1; sfx('coin'); if (key === 'hall') makeStruct(h); } }
  if (b.dataset.rec) { const u = warRecruit('A', h, b.dataset.rec); if (u) sfx('ready'); }
  uiDirty = true; redrawTown();
});
// details pane follows the pointer on desktop
document.addEventListener('mouseover', e => { const b = e.target.closest('[data-info]'); if (!b || COARSE) return; const pane = $('tInfo') || $('cInfo'); if (!pane) return; const k = b.dataset.info; if (pane.dataset.k === k) return; pane.dataset.k = k; pane.innerHTML = infoHTML(k); });

async function warSkills() {
  const html = `<h3>${esc(GS.heroName)} \u00b7 skills</h3><p>${GS.sp} point${GS.sp === 1 ? '' : 's'} to spend. ${esc(GS.heroName)} earns a point every level.</p>` + skillTree(GS.skills, GS.sp);
  const p = modal(html, [{ t: 'Done', c: 'gold' }]);
  $('modalIn').addEventListener('click', function f(e) { const t = e.target.closest('[data-sk]'); if (!t) return; const k = t.dataset.sk; if (GS.sp > 0 && !GS.skills.includes(k) && SKILLS[k].req.every(q => GS.skills.includes(q))) { GS.skills.push(k); GS.sp--; if (CAMP && !GS.war) CAMP.hero.sp = GS.sp; sfx('level'); if (k === 'v1') { const h = heroOf('A'); if (h) h.def += 3; } $('modalIn').removeEventListener('click', f); $('modal').style.display = 'none'; warSkills(); } });
  await p; uiDirty = true;
}
async function warEnd(win) {
  music(win ? 'victory' : 'defeat'); bigBanner(win ? 'Victory' : 'Defeat', win ? 'gold' : 'red'); await wait(1.4);
  const W = GS.war, held = W.towns.filter(t => t.side === 'A').length, foe = FAC[W.foe].n, why = W.why || 'cap';
  const head = win ? 'Sicily is yours' : why === 'towns' ? `${foe} holds Sicily` : why === 'army' ? 'Your army is gone' : `${W.capA.name} has fallen`;
  const body = win ? (why === 'towns' ? `${held} of ${W.towns.length} towns have been yours for three turns. ${foe} asks for terms.` : why === 'army' ? `The last company of ${foe} was broken on turn ${GS.turn}. There is no one left to hold ${W.capB.name}.` : `${GS.heroName} rides into ${W.capB.name} on turn ${GS.turn}.`)
    : why === 'towns' ? `${foe} has held three quarters of the island’s towns for three turns. The war is lost.` : why === 'army' ? 'No company of yours is left in the field. The war is lost.' : 'The war is lost.';
  await modal(`<h3>${esc(head)}</h3><p>${esc(body)}</p><div class="gains"><div><b>${GS.turn}</b><span>Turns</span></div><div><b>${GS.slain || 0}</b><span>Enemies broken</span></div><div><b>${held}</b><span>Towns held</span></div><div><b>${W.founded}</b><span>Cities founded</span></div><div><b>${heroOf('A') ? heroOf('A').lvl : W.hero.lvl}</b><span>${W.lead ? 'General\u2019s level' : 'Officer level'}</span></div></div>${deedsWar(win)}${W.log.length ? `<p class="small">${W.log.slice(-6).map(esc).join('<br>')}</p>` : ''}`, [{ t: 'Title', c: 'gold' }]);
  GS.battle = null; GS.war = null; warNameBack(); $('hud').classList.remove('on'); $('title').classList.add('on'); music('menu'); setupTitleScene();
}

// ---- events: the war throws up choices, as in Great Conqueror and Total War ----
const WAR_EVENTS = [
  { id: 'merc', ok: W => W.gold.A >= 1200, t: 'A Campanian captain at the gate', b: 'A scarred Oscan officer and three hundred swords have walked in from the hills. Their last employer stopped paying. Yours, he says, looks like a man who pays.',
    o: [{ t: 'Hire them · 1,200', go: W => { W.gold.A -= 120; const h = freeNear(W.capA); if (h) mkUnit('campanian', 'A', h.q, h.r, { fac: 'cam', tint: 'cam', lvl: 3, name: 'Campanian Swords' }); return 'The Campanians sign on. Keep paying them.'; } }, { t: 'Send them away', go: () => 'They shrug and walk off toward the enemy camp.' }] },
  { id: 'grain', ok: () => true, t: 'Grain ships from Egypt', b: 'Three round-bellied merchantmen from Naucratis are in the harbour with wheat. The captains will sell it to you, or you can give it to the men.',
    o: [{ t: 'Sell the cargo · +800', go: W => { W.gold.A += 80; return 'The merchants pay in good Attic silver.'; } }, { t: 'Feed the army', go: () => { for (const u of sideUnits('A')) { u.mor = Math.min(u.morMax, u.mor + 25); u.hp = Math.min(u.maxhp, u.hp + Math.round(u.maxhp * 0.15)); syncFigs(u); } return 'Fresh bread in every tent. The men are in good heart.'; } }] },
  { id: 'omen', ok: W => W.gold.A >= 300, t: 'An eagle on the right', b: W => `At dawn an eagle came down on the right of the camp and took a hare. ${W.pfac === 'mac' ? 'The seer Aristander would have called it a sign.' : 'Any seer would call it a sign.'} Yours wants a sacrifice to make sure.`,
    o: [{ t: 'Sacrifice a bull · 300', go: W => { W.gold.A -= 30; for (const u of sideUnits('A')) { u.mor = u.morMax; u.cd = {}; } return 'The omens are good. Every company is ready and every special order is fresh.'; } }, { t: 'Eagles eat hares', go: () => 'The seer looks sour. The men do not seem to mind.' }] },
  { id: 'plague', ok: W => W.towns.some(t => t.side === 'A' && !t.cap), t: 'Fever in the lower town', b: 'A fever is going through one of your towns. The physicians want silver for herbs and for burning the bedding.',
    o: [{ t: 'Pay the physicians · 600', go: W => { W.gold.A = Math.max(0, W.gold.A - 60); return 'The fever burns itself out within the week.'; } }, { t: 'Let it run its course', go: W => { for (const u of sideUnits('A')) if (Math.random() < 0.35) { u.hp = Math.max(1, Math.round(u.hp * 0.75)); syncFigs(u); } return 'The fever spreads into the camps. Some companies are badly hit.'; } }] },
  { id: 'deserters', ok: W => W.gold.A >= 500, t: 'Deserters from the enemy', b: 'A company of enemy soldiers has crept across the lines at night. Their pay is months behind and they would rather serve you.',
    o: [{ t: 'Take them in · 500', go: W => { W.gold.A -= 50; const h = freeNear(W.capA), k = WARMY[W.foe][0]; if (h) mkUnit(k, 'A', h.q, h.r, { fac: W.foe, tint: W.pfac, lvl: 3, name: 'Turncoats' }); return 'They swear the oath and take your pay.'; } }, { t: 'Send them back in chains', go: W => { W.gold.B = Math.max(0, W.gold.B - 40); return 'Their old commander has to pay a ransom for them. He is not pleased.'; } }] },
  { id: 'spy', ok: W => W.gold.A >= 400, t: 'A spy in the enemy treasury', b: 'A clerk in the enemy capital will open the strongroom for a price. He swears he can get out half of what is in it.',
    o: [{ t: 'Pay him · 400', go: W => { W.gold.A -= 40; if (Math.random() < 0.7) { const g = Math.round(W.gold.B * 0.35); W.gold.B -= g; W.gold.A += g; return `It works. ${DR(g)} drachmae come over the wall in grain sacks.`; } return 'The clerk is caught and crucified. Your silver is gone with him.'; } }, { t: 'Spies are bad luck', go: () => 'The clerk sells the same offer to someone else.' }] },
  { id: 'storm', ok: () => WX.k !== 'storm', t: 'Weather from the west', b: 'The fishermen are hauling their boats high up the beach. They say a storm is coming in off the sea, the kind that lasts for days.',
    o: [{ t: 'Batten down', go: () => { wxSet('storm'); return 'The storm breaks before nightfall. Bowstrings will be wet for days.'; } }] },
  { id: 'veteran', ok: () => sideUnits('A').some(u => !u.hero && u.lvl >= 3), t: 'A veteran asks to retire', b: 'An old file leader, twenty years with the army and wounds in front, asks to be released with a plot of land. The men are watching what you do.',
    o: [{ t: 'Give him land · 400', go: W => { W.gold.A = Math.max(0, W.gold.A - 40); for (const u of sideUnits('A')) u.mor = Math.min(u.morMax, u.mor + 15); return 'The men cheer him out of the gate, and every one of them is thinking about his own plot of land.'; } }, { t: 'Refuse', go: W => { const u = pick(sideUnits('A').filter(x => !x.hero && x.lvl >= 3)); if (u) gainXP(u, 60); return 'He stays, grumbling, and teaches the young men everything he knows.'; } }] },
];
async function warEvent() {
  const W = GS.war; if (!W || GS.turn < 3 || (W.lastEv && GS.turn - W.lastEv < 3) || Math.random() > 0.35) return;
  W.seenEv = W.seenEv || []; const L = WAR_EVENTS.filter(e => !W.seenEv.includes(e.id) && e.ok(W)); if (!L.length) return;
  const e = pick(L); W.seenEv.push(e.id); W.lastEv = GS.turn;
  const i = await modal(`<h3>${esc(e.t)}</h3><p>${esc(typeof e.b === 'function' ? e.b(W) : e.b)}</p>`, e.o.map((o, k) => ({ t: o.t, c: k === 0 ? 'gold' : '' })));
  const msg = e.o[Math.max(0, i || 0)].go(W); uiDirty = true; if (msg) await modal(`<h3>${esc(e.t)}</h3><p>${esc(msg)}</p>`, [{ t: 'Continue', c: 'gold' }]);
}
