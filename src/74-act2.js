// ===== Act II: Africa =====
CHAPTERS.push(
  { id: 'landing', n: 'The Landing at Cape Hermaeum', date: 'Spring 321 BC · dawn, sea mist', tod: 'dawn', slots: 9, par: 10, act: 2, wx: 'mist' },
  { id: 'tunis', n: 'The White Tunis', date: 'Spring 321 BC · midday', tod: 'day', slots: 10, par: 11, act: 2 },
  { id: 'byrsa', n: 'The Walls of Carthage', date: 'Summer 321 BC · dusk, a storm off the sea', tod: 'dusk', slots: 10, par: 14, act: 2, wx: 'storm' },
);
BOSS.hanno.hp = 480; BOSS.hanno.atk = 37; BOSS.hanno.def = 20; BOSS.bomilcar.hp = 380;
FAC.num = { n: 'Numidians', col: 0xd9a441, css: '#e8b858' };
Object.assign(BOSS, {
  naravas: { cry: 'Ride, brothers!', base: 'numidian', n: 'Naravas', title: 'Prince of the Numidians', fac: 'car', hp: 380, atk: 32, def: 17, mv: 16, r: [1, 2], N: 3, m: 'numidian', port: 'naravas', abil: ['storm', 'twice'],
    tells: { strike: 'Naravas kicks his horse straight at you.', feint: 'Naravas laughs and wheels away.', guard: 'Naravas pulls up behind his little round shield.' }, deceive: 0.3 },
  hasdrubal: { cry: 'For Elissa and Melqart!', base: 'sacred', n: 'Hasdrubal', title: 'Suffete of Carthage', fac: 'car', hp: 620, atk: 38, def: 25, mv: 8, N: 3, m: 'hamilcar', port: 'hasdrubal', abil: ['oath', 'reserves'],
    tells: { strike: 'Hasdrubal steps in behind a thrust.', feint: 'Hasdrubal shifts his weight and waits.', guard: 'Hasdrubal sets his shield and says a prayer to Melqart.' }, deceive: 0.2 },
});
Object.assign(CHARS, {
  hanno: { n: 'Hanno', helm: 'punic', beard: 1, crest: '#e0475a', age: 1 },
  bomilcar: { n: 'Bomilcar', helm: 'punic', beard: 1, crest: '#c08a3a', age: 1 },
  naravas: { n: 'Naravas', helm: 'wrap', beard: 1, crest: '#e8b858', age: 0 },
  hasdrubal: { n: 'Hasdrubal', helm: 'punic', beard: 1, crest: '#eabd45', age: 2 },
});
MEET.naravas = 'They told me Macedonians were slow. Let\u2019s see.';
MEET.hasdrubal = 'I am Hasdrubal, and this is my city. Come and take it from me.';
// some of an army marches off the field (Bomilcar's wing at Tunis)
async function withdraw(units, ex) {
  const L = units.filter(alive); if (!L.length) return;
  const tx = ex != null ? ex : BOUNDS.x0 - 10, s0 = L.map(u => [u.vx, u.vz]);
  await tween(1.8, k => L.forEach((u, i) => { u.vx = s0[i][0] + (tx - s0[i][0]) * k * k; }));
  for (const u of L) { removeUnit(u); for (const f of u.figs) f.gone = true; }
}
const LEVEL_UP = r => { r.lvl++; r.hp += 6; r.atk += 1; r.def += 1; };

