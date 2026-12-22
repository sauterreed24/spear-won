import asyncio, sys, json, os, pathlib
# Runs JavaScript inside dist/classic/test.html in a headless browser and prints the result.
# usage: python3 tools/run.py "<js expression>"   or   python3 tools/run.py @checks/fuzz.js
from playwright.async_api import async_playwright
ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = (ROOT / 'dist' / 'classic' / 'test.html').as_uri()
CHROME = os.environ.get('CHROME')  # optional path to a Chrome binary; otherwise Playwright's own Chromium
LAUNCH = dict(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'], **({'executable_path': CHROME} if CHROME else {}))
async def main():
    code = sys.argv[1]
    if code.startswith('@'): code = open(code[1:]).read()
    async with async_playwright() as p:
        b = await p.chromium.launch(**LAUNCH)
        pg = await b.new_page(viewport={'width': 640, 'height': 400})
        logs = []
        pg.on('pageerror', lambda e: logs.append(f'[pageerror] {e}'))
        pg.on('console', lambda m: logs.append(f'[{m.type}] {m.text}') if m.type == 'error' else None)
        await pg.goto(URL); await pg.wait_for_timeout(3000)
        r = await pg.evaluate('__T(' + json.dumps(code) + ')')
        print(r if isinstance(r, str) else json.dumps(r, indent=1)[:8000])
        for l in logs[:30]: print(l[:600])
        await b.close()
asyncio.run(main())
