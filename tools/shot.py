import asyncio, sys, json, os, pathlib
# Screenshots and scripted steps against dist/classic/test.html.
# usage: python3 tools/shot.py W H mouse|touch "js:<code>" "js:@file.js" "wait:ms" "shot:out.png" "click:#selector" "clickjs:<code returning [x,y]>"
from playwright.async_api import async_playwright
ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = (ROOT / 'dist' / 'classic' / 'test.html').as_uri()
CHROME = os.environ.get('CHROME')  # optional path to a Chrome binary; otherwise Playwright's own Chromium
LAUNCH = dict(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'], **({'executable_path': CHROME} if CHROME else {}))
async def main():
    w, h = int(sys.argv[1]), int(sys.argv[2]); touch = sys.argv[3] == 'touch'; steps = sys.argv[4:] if len(sys.argv) > 4 else []
    async with async_playwright() as p:
        b = await p.chromium.launch(**LAUNCH)
        ctx = await b.new_context(viewport={'width': w, 'height': h}, has_touch=touch, is_mobile=touch, device_scale_factor=1)
        pg = await ctx.new_page()
        logs = []
        pg.on('console', lambda m: logs.append(f'[{m.type}] {m.text}'))
        pg.on('pageerror', lambda e: logs.append(f'[pageerror] {e}'))
        await pg.goto(URL)
        await pg.wait_for_timeout(4000)
        for s in steps:
            if s.startswith('js:'):
                code = s[3:]
                if code.startswith('@'): code = open(code[1:]).read()
                r = await pg.evaluate('__T(' + json.dumps(code) + ')'); 
                if r is not None: logs.append('[js] ' + json.dumps(r)[:1500])
            elif s.startswith('wait:'): await pg.wait_for_timeout(int(s[5:]))
            elif s.startswith('shot:'): await pg.screenshot(path=s[5:])
            elif s.startswith('click:'): await pg.click(s[6:])
            elif s.startswith('clickjs:'):
                code = s[8:]
                if code.startswith('@'): code = open(code[1:]).read()
                xy = await pg.evaluate('__T(' + json.dumps(code) + ')')
                logs.append('[clickjs] ' + json.dumps(xy))
                if xy:
                    if touch: await pg.touchscreen.tap(xy[0], xy[1])
                    else: await pg.mouse.click(xy[0], xy[1])
        for l in [l for l in logs if "pageerror" not in l][:60] + [l for l in logs if "pageerror" in l][:2]: print(l)
        await b.close()
asyncio.run(main())
