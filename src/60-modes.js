// ===== modes: story campaign, camp, campaign map, war =====
const LEG = { '.': 'plain', ',': 'meadow', f: 'forest', h: 'hill', M: 'mount', '~': 'river', '=': 'ford', S: 'sea', s: 'sand', m: 'marsh', r: 'road', T: 'town', F: 'fort', A: 'temple', C: 'camp', W: 'wall', G: 'gate', w: 'farm', R: 'ruin' };
function parseMap(rows, seed, geo) {
  const R = rows.length, Cn = rows[0].length; MAP = { cols: Cn, rows: R, hex: [], seed: seed || 7, geo: geo || 'war' };
  rows.forEach((line, r) => { if (line.length !== Cn) console.warn('map row', r, line.length); for (let c = 0; c < Cn; c++) { const q = c - (r - (r & 1)) / 2; MAP.hex.push({ i: r * Cn + c, col: c, row: r, q, r, t: LEG[line[c]] || 'plain', own: null, fire: 0 }); } });
  return MAP;
}
const at = (c, r) => MAP.hex[r * MAP.cols + c];
function deploySpots(list) { return list.map(([c, r]) => at(c, r)); }
// ---- campaign state ----
let CAMP = null;
function newCampaign() {
  const rec = (t, lvl, o = {}) => { const d = UT[t], L = lvl - 1; return { uid: Math.random().toString(36).slice(2, 8), t, lvl, xp: 0, hp: Math.round(d.hp + L * 6), atk: Math.round(d.atk + L * 1.2), def: Math.round(d.def + L * 0.8), kills: 0, dep: true, ...o }; };
  CAMP = { v: 1, ch: 0, flags: {}, talents: 150, unlocked: ['hypaspist', 'phalanx', 'agrianian', 'archer'], hero: { lvl: 1, xp: 0, hp: 100, atk: 26, def: 18, skills: [], sp: 1 }, roster: [rec('hypaspist', 2, { name: 'Hypaspists of the Line' }), rec('hypaspist', 1), rec('phalanx', 2), rec('agrianian', 1), rec('archer', 1)], log: [], name: GS.heroName };
}
function saveCamp() { if (CAMP) store.set(SAVEKEY, CAMP); }
// ---- chapters ----
const CHAPTERS = [
  { id: 'beach', n: 'The Beach at Lilybaeum', date: 'Summer 322 BC · dawn', tod: 'dawn', slots: 5, par: 8 },
  { id: 'eryx', n: 'The Mountain of Eryx', date: 'Summer 322 BC · midday', tod: 'day', slots: 6, par: 8 },
  { id: 'halycus', n: 'The River Halycus', date: 'Autumn 322 BC · dusk, river mist', tod: 'dusk', slots: 7, par: 9, wx: 'mist' },
  { id: 'lily', n: 'The Walls of Lilybaeum', date: 'Autumn 322 BC · night', tod: 'night', slots: 9, par: 12 },
];
function spawnRoster(spots, n) {
  const H = CAMP.hero, hs = spots[0];
  GS.skills = CAMP.hero.skills; GS.sp = CAMP.hero.sp;
  const hero = mkUnit('hero', 'A', hs.q, hs.r, { hero: true, name: GS.heroName, rec: { lvl: H.lvl, xp: H.xp, hp: H.hp, atk: H.atk, def: H.def } }); hero.recH = H;
  const dep = CAMP.roster.filter(r => r.dep).slice(0, n + (hasSkill('t5') ? 1 : 0));
  dep.forEach((r, i) => { const s = spots[i + 1] || freeNear(hs); if (s) { const u = mkUnit(r.t, 'A', s.q, s.r, { rec: r, name: r.name }); u.rec = r; } });
  return hero;
}
const E = (t, c, r, o = {}) => mkUnit(t, 'B', at(c, r).q, at(c, r).r, o);
const F = (t, c, r, o = {}) => mkUnit(t, 'A', at(c, r).q, at(c, r).r, { ally: true, ...o });
function freeNear(h) { if (!unitAt(h)) return h; for (const n of neighbors(h)) if (!unitAt(n) && TER[n.t].c < 99) return n; for (const n of neighbors(h)) for (const m of neighbors(n)) if (!unitAt(m) && TER[m.t].c < 99) return m; return null; }
async function reinforce(list, msg) { const made = []; for (const [t, c, r, side, o] of list) { const h = freeNear(at(c, r)); if (!h) continue; const u = mkUnit(t, side || 'B', h.q, h.r, o || {}); made.push(u); fxBurst(u.vx, u.hy + 1, u.vz, 12, 0xa08c70, 'dust', 1.5); } if (made.length) { focusOn(made[0].vx, made[0].vz); await wait(0.6); } return made; }
const failsHere = () => (CAMP && CAMP.fails && CHAPTERS[CAMP.ch] && CAMP.fails[CHAPTERS[CAMP.ch].id]) || 0;
const Lv = n => Math.max(1, n - Math.min(2, failsHere()) + (CAMP && CAMP.flags.bostarExecuted && CAMP.ch >= 3 ? 1 : 0) + (GS.diff > 1.1 && CAMP && CAMP.ch >= 1 ? 1 : GS.diff < 0.9 ? -1 : 0));
const BATTLES = {
  beach() {
    parseMap([
      'hhff...fffhh..ffMMhh',
      'hf..h,.rr..fh,..fMMh',
      'ff.hhF.r.w,..,ff.hMh',
      '.f..h..r.ww.f..,..hh',
      '..,...rr..w.ff.....f',
      'ff...r..,..fff..,...',
      'f,..r.....,f...ww...',
      '...r..ff.,....www.,.',
      '.,.r..f......,.....f',
      's..rr...,..,.C.....s',
      'ssssrsssssssssssssss',
      'SSSSSSSSSSSSSSSSSSSS'], 11, 'beach');
    at(5, 2).own = 'car'; at(5, 2).style = 'punic'; at(13, 9).own = 'mac';
    buildBattlefield();
    const hero = spawnRoster(deploySpots([[13, 9], [12, 8], [14, 8], [11, 9], [10, 8], [15, 9]]), 5);
    E('libyan', 8, 4, { lvl: Lv(1) }); E('libyan', 11, 3, { lvl: Lv(1), guard: 5 }); E('slinger', 7, 3, { lvl: Lv(1) }); E('slinger', 4, 3, { lvl: Lv(1), guard: 6 });
    E('libyan', 6, 2, { lvl: Lv(1), guard: 3 }); const boss = E('sacred', 5, 2, { boss: 'bostar', guard: 3 });
    return { boss, obj: 'Take the fort: defeat Bostar', enemyName: 'Bostar\u2019s garrison moves',
      async intro() { await say([
        { c: 'scout', t: 'Keels on the sand, sir. Every watchtower on this coast has lit its beacon. They know we\u2019re here.' },
        { c: 'ptolemy', sub: 'Bodyguard of the King', t: '{H}. You\u2019re the file leader who held the bank of the Hydaspes with forty men in the rain. Good. That fort on the rise watches the harbour road, and the king wants it before the sun clears Eryx.' },
        { c: 'ptolemy', t: 'Its captain is Bostar, of the Sacred Band. White shields, citizen spearmen, and they don\u2019t run.' },
        { c: 'menon', t: 'White shields show up well in this light, sir. Easier to aim at.' },
        { c: 'ptolemy', t: 'Save the wit for supper. You have five companies. Don\u2019t spend them all in one place.' },
        { c: 'alexander', sub: 'King of Macedon, Lord of Asia', t: 'Ten years ago, at Tyre, I found Carthage\u2019s envoys hiding in the temple of Melqart. I let them go home and told them I would follow. I keep my promises.' },
        { c: 'alexander', t: 'Take me that fort, file leader, and you eat at my table tonight.' },
        { c: 'menon', t: 'Then keep a place for me, Basileus. I\u2019ll be hungry.' }]); },
      async onTurn(t, side) { if (t === 3 && side === 'B' && !this.numi) { this.numi = 1; await say([{ c: 'scout', t: 'Horsemen on the left, out of the dunes! Numidians. No bridles, no saddles, and every one of them carries a fistful of javelins.' }]); await reinforce([['numidian', 0, 6, 'B', { lvl: Lv(1) }]].concat(GS.diff > 1.1 ? [['numidian', 0, 8, 'B', { lvl: Lv(1) }]] : [])); } },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'bostar', t: 'Sacred Band! Lock shields. Carthage is watching us.' }]); if (ph === 2) await say([{ c: 'bostar', t: 'Signal the ships. Every oar, every marine, ashore!' }]); },
      async reserves(b) { await reinforce([['libyan', 1, 9, 'B', { lvl: Lv(1) }], ['libyan', 2, 10, 'B', { lvl: Lv(1) }]]); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() {
        await say([{ c: 'bostar', t: 'Enjoy it, Macedonian. The walls of Lilybaeum are a great deal thicker than mine.' }, { c: 'alexander', t: 'A good fight, and a good captain at the end of it. {H}, he\u2019s your prisoner. Decide what he\u2019s worth to us.' }]);
        const i = await choose('menon', 'Bostar kneels in the sand with his hands bound behind him. He doesn\u2019t look away.', [{ t: 'Spare Bostar', s: 'He knows the walls of Lilybaeum. Mercy may buy a weakness.' }, { t: 'Execute him before the army', s: 'The men will roar for it. Carthage will remember.' }]);
        if (i === 0) { CAMP.flags.bostarSpared = 1; await say([{ c: 'bostar', t: 'A Macedonian who leaves a man his life. I won\u2019t forget it, {H}.' }, { c: 'ptolemy', t: 'He\u2019ll talk, sooner or later. They always talk to the man who spared them.' }]); }
        else { CAMP.flags.bostarExecuted = 1; await say([{ c: 'menon', t: 'For every Macedonian who bled on this sand.' }, { c: 'ptolemy', t: 'The men liked that. In Carthage they\u2019ll like it less, and they\u2019ll fight all the harder for it.' }]); }
        return { talents: 250, unlock: ['prodromoi'], log: i === 0 ? 'Spared Bostar' : 'Executed Bostar' };
      } };
  },
  eryxA() {
    parseMap([
      'MMMMhhhMMMMhhhMMMMMM',
      'MMhhfhhTATThhfhhMMMM',
      'Mhhf.hhh.r.hhf..hhMM',
      'hhf..,..rr.,..ff.hhM',
      'hf..,...r..,..fff.hh',
      'f..ff..r...,ww....hh',
      '..fff.r..,.ww..f..,h',
      '.,...r..ff.....ff...',
      '..,.r..fff..,......f',
      '.,..r.......,..ff...',
      ',...r..,...ww...,..f',
      '...r....,.......f...'], 21, 'eryx');
    for (const [c, r] of [[7, 1], [9, 1], [10, 1]]) at(c, r).own = 'ely'; at(8, 1).own = 'ely'; at(8, 1).big = 'eryx'; at(8, 1).bigS = 0.4;
    buildBattlefield();
    spawnRoster(deploySpots([[9, 3], [8, 3], [10, 3], [7, 4], [11, 4], [9, 4], [8, 5]]), 6);
    F('militia', 8, 1, { tint: 'ely', fac: 'ely', lvl: 3, name: 'Temple Guard', order: 'hold' }); F('elymian', 6, 3, { tint: 'ely', fac: 'ely', lvl: 2, name: 'Elymian Javelins' }); F('elymian', 12, 3, { tint: 'ely', fac: 'ely', lvl: 2, name: 'Elymian Javelins' });
    const boss = E('numidian', 4, 10, { boss: 'ailymas' });
    E('numidian', 2, 9, { lvl: Lv(2) }); E('numidian', 6, 11, { lvl: Lv(2) }); E('numidian', 10, 10, { lvl: Lv(2) }); E('numidian', 14, 11, { lvl: Lv(2) }); E('libyan', 7, 9, { lvl: Lv(2) }); E('libyan', 11, 9, { lvl: Lv(2) }); E('slinger', 9, 10, { lvl: Lv(2) });
    return { boss, turnLimit: 8, obj: () => `Hold the sanctuary for 8 turns or defeat Ailymas (${Math.max(0, 9 - GS.turn)} left)`, enemyName: 'Ailymas\u2019 riders',
      async intro() { await say([{ c: 'ailymas', sub: BOSS.ailymas.title, t: 'Elymians! Swear to Carthage before the sun goes down, or I burn every olive tree on this mountain and drive your herds to Utica.' }, { c: 'akestes', t: 'You came. Good. My temple guard holds the sanctuary door, but they are priests\u2019 men, not soldiers. If one Numidian sets foot inside, the mountain is lost. Hold the slopes, and the Lady will remember your names.' }, { c: 'menon', t: 'Javelins up on the high ground. Hypaspists across the temple steps. Let them ride uphill. Horses hate it.' }]); },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'ailymas', t: 'Ha! You fight well, for men who walk. Riders, wheel round!' }]); if (ph === 2) await say([{ c: 'ailymas', t: 'To me! Every rider to me! We go through them!' }]); },
      async reserves() { await reinforce([['numidian', 0, 11, 'B', { lvl: Lv(2) }], ['numidian', 19, 11, 'B', { lvl: Lv(2) }]]); },
      check() { if (!alive(this.boss)) return 'win'; if (GS.turn > 8 && GS.turnSide === 'A') return 'win'; const t = unitAt(at(8, 1)); if (t && t.side === 'B') return 'lose'; return null; }, loseText: 'The Numidians hold the sanctuary.',
      async outro() { await say([{ c: 'akestes', t: 'Eryx swears to Macedon. Our javelins are yours, and our grain too, while the harvest lasts.' }, { c: 'alexander', t: 'One friend on the mountain is worth three on the plain. Well done, {H}. I\u2019ll make a strategist of you yet.' }]); CAMP.flags.elyAlly = 1; CAMP.roster.push({ uid: 'ely1', t: 'elymian', lvl: 2, xp: 0, hp: 78, atk: 16, def: 9, kills: 0, dep: true, name: 'Javelins of Eryx' }); return { talents: 200, unlock: ['elymian', 'companion'], log: 'Allied with Eryx' }; } };
  },
  eryxB() {
    parseMap([
      'MMMMhhhMMMMhhhMMMMMM',
      'MMhhfhTTATThhfhhMMMM',
      'MMhff.hh.r.hhffhhMMM',
      'MMMhW.T..r..T.WfhMMM',
      'MMMMWWWWWGWWWWWffhMM',
      'hhff....rr....fff.hM',
      'hf..,..r.,.....ff.hh',
      'f..ff.r...,ww.....,h',
      '..fff.r.,..ww..f...h',
      '.,...r..ff.....ff...',
      '..,.r..fff..,......f',
      '...r....,....,......'], 23, 'eryx');
    for (const h of MAP.hex) if (h.t === 'town' || h.t === 'temple' || h.t === 'wall' || h.t === 'gate') { h.own = 'reb'; }
    at(8, 1).big = 'eryx'; at(8, 1).bigS = 0.4; at(9, 4).gate = { hp: Math.round(100 * GS.diff), side: 'B' };
    buildBattlefield();
    spawnRoster(deploySpots([[9, 9], [8, 9], [10, 9], [7, 10], [11, 10], [9, 10], [8, 11]]), 6);
    F('lithobolos', 10, 11, { lvl: 2, name: 'Diades\u2019 Engine' });
    const boss = E('elymian', 8, 1, { boss: 'entellos', fac: 'reb', guard: 2 });
    for (const [t, c, r] of [['elymian', 6, 3], ['elymian', 12, 3], ['elymian', 9, 2], ['militia', 8, 3], ['militia', 10, 3], ['militia', 7, 2]]) E(t, c, r, { fac: 'reb', lvl: Lv(2), guard: t === 'militia' ? 2 : 4 });
    E('elymian', 16, 6, { fac: 'reb', lvl: Lv(2) }); E('militia', 3, 6, { fac: 'reb', lvl: Lv(2) });
    return { boss, obj: 'Break the gate and defeat Entellos', enemyName: 'The Elymians defend their mountain',
      async intro() { await say([{ c: 'entellos', sub: BOSS.entellos.title, t: 'This mountain was old when Troy burned, Macedonian. The Lady watches you from her temple. Go back to your ships.' }, { c: 'ptolemy', t: 'Diades sent us one stone-thrower and a great deal of advice. Keep the engine alive and point it at the gate. The goat paths climb through the woods, so send the javelins that way.' }, { c: 'menon', t: 'Then we knock, and keep knocking.' }]); },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'entellos', t: 'Roll the stones! Let the mountain fight for us!' }]); if (ph === 2) await say([{ c: 'entellos', t: 'Lady of Eryx, give me one more hour.' }]); },
      async reserves() { await reinforce([['militia', 7, 1, 'B', { fac: 'reb', lvl: Lv(2) }], ['militia', 10, 1, 'B', { fac: 'reb', lvl: Lv(2) }]]); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() { await say([{ c: 'entellos', t: 'Take the mountain, then. You\u2019ll never own the people on it.' }, { c: 'ptolemy', t: 'The treasury is in front of you, {H}. Offerings from kings and sea captains, three hundred years of them.' }]);
        const i = await choose('menon', 'The bronze doors of the Lady\u2019s treasury stand open.', [{ t: 'Spare the sanctuary', s: 'Eryx becomes a quiet subject. +1,500 drachmae in tribute.' }, { t: 'Strip its gold', s: '+4,500 drachmae. The Elymians will not forget it.' }]);
        CAMP.flags.elySubject = 1; if (i === 1) { CAMP.flags.looted = 1; await say([{ c: 'akestes', t: 'You robbed the goddess. Every Elymian who can lift a javelin will come looking for you.' }]); } else await say([{ c: 'akestes', t: 'You could have robbed us, and you didn\u2019t. I\u2019ll tell my people that.' }]);
        return { talents: i ? 450 : 150, unlock: ['companion'], log: i ? 'Stormed Eryx and looted the sanctuary' : 'Stormed Eryx, spared the sanctuary' }; } };
  },
  halycus() {
    parseMap([
      '.....,.....,......,.',
      '..r.......,....r....',
      '...r..,.......r...,.',
      ',...r.......,.r.....',
      '.....r.......r....,.',
      '~~~~~~=~~~~~~~=~~~~~',
      '~~~~~~=~~~~~~~=~~~~~',
      'ff.,hh.r..hh.r.,ffhh',
      'fff.hhh.r.hh.rr.fffh',
      'hff..,..r....,r..ffh',
      'hhf..ff..r..ff.r.fhh',
      'hhhff..,.rC..,..ffhh'], 31, 'halycus');
    at(10, 11).own = 'mac';
    buildBattlefield();
    spawnRoster(deploySpots([[10, 10], [9, 9], [11, 9], [8, 10], [12, 10], [7, 9], [13, 9], [9, 11]]), 7);
    F('agathocles', 4, 9, { hero: false, name: 'Agathocles', fac: 'syr', tint: 'syr', lvl: 4 }); F('campanian', 5, 10, { fac: 'cam', tint: 'cam', lvl: 3, name: 'Campanian Swords' });
    const boss = E('chariot', 10, 1, { boss: 'gisgo' });
    for (const [t, c, r] of [['chariot', 5, 2], ['chariot', 14, 2], ['chariot', 8, 3], ['libyan', 6, 4], ['libyan', 10, 4], ['libyan', 13, 4], ['slinger', 9, 2], ['slinger', 12, 2], ['punicCav', 17, 3]]) E(t, c, r, { lvl: Lv(3) });
    return { boss, obj: 'Defeat Gisgo, Master of Chariots', enemyName: 'Gisgo\u2019s chariots',
      async intro() { await say([
        { c: 'agathocles', sub: 'Exile of Syracuse', t: 'Agathocles, son of Carcinus the potter, lately of Syracuse, now captain of three hundred Campanian swords. Carthage killed my friends and my own city threw me out. Today I fight beside you for nothing. Tomorrow we talk about money.' },
        { c: 'ptolemy', t: 'A potter\u2019s son who wants a crown, {H}. Watch him. Watch his hands, too.' },
        { c: 'agathocles', t: 'I heard that, Ptolemy. My hands are the most honest thing about me.' },
        { c: 'gisgo', sub: BOSS.gisgo.title, t: 'The Halycus has been our border since Timoleon\u2019s peace. Cross it and you break more than a treaty, Macedonian. My wheels will grind you into the mud.' },
        { c: 'menon', t: 'Chariots are murder on flat ground and useless against a hedge of pikes. Let them come to us across the fords.' }]); },
      async onTurn(t, side) {
        if (t === 2 && side === 'A' && CAMP.flags.elyAlly && !this.ely) { this.ely = 1; await say([{ c: 'akestes', t: 'Eryx keeps its word! Javelins, out of the trees!' }]); await reinforce([['elymian', 18, 9, 'A', { ally: true, tint: 'ely', fac: 'ely', lvl: 3 }]]); }
        if (t === 2 && side === 'A' && CAMP.flags.looted && !this.reb) { this.reb = 1; await say([{ c: 'scout', t: 'Elymians in the eastern woods, sir, and they\u2019re not ours. They want the Lady\u2019s gold back.' }]); await reinforce([['elymian', 19, 9, 'B', { fac: 'reb', lvl: 3 }], ['elymian', 19, 11, 'B', { fac: 'reb', lvl: 3 }]]); }
        if (t === 4 && side === 'B' && !this.rf) { this.rf = 1; await say([{ c: 'gisgo', t: 'Libyans, forward! Drive them into the river!' }]); await reinforce([['libyan', 3, 0, 'B', { lvl: Lv(3) }], ['libyan', 16, 0, 'B', { lvl: Lv(3) }]]); }
      },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'gisgo', t: 'Whips! Faster! Ride them down!' }]); if (ph === 2) await say([{ c: 'gisgo', t: 'Reserve squadron, to me!' }]); },
      async reserves() { await reinforce([['punicCav', 10, 0, 'B', { lvl: Lv(3) }]]); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() {
        await say([{ c: 'agathocles', t: 'Gisgo\u2019s dead and his chariots are firewood. Now, my price. Three hundred swords and my own clever head, for wages and a fair share of Lilybaeum.' }, { c: 'syr', sub: 'Envoy of the Six Hundred of Syracuse', t: 'Don\u2019t trust him. He has betrayed everyone who ever paid him. Give Agathocles to the Six Hundred, and Syracuse will send you hoplites and ships for Lilybaeum.' }]);
        const i = await choose('menon', 'Agathocles smiles and waits, as if he already knows what you will say.', [{ t: 'Hire Agathocles', s: 'Costs 1,500 drachmae. He knows Lilybaeum\u2019s harbour.' }, { t: 'Hand him to Syracuse', s: 'Syracusan hoplites and a fleet join you.' }]);
        if (i === 0) { CAMP.flags.agaHired = 1; CAMP.talents = Math.max(0, CAMP.talents - 150); await say([{ c: 'agathocles', t: 'A wise choice. Sooner or later, every king needs a man like me.' }]); }
        else { CAMP.flags.agaBetrayed = 1; await say([{ c: 'syr', t: 'The Six Hundred thank you. Our hoplites march at dawn.' }, { c: 'scout', t: 'Sir! The guards are dead, and Agathocles is gone over the stockade.' }, { c: 'ptolemy', t: 'So now we have an enemy who never forgets anything. Well. It was always going to come to that.' }]); CAMP.roster.push({ uid: 'syr1', t: 'hoplite', lvl: 3, xp: 0, hp: 118, atk: 21, def: 17, kills: 0, dep: true, name: 'Hoplites of Syracuse' }); }
        return { talents: 300, unlock: ['lithobolos'], log: i ? 'Handed Agathocles to Syracuse; he escaped' : 'Hired Agathocles' };
      } };
  },
  lily() {
    const fl = CAMP.flags;
    parseMap([
      'SSSSSSWhh...ff..,...',
      'SSSTTTW.....f..r....',
      'SSTTTTW....,...r..,.',
      'SSTFTTW.....r.r.....',
      'SSTTTTG...r...r....,',
      'SSSTTTW.rr.......f..',
      'SSTTTTW..,.ff.......',
      'SSTTTTW....fff..,...',
      'SSSTTT' + (fl.bostarSpared ? 'G' : 'W') + '.....f....C..',
      'SSSsssW.....,.......',
      'SSSSssW......,....f.',
      'SSSSSSS.............'], 41, 'lily');
    for (const h of MAP.hex) if (['town', 'wall', 'gate', 'fort'].includes(h.t)) { h.own = 'car'; h.style = 'punic'; }
    at(3, 3).big = 'citadel'; at(3, 3).bigS = 0.5;
    at(6, 4).gate = { hp: Math.round(240 * GS.diff), side: 'B' }; if (fl.bostarSpared) at(6, 8).gate = { hp: 50, side: 'B' };
    at(17, 8).own = 'mac';
    buildBattlefield();
    spawnRoster(deploySpots([[16, 7], [15, 6], [15, 8], [14, 7], [16, 9], [13, 6], [13, 8], [14, 9], [17, 6], [12, 7]]), 9);
    F('lithobolos', 12, 5, { lvl: 3 }); F('lithobolos', 12, 9, { lvl: 3 });
    if (fl.agaBetrayed) { F('hoplite', 14, 4, { tint: 'syr', fac: 'syr', lvl: 4 }); F('hoplite', 14, 10, { tint: 'syr', fac: 'syr', lvl: 4 }); }
    if (fl.elyAlly) F('elymian', 17, 10, { tint: 'ely', fac: 'ely', lvl: 4 });
    const boss = E('sacred', 3, 3, { boss: 'hamilcar', guard: 2 });
    for (const [t, c, r, g] of [['sacred', 4, 4, 3], ['sacred', 4, 2, 3], ['libyan', 5, 3, 3], ['libyan', 5, 5, 3], ['libyan', 5, 7, 3], ['slinger', 4, 6, 5], ['slinger', 3, 5, 5], ['slinger', 4, 8, 5], ['elephant', 3, 6, 4], ['libyan', 8, 2, 0], ['iberian', 9, 6, 0], ['slinger', 8, 9, 0]]) E(t, c, r, { lvl: Lv(4), guard: g || 0 });
    return { boss, obj: 'Breach the walls and defeat Hamilcar', enemyName: 'The garrison of Lilybaeum',
      async intro() { await say([
        { c: 'alexander', t: 'Lilybaeum. Old Dionysius of Syracuse tried these walls and went home, and Carthage has had fifty years since to make them thicker. Tonight they meet Diades\u2019 engines.' },
        { c: 'hamilcar', sub: BOSS.hamilcar.title, t: 'King Alexander. I will make you the offer I would make any sensible man. Gold, a treaty in bronze, and a fair wind home.' },
        { c: 'alexander', t: 'Darius offered me half of Asia and his daughter. I didn\u2019t take those either.' },
        { c: 'hamilcar', t: 'Then you have taken a beach, a hill and a river. This city has stood since your grandfathers were herding goats, and if I lose it, the Hundred and Four will nail me to a cross in front of the Byrsa. So you see, I don\u2019t intend to lose it.' },
        ...(fl.bostarSpared ? [{ c: 'ptolemy', t: 'Your prisoner Bostar talked. The tower by the sea-gate is cracked at the footings. One good stone and it comes down.' }] : []),
        ...(fl.agaHired ? [{ c: 'agathocles', t: 'Keep their eyes on the main gate, {H}. I have my own way into this city. I always do.' }] : []),
        { c: 'menon', t: 'Engines forward. When the gate goes, the Silver Shields go in first.' }]); music('boss'); },
      async onTurn(t, side) {
        if (t === 3 && side === 'A' && fl.agaHired && !this.aga) { this.aga = 1; await say([{ c: 'agathocles', t: 'Did you really think I\u2019d wait for a gate? Campanians, up the harbour stairs!' }]); await reinforce([['agathocles', 4, 9, 'A', { ally: true, fac: 'syr', tint: 'syr', lvl: 6 }], ['campanian', 3, 9, 'A', { ally: true, fac: 'cam', tint: 'cam', lvl: 5 }]]); }
        if (t === 2 && side === 'B' && fl.looted && !this.reb) { this.reb = 1; await say([{ c: 'akestes', t: 'For the goddess you robbed!' }]); await reinforce([['elymian', 19, 0, 'B', { fac: 'reb', lvl: Lv(4) }], ['elymian', 18, 0, 'B', { fac: 'reb', lvl: Lv(4) }], ['militia', 19, 1, 'B', { fac: 'reb', lvl: Lv(4) }]]); }
        if (t === 5 && side === 'B' && !fl.agaBetrayed && !this.fleet) { this.fleet = 1; await say([{ c: 'scout', t: 'Punic ships in the harbour, sir! They\u2019re putting marines ashore!' }]); await reinforce([['libyan', 2, 9, 'B', { lvl: Lv(4) }], ['iberian', 3, 10, 'B', { lvl: Lv(4) }]]); }
      },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'hamilcar', t: 'Fire the fields. Let them fight blind in the smoke.' }]); if (ph === 2) await say([{ c: 'hamilcar', t: 'Sacred Band of the citadel, to me. Now!' }]); },
      async reserves() { await reinforce([['sacred', 2, 3, 'B', { lvl: Lv(5) }], ['sacred', 2, 4, 'B', { lvl: Lv(5) }]]); },
      onGate(g) { bigBanner('The gate is breached', 'gold'); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() {
        await say([{ c: 'hamilcar', t: 'Carthage has a hundred cities, Macedonian. You\u2019ve taken one.' }, { c: 'alexander', t: 'Then I\u2019ll take the rest one at a time. Western Sicily is spear-won. {H}, kneel. Stand up a Companion of the King.' }, { c: 'ptolemy', t: 'The city\u2019s ours. The men are already asking about their reward.' }]);
        const i = await choose('menon', 'Lilybaeum waits for your word. Behind you, so does the army.', [{ t: 'Spare the city', s: 'The Punic towns of Sicily open their gates. Carthage fears your mercy.' }, { t: 'Sack Lilybaeum', s: '+6,000 drachmae. Every Punic city will fight to the last.' }]);
        if (i === 0) fl.mercy = 1; else fl.sacked = 1;
        return { talents: i ? 600 : 200, unlock: ['elephantM'], log: i ? 'Sacked Lilybaeum' : 'Spared Lilybaeum', actEnd: true };
      } };
  },
};
// ---- running a battle ----
async function runChapter(idx) {
  const ch = CHAPTERS[idx]; GS.mode = 'story'; GS.war = null; GS.heroName = CAMP.name || GS.heroName;
  if (idx === 0 && !CAMP.flags.prologue) { CAMP.flags.prologue = 1; await prologue(); }
  if (INTERLUDE[ch.id] && !CAMP.flags['int_' + ch.id]) { CAMP.flags['int_' + ch.id] = 1; showScreen(null); setTOD(ch.id === 'lily' ? 'dusk' : 'dusk'); await say(INTERLUDE[ch.id](CAMP.flags)); }
  let key = ch.id; if (ch.id === 'eryx') { const i = await chapterChoice(); key = i ? 'eryxB' : 'eryxA'; CAMP.flags.eryxPath = key; }
  await enterBattle(() => BATTLES[key](), ch.tod, ch);
}
// Short scenes on the march, between battles.
const INTERLUDE = {
  halycus: f => [
    { c: 'ptolemy', t: 'You did well on the mountain, {H}. The king says your name now when he counts his officers. That is a dangerous honour.' },
    { c: 'menon', t: 'Dangerous how, sir?' },
    { c: 'ptolemy', t: 'Kings remember the men they raise. They remember the ones who disappoint them even better. Ask Philotas. Oh, you can\u2019t. He was stoned to death in Drangiana.' },
    { c: 'alexander', t: 'Ptolemy, stop frightening my officers. {H}, the scouts say the Halycus is the old border, and Carthage keeps its chariots on the far bank. What would you do?' },
    { c: 'menon', t: 'Make them come to us, Basileus. Chariots need flat ground and a running start. A river takes away both.' },
    { c: 'alexander', t: 'Good. It\u2019s more or less what I did at Gaugamela. We cross at dusk.' },
    ...(f.looted ? [{ c: 'scout', t: 'Sir, the Elymian villages are empty along the road. The people are in the hills, and they took their javelins with them.' }] : []),
  ],
  lily: f => [
    { c: 'scout', t: 'Diades is asking for more oxen, sir. He says the big engine won\u2019t climb the causeway with the teams he has.' },
    { c: 'alexander', t: 'Give him the oxen from my own baggage train. At Tyre I had to build a road into the sea to reach the walls. Here the walls are already on dry land. That makes it easy.' },
    { c: 'ptolemy', t: 'Easy. He said the same at Aornos.' },
    ...(f.agaHired ? [{ c: 'ptolemy', t: 'Your potter has gone very quiet tonight, {H}. I don\u2019t like it when he goes quiet.' }, { c: 'agathocles', t: 'I am thinking, Ptolemy. You should try it some time. It\u2019s very restful.' }]
      : [{ c: 'ptolemy', t: 'Somewhere out there Agathocles is telling Hamilcar everything he knows about us. It\u2019s what I would do.' }]),
    { c: 'alexander', t: 'Tomorrow night, Lilybaeum. Get some sleep, {H}. That is an order, and the last easy one you\u2019ll have from me for a while.' },
  ],
};
async function prologue() {
  showScreen(null); setTOD('dawn'); const P = t => `<p class="pro">${t}</p>`;
  const k = await modal(`<h3>Summer, 322 BC</h3>${P('In the world we know, Alexander of Macedon died in Babylon in June of 323 BC, after a fever of eleven days. <b>In this game the fever breaks on the eleventh night, and Alexander lives.</b>')}${P('His Last Plans called for a thousand warships and a war against Carthage. Now the fleet has crossed from Epirus, and the army is landing below Lilybaeum, the strongest fortress Carthage holds in Sicily.')}${P(`Among the hypaspists who wade ashore is a file leader named <b>${esc(GS.heroName || 'Menon')}</b>. Nobody important knows his name yet.`)}`, [{ t: 'The full history' }, { t: 'To the beach', c: 'gold' }]);
  if (k === 0) await prologueFull();
}
// the original two screens, for anyone who wants the whole background before landing
async function prologueFull() {
  const P = t => `<p class="pro">${t}</p>`;
  await modal(`<h3>Babylon, the month of Daisios, 323 BC</h3>${P('In the world we know, Alexander of Macedon died in the palace of Nebuchadnezzar in June of 323 BC, after a fever of eleven days. He was thirty-two. His generals divided the empire between them and spent the next forty years at war over the pieces.')}${P('<b>In this game the fever breaks on the eleventh night, and Alexander lives.</b>')}${P('Among the king\u2019s papers his secretaries kept a set of memoranda that the historian Diodorus would later call the Last Plans: a thousand warships larger than triremes, to be built in Phoenicia, Syria, Cilicia and Cyprus for a war against Carthage and the coasts of Libya, Iberia and Sicily, and a road along the shore of Africa as far as the Pillars of Heracles.')}`, [{ t: 'Go on', c: 'gold' }]);
  await modal(`<h3>Summer, 322 BC</h3>${P('Carthage is the daughter of Tyre. Ten years ago Alexander took Tyre after a seven-month siege, and found Carthaginian envoys sheltering in the temple of Melqart. He sent them home alive. The Roman historian Curtius says he declared war on their city that day, and put it off for later.')}${P('Now the bill has come due. The fleet has crossed from Epirus on the summer wind, and the army is landing on the beaches below Lilybaeum, the strongest fortress Carthage holds in Sicily.')}${P(`Among the hypaspists who wade ashore is a file leader named <b>${esc(GS.heroName || 'Menon')}</b>. Nobody important knows his name yet.`)}<p class="pro" style="color:var(--dim);font-size:13px">If you want to know what really happened, the Library on the title screen covers every people, leader and battle in the game.</p>`, [{ t: 'To the beach', c: 'gold' }]);
}
async function chapterChoice() {
  showScreen(null); setTOD('day'); await say([{ c: 'akestes', sub: 'Priest of the Lady of Eryx', t: CAMP.flags.bostarExecuted ? 'We heard what you did to Bostar, Macedonian. Well. Ailymas the Numidian is riding through our olive terraces, telling every Elymian to swear to Carthage by sunset.' : 'They say you let Bostar live. Perhaps Macedonians keep faith after all. Ailymas the Numidian is riding through our olive terraces, telling every Elymian to swear to Carthage by sunset.' }, { c: 'akestes', t: 'Our grandfathers said we came here from Troy, and we have outlived bigger armies than his. Stand with us, and Eryx will stand with you.' }, { c: 'ptolemy', t: 'Or we take the mountain ourselves. Kings and sea captains have been leaving gold in that sanctuary for three hundred years, {H}, and a subject pays better than a friend.' }]);
  return choose('menon', 'Eryx, or its gold?', [{ t: 'Ride to defend Eryx', s: 'Allies: Elymian javelinmen and goodwill. A cavalry boss.' }, { t: 'Storm Eryx', s: 'A siege of the mountain town. Tribute, and resentment.' }]);
}
// the view that holds your army and the enemy commander together, at the usual angle: tries distances until both fit
const _fv = new THREE.Vector3();
function openingView(h, b) {
  const mine = sideUnits('A'), cx = mine.reduce((s, u) => s + u.vx, 0) / mine.length, cz = mine.reduce((s, u) => s + u.vz, 0) / mine.length;
  const save = { tx: CAM.tx, tz: CAM.tz, yaw: CAM.yaw, pitch: CAM.pitch, dist: CAM.dist, tdist: CAM.tdist }, d0 = COARSE ? 42 : 40, dMax = camera.aspect < 1 ? 96 : 78;
  // nothing is selected yet, so only the End turn button sits at the bottom; on a phone the top panels take the top seventh
  const top = camera.aspect < 1 ? 0.68 : 0.8, fit = (u, m) => { _fv.set(u.vx, u.hy || 0, u.vz).project(camera); return Math.abs(_fv.x) < m && _fv.y < Math.min(m, top) && _fv.y > -0.8; };
  const tryView = (yaw, w) => { const v = { tx: lerp(b.vx, cx, w), tz: lerp(b.vz, cz, w), yaw, pitch: 0.92, d: 999 };
    for (let d = d0; d <= dMax; d += 3) {
      Object.assign(CAM, { tx: v.tx, tz: v.tz, yaw, pitch: v.pitch, dist: d, tdist: d }); updateCamera(0); camera.updateMatrixWorld();
      if (fit(b, 0.85) && fit(h, 0.85) && mine.filter(u => fit(u, 0.92)).length >= Math.ceil(mine.length * 0.6)) { v.d = d; break; }
    }
    return v; };
  // the usual angle first; on a narrow screen, also the angle that puts the enemy straight up the screen from your army
  const cands = [];
  for (const w of [0.5, 0.6, 0.7]) { cands.push(tryView(0.2, w)); if (camera.aspect < 1) { const c = tryView(Math.atan2(cx - b.vx, cz - b.vz), w); c.d += 6; cands.push(c); } }
  let best = cands.reduce((a, c) => c.d < a.d ? c : a);
  if (best.d > 900) best = Object.assign(tryView(0.2, 0.5), { d: dMax }); else if (best.yaw !== 0.2) best.d -= 6;
  Object.assign(CAM, save); return best;
}
// before the first turn, the camera looks over the enemy commander, then sweeps back to take in both armies
async function flyover() {
  const B = GS.battle, b = B && B.boss, h = heroOf('A'); if (GS.auto || !b || !h) return;
  let skip = false; const sk = () => { skip = true; }; addEventListener('pointerdown', sk, { once: true });
  const y0 = CAM.yaw; CAM.tx = b.vx; CAM.tz = b.vz + 3; CAM.pitch = 0.48; CAM.dist = CAM.tdist = 24;
  await tween(2.0, k => { if (!skip) CAM.yaw = y0 + 0.7 - k * 0.5; });
  const p = { tx: CAM.tx, tz: CAM.tz, yaw: CAM.yaw, pitch: CAM.pitch, d: CAM.dist }, V = openingView(h, b);
  if (!skip) await tween(1.5, k => { const e = k * k * (3 - 2 * k); CAM.tx = lerp(p.tx, V.tx, e); CAM.tz = lerp(p.tz, V.tz, e); CAM.yaw = lerp(p.yaw, V.yaw, e); CAM.pitch = lerp(p.pitch, V.pitch, e); CAM.tdist = CAM.dist = lerp(p.d, V.d, e); });
  CAM.tx = V.tx; CAM.tz = V.tz; CAM.yaw = V.yaw; CAM.pitch = V.pitch; CAM.tdist = CAM.dist = V.d; removeEventListener('pointerdown', sk);
}
async function enterBattle(build, tod, ch) {
  showScreen(null); $('title').classList.remove('on'); await beginBattle(); GS.busy = false; deselect();
  rnd = mulberry32((ch ? ch.id.length * 977 : 5) + 13);
  wxSet('clear'); GS.battle = build(); GS.battle.ch = ch; setTOD(tod || 'day'); wxSet(ch && ch.wx || 'clear'); uiDirty = true;
  try { renderer.compile(scene, camera); } catch (e) {} // compile every shader now, so the first volley or storm doesn't stutter
  const hero = heroOf('A'); CAM.orbit = 0; if (hero) { CAM.tx = hero.vx; CAM.tz = hero.vz - 6; } CAM.tdist = CAM.dist = COARSE ? 42 : 40; CAM.pitch = 0.92; CAM.yaw = 0.2;
  $('hud').classList.add('on'); AU.bossLock = false; music('battle');
  await flyover();
  if (ch) await turnBanner(ch.n, ch.date, 'gold');
  if (GS.battle.intro) await GS.battle.intro();
  if (GS.battle.boss) music('boss');
  await startTurn('A');
}
async function onBattleEnd(win, text) {
  await wait(0.8); GS.phase = 'idle'; deselect();
  if (GS.war) return warEnd(win);
  if (!win) { music('defeat'); const cid = GS.battle && GS.battle.ch && GS.battle.ch.id; CAMP.fails = CAMP.fails || {}; if (cid) CAMP.fails[cid] = (CAMP.fails[cid] || 0) + 1; saveCamp(); const nf = cid ? CAMP.fails[cid] : 0; const i = await modal(`<h3>Defeat</h3><p>${esc(text || '')} The chapter can be fought again.</p>${nf && nf <= 2 ? `<p class="small">The enemy bled too. Next time they come on a little weaker: every enemy company is ${nf === 1 ? 'one level' : 'two levels'} lower than it was.</p>` : ''}`, [{ t: 'Retreat to camp' }, { t: 'Fight again', c: 'gold' }]); $('hud').classList.remove('on'); if (i === 1) return runChapter(CAMP.ch); return openCampaign(); }
  music('victory'); bigBanner('Victory', 'gold'); for (const u of sideUnits('A')) cheer(u);
  { const h = heroOf('A'); if (h && !GS.auto) { CAM.tx = h.vx; CAM.tz = h.vz; CAM.tdist = 24; CAM.orbit = 0.32; tween(1.2, k => { CAM.pitch = lerp(CAM.pitch, 0.5, k); }); } }
  await wait(2.2); CAM.orbit = 0;
  // write experience back into the roster
  const hero = GS.units.find(u => u.hero && u.side === 'A' && u.recH);
  if (hero) { const H = CAMP.hero; Object.assign(H, { lvl: hero.lvl, xp: hero.xp, hp: hero.maxhp, atk: hero.atk - (hasSkill('v1') ? 3 : 0), def: hero.def - (hasSkill('v1') ? 3 : 0) }); H.sp = GS.sp; }
  for (const u of GS.units) if (u.rec && !u.hero) { const r = u.rec; if (alive(u)) Object.assign(r, { lvl: u.lvl, xp: u.xp, hp: u.maxhp, atk: u.atk, def: u.def, kills: u.kills }); else { r.lvl = Math.max(1, u.lvl - 1); r.xp = 0; r.fallen = (r.fallen || 0) + 1; } }
  const res = await GS.battle.outro();
  CAMP.talents += Math.round(res.talents * (hasSkill('t1') ? 1.2 : 1)); for (const k of res.unlock || []) if (!CAMP.unlocked.includes(k)) CAMP.unlocked.push(k); CAMP.log.push(res.log);
  if (hero) { gainXPrec(40); }
  // battle honours: a quick victory and an army brought through whole each earn a bonus and a star
  const ch = GS.battle.ch, swift = GS.turn <= (ch.par || 99), whole = !(GS.lostOwn > 0), bonus = (swift ? 50 : 0) + (whole ? 50 : 0);
  const spoil = [], SS = supStore(); for (const k of ['kit', Math.random() < 0.55 ? pick(['wine', 'pitch']) : null]) if (k && supCount() < SUP_MAX) { SS[k] = (SS[k] || 0) + 1; spoil.push(SUP[k].n); }
  CAMP.talents += bonus; CAMP.stars = CAMP.stars || {}; CAMP.stars[ch.id] = Math.max(CAMP.stars[ch.id] || 0, (swift ? 1 : 0) + (whole ? 1 : 0));
  const hon = `<div class="honours"><p class="${swift ? 'up' : 'dn'}">${swift ? '\u25c6' : '\u25c7'} Swift victory: won by turn ${ch.par}${swift ? ` <b>+${DR(50)}</b>` : ` (took ${GS.turn})`}</p><p class="${whole ? 'up' : 'dn'}">${whole ? '\u25c6' : '\u25c7'} Every company came home${whole ? ` <b>+${DR(50)}</b>` : ''}</p></div>`;
  $('hud').classList.remove('on');
  await modal(`<h3>${esc(GS.battle.ch.n)} · won</h3><p>${esc(res.log)}.</p>${hon}${deedsStory(swift, whole, res.final)}<div class="gains"><div><b>+${DR(res.talents)}</b><span>Drachmae</span></div><div><b>${GS.slain || 0}</b><span>Enemies broken</span></div><div><b>${GS.lost || 0}</b><span>Companies lost</span></div></div>${(res.unlock || []).length ? `<p>Unlocked for recruiting: ${res.unlock.map(k => UT[k].n).join(', ')}.</p>` : ''}${spoil.length ? `<p>Taken from the enemy baggage: ${spoil.join(' and ')}.</p>` : ''}`, [{ t: res.final ? 'Epilogue' : 'To camp', c: 'gold' }]);
  CAMP.ch++; saveCamp(); GS.battle = null;
  if (res.final) return epilogue2();
  if (res.actEnd) return epilogue();
  openCampaign();
}
function gainXPrec(n) { const H = CAMP.hero; H.xp += n; while (H.xp >= 100) { H.xp -= 100; H.lvl++; H.hp += 6; H.atk += 2; H.def += 1; H.sp++; } }
async function epilogue() {
  const f = CAMP.flags; setTOD('dawn'); music('camp');
  const lines = [
    f.bostarSpared ? 'Bostar is alive. In Africa he may open a gate of Carthage for you, or shut one in your face.' : 'They sing about Bostar\u2019s death in the streets of Carthage now. Its citizens will fight to the last man.',
    f.elyAlly ? 'Eryx is your friend. Elymian javelinmen will follow you across the sea.' : f.looted ? 'The robbed goddess of Eryx has a rebel in every hill town in Sicily.' : 'Eryx is a sullen subject, and pays its tribute on time.',
    f.agaHired ? 'Agathocles rides at your side, quietly counting the crowns of Sicily.' : 'Agathocles is loose somewhere in the island, and Carthage is already paying him.',
    f.mercy ? 'Lilybaeum was spared. Panormus and Selinus opened their gates without a fight.' : 'Lilybaeum burned, and every Punic city in Africa is digging a second ditch.',
  ];
  await modal(`<h3>Act I · Sicily is spear-won</h3><p style="font:400 19px var(--hd);color:var(--cream)">${esc(GS.heroName)}, Companion of the King, level ${CAMP.hero.lvl}.</p>${lines.map(l => `<p>${esc(l)}</p>`).join('')}<p style="color:var(--gold)">Act II begins in Africa. Your choices go with you.</p>`, [{ t: 'Campaign map', c: 'gold' }]);
  openCampaign();
}
// ---- full screens ----
document.head.insertAdjacentHTML('beforeend', `<style>
#scr{background:radial-gradient(ellipse at 50% 20%,#33261d,#120d0a 75%);flex-direction:column;overflow:auto;touch-action:pan-y;padding:calc(14px + var(--st)) calc(16px + var(--sr)) calc(16px + var(--sb)) calc(16px + var(--sl))}
#scr h2{font:400 30px var(--hd);margin:0}
.ctop{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin-bottom:10px}
.ctop .sp{flex:1}
.tabs{display:flex;gap:6px;flex-wrap:wrap}
.tabs button[aria-selected=true]{background:var(--terra);color:#1b1411;border-color:var(--terra)}
.cgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:10px}
.uc{padding:16px 12px 10px;display:flex;flex-direction:column;gap:5px}
.uc h4{margin:0;font:400 18px var(--hd);display:flex;justify-content:space-between;gap:6px}
.uc .st{font-size:13.5px}
.tree{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}
.tree .col h4{margin:0 0 6px;font:400 18px var(--hd);color:var(--gold);text-align:center}
.node{width:100%;text-align:left;padding:10px 10px 8px;border-radius:6px;border:1px solid #5a4636;background:#221a15;margin-bottom:8px;font-size:13px;color:var(--dim);min-height:64px}
.node b{display:block;font:400 15.5px var(--hd);color:var(--cream)}
.node.own{border-color:var(--gold);background:#3a2c18}.node.own b{color:var(--gold)}
.node.can{border-color:var(--terra2)}.node.can b::after{content:" · 1 point";font:700 12px var(--bd);color:var(--terra2)}
.node.lock{opacity:.5}
.node.cap{border-style:double;border-width:3px}
.cmap{width:100%;max-width:980px;margin:0 auto;display:block;flex-shrink:0;aspect-ratio:2/1;height:auto}
.chlist{display:flex;flex-direction:column;gap:8px;max-width:980px;margin:10px auto 0;width:100%}
.chi{display:flex;gap:10px;align-items:center;padding:12px 14px 10px}
.chi b{font:400 18px var(--hd)}.chi span{color:var(--dim);font-size:14px}
.chi .sp{flex:1}
.chi>div{min-width:0;flex:1 1 auto}.chi>span:not(.sp),.chi>.btn{flex:none;white-space:nowrap}
.flagl{display:flex;flex-wrap:wrap;gap:6px 14px;font-size:14px;color:var(--dim);max-width:980px;margin:8px auto 0;width:100%}
.flagl b{color:var(--cream)}
</style>`);
document.body.insertAdjacentHTML('beforeend', '<div id="scr" class="scr"></div>');
function showScreen(html) { const s = $('scr'); if (html == null) { s.classList.remove('on'); s.innerHTML = ''; return; } s.innerHTML = html; s.classList.add('on'); s.scrollTop = 0; }
// ---- campaign map ----
const SICILY = [[12.43, 37.8], [12.5, 38.02], [12.73, 38.18], [12.88, 38.03], [13.08, 38.1], [13.33, 38.2], [13.7, 38.03], [14.02, 38.04], [14.4, 38.02], [14.75, 38.16], [15.24, 38.27], [15.65, 38.27], [15.53, 38.05], [15.29, 37.85], [15.17, 37.6], [15.09, 37.5], [15.22, 37.23], [15.29, 37.07], [15.13, 36.69], [14.85, 36.72], [14.5, 36.8], [14.25, 37.06], [13.94, 37.1], [13.58, 37.27], [13.3, 37.38], [13.08, 37.5], [12.82, 37.58], [12.59, 37.65]];
const AFRICA = [[9.5, 37.35], [9.87, 37.27], [10.2, 37.18], [10.33, 36.95], [10.55, 36.8], [10.75, 36.95], [11.05, 37.08], [11.1, 36.85], [10.9, 36.5], [10.6, 36.35], [9.5, 36.3]];
const ITALY = [[15.4, 38.9], [15.65, 38.6], [15.65, 38.2], [15.95, 37.95], [16.1, 38.3], [16.5, 38.6], [16.6, 38.9], [15.4, 38.9]];
const PJ = ([lo, la]) => [(lo - 9.4) * 108, (38.95 - la) * 135];
const poly = pts => pts.map(PJ).map((p, i) => (i ? 'L' : 'M') + p[0].toFixed(1) + ' ' + p[1].toFixed(1)).join('') + 'Z';
const ROMAN = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII'];
function regionState() {
  const f = CAMP.flags, ch = CAMP.ch;
  return [
    { n: 'Lilybaeum', p: [12.45, 37.8], s: ch >= 4 ? (f.sacked ? 'Sacked' : 'Macedonian') : ch >= 1 ? 'Besieged' : 'Punic', c: ch >= 4 ? (f.sacked ? '#7a6a5a' : '#9a74ff') : '#e0475a' },
    { n: 'Eryx', p: [12.6, 38.04], s: f.elyAlly ? 'Allied' : f.looted ? 'Looted, rebellious' : f.elySubject ? 'Subject' : 'Neutral', c: f.elyAlly ? '#a6c450' : f.looted ? '#5f7a2a' : f.elySubject ? '#9a74ff' : '#c2ae86' },
    { n: 'Halycus', p: [13.25, 37.4], s: ch >= 3 ? 'Crossed' : 'Punic border', c: ch >= 3 ? '#9a74ff' : '#e0475a' },
    { n: 'Selinus', p: [12.82, 37.58], s: f.mercy ? 'Opened its gates' : ch >= 4 ? 'Holding out' : 'Punic', c: f.mercy ? '#9a74ff' : '#e0475a' },
    { n: 'Panormus', p: [13.36, 38.12], s: f.mercy ? 'Opened its gates' : 'Punic', c: f.mercy ? '#9a74ff' : '#e0475a' },
    { n: 'Syracuse', p: [15.25, 37.07], s: f.agaBetrayed ? 'Ally' : f.agaHired ? 'Wary' : 'Neutral', c: f.agaBetrayed ? '#45c0e0' : '#c2ae86' },
    { n: 'Carthage', p: [10.33, 36.86], s: f.carthSpared ? 'Macedonian' : f.carthBurned ? 'Destroyed' : f.carthAga ? 'Ruled by Agathocles' : ch >= 5 ? 'Besieged' : f.sacked ? 'Furious' : 'Waiting', c: f.carthSpared ? '#9a74ff' : f.carthBurned ? '#7a6a5a' : f.carthAga ? '#45c0e0' : '#e0475a' },
    ...(ch >= 4 ? [{ n: 'Numidians', p: [9.68, 37.0], s: f.numidAlly ? 'Riding with you' : 'Watching', c: f.numidAlly ? '#e8b858' : '#c2ae86' }] : []),
    { n: 'Italy', p: [15.95, 38.55], s: 'Rome is watching', c: '#f2643f' },
  ];
}
function openCampaign() {
  GS.battle = null; $('hud').classList.remove('on'); music('camp'); CAM.orbit = 0.04;
  const rs = regionState(), ch = CAMP.ch, done = ch >= CHAPTERS.length;
  const nodes = [[12.05, 37.6], [12.45, 38.32], [13.35, 37.05], [11.95, 37.95], [11.35, 37.3], [10.05, 36.5], [10.75, 36.6]], spots = [[12.45, 37.8], [12.6, 38.04], [13.25, 37.4], [12.45, 37.8], [11.05, 37.05], [10.17, 36.8], [10.33, 36.86]];
  const svg = `<svg class="cmap" viewBox="0 0 720 360" role="img" aria-label="Campaign map of western Sicily"><rect width="720" height="360" fill="#1f5c73"/><path d="${poly(SICILY)}" fill="#cdb46a" stroke="#f6ead0" stroke-width="1.5"/><path d="${poly(AFRICA)}" fill="#c4a868" stroke="#f6ead0" stroke-width="1.5"/><path d="${poly(ITALY)}" fill="#c4a868" stroke="#f6ead0" stroke-width="1.5"/>
    ${rs.map(r => { const [x, y] = PJ(r.p); return `<circle cx="${x}" cy="${y}" r="9" fill="${r.c}" stroke="#1b1411" stroke-width="2"/><text x="${x + 13}" y="${y + 4}" font-family="Marcellus SC" font-size="14" fill="#1b1411" stroke="#f6ead0" stroke-width="3" paint-order="stroke">${r.n}</text>`; }).join('')}
    ${nodes.map((n, i) => { const [x, y] = PJ(n), [sx, sy] = PJ(spots[i]); return i < CHAPTERS.length ? `<g><path d="M${x} ${y}L${sx} ${sy}" stroke="#f6ead0" stroke-width="1.5" stroke-dasharray="4 3"/><rect x="${x - 11}" y="${y - 11}" width="22" height="22" transform="rotate(45 ${x} ${y})" fill="${i < ch ? '#9a74ff' : i === ch ? '#eabd45' : '#3a2c22'}" stroke="#1b1411" stroke-width="2"/><text x="${x}" y="${y + 5}" text-anchor="middle" font-family="Marcellus SC" font-size="14" fill="${i === ch ? '#1b1411' : '#f6ead0'}">${ROMAN[i]}</text></g>` : ''; }).join('')}
    <text x="20" y="28" font-family="Marcellus SC" font-size="16" fill="#f6ead0">Western Mediterranean · ${ch >= 4 ? '321' : '322'} BC</text></svg>`;
  showScreen(`<div class="ctop"><h2>Campaign</h2><span class="sp"></span><span class="num" style="color:var(--gold);font-weight:800">${COIN}${DR(CAMP.talents)} drachmae</span><button class="btn" id="cCamp">Camp</button><button class="btn" id="cLib">Library</button><button class="btn" id="cTitle">Title</button></div>${svg}
    <div class="flagl">${rs.map(r => `<span><b>${r.n}:</b> ${r.s}</span>`).join('')}</div>
    <div class="chlist">${CHAPTERS.map((c, i) => `${i === 0 ? '<h4 class="acth">Act I · Sicily</h4>' : c.act === 2 && CHAPTERS[i - 1].act !== 2 ? '<h4 class="acth">Act II · Africa</h4>' : ''}<div class="panel chi"><div><b>${ROMAN[i]} · ${c.n}</b><br><span>${c.date}${i < ch ? ' · won' : ''} · <span class="stars" title="Battle honours">${[0, 1].map(k => k < ((CAMP.stars || {})[c.id] || 0) ? '\u25c6' : '\u25c7').join('')}</span> <span class="small">bonus for winning by turn ${c.par} and losing no company</span></span></div><span class="sp"></span>${i === ch ? `<button class="btn gold" id="cGo">March</button>` : i < ch ? '<span style="color:var(--ok)">Won</span>' : '<span>Locked</span>'}</div>`).join('')}${done ? '<div class="panel chi"><div><b>The campaign is complete</b><br><span>Start a new campaign from the title screen to make different choices, or try War mode.</span></div></div>' : ''}</div>
    <div class="flagl" style="margin-top:12px">${CAMP.log.map(l => `<span>· ${esc(l)}</span>`).join('')}</div>`);
  $('cCamp').onclick = () => openCamp(); $('cLib').onclick = () => { sfx('click'); openLibrary(); }; $('cTitle').onclick = () => { showScreen(null); $('title').classList.add('on'); music('menu'); setupTitleScene(); };
  const g = $('cGo'); if (g) g.onclick = () => { sfx('order'); openCamp(true); };
}
// ---- camp ----
let campTab = 'hero';
function openCamp(march) {
  const H = CAMP.hero, rk = heroRank(H.lvl), deployed = CAMP.roster.filter(r => r.dep).length, slots = CHAPTERS[Math.min(CAMP.ch, CHAPTERS.length - 1)].slots + (CAMP.hero.skills.includes('t5') ? 1 : 0);
  const tabs = [['hero', GS.heroName || 'Officer'], ['army', `Army (${deployed}/${slots})`], ['recruit', 'Recruit'], ['stores', `Stores (${supCount()})`]];
  let body = '';
  if (campTab === 'hero') body = heroSheet(H, rk) + skillTree(H.skills, H.sp);
  if (campTab === 'army') body = `<p class="small">Choose up to ${slots} companies for the next battle. Companies at level 5 can be promoted.</p><div class="cgrid">${CAMP.roster.map((r, i) => { const d = UT[r.t]; return `<div class="panel uc"><h4><span>${esc(r.name || d.n)}</span><span style="color:var(--gold)">Lv ${r.lvl}</span></h4><div class="small">${CLS[d.cls]} · ${r.kills || 0} kills${r.fallen ? ` · broken ${r.fallen}\u00d7` : ''}</div><div class="bar2" style="height:4px"><i style="width:${r.xp}%;background:var(--sky)"></i></div><div class="st"><span>Str <b>${r.hp}</b></span><span>Atk <b>${r.atk}</b></span><span>Def <b>${r.def}</b></span><span>Move <b>${d.mv / 2}</b></span></div>${(r.tr || []).length ? `<div class="trs">${r.tr.map(k => `<span title="${esc(TRAITS[k].d)}">${TRAITS[k].n}</span>`).join('')}</div>` : r.lvl < 3 ? '<div class="small" style="color:var(--dim)">First doctrine at level 3</div>' : ''}<div class="row"><button class="btn" data-dep="${i}" aria-pressed="${!!r.dep}">${r.dep ? 'In the line' : 'In reserve'}</button>${d.promo && r.lvl >= 5 ? d.promo.map(p => `<button class="btn gold" data-pro="${i}:${p}">Promote: ${UT[p].n}</button>`).join('') : ''}</div></div>`; }).join('')}</div>`;
  if (campTab === 'recruit') body = `<p class="small">New companies join at level 1. You have <b style="color:var(--gold)">${COIN}${DR(CAMP.talents)}</b> drachmae. Tap a company to read about it.</p><div class="camp-rec"><div class="cgrid">${CAMP.unlocked.map(k => { const d = UT[k]; return `<div class="panel uc" data-info="u:${k}" style="cursor:pointer"><h4><span>${d.n}</span><span style="color:var(--gold)">${COIN}${DR(Math.round(d.cost * (H.skills.includes('t3') ? 0.85 : 1)))}</span></h4><div class="small">${CLS[d.cls]} · Str ${d.hp} · Atk ${d.atk} · Def ${d.def} · Move ${d.mv / 2}${d.r[1] > 1 ? ' · Range ' + d.r[1] : ''}</div><div class="small">${esc(d.desc)}</div><button class="btn" data-buy="${k}" ${CAMP.talents < Math.round(d.cost * (H.skills.includes('t3') ? 0.85 : 1)) ? 'disabled' : ''}>Recruit</button></div>`; }).join('')}</div><div class="tinfo" id="cInfo">${infoHTML('u:' + CAMP.unlocked[0])}</div></div>`;
  if (campTab === 'stores') { const S = supStore(), n = supCount(); body = `<p class="small">The quartermaster sells what a company needs in the field. Any company can use one in battle in place of its attack, after it moves. The baggage train carries ${SUP_MAX} at most; you have ${n}.</p><div class="cgrid">${Object.entries(SUP).map(([k, d]) => `<div class="panel uc"><h4><span>${d.n}</span><span style="color:var(--gold)">${COIN}${DR(d.cost)}</span></h4><div class="small">${d.d}</div><div class="st"><span>In the baggage <b>${S[k] || 0}</b></span></div><button class="btn" data-sup="${k}" ${CAMP.talents < d.cost || n >= SUP_MAX ? 'disabled' : ''}>Buy</button></div>`).join('')}</div>`; }
  showScreen(`<div class="ctop"><h2>Camp</h2><span class="sp"></span><span class="num" style="color:var(--gold);font-weight:800">${COIN}${DR(CAMP.talents)} drachmae</span>${march || CAMP.ch < CHAPTERS.length ? `<button class="btn gold" id="cMarch">March: ${CHAPTERS[Math.min(CAMP.ch, CHAPTERS.length - 1)].n}</button>` : ''}<button class="btn" id="cMap">Map</button></div><div class="tabs" role="tablist">${tabs.map(([k, n]) => `<button class="btn" role="tab" data-tab="${k}" aria-selected="${campTab === k}">${esc(n)}</button>`).join('')}</div><div style="margin-top:12px">${body}</div>`);
  const s = $('scr');
  s.onclick = async e => {
    const t = e.target.closest('button'); if (!t) return; sfx('click');
    if (t.dataset.tab) { campTab = t.dataset.tab; openCamp(march); }
    if (t.dataset.dep) { const r = CAMP.roster[+t.dataset.dep]; if (!r.dep && CAMP.roster.filter(x => x.dep).length >= slots) return; r.dep = !r.dep; saveCamp(); openCamp(march); }
    if (t.dataset.pro) { const [i, p] = t.dataset.pro.split(':'), r = CAMP.roster[+i], a = UT[r.t], b = UT[p]; r.t = p; r.hp += b.hp - a.hp; r.atk += b.atk - a.atk; r.def += b.def - a.def; if (r.name === a.n) r.name = b.n; sfx('level'); saveCamp(); openCamp(march); }
    if (t.dataset.buy) { const d = UT[t.dataset.buy], cost = Math.round(d.cost * (H.skills.includes('t3') ? 0.85 : 1)); if (CAMP.talents < cost) return; CAMP.talents -= cost; CAMP.roster.push({ uid: Math.random().toString(36).slice(2, 8), t: d.k, lvl: 1, xp: 0, hp: d.hp, atk: d.atk, def: d.def, kills: 0, dep: CAMP.roster.filter(x => x.dep).length < slots }); sfx('coin'); saveCamp(); openCamp(march); }
    if (t.dataset.sup) { const k = t.dataset.sup, S = supStore(); if (CAMP.talents < SUP[k].cost || supCount() >= SUP_MAX) return; CAMP.talents -= SUP[k].cost; S[k] = (S[k] || 0) + 1; sfx('coin'); saveCamp(); openCamp(march); }
    if (t.dataset.sk) { const k = t.dataset.sk; if (H.sp > 0 && !H.skills.includes(k) && SKILLS[k].req.every(q => H.skills.includes(q))) { H.skills.push(k); H.sp--; sfx('level'); saveCamp(); openCamp(march); } }
    if (t.id === 'cMap') openCampaign();
    if (t.id === 'cMarch') { s.onclick = null; runChapter(CAMP.ch); }
  };
}
function heroSheet(H, rk) {
  const next = RANKS.find(r => r.lvl > H.lvl);
  return `<div class="panel uc" style="max-width:980px"><h4><span>${esc(GS.heroName)} · ${rk.n}</span><span style="color:var(--gold)">Level ${H.lvl}</span></h4><div class="small">${rk.d}. Command ${rk.cp + (H.skills.includes('c4') ? 1 : 0)} a turn, radius ${rk.rad + (H.skills.includes('c1') ? 1 : 0)}.${next ? ` Next rank, ${next.n}, at level ${next.lvl}.` : ''}</div><div class="bar2" style="height:5px"><i style="width:${H.xp}%;background:var(--sky)"></i></div><div class="st"><span>Strength <b>${H.hp}</b></span><span>Attack <b>${H.atk}</b></span><span>Defence <b>${H.def}</b></span><span>Skill points <b style="color:var(--gold)">${H.sp}</b></span></div></div>`;
}
function skillTree(own, sp) {
  return `<div class="tree" style="margin-top:12px;max-width:980px">${BRANCH.map((bn, b) => `<div class="col"><h4>${bn}</h4>${Object.entries(SKILLS).filter(([, s]) => s.b === b).map(([k, s]) => { const has = own.includes(k), can = !has && sp > 0 && s.req.every(q => own.includes(q)), lock = !has && !s.req.every(q => own.includes(q)); return `<button class="node ${has ? 'own' : can ? 'can' : lock ? 'lock' : ''} ${s.cap ? 'cap' : ''}" data-sk="${k}" ${has || !can ? 'aria-disabled="true"' : ''}><b>${s.n}</b>${s.d}</button>`; }).join('')}</div>`).join('')}</div>`;
}
// ---- menu ----
let MENU_BTNS = [];
async function openMenu() {
  const i = await modal(`<h3>Menu</h3><p>Battle scenes</p><div class="seg" id="mCine">${[['full', 'Every attack'], ['mine', 'My attacks'], ['off', 'Off']].map(([k, n]) => `<button data-c="${k}" aria-pressed="${GS.cineMode === k}">${n}</button>`).join('')}</div><p>Pace</p><div class="seg" id="mPace">${[['1', 'Normal'], ['1.8', 'Fast']].map(([k, n]) => `<button data-p="${k}" aria-pressed="${String(SPEED) === k}">${n}</button>`).join('')}</div><p>Graphics</p><div class="seg" id="mQ">${[['ultra', 'Ultra'], ['high', 'High'], ['fast', 'Fast']].map(([k, n]) => `<button data-q="${k}" aria-pressed="${QUALITY === k}">${n}</button>`).join('')}</div><p>Sound</p><div class="seg" id="mS"><button data-s="fx" aria-pressed="${AU.on}">Sound</button><button data-s="mu" aria-pressed="${AU.musicOn}">Music</button></div>${GS.war ? `<p>${esc(GS.heroName)} has <b style="color:var(--gold)">${GS.sp || 0}</b> skill points.</p>` : ''}`, MENU_BTNS = [{ t: 'Controls' }, { t: 'Field manual' }, ...(GS.war ? [{ t: 'Skills' }] : []), { t: 'Library' }, { t: 'Quit to title' }, { t: 'Resume', c: 'gold' }]); const lab = (MENU_BTNS[i] || {}).t;
  if (lab === 'Controls') { await modal(`<h3>Controls</h3><p><b style="color:var(--cream)">Touch.</b> Tap a company to select it, tap a blue hex twice to march, tap a marked enemy to see the forecast. Drag to pan, pinch to zoom, twist two fingers to turn the view.</p><p><b style="color:var(--cream)">Mouse.</b> Click to select and march. Drag to pan, right-drag to turn, wheel to zoom. Trackpads pan with two fingers and zoom with a pinch.</p><p><b style="color:var(--cream)">Keys.</b> Tab next company · A attack · W wait · Z undo · D danger zone · Q and E turn · arrows pan · Enter end turn · Space advances dialogue.</p>`, [{ t: 'Back', c: 'gold' }]); return openMenu(); }
  if (lab === 'Field manual') { await fieldManual(); return openMenu(); }
  if (lab === 'Skills') return warSkills();
  if (lab === 'Library') return openLibrary();
  if (lab === 'Quit to title') { GS.over = true; GS.gen = (GS.gen || 0) + 1; GS.busy = false; GS.phase = 'idle'; GS.battle = null; GS.war = null; warNameBack(); $('hud').classList.remove('on'); showScreen(null); $('title').classList.add('on'); music('menu'); setupTitleScene(); }
}
document.addEventListener('click', e => {
  const b = e.target.closest('#mCine [data-c],#mPace [data-p],#mQ [data-q],#mS [data-s]'); if (!b) return;
  if (b.dataset.c) GS.cineMode = b.dataset.c; if (b.dataset.p) SPEED = +b.dataset.p; if (b.dataset.q && b.dataset.q !== QUALITY) { QUALITY = b.dataset.q; store.set('sw-q', QUALITY); applyQuality(); }
  if (b.dataset.s === 'fx') { AU.on = !AU.on; if (AU.master) AU.master.gain.value = AU.on ? 0.85 : 0; } if (b.dataset.s === 'mu') { AU.musicOn = !AU.musicOn; const m = AU.mood; AU.mood = null; if (AU.ctx) { drone(null); if (AU.musicOn) music(m); } }
  for (const x of b.parentElement.children) x.setAttribute('aria-pressed', x === b ? 'true' : 'false'); if (b.dataset.s) b.setAttribute('aria-pressed', b.dataset.s === 'fx' ? AU.on : AU.musicOn);
  store.set('sw-set', { cine: GS.cineMode, speed: SPEED });
});
