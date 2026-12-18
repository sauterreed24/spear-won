// The first run, as a new player sees it: from the title's Story button to the first moment you can give an order.
//   python3 tools/run.py @checks/firstrun.js
// Counts the words and taps in the way, split into history and rules screens (modals) and story talk (dialogue),
// and checks that the field is ready when control arrives: no screen in the way, your army and the enemy in view.
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  const sl = ms => new Promise(r => setTimeout(r, ms)); const t0 = performance.now();
  const nw = t => t.split(/\s+/).filter(Boolean).length;
  GS.auto = false; SPEED = 6; GS.cineMode = 'full';
  const S = { taps: 0, modalWords: 0, modals: [], talkWords: 0, lines: 0 };
  const tap = el => { el.click(); S.taps++; };
  $('mStory').click(); S.taps++; await sl(400);
  if ($('modal').style.display === 'flex') { R.push('NOTE a campaign was already saved; this check needs a fresh browser'); }
  for (let i = 0; i < 40 && !$('cGo'); i++) await sl(100); if ($('cGo')) tap($('cGo')); await sl(400);
  for (let i = 0; i < 40 && !$('cMarch'); i++) await sl(100); if ($('cMarch')) tap($('cMarch'));
  const ready = () => GS.phase === 'player' && !GS.busy && $('modal').style.display !== 'flex' && $('dlg').style.display !== 'flex';
  while (!ready() && performance.now() - t0 < 180000) {
    await sl(120);
    if ($('modal').style.display === 'flex') { const tx = $('modalIn').innerText, h = ($('modalIn').querySelector('h3') || {}).innerText || '?'; S.modalWords += nw(tx); S.modals.push(`${h} (${nw(tx)} words)`); tap($('modalIn').querySelector('.mbtn.gold') || $('modalIn').querySelector('.mbtn')); continue; }
    if ($('dlg').style.display === 'flex') { const tx = $('dlg').innerText; tap($('dlg')); await sl(120); if ($('dlg').style.display === 'flex' && $('dlg').innerText === tx) tap($('dlg')); S.talkWords += nw(tx); S.lines++; }
  }
  await sl(300);
  // what is on screen when control arrives
  const W = innerWidth, H = innerHeight, v = new THREE.Vector3(), inView = u => { v.set(u.vx, u.hy || 0, u.vz).project(camera); return Math.abs(v.x) < 0.95 && v.y < (camera.aspect < 1 ? 0.72 : 0.85) && v.y > -0.95 && v.z < 1; }; // not under the top panels
  const mine = sideUnits('A').filter(inView).length, foes = GS.units.filter(u => alive(u) && u.side === 'B').filter(inView).length, boss = GS.battle && GS.battle.boss && inView(GS.battle.boss);
  const promptWords = typeof HINTS !== 'undefined' && HINTS.cur ? nw($('hint').innerText) : 0;
  R.push(`FIRST ${Math.round((performance.now() - t0) / 1000)} s; ${S.taps} taps; screens: ${S.modals.join(', ') || 'none'}; ${S.modalWords} words on screens, ${S.talkWords} words in ${S.lines} lines of talk; on the field: ${mine} of your companies and ${foes} enemy in view, Bostar ${boss ? 'in view' : 'not in view'}, field prompt ${promptWords} words`);
  ok('control arrives', ready(), `phase ${GS.phase}`);
  ok('history and rules screens before the first move are under 150 words', S.modalWords < 150, S.modalWords + ' words');
  ok('Bostar and some of your army are in view when control arrives', boss && mine > 0, `Bostar ${!!boss}, yours ${mine}`);
  // the field prompts: one at a time, when each rule first matters, never blocking
  if (typeof HINTS !== 'undefined') {
    const u = sideUnits('A').find(x => !x.hero && x.d.ab); selectUnit(u); await sl(100);
    ok('selecting a company explains marching', HINTS.cur === 'select' && $('hint').classList.contains('on'), `showing ${HINTS.cur}, waiting ${HINTS.q.join(' ')}`);
    $('hintOk').click(); await sl(50); const second = HINTS.cur;
    ok('Got it shows the next prompt in line', second && second !== 'select', `now ${second}`);
    deselect(); hintsReset();
    endPlayerTurn(); for (let i = 0; i < 200 && GS.phase === 'player'; i++) await sl(25);
    const during = HINTS.cur;
    ok('ending the turn with companies unordered explains standing orders, without stopping the turn', during === 'standing' && GS.phase !== 'player', `${GS.phase}: ${during}`);
    for (let i = 0; i < 1500 && !(GS.phase === 'player' && !GS.busy); i++) { await sl(40); if ($('modal').style.display === 'flex') $('modalIn').querySelector('.mbtn').click(); if ($('dlg').style.display === 'flex') $('dlg').click(); }
    await sl(800); // the prompts for a new turn come once its banner has gone
    // the "While you waited" report uses the same spot, so the prompt waits for it to close
    // (the turn may still be starting on a slow machine, so watch for up to 15 s)
    const rep = () => $('esum').classList.contains('on'); let hadRep = false, both = false;
    for (let i = 0; i < 150 && (rep() || HINTS.cur !== 'intent'); i++) { await sl(100); hadRep = hadRep || rep(); both = both || rep() && $('hint').classList.contains('on'); }
    ok('the enemy report and a prompt never show at once', !both, `report seen ${hadRep}`);
    ok('turn 2 explains the red arrows' + (hadRep ? ' once the report closes' : ''), HINTS.cur === 'intent', `turn ${GS.turn}: showing ${HINTS.cur}, waiting ${HINTS.q.join(' ')}, report ${rep()}`);
    // someone who read the old rules screens in an earlier build sees no prompts
    hintsReset(); store.set('sw-hints', {}); store.set('sw-tut', 1); hint('select'); const vet = HINTS.cur; store.set('sw-tut', null);
    ok('players who saw the old rules screens get no prompts', !vet, `showing ${vet}`);
    GS.auto = true; hint('select'); const bot = HINTS.cur; GS.auto = false;
    ok('no prompts while the bot plays', !bot, `showing ${bot}`);
  }
  // The full history button shows the two original screens
  { const seen = []; let err = null; const p = prologueFull().catch(e => err = e);
    for (let i = 0; i < 40 && seen.length < 2 && !err; i++) { await sl(100); if ($('modal').style.display === 'flex') { seen.push(($('modalIn').querySelector('h3') || {}).innerText); $('modalIn').querySelector('.mbtn').click(); await sl(100); } }
    await Promise.race([p, sl(2000)]);
    ok('The full history shows both history screens', !err && seen.length === 2, err ? String(err) : seen.join(' / ')); }
  return R.join('\n');
})()
