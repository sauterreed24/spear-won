// Battle scene setting: Always / Big moments / Off, and settings saved by older builds.
//   python3 tools/run.py @checks/cutset.js
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  const cases = [[null, 'big'], [{ speed: 2 }, 'big'], [{ cine: 'mine', speed: 2 }, 'big'], [{ cine: 'full', speed: 1 }, 'big'], [{ cine: 'full', speed: 1, cv: 2 }, 'full'], [{ cine: 'off', speed: 1.8 }, 'off'], [{ cine: 'big', cv: 2 }, 'big'], [{ cine: 'nonsense' }, 'big']];
  for (const [s, want] of cases) { const got = cineSetting(s); ok('setting ' + JSON.stringify(s) + ' loads as ' + want, got === want, got); }
  // the menu offers the three, marks the current one, and saves the choice with cv 2 so it is not migrated again
  GS.cineMode = 'big'; const mp = openMenu(); await new Promise(r => setTimeout(r, 300));
  const bs = [...document.querySelectorAll('#mCine button')];
  ok('menu offers Always, Big moments, Off', bs.map(b => b.textContent).join('/') === 'Always/Big moments/Off', bs.map(b => b.textContent).join('/'));
  ok('Big moments is marked', bs[1] && bs[1].getAttribute('aria-pressed') === 'true');
  bs[0].click(); const s1 = store.get('sw-set');
  ok('choosing Always saves full with cv 2', GS.cineMode === 'full' && s1.cine === 'full' && s1.cv === 2, JSON.stringify(s1));
  ok('and stays Always on the next load', cineSetting(s1) === 'full');
  bs[1].click(); ok('choosing Big moments saves big', store.get('sw-set').cine === 'big');
  const gold = $('modalIn').querySelector('.mbtn.gold'); if (gold) gold.click(); await mp;
  // Big moments: an ordinary blow plays no scene, a general's does, Always plays both, Off none
  const fake = (o) => Object.assign({ side: 'A', vx: 0, vz: 0, hy: 0, cls: 'heavy', figs: [] }, o);
  const t = async (mode, big) => { GS.cineMode = mode; PACE.on = false; const r = await cineIn(fake({}), fake({ side: 'B', vx: 4.5 }), big); CAM.cine = null; document.body.classList.remove('cine'); return r; };
  if (MAP) { ok('big: ordinary blow, no scene', !(await t('big', false))); ok('big: big moment, scene', await t('big', true)); ok('full: every blow', await t('full', false)); ok('off: none', !(await t('off', true))); }
  GS.cineMode = 'off';
  return R.join('\n');
})()
