// Deeds: goals earned at the end of story battles and wars, kept apart from the saves. Every line of output must start with PASS.
//   python3 tools/run.py @checks/deeds.js
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  GS.auto = true; GS.autoModal = 0; GS.diff = 1; GS.heroName = 'Menon'; GS.cineMode = 'off'; SPEED = 40; NORENDER = true;
  const wait2 = async (f, ms = 60000) => { const t0 = performance.now(); while (!f() && performance.now() - t0 < ms) await realSleep(30); return f(); };
  const ready = () => GS.phase === 'player' && !GS.busy;
  const keep = { camp: localStorage.getItem(SAVEKEY), deeds: localStorage.getItem('sw-deeds') };
  const got = () => Object.keys(deedData().got).sort().join(',');
  localStorage.removeItem('sw-deeds');
  // ---- 1. a fresh browser has none, and the title card says so ----
  deedsTitle(); ok('a fresh browser starts with no deeds', deedCount() === 0 && /^0 of 22/.test($('deedsSub').textContent), $('deedsSub').textContent);
  // ---- 2. a real war won by destroying the army: the end screen lists what was earned and what to try next ----
  { let html = ''; const _m = modal; modal = (h, b) => { if (/Sicily is yours/.test(h)) html = h; return _m(h, b); };
    GS.battle = null; GS.over = false; GS.war = null; startWar('car', 'l', 'rom'); await wait2(ready); const W = GS.war;
    for (const u of sideUnits('B')) { u.hp = 0; removeUnit(u); } GS.battle.check = warCheck; checkEnd(); await wait2(() => !GS.war, 30000); modal = _m;
    const txt = html.replace(/<[^>]+>/g, ' ');
    ok('winning a war earns its deeds and shows them on the end screen', got() === 'w_army,w_fast,w_large,w_rom,w_win' && /Deeds done/.test(txt) && /For Rome/.test(txt) && /Next:/.test(txt) && deedData().best.rom === 1, `${got()} | best ${JSON.stringify(deedData().best)} | ${txt.slice(txt.indexOf('Deed')).slice(0, 160)}`); }
  // ---- 3. the four powers, and a deed is never earned twice ----
  { const W0 = { why: 'cap', size: 'm', founded: 0, hero: { lvl: 4 } }; const fake = (pfac, extra) => { GS.war = Object.assign({}, W0, { pfac }, extra || {}); GS.turn = 22; };
    fake('mac'); deedsWar(true); fake('car'); deedsWar(true); const before = got().includes('w_four'); fake('syr'); const html = deedsWar(true); const after = got().includes('w_four');
    fake('syr'); const again = deedGain(['w_syr', 'w_win']);
    ok('winning as all four powers earns Lord of Sicily, and only then', !before && after && /Lord of Sicily/.test(html) && again.length === 0, `before ${before} after ${after} again ${again}`);
    fake('mac', { founded: 2, hero: { lvl: 10 } }); const n0 = deedCount(); const lost = deedsWar(false); GS.war = null;
    ok('a lost war can still earn founding and the old soldier, but no victory', got().includes('w_found') && got().includes('w_gen') && deedCount() === n0 + 2 && !/Spear-won/.test(lost.replace(/Next.*/, '')), got()); }
  // ---- 4. story battles and the end of the story ----
  { localStorage.removeItem('sw-deeds'); const saveC = CAMP;
    deedsStory(false, false, false); const a = got(); deedsStory(true, true, false); const b = got();
    CAMP = { flags: { carthSpared: 1 }, stars: Object.fromEntries(CHAPTERS.map(c => [c.id, 2])) }; GS.diff = 1.25; deedsStory(true, true, true); const c = got();
    CAMP = { flags: { carthBurned: 1 }, stars: { beach: 1 } }; GS.diff = 1; deedsStory(false, true, true); const d = got(); CAMP = saveC;
    ok('story battles earn Blooded, Swift and Every man home', a === 'first' && b === 'first,swift,whole', `${a} | ${b}`);
    ok('the end of the story earns the ending, full honours and Companion', c === 'comp,first,laurels,spare,story,swift,whole' && d === 'burn,comp,first,laurels,spare,story,swift,whole', `${c} | ${d}`); }
  // ---- 5. the page lists every deed, and nothing touches the campaign save ----
  { let html = ''; const _m = modal; modal = (h, b) => { html = h; return _m(h, b); }; await openDeeds(); modal = _m;
    ok('the Deeds page lists all 22 with done and not done', (html.match(/<li /g) || []).length === 22 && (html.match(/class="up"/g) || []).length === deedCount(), `${(html.match(/<li /g) || []).length} rows, ${deedCount()} done`);
    ok('the campaign save is untouched', localStorage.getItem(SAVEKEY) === keep.camp); }
  // ---- 6. old or broken data opens cleanly ----
  { localStorage.setItem('sw-deeds', '{"got":null}'); const n = deedCount(); localStorage.setItem('sw-deeds', 'not json'); const m = deedCount(); deedGain(['w_win']);
    ok('missing or broken deed data reads as none and can be written again', n === 0 && m === 0 && got() === 'w_win', `${n} ${m} ${got()}`); }
  if (keep.deeds === null) localStorage.removeItem('sw-deeds'); else localStorage.setItem('sw-deeds', keep.deeds);
  return R.join('\n');
})()
