import asyncio, sys, json, os, pathlib
# Screenshots of the screens a player sees most, for before/after comparisons.
# usage: python3 tools/scenes.py W H mouse|touch OUTDIR [prefix]
#   writes OUTDIR/<prefix>dialogue.png, map.png, selected.png, forecast.png, enemy.png, cutaway.png, town.png
#   CHECKS=1 also runs checks/overlap.js and checks/hudclash.js on every screen it shoots
from playwright.async_api import async_playwright
ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = (ROOT / 'dist' / 'classic' / 'test.html').as_uri()
CHROME = os.environ.get('CHROME')
LAUNCH = dict(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'], **({'executable_path': CHROME} if CHROME else {}))
SL = 'const sl = ms => new Promise(r => setTimeout(r, ms));'
# click through talk and screens until the player can give orders
READY = SL + '''(async()=>{ const t0 = performance.now(); const ready = () => GS.phase === 'player' && !GS.busy && $('modal').style.display !== 'flex' && $('dlg').style.display !== 'flex';
  while (!ready() && performance.now() - t0 < 120000) { await sl(150);
    if ($('modal').style.display === 'flex') { ($('modalIn').querySelector('.mbtn.gold') || $('modalIn').querySelector('.mbtn')).click(); continue; }
    if ($('dlg').style.display === 'flex') $('dlg').click(); }
  if (typeof hintClose === 'function') { hintClose(); } if (typeof HINTS !== 'undefined') { HINTS.q = []; HINTS.cur = null; } await sl(600); return GS.phase; })()'''
async def main():
    w, h = int(sys.argv[1]), int(sys.argv[2]); touch = sys.argv[3] == 'touch'; out = pathlib.Path(sys.argv[4]); pre = sys.argv[5] if len(sys.argv) > 5 else ''
    out.mkdir(parents=True, exist_ok=True)
    async with async_playwright() as p:
        b = await p.chromium.launch(**LAUNCH)
        ctx = await b.new_context(viewport={'width': w, 'height': h}, has_touch=touch, is_mobile=touch, device_scale_factor=1)
        pg = await ctx.new_page(); logs = []
        pg.on('pageerror', lambda e: logs.append(f'[pageerror] {e}'))
        await pg.goto(URL); await pg.wait_for_timeout(4000)
        ev = lambda c: pg.evaluate('__T(' + json.dumps(c) + ')')
        CHK = os.environ.get('CHECKS'); OVL = open(ROOT / 'checks' / 'overlap.js').read(); HUD = open(ROOT / 'checks' / 'hudclash.js').read(); FS = open(ROOT / 'checks' / 'fontsize.js').read()
        async def shot(n):
            await pg.screenshot(path=str(out / (pre + n + '.png')))
            if CHK: print(f'{n}: overlap ' + str(await ev(OVL)).replace(chr(10), ' / ')[:600] + ' || hud ' + str(await ev(HUD))[:300] + ' || ' + str(await ev(FS))[:400], flush=True)
        # story: the Halycus, which opens with a scene on the march
        await ev("store.set('sw-hints', {}); store.set('sw-tut', 1); store.set('sw-wtut2', 1); newCampaign(); CAMP.name = 'Menon'; CAMP.ch = 2; CAMP.unlocked.push('companion','prodromoi'); $('title').classList.remove('on'); GS.auto = false; SPEED = 3; GS.cineMode = 'full'; QUALITY = window.innerWidth < 700 ? 'high' : 'ultra'; applyQuality(); runChapter(2); 1")
        for i in range(60):
            if await ev("$('dlg').style.display === 'flex'"): break
            await pg.wait_for_timeout(250)
        await pg.wait_for_timeout(900); await shot('dialogue')
        logs.append('ready ' + str(await ev(READY)))
        await shot('map')
        await ev("deselect(); const u = sideUnits('A').find(x => !x.hero && x.d.ab); selectUnit(u); uiDirty = true; 1"); await pg.wait_for_timeout(700); await shot('selected')
        # put a company beside an enemy and ask for the forecast
        r = await ev('''(()=>{ deselect(); const foes = GS.units.filter(o => alive(o) && o.side === 'B' && !o.boss); const u = sideUnits('A').find(x => !x.hero && x.cls !== 'missile' && x.d.ab);
          for (const d of foes) for (const n of neighbors(hexOf(d))) if (!unitAt(n) && TER[n.t].c < 99) { placeUnit(u, n); u.vx = n.x; u.vz = n.z; u.hy = n.y; for (const f of u.figs) { f.x = u.vx + f.ox; f.z = u.vz + f.oz; } window.__A = u; window.__D = d; focusOn(n.x, n.z); selectUnit(u); onTap(hexOf(d)); return u.name + ' on ' + d.name; } return 'none'; })()''')
        logs.append('forecast ' + str(r)); await pg.wait_for_timeout(900); await shot('forecast')
        r = await ev("(()=>{ hideForecast(); deselect(); GS.cineMode = 'full'; doAttack(window.__A, window.__D); return 'ok'; })()")
        logs.append('cut ' + str(r))
        for i in range(30):
            if await ev("!!(CAM.cine && document.body.classList.contains('cine'))"): break
            await pg.wait_for_timeout(100)
        await pg.wait_for_timeout(1100); await shot('cutaway')
        for i in range(80):
            if await ev("!GS.busy"): break
            await pg.wait_for_timeout(100)
        await ev("hideForecast(); deselect(); endPlayerTurn(); 1")
        for i in range(40):
            if await ev("GS.phase === 'enemy' && GS.busy"): break
            await pg.wait_for_timeout(100)
        await pg.wait_for_timeout(1400); await shot('enemy')
        await ev(READY)
        await pg.wait_for_timeout(5000)
        # War against Syracuse: the town panel
        await ev("GS.over = true; startWar('syr', 'm', 'mac'); 1"); await pg.wait_for_timeout(2500)
        logs.append('war ' + str(await ev(READY)))
        await shot('warmap')
        r = await ev("(()=>{ const t = GS.war.towns.find(t => t.side === 'A'); const h = MAP.hex[t.i] || t; UI.townHex = h; openTown(h); return t.name; })()")
        logs.append('town ' + str(r)); await pg.wait_for_timeout(1200); await shot('town')
        for l in logs[:40]: print(l[:400])
        await b.close()
asyncio.run(main())
