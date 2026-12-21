// Loads the web export in a real browser and plays from the title into the first battle.
//   node tools/godot/webcheck.js <out-dir> [seconds-limit]
// Serves dist/new itself, waits on the page (not on fixed sleeps), and exits 1 on any console error.
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../../dist/new'), out = process.argv[2], limit = (+process.argv[3] || 110) * 1000;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const f = path.join(root, path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/^\/$/, '/index.html'));
  if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'Content-Type': types[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
});
(async () => {
  const t0 = Date.now(), errs = [], left = () => limit - (Date.now() - t0);
  const secs = () => ((Date.now() - t0) / 1000).toFixed(0) + 's';
  await new Promise(ok => srv.listen(0, ok));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  p.on('pageerror', e => errs.push(String(e)));
  const shot = async n => { await p.screenshot({ path: `${out}/${n}.png`, timeout: 60000 }); console.log(secs(), n); };
  let ok = true;
  try {
    await p.goto(`http://localhost:${srv.address().port}/`);
    await p.waitForFunction(() => { const s = document.getElementById('status'); return !s || getComputedStyle(s).visibility === 'hidden' || getComputedStyle(s).display === 'none'; }, null, { timeout: left() });
    await p.waitForTimeout(6000); await shot('web-title');
    await p.mouse.click(640, 352); await p.waitForTimeout(9000); await shot('web-letter');
    await p.mouse.click(640, 482); await p.waitForTimeout(14000); await shot('web-battle');
  } catch (e) { ok = false; console.log('stopped at', secs(), String(e).split('\n')[0]); }
  console.log('errors:', errs.length ? errs.slice(0, 10).join('\n') : 'none');
  await b.close(); srv.close(); process.exit(ok && !errs.length ? 0 : 1);
})();
