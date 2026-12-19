// War as any power, and the three ways a war ends. Every line of output must start with PASS.
//   python3 tools/run.py @checks/warwin.js
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  GS.auto = true; GS.autoModal = 0; GS.diff = 1; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true;
  const wait2 = async (f, ms = 60000) => { const t0 = performance.now(); while (!f() && performance.now() - t0 < ms) await realSleep(30); return f(); };
  const ready = () => GS.phase === 'player' && !GS.busy;
  const start = async (foe, pfac, size = 's') => { GS.battle = null; GS.over = false; GS.war = null; startWar(foe, size, pfac); await wait2(ready); return GS.war; };
  const kill = u => { u.hp = 0; removeUnit(u); };
  const SEAT = { mac: 'Heraclea', car: 'Lilybaeum', rom: 'Messana', syr: 'Syracuse' };
  // ---- 1. every pair starts from the right cities with the right general and army ----
  { const bad = []; let n = 0;
    for (const me of ['mac', 'car', 'rom', 'syr']) for (const foe of ['mac', 'car', 'rom', 'syr']) { if (me === foe) continue; n++;
      const W = await start(foe, me), hero = heroOf('A'), boss = sideUnits('B').find(u => u.boss);
      const want = me === 'mac' ? 'Menon' : BOSS[WLEAD[me]].n;
      if (W.capA.name !== SEAT[me] || W.capB.name !== SEAT[foe]) bad.push(`${me}/${foe} seats ${W.capA.name}/${W.capB.name}`);
      if (W.capA.own !== me || W.capB.own !== foe) bad.push(`${me}/${foe} owners`);
      if (!hero || hero.name !== want || GS.heroName !== want || hero.fac !== me) bad.push(`${me}/${foe} general ${hero && hero.name}/${GS.heroName}/${hero && hero.fac}`);
      if (sideUnits('A').some(u => !u.hero && u.fac !== me)) bad.push(`${me}/${foe} army not ${me}`);
      if (!boss || boss.boss !== WFAC[foe].boss || sideUnits('B').some(u => u.fac !== foe)) bad.push(`${me}/${foe} enemy`);
      if ((WEST[me] < WEST[foe]) !== (W.capA.col < W.capB.col)) bad.push(`${me}/${foe} west/east`);
    }
    ok('all 12 pairs start from their own seats, generals and armies', !bad.length, bad.join('; ') || `${n} pairs`); }
  // ---- 2. a general's name stands in for the officer only during the war ----
  { await start('rom', 'car'); const during = GS.heroName; GS.battle.check = () => 'win'; checkEnd(); await wait2(() => !GS.war, 20000);
    ok('Hamilcar leads Carthage, and the officer\u2019s name comes back after the war', during === 'Hamilcar' && GS.heroName === 'Menon', `${during} -> ${GS.heroName}`); }
  // ---- 3. holding three quarters of the towns: won at the start of the third turn running, not before ----
  { const W = await start('syr', 'rom', 'm'); const need = warNeed();
    for (const u of sideUnits('B')) if (!u.boss) kill(u); const boss = sideUnits('B')[0]; boss.ai = 'hold';
    for (const t of W.towns.filter(t => t.side === 'N').slice(0, need - 1)) { const o = unitAt(t); if (o) kill(o); t.side = 'A'; t.own = 'rom'; }
    const held = warHeld('A'), seen = [];
    for (let k = 0; k < 4 && !GS.over; k++) { await endPlayerTurn(); await wait2(() => ready() || GS.over); seen.push(GS.over ? 'over' : W.hold.A); }
    ok('three quarters of the towns for three turns wins, not sooner', held >= need && seen.join() === '1,2,over' && W.why === 'towns', `${held}/${W.towns.length} held, need ${need}; counter ${seen.join(',')}, why ${W.why}`);
    await wait2(() => !GS.war, 20000); }
  // ---- 4. destroying the enemy army to the last company wins at once ----
  { const W = await start('mac', 'syr'); const hero = heroOf('A'); for (const u of sideUnits('B')) kill(u); const r = warCheck(); const why = W.why;
    ok('destroying the enemy army wins', r === 'win' && why === 'army', `${r} ${why}`); GS.battle.check = () => r; checkEnd(); await wait2(() => !GS.war, 20000); }
  // ---- 5. the old way still works, and every rule cuts both ways ----
  { const W = await start('car', 'mac'); W.capB.side = 'A'; const a = warCheck(), wa = W.why; W.capB.side = 'B';
    W.capA.side = 'B'; const b = warCheck(), wb = W.why; W.capA.side = 'A';
    W.hold.B = 3; const c = warCheck(), wc = W.why; W.hold.B = 0;
    const mine = sideUnits('A').slice(); for (const u of mine) { u.hp = 0; } const d = sideUnits('A').length ? null : warCheck(), wd = W.why;
    ok('taking the capital wins; losing yours, their town share or your whole army loses', a === 'win' && wa === 'cap' && b === 'lose' && wb === 'cap' && c === 'lose' && wc === 'towns' && d === 'lose' && wd === 'army', [a, wa, b, wb, c, wc, d, wd].join(' '));
    for (const u of mine) u.hp = u.maxhp; GS.battle.check = () => 'lose'; checkEnd(); await wait2(() => !GS.war, 20000); }
  // ---- 6. when you are not Macedon, nothing calls you Macedonian ----
  { await start('mac', 'car'); const hero = heroOf('A'), boss = sideUnits('B').find(u => u.boss); const lines = [meetLine(boss.boss), heroPort(), WAR_EVENTS.find(e => e.id === 'omen').b(GS.war)];
    ok('Carthage fights Ptolemy without being called Macedonian', boss.boss === 'ptolemy' && !/Macedonian|Aristander/.test(lines.join(' ')) && lines[1] === 'hamilcar', lines.join(' | ')); }
  return R.join('\n');
})()
