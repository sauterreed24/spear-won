// Duels: every general's habit, learning it by fighting him, reading him with Momentum, and pressing the attack.
// Every line of output must start with PASS.
//   python3 tools/run.py @checks/duels.js
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  GS.auto = true; GS.autoModal = 0; GS.diff = 1; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true;
  const wait2 = async (f, ms = 60000) => { const t0 = performance.now(); while (!f() && performance.now() - t0 < ms) await realSleep(30); return f(); };
  const keep = localStorage.getItem(DUELK), keepCamp = localStorage.getItem(SAVEKEY);
  localStorage.removeItem(DUELK);
  // ---- 1. every general has a habit, written for a player ----
  { const keys = Object.keys(BOSS), miss = keys.filter(k => !DHABIT[k]), bad = Object.entries(DHABIT).filter(([k, [t, s]]) => !BOSS[k] || !HABITS[t] || /[\u2013\u2014]/.test(s) || !s.includes(BOSS[k].n));
    ok('every general has a habit, named in its own words', !miss.length && !bad.length, `missing ${miss} bad ${bad.map(x => x[0])}`); }
  // ---- 2. a habit decides the stance most of the time; the rest is as before ----
  { const N = 6000, freq = (boss, m, s) => { const b = { boss, hp: 100, maxhp: 100 }; let n = 0; for (let i = 0; i < N; i++) if (duelStance(b, Object.assign({ round: 1, last: null, held: false, hurt: false, you: null, low: false, ahead: false }, m)) === s) n++; return n / N; };
    const dG = 0.33 + 0.67 / 3, dS = 0.67 / 3, near = (x, e) => Math.abs(x - e) < 0.035;
    const r = { none: freq('nobody', {}, 'guard'), stub: freq('bostar', { last: 'feint', held: true }, 'feint'), stubBeaten: freq('bostar', { last: 'feint', held: false }, 'feint'), rest: freq('ailymas', { last: 'strike' }, 'strike'),
      caut: freq('entellos', { round: 0 }, 'guard'), bold: freq('gisgo', { round: 0 }, 'strike'), boldBehind: freq('gisgo', { ahead: false }, 'strike'), veng: freq('hamilcar', { hurt: true, you: 'feint' }, 'strike') };
    const want = { none: dG, stub: 0.7 + 0.3 * dS, stubBeaten: dS, rest: 0.3 * dS, caut: 0.7 + 0.3 * dG, bold: 0.7 + 0.3 * dS, boldBehind: dS, veng: 0.7 + 0.3 * dS };
    const off = Object.keys(want).filter(k => !near(r[k], want[k]));
    ok('habits shift the stance as described, and a general with none fights as before', !off.length, Object.keys(r).map(k => `${k} ${r[k].toFixed(2)}/${want[k].toFixed(2)}`).join(', ')); }
  // ---- a real battle: Menon next to Bostar ----
  newCampaign(); CAMP.name = 'Menon'; $('title').classList.remove('on'); runChapter(0); await wait2(() => GS.battle && GS.phase === 'player' && !GS.busy);
  const h = heroOf('A'), b = GS.units.find(u => u.boss === 'bostar');
  const stage = () => { GS.duelUsed = {}; b.hp = b.maxhp = 5000; h.hp = h.maxhp = 5000; const free = neighbors(hexOf(b)).find(n => !unitAt(n) && TER[n.t].c < 99); placeUnit(h, free); h.vx = free.x; h.vz = free.z; for (const f of h.figs) { f.x = free.x + f.ox; f.z = free.z + f.oz; } };
  // fight a duel; each round, choose(round) says whether to read him first and which stance to take (given the tell)
  const fight = async choose => {
    const log = []; const p = startDuel(h, b); const el = $('duel'), rd = $('duRead'), B = BOSS.bostar;
    for (let round = 0; round < 3; round++) {
      await wait2(() => el.style.display === 'flex' && el.querySelector('[data-s]').onclick && /^Round/.test($('duRes').textContent), 20000);
      const e = { readShown: !rd.hidden, readText: rd.textContent, hab: $('duHab').textContent, mom0: GS.mom, hp0: b.hp };
      const c = choose(round, e); if (c.read) rd.onclick();
      e.mom1 = GS.mom; e.tell = $('duTell').textContent; const shown = Object.keys(B.tells).find(k => e.tell.startsWith(B.tells[k]));
      el.querySelector(`[data-s="${c.stance || DBEATER[shown]}"]`).onclick();
      await wait2(() => !/^Round/.test($('duRes').textContent), 20000); e.res = $('duRes').textContent; await wait2(() => b.hp !== e.hp0 || /Steel|wounded/.test(e.res), 3000); e.dmg = Math.round(e.hp0 - b.hp); log.push(e);
    }
    await p; return log;
  };
  // ---- 3. reading him: costs one Momentum, shows the truth, and three sure reads give three clean blows, the last two pressing ----
  { stage(); GS.mom = 4; const log = await fight(() => ({ read: true }));
    const d1 = Math.round(h.atk * 1.5 * (hasSkill('v4') ? 1.3 : 1)), d2 = Math.round(d1 * 1.25);
    const sure = log.every(e => e.readShown && /^Read him \u00b7 1 of \d momentum$/.test(e.readText) && e.mom1 === e.mom0 - 1 && /You are sure of it\.$/.test(e.tell));
    ok('Read him costs one Momentum and makes the tell the truth', sure && GS.mom === 1, log.map(e => `${e.readShown} ${e.mom0}->${e.mom1} "${e.tell.slice(-18)}"`).join(' | '));
    ok('a second clean blow in a row presses the attack for 25% more', log.map(e => e.dmg).join() === [d1, d2, d2].join() && log[1].res === 'Pressing the attack!' && log[0].res !== 'Pressing the attack!', log.map(e => `${e.dmg} ${e.res}`).join(' | ') + ` want ${d1},${d2},${d2}`);
    const ch = CHRON.map(c => c.txt).join(' ');
    ok('the first duel teaches his habit: a promise before, a chronicle entry and a saved record after', /Bostar fights the same way every time\. Duel him once and you'll see it\./.test(log[0].hab) && duelKnown('bostar') && duelData().seen.bostar === 1 && ch.includes(DHABIT.bostar[1]), `before "${log[0].hab}" seen ${JSON.stringify(duelData())}`); }
  // ---- 4. the next duel shows what you know, and with no Momentum there is nothing to buy ----
  { stage(); GS.mom = 0; const log = await fight(() => ({ stance: 'guard' }));
    ok('a general you have fought shows his habit from the first round', log[0].hab === DHABIT.bostar[1] && duelData().seen.bostar === 2, log[0].hab);
    ok('with no Momentum the read is not offered', log.every(e => !e.readShown), log.map(e => e.readShown).join());
    ok('the duel screen closes clean', $('duel').style.display === 'none' && $('duHab').textContent === '' && $('duRead').hidden, $('duHab').textContent); }
  // ---- 5. broken or missing records read as nothing learned, and can be written again ----
  { const res = []; for (const v of ['x', '{"seen":5}', 'null', '[1,2]']) { localStorage.setItem(DUELK, v); res.push(duelKnown('bostar') === false); }
    duelLearn('gisgo'); ok('broken duel records read as none and can be written again', res.every(Boolean) && duelKnown('gisgo') && !duelKnown('bostar'), res.join()); }
  // ---- 6. the campaign save is a separate thing ----
  ok('duel records stay out of the campaign save', !(localStorage.getItem(SAVEKEY) || '').includes('sw-duels') && !('seen' in (store.get(SAVEKEY) || {})));
  GS.over = true; GS.gen++; GS.busy = false; GS.phase = 'idle'; GS.battle = null;
  if (keep == null) localStorage.removeItem(DUELK); else localStorage.setItem(DUELK, keep);
  if (keepCamp == null) localStorage.removeItem(SAVEKEY); else localStorage.setItem(SAVEKEY, keepCamp);
  return R.join('\n');
})()
