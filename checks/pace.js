// Enemy-turn pace. Times enemy turns, and proves that Hurry changes only how fast you watch, not what happens.
//   python3 tools/run.py @checks/pace.js
// Every line of output must start with PASS, TIME or GOAL (a GOAL line reports a target met or missed; it is not a failure). On a build without Hurry it only reports times.
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  const hasHurry = typeof PACE !== 'undefined';
  const wait2 = async (f, ms = 60000) => { const t0 = performance.now(); while (!f() && performance.now() - t0 < ms) await realSleep(25); return f(); };
  const want = window.__PACE || {}; // { only: 'time' | 'same', cine: 'full' | 'mine' | 'off', chs: chapters to replay (0 is the first) }
  store.set('sw-tut', 1); store.set('sw-tut3', 1); GS.diff = 1; GS.heroName = 'Menon';
  // start a chapter the way the story does, with the talking skipped, then hand it to a "player" who taps nothing
  async function start(ch) {
    GS.over = true; GS.gen++; GS.busy = false; GS.phase = 'idle'; GS.battle = null; GS.war = null; await realSleep(50); GS.over = false;
    GS.auto = true; GS.autoModal = 0; SPEED = 40; NORENDER = true;
    newCampaign(); CAMP.name = 'Menon'; CAMP.flags.prologue = 1; CAMP.ch = ch; $('title').classList.remove('on');
    runChapter(ch); await wait2(() => GS.phase === 'player' && !GS.busy);
    GS.auto = false; SPEED = 1; GS.cineMode = want.cine || 'full';
  }
  // End turn, optionally press Hurry as soon as it can be pressed, tap through any talking, and time it
  async function endTurn(hurry) {
    const t0 = performance.now(); let pressed = false; endPlayerTurn();
    while (!(GS.phase === 'player' && !GS.busy) && !GS.over && performance.now() - t0 < 120000) {
      await realSleep(25);
      if ($('modal').style.display === 'flex') { $('modalIn').querySelector('.mbtn').click(); continue; }
      if ($('dlg').style.display === 'flex') { $('dlg').click(); continue; }
      if (hurry && !pressed && (GS.phase === 'drill' || GS.phase === 'enemy')) { uiDirty = true; await realSleep(20); $('endT').click(); pressed = hasHurry && PACE.on; }
    }
    return (performance.now() - t0) / 1000;
  }
  const avg = a => a.reduce((s, x) => s + x, 0) / a.length, f1 = x => x.toFixed(1);

  // ---- 1. how long enemy turns take, chapter 1 and the final battle, untouched and hurried ----
  if (want.only !== 'same') {
    const T = {};
    for (const [ch, name] of [[0, 'chapter 1'], [6, 'final chapter']]) for (const hurry of [false, true]) {
      if (hurry && !hasHurry) continue;
      await start(ch); const ts = []; for (let k = 0; k < 3 && !GS.over; k++) ts.push(await endTurn(hurry));
      T[name + (hurry ? ' hurried' : '')] = ts; R.push(`TIME ${name}${hurry ? ', Hurry pressed at once' : ', no input'}: ${ts.map(f1).join(' s, ')} s (average ${f1(avg(ts))} s)`);
    }
    if (hasHurry) {
      // Hard limits: fail if the pace slides back toward the old build (chapter 1 untouched averaged 28 s before Hurry).
      const c1 = avg(T['chapter 1']), c1h = avg(T['chapter 1 hurried']), fc = avg(T['final chapter']);
      ok('chapter 1 enemy turn under 25 s on average', c1 < 25, f1(c1) + ' s');
      ok('chapter 1 hurried enemy turn under 8 s on average', c1h < 8, f1(c1h) + ' s');
      ok('final chapter enemy turn under 20 s on average', fc < 20, f1(fc) + ' s');
      // The roadmap's targets for milestone 1, reported as met or missed (they are targets, not limits)
      const goal = (n, v, lim) => R.push(`GOAL ${n} under ${lim} s: ${v < lim ? 'met' : 'missed'} (${f1(v)} s)`);
      goal('chapter 1 enemy turn', c1, 15); goal('chapter 1 hurried enemy turn', c1h, 6); goal('final chapter enemy turn', fc, 18);
    }
  }

  // ---- 2. hurried and unhurried turns end the same way ----
  // Chapters 1 and 4 by default: on this build chapters 1 to 5 replay exactly with the same dice; 6 and 7 do not even
  // with the old pacing (something there draws dice on its own clock), so they would prove nothing.
  // The rules keep one seeded stream of dice. Everything the frame loop and timers draw (dust, torches, birds) gets
  // its own throwaway numbers, because how many frames a turn takes is exactly what Hurry changes.
  if (want.only !== 'time' && hasHurry) {
    const mul = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
    const MR = Math.random, junkM = mul(99), junkR = mul(77), _tick = tick, _st = window.setTimeout;
    let inFrame = 0;
    tick = function (dt, r) { const m = Math.random, q = rnd; Math.random = junkM; rnd = junkR; inFrame++; try { return _tick(dt, r); } finally { inFrame--; Math.random = m; rnd = q; } };
    window.setTimeout = function (fn, ms, ...a) { if (typeof fn !== 'function') return _st(fn, ms, ...a); return _st(function () { const m = Math.random, q = rnd; Math.random = junkM; rnd = junkR; try { return fn.apply(this, a); } finally { Math.random = m; rnd = q; } }, ms); };
    const sig = () => GS.units.map((u, i) => `${i}${u.side}${u.t}@${u.q},${u.r}:${Math.round(u.hp)}${alive(u) ? 'f' + u.facing + 'm' + Math.round(u.mor) + 't' + Math.round(u.fat || 0) : 'X'}${u.routed ? 'R' : ''}`).join(' ') + ' turn ' + GS.turn + ' cp ' + GS.cp + ' mom ' + GS.mom;
    const play = async (hurry, classic, ch) => {
      PACE.classic = classic; Math.random = mul(2026); await start(ch); Math.random = mul(322); rnd = mul(4); // same dice from the first enemy order on
      for (let k = 0; k < 3 && !GS.over; k++) await endTurn(hurry);
      return sig();
    };
    const diff = (a, c) => { const x = a.split(' '), y = c.split(' '); const i = x.findIndex((s, j) => s !== y[j]); return 'first difference: ' + x[i] + ' vs ' + y[i]; };
    try {
      for (const ch of want.chs || [0, 3]) { const name = ch === 6 ? 'final chapter' : 'chapter ' + (ch + 1);
        const old1 = await play(false, true, ch), old2 = await play(false, true, ch), now = await play(false, false, ch), hur = await play(true, false, ch);
        if (old1 !== old2) { R.push(`NOTE ${name}: two runs of the old pacing already differ, so these comparisons prove nothing: ` + diff(old1, old2)); continue; }
        ok(`${name}: the new pacing ends 3 turns exactly like the old (every company: hex, strength, alive, routed, and for the living facing, morale, fatigue)`, old1 === now, old1 === now ? `${GS.units.length} companies match` : diff(old1, now));
        ok(`${name}: Hurry ends 3 turns exactly like the old pacing`, old1 === hur, old1 === hur ? `${GS.units.length} companies match` : diff(old1, hur));
      }
    } finally { tick = _tick; window.setTimeout = _st; Math.random = MR; PACE.classic = false; }
  }

  // ---- 3. Hurry pauses on your turn, sticks for the battle, and never outlives it ----
  if (want.only !== 'time' && want.only !== 'same' && hasHurry) {
    await start(0); const t0 = performance.now(); endPlayerTurn();
    await wait2(() => GS.phase === 'drill' || GS.phase === 'enemy', 20000); uiDirty = true; await realSleep(60); $('endT').click();
    const was = PACE.on; await wait2(() => GS.phase === 'player' && !GS.busy, 60000); await realSleep(100);
    ok('Hurry switches off when your turn starts', was && !PACE.on && PACE.k() === 1 && $('endT').textContent.trim() === 'End turn', `pressed ${was}, now ${PACE.on}, button "${$('endT').textContent.trim()}"`);
    // quit to the title in the middle of a hurried enemy turn, exactly as the menu does, then start a new battle
    // Hurry sticks for the rest of the battle: the next enemy turn starts hurried with no tap, and a tap goes back to normal
    endPlayerTurn(); await wait2(() => GS.phase === 'drill' || GS.phase === 'enemy', 20000); await realSleep(120);
    const stuck = PACE.on; uiDirty = true; await realSleep(60); $('endT').click(); await realSleep(60); const back = !PACE.on && !PACE.stick && PACE.k() === 1;
    ok('Hurry carries into the next enemy turn, and a tap on Hurrying goes back to normal', stuck && back, `next turn hurried ${stuck}, back to normal ${back}`);
    uiDirty = true; await realSleep(60); $('endT').click(); const was2 = PACE.on; await realSleep(150);
    GS.over = true; GS.gen = (GS.gen || 0) + 1; GS.busy = false; GS.phase = 'idle'; GS.battle = null; GS.war = null; $('hud').classList.remove('on'); showScreen(null); $('title').classList.add('on');
    await realSleep(100); const off = !PACE.on && PACE.k() === 1;
    await start(1); await realSleep(200);
    ok('quitting mid-Hurry leaves the pace normal', was2 && off && !PACE.on && PACE.k() === 1 && GS.phase === 'player', `pressed ${was2}, after quit ${off}, next battle ${PACE.on ? 'hurried' : 'normal'}`);
    // the bot never hurries, and Hurry cannot be pressed on your own turn
    PACE.hurry(); await realSleep(50);
    ok('Hurry cannot be switched on during your own turn', !PACE.on && $('endT').textContent.trim() === 'End turn', `phase ${GS.phase}, hurried ${PACE.on}`);
    GS.over = true; GS.gen++; GS.busy = false; GS.phase = 'idle'; GS.battle = null;
  }
  return R.join('\n');
})()
