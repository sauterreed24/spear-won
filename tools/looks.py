import asyncio, sys, json, os, pathlib
# Screenshots for judging the look of the game: every story chapter (its own time of day and weather)
# from the battle camera and up close on Menon's company, plus a War map.
# usage: python3 tools/looks.py W H OUTDIR [chapters, e.g. 0,3,6,w where w is the War map] [quality fast|high|ultra]
#   writes OUTDIR/ch<k>-map.png, ch<k>-near.png, war-map.png, war-near.png
from playwright.async_api import async_playwright
ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = (ROOT / 'dist' / 'classic' / 'test.html').as_uri()
CHROME = os.environ.get('CHROME')
LAUNCH = dict(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'], **({'executable_path': CHROME} if CHROME else {}))
SL = 'const sl = ms => new Promise(r => setTimeout(r, ms));'
READY = SL + '''(async()=>{ const t0 = performance.now(); const ready = () => GS.phase === 'player' && !GS.busy && $('modal').style.display !== 'flex' && $('dlg').style.display !== 'flex';
  while (!ready() && performance.now() - t0 < 120000) { await sl(150);
    if ($('modal').style.display === 'flex') { ($('modalIn').querySelector('.mbtn.gold') || $('modalIn').querySelector('.mbtn')).click(); continue; }
    if ($('dlg').style.display === 'flex') { const bt = $('dlg').querySelector('button'); if (bt) bt.click(); else $('dlg').click(); } }
  if (typeof hintClose === 'function') { hintClose(); } if (typeof HINTS !== 'undefined') { HINTS.q = []; HINTS.cur = null; } await sl(600); return GS.phase; })()'''
NEAR = '''(()=>{ const u = GS.units.find(o => o.hero && o.side === 'A') || GS.units.find(o => o.side === 'A'); const h = hexOf(u); focusOn(h.x, h.z); CAM.tdist = 15; CAM.tpitch = 0.55; return u.name; })()'''
async def main():
    w, h = int(sys.argv[1]), int(sys.argv[2]); out = pathlib.Path(sys.argv[3]); out.mkdir(parents=True, exist_ok=True)
    chs = [int(c) for c in sys.argv[4].split(',') if c.isdigit()] if len(sys.argv) > 4 and sys.argv[4] else list(range(7))
    q = sys.argv[5] if len(sys.argv) > 5 else ('high' if w < 700 else 'ultra')
    touch = w < 700
    async with async_playwright() as p:
        b = await p.chromium.launch(**LAUNCH)
        ctx = await b.new_context(viewport={'width': w, 'height': h}, has_touch=touch, is_mobile=touch, device_scale_factor=1)
        pg = await ctx.new_page(); logs = []
        pg.on('pageerror', lambda e: logs.append(f'[pageerror] {e}'))
        await pg.goto(URL); await pg.wait_for_timeout(4000)
        ev = lambda c: pg.evaluate('__T(' + json.dumps(c) + ')')
        SETUP = f"store.set('sw-hints', {{}}); store.set('sw-tut', 1); store.set('sw-wtut2', 1); QUALITY = '{q}'; applyQuality(); 1"
        for k in chs:
            await pg.goto(URL); await pg.wait_for_timeout(3000); await ev(SETUP)
            await ev(f"newCampaign(); CAMP.flags.prologue = 1; for (const c of CHAPTERS) CAMP.flags['int_' + c.id] = 1; CAMP.name = 'Menon'; CAMP.ch = {k}; $('title').classList.remove('on'); GS.auto = false; SPEED = 3; GS.cineMode = 'off'; runChapter({k}); 1")
            logs.append(f'ch{k} ' + str(await ev(READY)))
            await ev("deselect(); 1"); await pg.wait_for_timeout(3500)
            await pg.screenshot(path=str(out / f'ch{k}-map.png'))
            logs.append('near ' + str(await ev(NEAR))); await pg.wait_for_timeout(2500)
            await pg.screenshot(path=str(out / f'ch{k}-near.png'))
        if not (len(sys.argv) > 4 and sys.argv[4] and 'w' not in sys.argv[4]):
            await pg.goto(URL); await pg.wait_for_timeout(3000); await ev(SETUP)
            await ev("startWar('syr', 'm', 'mac'); 1"); await pg.wait_for_timeout(2500)
            logs.append('war ' + str(await ev(READY))); await ev("deselect(); 1"); await pg.wait_for_timeout(1500)
            await pg.screenshot(path=str(out / 'war-map.png'))
            await ev(NEAR); await pg.wait_for_timeout(2500)
            await pg.screenshot(path=str(out / 'war-near.png'))
        for l in logs[:40]: print(l[:400])
        await b.close()
asyncio.run(main())
