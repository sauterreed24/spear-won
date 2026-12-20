// A save written by an older build (checks/fixtures/save-b229860.json, from main at b229860) opens, shows camp, and plays.
//   python3 tools/run.py "window.__SAVE = $(cat checks/fixtures/save-b229860.json); $(cat checks/oldsave.js)"
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : '')); const sl = ms => new Promise(r => setTimeout(r, ms));
  const S = window.__SAVE; if (!S) return 'FAIL no fixture: set window.__SAVE';
  const errs = []; addEventListener('error', e => errs.push(e.message));
  store.set(SAVEKEY, S.camp); store.set('sw-set', S.set); if (S.hints) store.set('sw-hints', S.hints); if (S.deeds) store.set('sw-deeds', S.deeds); if (S.duels) store.set('sw-duels', S.duels); store.set('sw-cardmini', false);
  let e = null;
  try { CAMP = store.get(SAVEKEY); GS.heroName = CAMP.name || 'Menon'; openCamp(); await sl(300); for (const t of ['army', 'stores', 'army']) { campTab = t; openCamp(); await sl(100); } } catch (x) { e = x; }
  ok('the old campaign opens in camp', !e && $('scr').classList.contains('on'), e ? String(e) : 'chapter ' + (CAMP.ch + 1));
  GS.auto = true; GS.autoModal = 0; GS.cineMode = 'off'; SPEED = 40; NORENDER = true; showScreen(null);
  runChapter(CAMP.ch); for (let i = 0; i < 300 && !(GS.battle && GS.phase === 'player' && !GS.busy); i++) await sl(100);
  ok('its next battle starts', GS.battle && GS.phase === 'player', 'phase ' + GS.phase + ', ' + sideUnits('A').length + ' companies');
  for (let t = 0; t < 2 && !GS.over; t++) { await botTurn(); if (!GS.over && GS.phase === 'player') await endPlayerTurn(); for (let i = 0; i < 300 && !(GS.phase === 'player' && !GS.busy) && !GS.over; i++) await sl(50); }
  ok('two turns play without an error', !errs.length, errs.slice(0, 3).join(' | ') || 'turn ' + GS.turn);
  ok('settings carried over', GS.cineMode === 'off' || store.get('sw-set').cine === 'mine', JSON.stringify(store.get('sw-set')));
  GS.over = true; return R.join('\n');
})()
