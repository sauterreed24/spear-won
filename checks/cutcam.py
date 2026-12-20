import asyncio, sys, json, os, pathlib
# Battle scenes staged in cluttered places: forest edges, rocky hills, beside towns and walls.
# For each one it checks the camera is above the ground, not inside or right beside a rock, tree or building,
# and that both companies are on the screen; it saves a screenshot of each.
# usage: python3 checks/cutcam.py W H mouse|touch OUTDIR [scenes per map]    CHECKS=1 also runs overlap, hudclash and fontsize on each; MAPS=eryx,warsyr,warcar picks the maps
from playwright.async_api import async_playwright
ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = (ROOT / 'dist' / 'test.html').as_uri()
CHROME = os.environ.get('CHROME')
LAUNCH = dict(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'], **({'executable_path': CHROME} if CHROME else {}))
SL = 'const sl = ms => new Promise(r => setTimeout(r, ms));'
READY = SL + '''(async()=>{ const t0 = performance.now(); const ready = () => GS.phase === 'player' && !GS.busy && $('modal').style.display !== 'flex' && $('dlg').style.display !== 'flex';
  while (!ready() && performance.now() - t0 < 120000) { await sl(150);
    if ($('modal').style.display === 'flex') { ($('modalIn').querySelector('.mbtn.gold') || $('modalIn').querySelector('.mbtn')).click(); continue; }
    if ($('dlg').style.display === 'flex') { const bs = $('dlg').querySelectorAll('.ch button'); if (bs.length) bs[bs.length - 1].click(); else $('dlg').click(); } }
  if (typeof hintClose === 'function') { hintClose(); } if (typeof HINTS !== 'undefined') { HINTS.q = []; HINTS.cur = null; } await sl(600); return GS.phase; })()'''
# the cluttered spots on this map, a few of each kind, spread out
SPOTS = '''(()=>{ occEnsure();
  const ok = h => h && TER[h.t].c < 99 && !TER[h.t].water && !h.edge;
  const clutter = h => { let c = 0; for (let i = 0; i < OCC.n; i++) { const d = Math.hypot(OCC.X[i] - h.x, OCC.Z[i] - h.z); if (d < 10) c += OCC.Y1[i] - OCC.Y0[i] > 2 ? 1 : 0.6; } for (const nb of neighbors(h)) if (SIGHT_H[nb.t] || nb.big) c += 3; return c; };
  const kinds = { forest: h => h.t !== 'forest' && neighbors(h).some(n => n.t === 'forest'), rocky: h => h.t === 'hill' || h.t === 'mount' || neighbors(h).some(n => n.t === 'mount'), town: h => h.t === 'town' || neighbors(h).some(n => n.t === 'town' || n.t === 'temple' || n.t === 'fort'), wall: h => neighbors(h).some(n => n.t === 'wall' || n.t === 'gate' || n.big) };
  const out = [], used = [];
  for (const k in kinds) { const L = MAP.hex.filter(h => ok(h) && kinds[k](h) && neighbors(h).some(ok)).map(h => [h, clutter(h)]).sort((a, b) => b[1] - a[1]); let n = 0;
    for (const [h] of L) { if (n >= __N) break; if (used.some(u => Math.hypot(u.x - h.x, u.z - h.z) < 14)) continue; const nb = neighbors(h).filter(ok).sort((a, b) => clutter(b) - clutter(a))[0]; used.push(h); out.push([k, h.i, nb.i]); n++; } }
  window.__SP = out; return out.length; })()'''
STAGE = '''((k)=>{ const [kind, hi, ni] = window.__SP[k], h = MAP.hex[hi], n = MAP.hex[ni];
  const A = sideUnits('A').filter(u => !u.hero && !u.boss), B = GS.units.filter(u => alive(u) && u.side !== 'A' && !u.hero && !u.boss);
  const a = A[k % A.length], d = B[k % B.length]; if (!a || !d) return 'no units';
  for (const [u, x] of [[a, h], [d, n]]) { const o = unitAt(x); if (o && o !== u) { removeUnit(o); o.hp = 0; } placeUnit(u, x); u.vx = x.x; u.vz = x.z; u.hy = x.y; u.hp = u.maxhp; u.mor = u.morMax; u.routed = false; for (const f of u.figs) { f.x = u.vx + f.ox; f.z = u.vz + f.oz; } }
  a.facing = dirTo(h, n); a.vrot = DIRANG[a.facing]; d.facing = dirTo(n, h); d.vrot = DIRANG[d.facing];
  window.__A = a; window.__D = d; hideForecast(); deselect(); GS.cineMode = 'full'; GS.busy = false; focusOn(h.x, h.z);
  return kind + ' ' + a.name + ' (' + a.cls + ') on ' + d.name + ' (' + d.cls + ') at ' + h.t + '/' + n.t; })'''
CHECK = '''(()=>{ const c = camera.position, g = GY(c.x, c.z), a = window.__A, d = window.__D, v = new THREE.Vector3(); occEnsure(a, d);
  let near = ''; for (let i = 0; i < OCC.n; i++) if (Math.hypot(c.x - OCC.X[i], c.z - OCC.Z[i]) < OCC.R[i] + 1 && c.y > OCC.Y0[i] - 1 && c.y < OCC.Y1[i] + 1) near = 'scenery ' + i;
  const B = OCC.box; for (let i = 0; i < B.length; i += 6) if (c.x > B[i] - 1 && c.x < B[i + 1] + 1 && c.y > B[i + 2] - 1 && c.y < B[i + 3] + 1 && c.z > B[i + 4] - 1 && c.z < B[i + 5] + 1) near = 'building';
  const seen = u => { let t = 0, s = 0; for (const f of u.figs) { if (!f.alive) continue; t++; for (const y of [0.2, 1.8]) { v.set(f.x, u.hy + y, f.z).project(camera); if (Math.abs(v.x) < 1 && Math.abs(v.y) < 1 && v.z < 1) s += 0.5; } } return t ? s / t : 0; };
  const sa = seen(a), sd = seen(d), above = c.y - g;
  const pass = above > 0.9 && !near && sa >= 0.75 && sd >= 0.75;
  return (pass ? 'PASS' : 'FAIL') + ` above ground ${above.toFixed(1)}, ${near || 'clear'}, on screen ${Math.round(sa * 100)}% / ${Math.round(sd * 100)}%, pitch ${CINE.pitch}, dist ${CINE.dist.toFixed(1)}, score ${CINE.score.toFixed(1)}`; })()'''
async def main():
    w, h = int(sys.argv[1]), int(sys.argv[2]); touch = sys.argv[3] == 'touch'; out = pathlib.Path(sys.argv[4]); N = int(sys.argv[5]) if len(sys.argv) > 5 else 2
    out.mkdir(parents=True, exist_ok=True); fails = 0; total = 0
    async with async_playwright() as p:
        b = await p.chromium.launch(**LAUNCH)
        ctx = await b.new_context(viewport={'width': w, 'height': h}, has_touch=touch, is_mobile=touch, device_scale_factor=1)
        pg = await ctx.new_page(); errs = []
        pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto(URL); await pg.wait_for_timeout(4000)
        ev = lambda c: pg.evaluate('__T(' + json.dumps(c) + ')')
        CHK = [open(ROOT / 'checks' / f).read() for f in ('overlap.js', 'hudclash.js', 'fontsize.js')] if os.environ.get('CHECKS') else []
        maps = [('eryx', "store.set('sw-hints', {}); store.set('sw-tut', 1); store.set('sw-wtut2', 1); newCampaign(); CAMP.name = 'Menon'; CAMP.ch = 1; $('title').classList.remove('on'); GS.auto = false; SPEED = 1; QUALITY = window.innerWidth < 700 ? 'high' : 'ultra'; applyQuality(); runChapter(1); 1"),
                ('warsyr', "GS.over = true; startWar('syr', 'm', 'mac'); 1"),
                ('warcar', "GS.over = true; startWar('car', 'l', 'mac'); 1")]
        only = os.environ.get('MAPS')  # e.g. MAPS=eryx,warsyr
        for name, start in maps:
            if only and name not in only.split(','): continue
            await ev(start); await pg.wait_for_timeout(2500); await ev(READY)
            n = await ev(SPOTS.replace('__N', str(N)))
            for k in range(n):
                await ev(READY); desc = await ev(STAGE + '(' + str(k) + ')')
                await pg.wait_for_timeout(1500) # let the soldiers settle into their new places
                await ev("doAttack(window.__A, window.__D); 1")
                for i in range(60):
                    if await ev("!!(CAM.cine && CAM.cine.k >= 1 && CAM.cine.dir > 0)"): break
                    await pg.wait_for_timeout(50)
                await ev("if (!BK.on) barkSay(window.__A, 'first'); clearTimeout(BK.timer); 1") # the caption stays up for the picture
                await pg.wait_for_timeout(250)
                r = await ev(CHECK); total += 1
                if not r.startswith('PASS'): fails += 1
                fn = f'{name}-{k:02d}.png'; await pg.screenshot(path=str(out / fn))
                if CHK:
                    res = [str(await ev(x)) for x in CHK]
                    r += ' || ' + ' || '.join(x.replace(chr(10), ' / ')[:300] for x in res)
                    if res[0] != 'clean' or not res[1].startswith('clear') or res[2].startswith('SMALL'): fails += 1
                print(f'{fn} {desc} :: {r}', flush=True)
                for i in range(100):
                    if await ev("!GS.busy && !CAM.cine"): break
                    await pg.wait_for_timeout(100)
        await b.close()
    for e in errs[:5]: print('[pageerror]', e)
    print(('PASS' if not fails and not errs else 'FAIL') + f' {total - fails}/{total} scenes clear and framed')
asyncio.run(main())
