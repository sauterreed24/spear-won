// Real blows (doAttack) kill as often as the forecast says, and crit at the rate calc gives, with the dice thrown
// early for Big moments. Every line must start with PASS.
//   python3 tools/run.py @checks/cutdice.js
(async()=>{
  const R = []; const ok = (n, c, d = '') => R.push((c ? 'PASS ' : 'FAIL ') + n + (d ? ' :: ' + d : ''));
  GS.auto = true; GS.autoModal = 0; GS.diff = 1; GS.heroName = 'Menon'; SPEED = 40; NORENDER = true;
  const wait2 = async (f, ms = 60000) => { const t0 = performance.now(); while (!f() && performance.now() - t0 < ms) await realSleep(30); return f(); };
  newCampaign(); CAMP.name = 'Menon'; $('title').classList.remove('on'); runChapter(0); await wait2(() => GS.phase === 'player' && !GS.busy);
  const _ci = cineIn; let scenes = 0, calls = 0; cineIn = async function (a, b, big) { calls++; if (big) scenes++; return false; }; // count, but play no scene
  let A, D, kills = 0, crits = 0, blows = 0;
  const _as = animStrike; animStrike = async function (x, y, ranged, crit) { if (x === A) { blows++; if (crit) crits++; } };
  const _ad = applyDamage; applyDamage = function (y, dmg, src) { if (y === D && src === A && dmg >= y.hp) kills++; }; // the blow is measured, not dealt
  for (const mode of ['big', 'full']) {
    GS.cineMode = mode; let want = 0, wantC = 0, n = 0; kills = crits = blows = 0;
    A = sideUnits('A').find(u => !u.hero); D = sideUnits('B').find(u => !u.boss && u.cls !== 'missile');
    const h = MAP.hex.find(h => TER[h.t].c < 99 && !TER[h.t].water && !unitAt(h) && neighbors(h).some(n => !unitAt(n) && TER[n.t].c < 99 && !TER[n.t].water));
    const nb = neighbors(h).find(n => !unitAt(n) && TER[n.t].c < 99 && !TER[n.t].water);
    for (const [u, x] of [[A, h], [D, nb]]) { placeUnit(u, x); u.vx = x.x; u.vz = x.z; u.hy = x.y; }
    for (let i = 0; i < 500; i++) {
      A.hp = A.maxhp; A.mor = A.morMax; D.mor = D.morMax; A.fat = D.fat = 0; A.facing = dirTo(h, nb); D.facing = dirTo(nb, h); D.hp = D.maxhp;
      const f0 = forecast(A, D, h); D.hp = Math.max(1, Math.round(f0.a.dmg * (0.94 + (i % 5) * 0.04))); const f = forecast(A, D, h);
      want += f.killP; wantC += f.a.crit / 100; n++;
      await doAttack(A, D);
    }
    const kr = kills / n, kp = want / n, cr = crits / Math.max(1, blows), cp = wantC / n;
    ok(`${mode}: kills match the forecast`, Math.abs(kr - kp) < 0.06, `${n} blows, forecast ${(kp * 100).toFixed(1)}%, dice ${(kr * 100).toFixed(1)}%`);
    ok(`${mode}: criticals at the rate calc gives`, Math.abs(cr - cp) < 0.04, `expected ${(cp * 100).toFixed(1)}%, got ${(cr * 100).toFixed(1)}% of ${blows}`);
    ok(`${mode}: ${mode === 'full' ? 'every attack is offered a scene' : 'only some attacks are big moments'}`, mode === 'full' || (scenes > 0 && scenes < calls), `${scenes}/${calls} big`);
    scenes = calls = 0;
  }
  applyDamage = _ad;
  cineIn = _ci; animStrike = _as; GS.cineMode = 'off'; GS.over = true;
  return R.join('\n');
})()
