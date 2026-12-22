// Loads the web export in a real browser and plays from the title into the first battle.
//   node tools/godot/webcheck.js <out-dir> [seconds-limit] ["capture mode ..."]
// With a capture mode ("map byrsa", "draw", "carthage") the page starts in that scene instead, and a picture
// is taken each time the scene says it has one, so screens deep in the campaign get checked in a browser too.
// Serves build/web (or the folder in SITE), waits on the page (not on fixed sleeps), and exits 1 on any console error.
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = process.env.SITE || path.join(__dirname, '../../build/web'), out = process.argv[2], limit = (+process.argv[3] || 110) * 1000, mode = process.argv[4];
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const f = path.join(root, path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/^\/$/, '/index.html'));
  if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  if (mode && f.endsWith('index.html'))
    return r.end(fs.readFileSync(f, 'utf8').replace('"args":[]', '"args":' + JSON.stringify(['--', '--capture', '/tmp', ...mode.split(' ')])));
  fs.createReadStream(f).pipe(r);
});
(async () => {
  let quit = false;
  const t0 = Date.now(), errs = [], left = () => limit - (Date.now() - t0);
  const secs = () => ((Date.now() - t0) / 1000).toFixed(0) + 's';
  await new Promise(ok => srv.listen(0, ok));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { if (m.type() === 'error' && !quit) errs.push(m.text()); });
  // once the scene has quit, the engine's audio is gone and a sound still stopping throws: that's no fault of the game's
  p.on('pageerror', e => { if (!quit) errs.push(String(e)); console.log(secs(), quit ? 'after the scene quit:' : 'page error:', String(e.stack).split('\n').slice(0, 3).join(' ')); });
  const shot = async n => { await p.screenshot({ path: `${out}/${n}.png`, timeout: 60000 }); console.log(secs(), n); };
  let ok = true, saved = 0;
  p.on('console', m => { if (/^saved /.test(m.text())) saved++; if (/^CAPTURE DONE/.test(m.text())) quit = true; });
  try {
    if (mode) {
      await p.goto(`http://localhost:${srv.address().port}/`);
      for (let n = 0; !quit && left() > 0;) {
        if (saved > n) { n = saved; await shot('web-' + mode.split(' ')[0] + '-' + n); }
        await p.waitForTimeout(100);
      }
      if (!quit || !saved) throw new Error('the scene never finished, pictures: ' + saved);
    } else {
    await p.goto(`http://localhost:${srv.address().port}/`);
    await p.waitForFunction(() => { return window.SW && SW.shown; }, null, { timeout: left() });
    await p.waitForTimeout(2500); await shot('web-title');
    await p.keyboard.press('Enter'); await p.waitForTimeout(600); await shot('web-how-hard'); await p.keyboard.press('Enter'); await p.waitForTimeout(3000);   // new campaign, Veteran
    await shot('web-letter');
    await p.mouse.click(640, 482); await p.waitForFunction(() => SW.fields > 0, null, { timeout: left() }); await p.waitForTimeout(4000); await shot('web-battle');
    }
  } catch (e) { ok = false; console.log('stopped at', secs(), String(e).split('\n')[0]); }
  console.log('errors:', errs.length ? errs.slice(0, 10).join('\n') : 'none');
  await b.close(); srv.close(); process.exit(ok && !errs.length ? 0 : 1);
})();