Object.assign(BATTLES, {
  landing() {
    const fl = CAMP.flags;
    parseMap([
      'hhhMMhhff..hhhffMMhh',
      'hhf.hhh.f..,.hh.fhhM',
      'hf..,..r..ff..,..fhh',
      'f..ww.r..fff....,..h',
      '..www.r.....,.ww...f',
      '.,....r..,....www.,.',
      'ff..,..r....ff.....,',
      'f,....r..,..fff..ff.',
      '..,..r....,......,..',
      'sss.rr..C....,..ssss',
      'ssssrsssssssssssssss',
      'SSSSSSSSSSSSSSSSSSSS'], 51, 'hermaeum');
    at(8, 9).own = 'mac';
    buildBattlefield();
    spawnRoster(deploySpots([[8, 9], [7, 8], [9, 8], [6, 9], [10, 9], [8, 8], [5, 8], [11, 8], [7, 9], [9, 9], [12, 9]]), CHAPTERS[4].slots);
    const boss = E('numidian', 10, 1, { boss: 'naravas' });
    for (const [t, c, r] of [['numidian', 3, 2], ['numidian', 16, 2], ['numidian', 5, 4], ['numidian', 14, 4], ['libyan', 8, 2], ['libyan', 12, 2], ['slinger', 9, 1], ['slinger', 12, 1], ['libyan', 6, 1], ['celt', 14, 1]]) E(t, c, r, { lvl: Lv(7) });
    if (GS.diff > 0.9) E('numidian', 10, 4, { lvl: Lv(7) });
    return { boss, obj: 'Hold the beach and defeat Naravas', enemyName: 'Naravas\u2019 riders',
      async intro() { await say([
        { c: 'scout', t: 'All two hundred ships are on the sand. Nobody met us but goatherds. Now there\u2019s horsemen on the hills, a lot of them.' },
        { c: 'ptolemy', t: 'Numidians. Their prince is Naravas, and Carthage hires his spears by the season. Beat him and he might work for us instead.' },
        { c: 'naravas', sub: BOSS.naravas.title, t: 'Macedonians! My grandfather\u2019s grandfather saw a Persian army march into the desert to find the oracle of Ammon. Nobody ever saw it again. Go home.' },
        { c: 'alexander', t: 'I went to Ammon too, and came back. The god called me his son. Tell your riders that.' },
        ...(fl.agaHired ? [{ c: 'agathocles', t: 'Look at all this, {H}. Farms and olive presses, and not one decent wall. Carthage has spent a hundred years fighting in Sicily and never thought anyone would come here.' }] : []),
        { c: 'menon', t: 'Pikes facing the hills, archers on the dunes. Let them come down to us.' }]); },
      async onTurn(t, side) {
        if (t === 2 && side === 'A' && fl.elyAlly && !this.ely) { this.ely = 1; await say([{ c: 'akestes', t: 'The Lady\u2019s javelins, Macedonian. We came on the last ship.' }]); await reinforce([['elymian', 3, 9, 'A', { ally: true, tint: 'ely', fac: 'ely', lvl: 5 }], ['elymian', 16, 9, 'A', { ally: true, tint: 'ely', fac: 'ely', lvl: 5 }]]); }
        if (t === 3 && side === 'B' && !this.lev) { this.lev = 1; await say([{ c: 'scout', t: 'Libyan levies coming over the hills. Two companies. They don\u2019t look keen.' }]); await reinforce([['libyan', 2, 0, 'B', { lvl: Lv(7) }], ['libyan', 17, 0, 'B', { lvl: Lv(7) }]]); }
      },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'naravas', t: 'Go round them! Find the soft side!' }]); if (ph === 2) await say([{ c: 'naravas', t: 'To me, brothers! All together this time!' }]); },
      async reserves() { await reinforce([['numidian', 1, 0, 'B', { lvl: Lv(8) }], ['numidian', 18, 0, 'B', { lvl: Lv(8) }]]); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() {
        await say([{ c: 'naravas', t: 'Enough! Enough. What do you want in Africa, Macedonian?' },
          { c: 'alexander', t: 'Carthage. Not you. Ride with me and your people keep their horses and their hills, and whatever you can carry off the Punic farms.' },
          { c: 'naravas', t: 'Nobody has made a Numidian an honest offer in my lifetime. All right. We ride with you.' },
          { c: 'ptolemy', t: 'One more thing, {H}. The fleet. Two hundred ships sitting here eating our grain, ready to take us home if this goes badly. The king wants your opinion. The men listen to you.' },
          { c: 'menon', t: fl.agaHired ? 'Agathocles keeps saying we should burn them.' : 'Half the men are already asking when we sail home.' }]);
        fl.numidAlly = 1;
        const i = await choose('menon', 'The ships are pulled up on the sand for a mile either way.', [{ t: 'Burn the transports', s: 'No way home but through Carthage. Every company gains a level. No fleet later.' }, { t: 'Keep the fleet', s: '+3,000 drachmae from the cargoes. The fleet joins the assault on Carthage.' }]);
        if (i === 0) { fl.burned = 1; for (const r of CAMP.roster) LEVEL_UP(r); await say([{ c: 'alexander', t: 'Burn them. Carthage will see the smoke and know we\u2019re staying.' }, { c: 'ptolemy', t: 'The men went silent when the first ship caught. Then they started cheering.' }]); }
        else { fl.fleetKept = 1; await say([{ c: 'alexander', t: 'Keep them. Send them along the coast to close the harbour at Carthage. We march by land.' }]); }
        return { talents: i ? 300 : 0, unlock: [], log: (i ? 'Kept the fleet' : 'Burned the ships') + ' and won over Naravas' };
      } };
  },
  tunis() {
    const fl = CAMP.flags;
    parseMap([
      'ww,,..hh.,.,,.mmSSSS',
      'w,,..hhh.,..,mmmSSSS',
      ',..,.,..,.,..,mmmSSS',
      '.,ff..,..r.,..,,mmSS',
      '.fff.,.rr...,.ww,.mm',
      ',.f..rr..,.,..www.,,',
      ',.,.r..,..ww.,.,..ff',
      '.,.r..,..www..hh.,ff',
      '..r..,.,..w..hhh..,.',
      '.r.,,..ww......h.,ww',
      'r.,.ff..www,...ff.ww',
      '..C.fff..w..,..fff..'], 61, 'tunis');
    at(2, 11).own = 'mac';
    buildBattlefield();
    spawnRoster(deploySpots([[2, 11], [3, 10], [1, 10], [4, 11], [2, 9], [5, 10], [3, 9], [0, 10], [6, 11], [1, 8], [4, 9]]), CHAPTERS[5].slots);
    const boss = E('elephant', 9, 2, { boss: 'hanno' });
    for (const [t, c, r] of [['sacred', 8, 2], ['sacred', 10, 2], ['libyan', 6, 3], ['libyan', 12, 3], ['libyan', 9, 4], ['slinger', 7, 1], ['slinger', 11, 1], ['celt', 13, 2], ['iberian', 14, 3], ['iberian', 5, 2], ...(GS.diff > 1.1 ? [['slinger', 13, 1]] : [])]) E(t, c, r, { lvl: Lv(8) });
    if (GS.diff > 1.1) { E('elephant', 7, 3, { lvl: Lv(8) }); E('elephant', 11, 3, { lvl: Lv(8) }); } else E('elephant', 11, 3, { lvl: Lv(8) });
    // Bomilcar's wing on the Carthaginian right. Watch it.
    const wing = [E('punicCav', 3, 1, { lvl: Lv(10), name: 'Bomilcar', N: 4, wing: 1 }), E('punicCav', 2, 3, { lvl: Lv(8), wing: 1 }), E('punicCav', 4, 2, { lvl: Lv(8), wing: 1 }), E('libyan', 4, 4, { lvl: Lv(8), wing: 1 })];
    return { boss, obj: 'Defeat Hanno in the Carthaginian centre', enemyName: 'The army of Carthage',
      async intro() { await say([
        ...(fl.numidAlly ? [{ c: 'naravas', t: 'Carthage has sent out everything it has left. Hanno has the centre with the Sacred Band and the elephants. Bomilcar has the horse on their right.' }] : [{ c: 'scout', t: 'Everything they\u2019ve got is out of the city. Hanno in the centre with the Sacred Band and the elephants. Bomilcar and the horse on their right.' }]),
        { c: 'ptolemy', t: 'Two generals from two families that hate each other, sharing one army. The Council does that on purpose, so neither of them can make himself king.' },
        { c: 'hanno', sub: BOSS.hanno.title, t: 'So the king of Macedon has come to Africa. Good. My father fought the Greeks all his life and never got to meet a king.' },
        { c: 'bomilcar', sub: BOSS.bomilcar.title, t: 'Fight well, Hanno. I\u2019ll be watching from the right.' },
        { c: 'alexander', t: 'Their centre is heavy and slow to turn. Break Hanno, {H}, and we\u2019ll see what the clever one does.' },
        { c: 'menon', t: 'Pikes for the elephants, with lanes open to let them through. The Silver Shields go for Hanno.' }]); },
      async onTurn(t, side) {
        if (t === 3 && side === 'A' && fl.numidAlly && !this.num) { this.num = 1; await say([{ c: 'naravas', t: 'Up, brothers! Their flank is wide open!' }]); await reinforce([['numidian', 19, 6, 'A', { ally: true, fac: 'num', tint: 'num', lvl: 6, name: 'Naravas\u2019 Riders' }], ['numidian', 19, 8, 'A', { ally: true, fac: 'num', tint: 'num', lvl: 6 }]]); }
      },
      async onBossPhase(b, ph) {
        if (ph === 1) await say([{ c: 'hanno', t: 'Elephants forward! Through the pikes!' }]);
        if (ph === 2 && !this.gone) { this.gone = 1;
          await say([{ c: 'hanno', t: 'Bomilcar! Bring up the right wing! Bomilcar!' }, { c: 'scout', t: 'Their right wing\u2019s pulling back! Bomilcar is leaving him to it.' }, { c: 'ptolemy', t: 'Well. There\u2019s the clever one.' }]);
          bigBanner('Bomilcar\u2019s wing withdraws', 'gold'); await withdraw(wing); }
      },
      async reserves() { await reinforce([['libyan', 9, 0, 'B', { lvl: Lv(10) }], ['sacred', 10, 0, 'B', { lvl: Lv(10) }]]); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() {
        await say([{ c: 'hanno', t: 'Bomilcar. You snake.' }, { c: 'ptolemy', t: 'Two Carthaginian generals gone in one morning. Hanno dead and Bomilcar running home.' }]);
        await say([{ c: 'scout', t: 'A rider came in after dark with an olive branch. From Bomilcar. He\u2019ll only talk to you.' },
          { c: 'bomilcar', t: 'Tell your king this. The Council will crucify me for today whatever I do. So I\u2019ll open the Tunis gate of Carthage for him, and he makes me lord of the city under him. That seems fair to me.' }]);
        const i = await choose('menon', 'The letter is sealed with Bomilcar\u2019s ring. The rider waits for an answer.', [{ t: 'Accept the offer', s: 'A gate opens for you in the final assault. Bomilcar will want paying.' }, { t: 'Send the letter to the Council', s: '+2,000 drachmae from his captured camp. Carthage loses its last general.' }]);
        if (i === 0) { fl.bomilcarDeal = 1; await say([{ c: 'alexander', t: 'Tell him yes. Then put two men on him who don\u2019t sleep.' }]); }
        else { fl.bomilcarExposed = 1; await say([{ c: 'ptolemy', t: 'The Council read the letter aloud in the market square. They crucified him there the same afternoon.' }, { c: 'menon', t: 'That\u2019s one less general on their walls.' }]); }
        return { talents: i ? 400 : 200, unlock: [], log: 'Broke Hanno at White Tunis and ' + (i ? 'betrayed Bomilcar to the Council' : 'took Bomilcar\u2019s offer') };
      } };
  },
  byrsa() {
    const fl = CAMP.flags;
    parseMap([
      'hh..,.fWTTTTwTTTSSSS',
      'h..r..,WTTTATTTTTSSS',
      '..r....WTT.rTTTTTSSS',
      '.r..,..GrrrrhFhTTTSS',
      'r...ff.WTTTThhhTTTSS',
      '.C..ff.WTT.TTTTTsSSS',
      'r......GrrrrTTTTssSS',
      '.r..,..WTTTTTTTsSSSS',
      '..r....' + (fl.bostarSpared ? 'G' : 'W') + 'TTT.TTssSSSS',
      'mm.r...WTTsssssSSSSS',
      'mmmmr..WssSSSSSSSSSS',
      'SSSSSssWSSSSSSSSSSSS'], 71, 'carthage');
    for (const h of MAP.hex) if (['town', 'wall', 'gate', 'fort', 'temple'].includes(h.t)) { h.own = 'car'; h.style = 'punic'; }
    at(13, 3).big = 'citadel'; at(13, 3).bigS = 0.55;
    at(7, 3).gate = { hp: Math.round(260 * GS.diff), side: 'B' }; at(7, 6).gate = { hp: fl.bomilcarDeal ? 20 : Math.round(260 * GS.diff), side: 'B' };
    if (fl.bostarSpared) at(7, 8).gate = { hp: 30, side: 'B' };
    at(1, 5).own = 'mac';
    buildBattlefield();
    spawnRoster(deploySpots([[1, 5], [2, 4], [2, 6], [3, 5], [0, 4], [0, 6], [3, 3], [3, 7], [1, 3], [1, 7], [4, 5]]), CHAPTERS[6].slots);
    F('lithobolos', 4, 2, { lvl: 5 }); F('lithobolos', 4, 7, { lvl: 5 });
    const boss = E('sacred', 13, 3, { boss: 'hasdrubal', guard: 2 });
    for (const [t, c, r, g] of [['sacred', 12, 2, 3], ['sacred', 12, 4, 3], ['sacred', 14, 4, 3], ['libyan', 8, 3, 2], ['libyan', 8, 6, 2], ['iberian', 9, 4, 3], ['iberian', 9, 7, 3], ['slinger', 8, 1, 4], ['slinger', 8, 5, 4], ['slinger', 8, 8, 4], ['celt', 10, 5, 0], ['elephant', 11, 6, 4], ['libyan', 10, 1, 0]]) E(t, c, r, { lvl: Lv(10), guard: g });
    if (!fl.bomilcarExposed) E('punicCav', 11, 7, { lvl: Lv(10) });
    return { boss, obj: 'Storm Carthage and defeat Hasdrubal on the Byrsa', enemyName: 'The citizens of Carthage',
      async intro() { await say([
        { c: 'alexander', t: 'Carthage. Five hundred years old, and no enemy has ever got inside. Diades says the wall on the isthmus is the thickest he\u2019s ever seen. He can\u2019t wait to start on it.' },
        { c: 'hasdrubal', sub: BOSS.hasdrubal.title, t: 'I am Hasdrubal, suffete of Qart-hadasht. Our people sailed here from Tyre with Elissa, back when yours were herding goats in the hills of Macedon.' },
        { c: 'hasdrubal', t: fl.bomilcarExposed ? 'Two of our generals are dead and the third is on a cross in our own market. So the Council has given the city to me. You took Tyre, king of Macedon. You won\u2019t take Carthage.' : 'Hanno is dead, and nobody has seen much of Bomilcar since. So the Council has given the city to me. You took Tyre, king of Macedon. You won\u2019t take Carthage.' },
        ...(fl.bostarSpared ? [{ c: 'bostar', t: 'Macedonian. You let me live on the beach at Lilybaeum. The fishermen use a small gate by the lake. Tonight it won\u2019t be barred. I\u2019m doing this for my city, not for you. If it ends tonight, fewer of my people die.' }] : []),
        ...(fl.bomilcarDeal ? [{ c: 'scout', t: 'Lamp in the Tunis gate. Bomilcar\u2019s men are holding it open for us.' }] : []),
        ...(fl.burned ? [{ c: 'ptolemy', t: 'No ships behind us, {H}. Just that wall.' }] : []),
        { c: 'menon', t: 'Engines on the gates, Silver Shields behind them. Let\u2019s get this done.' }]); music('boss'); },
      async onTurn(t, side) {
        if (t === 2 && side === 'A' && fl.numidAlly && !this.num) { this.num = 1; await say([{ c: 'naravas', t: 'My riders are out among their farms. Nobody gets through to the city today.' }]); await reinforce([['numidian', 0, 0, 'A', { ally: true, fac: 'num', tint: 'num', lvl: 7, name: 'Naravas\u2019 Riders' }], ['numidian', 0, 9, 'A', { ally: true, fac: 'num', tint: 'num', lvl: 7 }]]); }
        if (t === 3 && side === 'A' && fl.fleetKept && !this.fleet) { this.fleet = 1; await say([{ c: 'scout', t: 'Our fleet\u2019s in the harbour! Marines landing on the quays!' }]); await reinforce([['hypaspist', 12, 9, 'A', { ally: true, lvl: 7, name: 'Marines of the Fleet' }], ['hypaspist', 13, 9, 'A', { ally: true, lvl: 7, name: 'Marines of the Fleet' }], ['archer', 11, 9, 'A', { ally: true, lvl: 7 }]]); }
        if (t === 4 && side === 'A' && fl.agaHired && !this.aga) { this.aga = 1; await say([{ c: 'agathocles', t: 'Harbour stairs again, {H}. I brought the Campanians. They\u2019re good at stairs.' }]); await reinforce([['agathocles', 15, 8, 'A', { ally: true, hero: false, fac: 'syr', tint: 'syr', lvl: 8, name: 'Agathocles' }], ['campanian', 14, 8, 'A', { ally: true, fac: 'cam', tint: 'cam', lvl: 7 }]]); }
        if (t === 3 && side === 'B' && fl.sacked && !this.cit) { this.cit = 1; await say([{ c: 'hasdrubal', t: 'Remember Lilybaeum! Every citizen to the streets!' }]); await reinforce([['libyan', 15, 2, 'B', { lvl: Lv(10) }], ['libyan', 15, 6, 'B', { lvl: Lv(10) }]]); }
      },
      async onBossPhase(b, ph) { if (ph === 1) await say([{ c: 'hasdrubal', t: 'Citizens to the walls! Every man who can lift a spear!' }]); if (ph === 2) await say([{ c: 'hasdrubal', t: 'Sacred Band, to me! Elissa and Melqart!' }]); },
      async reserves() { await reinforce([['sacred', 14, 2, 'B', { lvl: Lv(11) }], ['sacred', 14, 3, 'B', { lvl: Lv(11) }]]); },
      onGate(g) { bigBanner('The gate is breached', 'gold'); },
      check() { if (!alive(this.boss)) return 'win'; return null; },
      async outro() {
        await say([{ c: 'hasdrubal', t: 'It\u2019s over, then. Do what you did at Tyre, Macedonian. We won\u2019t beg.' },
          { c: 'alexander', t: 'You\u2019ve been with me since the first beach, {H}. What would you do with this city?' }]);
        const opts = [{ t: 'Spare Carthage', s: 'It keeps its walls and its gods and gives up its fleet. Its ships carry the army to the Pillars of Heracles.' }, { t: 'Destroy Carthage', s: 'Burn it and sell its people, as Rome would in 146 BC. +8,000 drachmae.' }];
        if (fl.agaHired) opts.push({ t: 'Give it to Agathocles', s: 'A Greek tyrant rules Carthage and pays you tribute.' });
        const i = await choose('menon', 'Fires on the Byrsa light up the harbour. Everyone is looking at you.', opts);
        if (i === 0) { fl.carthSpared = 1; await say([{ c: 'alexander', t: 'Then it\u2019s my first city in the west. Ptolemy, write down that {H} suggested it.' }, { c: 'ptolemy', t: 'I write everything down.' }]); }
        else if (i === 1) { fl.carthBurned = 1; await say([{ c: 'alexander', t: 'Tyre again. So be it.' }, { c: 'ptolemy', t: 'They\u2019ll be talking about this for a thousand years, {H}.' }]); }
        else { fl.carthAga = 1; await say([{ c: 'agathocles', t: 'King of Carthage. My father made pots. Don\u2019t look at me like that, Ptolemy. I\u2019ll be the most loyal tyrant the king ever had.' }, { c: 'ptolemy', t: 'That\u2019s what worries me.' }]); }
        return { talents: i === 1 ? 800 : 300, unlock: [], log: ['Spared Carthage', 'Destroyed Carthage', 'Gave Carthage to Agathocles'][i], final: true };
      } };
  },
});
Object.assign(INTERLUDE, {
  landing: f => [
    { c: 'alexander', t: 'At Siwa the priest of Ammon greeted me as son of the god. That was Africa too, {H}. I\u2019d like to think he\u2019s watching.' },
    { c: 'ptolemy', t: 'Maybe. Three Carthaginian ships have been following us since dawn, so someone is.' },
    { c: 'menon', t: 'Let them watch. We\u2019ll be ashore by noon.' },
    f.sacked ? { c: 'ptolemy', t: 'They know what happened at Lilybaeum. Don\u2019t expect anyone here to open a gate for us.' } : { c: 'ptolemy', t: 'They know you spared Lilybaeum. Some of the Libyan towns may decide Carthage isn\u2019t worth dying for.' },
  ],
  tunis: f => [
    { c: 'alexander', t: 'Hanno is brave, they say, and Bomilcar is clever. They hate each other more than they hate me.' },
    { c: 'menon', t: 'So we hit Hanno hard and give Bomilcar time to think.' },
    { c: 'alexander', t: 'You\u2019re starting to sound like me, {H}. Ptolemy, should I worry?' },
    { c: 'ptolemy', t: 'Not yet. He still asks before he does anything.' },
  ],
  byrsa: f => [
    { c: 'ptolemy', t: 'When this is over I\u2019m going to write it all down, {H}. The king won\u2019t let anyone else near it.' },
    { c: 'menon', t: 'Will I be in it?' },
    { c: 'ptolemy', t: 'Depends how tomorrow goes.' },
  ],
});
async function epilogue2() {
  const f = CAMP.flags; setTOD('dawn'); music('camp');
  const lines = [
    f.carthSpared ? 'Carthage still stands. It belongs to Macedon now, and its shipyards build for the king.' : f.carthBurned ? 'Carthage is ash. Its people were sold in the slave markets of Sicily and Greece. Every city in the west has heard about it.' : 'Agathocles rules Carthage and pays his tribute on time. Ptolemy reads a copy of every letter he writes.',
    f.numidAlly ? 'Naravas and his riders scout the road west. They\u2019ll stay as long as there\u2019s plunder.' : '',
    f.burned ? 'The army burned its ships at Cape Hermaeum and won anyway. Nobody talks about going home.' : 'The fleet holds the harbour. Macedon controls the sea from Sicily to Gades.',
    f.bostarSpared ? 'Bostar of the Sea-Gate opened a gate for you and asked for nothing back.' : '',
    'Spring, 320 BC. The army marches west along the African coast toward the Pillars of Heracles. Over in Italy, the Romans have heard about Carthage.',
  ].filter(Boolean);
  await modal(`<h3>Act II · Carthage</h3><p style="font:400 19px var(--hd);color:var(--cream)">${esc(GS.heroName)}, Companion of the King, level ${CAMP.hero.lvl}.</p>${lines.map(l => `<p>${esc(l)}</p>`).join('')}<p style="color:var(--gold)">That\u2019s the end of ${esc(GS.heroName)}\u2019s story for now. The Library has what really happened to everyone you met.</p>`, [{ t: 'To the campaign map', c: 'gold' }]);
  openCampaign();
}
