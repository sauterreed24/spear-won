// Loads the web export in a real browser and plays from the title into the first battle.
//   node tools/godot/webcheck.js <out-dir> [seconds-limit] ["capture mode ..."]
// With a capture mode ("map byrsa", "draw", "carthage") the page starts in that scene instead, and a picture
// is taken each time the scene says it has one, so screens deep in the campaign get checked in a browser too.
// WAR=x,y starts a War for Sicily from the title instead, by clicking its button there (at 1280x720), lands and ends TURNS turns (4).
// OLD=1 takes DecompressionStream away before the page loads, so the page has to fetch boot.pck and not boot.small.
// Serves build/web (or the folder in SITE), waits on the page (not on fixed sleeps), and exits 1 on any console error.
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path');
const root = path.resolve(process.env.SITE || path.join(__dirname, '../../build/web')), out = process.argv[2], limit = (+process.argv[3] || 110) * 1000, mode = process.argv[4];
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
  // ears: what the engine sends to the speakers. Its effects have been started and never heard before now, with no error to show for it
  await p.addInitScript(() => {
    window.EARS = { plays: 0, loud: 0, by: {} };
    // a scene that prints "HEAR something" gets how loud it was from there on ("war_ears" does)
    let now = '';
    const log = console.log;
    console.log = (...a) => { const m = /^HEAR (.+)/.exec(String(a[0])); if (m) EARS.by[now = m[1]] = 0; return log(...a); };
    let first = null;
    const connect = AudioNode.prototype.connect, start = AudioBufferSourceNode.prototype.start;
    AudioNode.prototype.connect = function (to, ...a) {
      if (to === this.context.destination) {
        first = first || this.context;            // the engine makes its own before the page makes one for the music
        if (this.context === first) {
          const an = this.context.createAnalyser(), buf = new Float32Array(an.fftSize = 32768);    // the last 0.7 s, as a slow machine only looks now and then
          connect.call(this, an);
          setInterval(() => { an.getFloatTimeDomainData(buf); for (const x of buf) { EARS.loud = Math.max(EARS.loud, Math.abs(x)); if (now) EARS.by[now] = Math.max(EARS.by[now], Math.abs(x)); } }, 40);
        }
      }
      return connect.call(this, to, ...a);
    };
    AudioBufferSourceNode.prototype.start = function (...a) { if (this.context === first) EARS.plays++; return start.apply(this, a); };
  });
  if (process.env.OLD) await p.addInitScript(() => { delete window.DecompressionStream; });
  const fetched = [];
  p.on('request', q => { const m = /boot\.(small|pck)/.exec(q.url()); if (m) fetched.push(m[0]); });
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
    console.log('the menu came from', fetched.join(' and '));
    if (!fetched.length || fetched.some(f => f !== (process.env.OLD ? 'boot.pck' : 'boot.small'))) throw new Error('the page fetched the wrong pack');
    if (process.env.OLD === 'title') { console.log('errors:', errs.length ? errs.join('\n') : 'none'); await b.close(); process.exit(errs.length ? 1 : 0); }
    if (process.env.WAR) {                       // a War instead: past the page of choices, over the water, ashore and into it
      const until = async (f, what, again) => {    // clicks again every so often: a slow machine can lose one
        for (let i = 0; !await p.evaluate(f); i++) { if (left() <= 0) throw new Error(what); if (again && i % 10 === 0) await p.mouse.click(...again, { delay: 300 }); await p.waitForTimeout(3000); }
      };
      await until(() => SW.place === 'choices', 'the page of choices never came', [190, 320]); await p.waitForTimeout(3000); await shot('web-war-choices');
      await p.evaluate(() => { SW.shore = SW.turn = 0; });
      await until(() => SW.shore, 'nobody asked where to land', process.env.WAR.split(',').map(Number)); await p.waitForTimeout(3000); await shot('web-war-shores');
      const shore = (await p.evaluate(() => SW.shore)).map(Math.round);
      await p.mouse.move(...shore); await p.waitForTimeout(2000);
      await until(() => SW.turn, 'the king never got ashore', shore); await p.waitForTimeout(6000); await shot('web-war-turn-1');
      // on through TURNS turns of it: End turn is pressed until the next one comes, and whatever is asked in between is answered
      const turns = +process.env.TURNS || 4, choice = [340, 365, 390, 415, 440, 465, 490].map(y => [640, y]);   // nearer together than a button is tall, or both answers can be missed for ever
      for (let from = 1, i = 0; from < 1 + turns; i++) {
        if (left() <= 0) throw new Error('the war stood still on turn ' + from);
        await p.mouse.click(1193, 677, { delay: 300 }); await p.waitForTimeout(5000);
        if (i === 24) await shot('web-war-waiting-on-turn-' + from);        // it's taking its time: what is on the screen?
        if (i % 2) await p.mouse.click(...choice[(i >> 1) % choice.length], { delay: 300 });
        const now = await p.evaluate(() => SW.turn);
        if (now > from) { from = now; i = 0; console.log(secs(), 'turn', now); await p.waitForTimeout(4000); await shot('web-war-turn-' + now); }
      }
    } else {
    await p.keyboard.press('Enter'); await p.waitForTimeout(600); await shot('web-how-hard'); await p.keyboard.press('Enter'); await p.waitForTimeout(3000);   // new campaign, Veteran
    await shot('web-opening');
    await p.keyboard.press('Escape'); await p.waitForTimeout(1500); await shot('web-letter');     // past the film
    await p.mouse.click(640, 482); await p.waitForFunction(() => SW.fields > 0, null, { timeout: left() }); await p.waitForTimeout(4000); await shot('web-battle');
    }
    }
    const ears = await p.evaluate(() => EARS);
    console.log('effects started:', ears.plays, 'loudest:', ears.loud.toFixed(3));
    for (const k in ears.by) console.log('  heard', k + ':', ears.by[k].toFixed(3));
    for (const k in ears.by) if (ears.by[k] < 0.005) throw new Error(k + ' is played and nothing is heard');
    if (!ears.plays || ears.loud < 0.005) throw new Error('the effects are started but nothing is heard');
  } catch (e) { ok = false; console.log('stopped at', secs(), String(e).split('\n')[0]); await shot('web-stopped').catch(() => {}); }
  console.log('errors:', errs.length ? errs.slice(0, 10).join('\n') : 'none');
  await b.close(); srv.close(); process.exit(ok && !errs.length ? 0 : 1);
})();
