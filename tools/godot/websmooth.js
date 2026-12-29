// Is a build smooth? Plays a battle in a real browser with a real pointer and keys, and times every picture of it.
//   node tools/godot/websmooth.js <out-dir> <build folder> [<build folder> ...]
// Each folder is a web export (tools/godot/export.sh web). The builds take turns, so a slow spell of the machine falls on
// all of them. Settings, from the environment:
//   RUNS=3          how often each build is played
//   SIZE=400x240    the page. Small, because where there is no graphics chip the drawing would bury everything else
//   PLAY=battle     battle: the first battle from the title, four turns of it. Or a file with a battle to carry on
//                   ({save, order: {u, t}}, made by websmooth_saves.gd): the one blow named in it is struck, and what it
//                   brings about is watched. Or a file with a campaign at its camp: the next battle in it is played
//                   war: a new War for Sicily from the title, with the landing where a build has one (SIZE=1366x768,
//                   or its Begin button is below the page). Or a file with a war in
//                   progress ({battle}, as in game/tests/fixtures/war-r20-*.json): it is carried on. An old one opens in every
//                   build, so there they all have the same towns and companies to begin with
//   DRAW=1          let the browser draw. It is left out as a rule: without a graphics chip it takes the processor a second
//                   a picture, and what is wanted here is the game's own work
//   TURNS=4         how many turns are played
//   SHOTS=1         keep a picture from every stretch, to see that it did what it says (with DRAW)
//   SAY=1           say what is being done as it is done
//   LOG=1           keep what the game prints, for a build that has been made to say more
//   FIRST=1         only the first visit: what is fetched before the menu shows, as sent, and how long that takes on a
//                   50 Mbit line. The build is served as it is, with nothing put into it
// A picture's time is the whole of the game's work in one requestAnimationFrame: its own thinking and its calls to the
// graphics driver, which are also counted by themselves. What the graphics card does with them comes later and isn't in it.
// The game is played by where things are on the screen, which websmooth_probe.gd tells. It is laid beside the
// game's pack as the page starts, and the folder on the disk isn't touched.
const { chromium } = require(process.env.PLAYWRIGHT || 'playwright');
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib');
const out = process.argv[2], builds = process.argv.slice(3).map(d => path.resolve(d));
const RUNS = +(process.env.RUNS || 3), TURNS = +(process.env.TURNS || 4), PLAY = process.env.PLAY || 'battle', FIRST = !!process.env.FIRST;
const [W, H] = (process.env.SIZE || '400x240').split('x').map(Number);
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.webp': 'image/webp', '.ogg': 'audio/ogg' };
const NEWWAR = PLAY === 'war';
const save = PLAY === 'battle' || NEWWAR ? null : JSON.parse(fs.readFileSync(PLAY, 'utf8'));
const OLDWAR = !!save && !!save.battle, WAR = NEWWAR || OLDWAR;
fs.mkdirSync(out, { recursive: true });

// The engine reads settings laid beside its pack over its own, and that is how the probe gets in
const START = "engine.copyToFS('/boot.pck', b);";
const PROBE = Object.entries({ '/websmooth_probe.gd': fs.readFileSync(path.join(__dirname, 'websmooth_probe.gd'), 'utf8'), '/override.cfg': '[autoload]\n\nWebSmoothProbe="*/websmooth_probe.gd"\n' })
  .map(([k, v]) => `engine.copyToFS('${k}', new TextEncoder().encode(${JSON.stringify(v).replace(/</g, '\\u003c')}));`).join(' ');

const zipped = {};
function serve(root, sent) {
  const srv = http.createServer((q, r) => {
    const f = path.join(root, path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/^\/$/, '/index.html')), e = path.extname(f);
    if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
    const h = { 'Content-Type': types[e] || 'application/octet-stream', 'Cache-Control': 'max-age=600' };      // as GitHub Pages does: what the page has had once isn't sent again
    let b = fs.readFileSync(f);
    if (!FIRST && e === '.html') {
      const page = b.toString();
      if (!page.includes(START)) throw new Error('the page starts the game some other way now');
      b = Buffer.from(page.replace(START, () => START + ' ' + PROBE));
    }
    if (['.html', '.js', '.wasm'].includes(e)) { b = f.endsWith('.html') ? zlib.gzipSync(b) : zipped[f] = zipped[f] || zlib.gzipSync(b, { level: 6 }); h['Content-Encoding'] = 'gzip'; }      // as GitHub Pages does
    h['Content-Length'] = b.length;
    sent.push([path.basename(f), b.length]);
    r.writeHead(200, h); r.end(b);
  });
  return new Promise(ok => srv.listen(0, () => ok(srv)));
}

// in the page: a clock round every picture, and one round every call to the graphics driver
function clocks([nodraw, saves]) {
  window.SAVES = saves; window.PICS = []; window.LONG = []; window.NEW = []; window.PACE = []; window.STRETCH = 'menu';
  // the same small sum twice a second, to know how fast the machine itself was going just then
  setInterval(() => { const a = performance.now(); let x = 1; for (let i = 0; i < 400000; i++) x = Math.imul(x + i, 31); window.SUM = x; PACE.push([a, performance.now() - a]); }, 500);
  let gl = 0, links = 0;
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = f => raf(t => { gl = 0; links = 0; const a = performance.now(), s = window.STRETCH; f(t); const d = performance.now() - a; if (d > .2) PICS.push([a, d, gl, links, s]); });
  new PerformanceObserver(l => { for (const e of l.getEntries()) LONG.push([e.startTime, e.duration, window.STRETCH]); }).observe({ type: 'longtask', buffered: true });
  const G = WebGL2RenderingContext.prototype;
  for (const k of Object.getOwnPropertyNames(G)) {
    const d = Object.getOwnPropertyDescriptor(G, k);
    if (typeof d.value !== 'function' || k === 'constructor') continue;
    const was = d.value, mute = nodraw && /^draw(Elements|Arrays|RangeElements)/.test(k), link = k === 'linkProgram';
    if (k === 'shaderSource') { G[k] = function (x, t) { x.names = t.match(/\bm_\w+/g) || []; x.defs = t.match(/^#define (?!M_|SHADER)\w+$/gm) || []; return was.call(this, x, t); }; continue; }
    if (k === 'attachShader') { G[k] = function (g, x) { (g.of = g.of || []).push(x); return was.call(this, g, x); }; continue; }
    G[k] = mute ? function () {} : function (...a) { const t = performance.now(); if (link) { links++; NEW.push([window.STRETCH, [...new Set((a[0].of || []).flatMap(x => x.names.concat(x.defs)))].join(' ')]); } try { return was.apply(this, a); } finally { gl += performance.now() - t; } };
  }
}

async function play(root, name, n) {
  const sent = [], srv = await serve(root, sent), errs = [], notes = [], said = [];
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: W, height: H } });
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); else if (process.env.LOG) said.push(m.text()); });
  p.on('pageerror', e => errs.push(String(e)));
  const t0 = Date.now(), res = { build: name, run: n };
  if (FIRST) {
    const cdp = await p.context().newCDPSession(p);
    await cdp.send('Network.enable');
    await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 20, downloadThroughput: 50e6 / 8, uploadThroughput: 10e6 / 8 });
  } else {
    const saves = !save ? {} : OLDWAR ? { 'war-in-progress.json': JSON.stringify(save) } : save.save ? { 'battle-in-progress.json': JSON.stringify(save.save) } : { 'spearwon-tactics-v1.json': JSON.stringify(save) };
    await p.addInitScript(clocks, [!process.env.DRAW, saves]);
  }
  try {
    await p.goto(`http://localhost:${srv.address().port}/`);
    await p.waitForFunction(() => window.SW && SW.shown, null, { timeout: 120000, polling: 20 });
    res.menu = (Date.now() - t0) / 1000;
    if (FIRST) {
      const fetched = sent.filter(x => x[0] !== 'art.pck');          // it is on its way by now, behind the menu
      res.first = fetched.reduce((s, x) => s + x[1], 0); res.files = fetched;
    } else {
      await p.waitForFunction(() => SW.art === null || SW.art.ready, null, { timeout: 180000 });
      await p.waitForTimeout(1500);
      await battle(p, name + '-' + n, notes);
    }
  } catch (e) { res.broke = String(e).split('\n')[0]; await p.screenshot({ path: `${out}/${name}-${n}-stopped.png` }).catch(() => {}); }
  if (!FIRST) Object.assign(res, await p.evaluate(() => ({ pics: PICS, long: LONG, pace: PACE, shaders: NEW.filter(x => x[0] !== 'menu') })).catch(() => ({})));
  res.errs = errs; res.said = said; res.notes = notes; res.took = (Date.now() - t0) / 1000;
  await b.close(); srv.close();
  fs.writeFileSync(`${out}/${name}-${n}.json`, JSON.stringify(res));
  console.log(name, 'run', n, res.took.toFixed(0) + ' s', res.broke || '', errs.length ? 'errors: ' + errs.slice(0, 3).join(' | ') : '', notes.join(', '));
  return res;
}

async function battle(p, tag, notes) {
  const look = async () => JSON.parse(await p.evaluate(() => { PROBE_CALL(); return PROBE; }));
  const nap = ms => p.waitForTimeout(ms);
  const shots = {}, began = Date.now();
  const stretch = async s => { if (process.env.SAY) console.log(tag, ((Date.now() - began) / 1000).toFixed(0) + ' s', s); await p.evaluate(x => { window.STRETCH = x; }, s); };
  const snap = async s => { if (process.env.SHOTS && !shots[s]) { shots[s] = 1; await p.screenshot({ path: `${out}/${tag}-${s.replace(/ /g, '-')}.png` }).catch(() => {}); } };
  const click = async at => { await p.mouse.move(at[0], at[1], { steps: 3 }); await nap(120); await p.mouse.down(); await nap(60); await p.mouse.up(); await nap(120); };
  const button = async (s, ...words) => { const x = s.buttons.find(k => words.some(w => k[0].startsWith(w))); if (x) await click(x[1]); return !!x; };
  // the button in the corner, until it has done something
  const corner = async () => {
    for (let i = 0; i < 4; i++) {
      const a = await look(); await click(a.end); await nap(300);
      const z = await look();
      if (z.drawing !== a.drawing || z.throwing !== a.throwing || z.busy || z.turn !== a.turn) return;
    }
  };
  // until the field is the player's: what is said is clicked past, and a choice is answered with its first answer
  const free = async (most = 150) => {
    for (const end = Date.now() + most * 1000; Date.now() < end; await nap(120)) {
      const s = await look();
      if (!s.battle) continue;
      if (s.talk) { await p.keyboard.press('Space'); continue; }
      if (s.cards) { await snap('cards'); await p.keyboard.press('3'); await nap(500); continue; }
      if (s.buttons.some(x => /^Show prompts/.test(x[0])) ? await button(s, 'Back') : await button(s, 'Back to the battle')) { await nap(400); continue; }      // a key too many opens the menu, and the manual is in it
      if (s.modal && WAR && s.buttons.length) { await snap('a choice'); await click(s.buttons[s.buttons.length - 1][1]); await nap(400); continue; }      // what is asked is laid over everything, so its last answer is the last button
      if (s.modal) { await p.keyboard.press('Tab'); await p.keyboard.press('Enter'); await nap(400); continue; }
      if (s.done) return s;
      if (WAR && s.phase === 'player' && !s.busy && await button(s, 'Got it')) { await nap(400); continue; }      // a lesson lies over the field
      if (!s.busy && (s.phase === 'player' || s.drawing || s.throwing)) return s;
    }
    const z = await look();
    throw new Error('the battle never came back to the player. ' + JSON.stringify({ ...z, ours: 0, foes: 0, hexes: 0 }));
  };
  // from the title into the battle
  let s;
  if (WAR) await into_war(); else await p.keyboard.press('Enter');
  await nap(700);
  await stretch('loading');
  if (!save && !WAR) await p.keyboard.press('Enter');
  for (const end = Date.now() + 240000; ; await nap(300)) {
    s = await look();
    if (s.landing) { await land(); continue; }
    if (Date.now() > end) throw new Error('no battle came. ' + JSON.stringify(s.buttons));
    if (s.battle && (s.talk || s.drawing || s.phase === 'player' && !s.busy)) break;
    if (await button(s, 'Back to the battle') || s.battle) continue;          // a key too many opens the menu
    // past the film or the letter, the road map, the talk in camp and the camp
    if (await button(s, 'March', 'To the beach')) await nap(1500);
    else if (s.buttons.some(x => /Skip/.test(x[0]))) await p.keyboard.press('Escape');
    else if (save && !save.save && !s.buttons.length) { await p.keyboard.press('1'); await p.keyboard.press('Space'); }      // a road to pick, or a page to turn
    else if (s.buttons.length === 1) await click(s.buttons[0][1]);
    await nap(500);
  }
  if (save && save.save) return one_order();
  await stretch(OLDWAR ? 'carried on' : 'talk and first view'); await snap('talk');
  s = await free();
  if (s.drawing) { await nap(1500); await snap('line up'); await corner(); s = await free(); }
  if (s.throwing) {
    await stretch('the throw');
    await nap(1000); await snap('the throw');
    for (let i = 0; i < 6; i++) { await p.mouse.move(W * (.3 + .07 * i), H * (.5 - .03 * i), { steps: 2 }); await nap(120); }
    await p.keyboard.press('Enter'); await nap(400);
  }
  await stretch('turn 1 opens');
  s = await free(); await nap(1200); await snap('turn 1');
  await stretch('first close zoom');
  await p.mouse.move(W * .5, H * .5);
  for (let i = 0; i < 9; i++) { await p.mouse.wheel(0, -120); await nap(110); }
  await nap(1500); await snap('first close zoom');
  for (let i = 0; i < 9; i++) { await p.mouse.wheel(0, 120); await nap(110); }
  await nap(1200);
  if (WAR) { await free(); await about(); }
  let looked = false, blows = 0;
  for (let turn = 0; turn < TURNS; turn++) {
    s = await free();
    if (s.done || s.running) break;
    if (!looked && s.general && !OLDWAR) {          // the builds before R21 have no such thing in War
      looked = true;
      let g = s.foes.find(x => x.id === s.general);
      await stretch('over his shoulder');
      if (!g.hit) { await p.mouse.move(W * .5, H * .4); for (let i = 0; i < 4; i++) { await p.mouse.wheel(0, 120); await nap(110); } await nap(700); s = await look(); g = s.foes.find(x => x.id === s.general); }
      if (g.hit) {
        await click(g.at); await nap(900); await snap('over his shoulder');
        for (let i = 0; i < 60 && (s = await look(), s.looking || s.busy); i++) await nap(100);
        await stretch('the tablet'); await nap(1000); s = await look(); await snap('the tablet');
        for (const l of s.leaves || []) { await p.mouse.move(l[0], l[1], { steps: 2 }); await nap(150); }
        if (s.leaves && s.leaves.length) await click(s.leaves[0]);
        await nap(1500); s = await free();
      }
      notes.push('looked ' + g.hit);
    }
    // everybody who can be picked: the pointer goes over the ground he could reach, then he strikes or marches
    const tried = new Set();
    for (;;) {
      s = await free();
      if (s.done || s.running) break;
      const u = s.ours.filter(x => x.can && !tried.has(x.id)).sort((a, b) => a.lead - b.lead)[0];
      if (!u || tried.size > 7) break;
      tried.add(u.id);
      await stretch('choosing a company');
      if (s.sel) { await p.keyboard.press('Escape'); await nap(150); }
      if (u.at && u.hit) await click(u.at);
      s = await look();
      for (let i = 0; i < 9 && s.sel !== u.id; i++) { await p.keyboard.press('Tab'); await nap(250); s = await look(); }
      if (s.sel !== u.id) continue;
      await nap(700); s = await look(); await snap('choosing a company');
      for (const h of s.hexes.filter((_, i) => i % Math.ceil(s.hexes.length / 5) === 0)) { await p.mouse.move(h[2][0], h[2][1], { steps: 2 }); await nap(110); }
      const foe = s.foes.filter(x => x.strike && x.hit).sort((a, b) => a.hp - b.hp)[0];
      if (foe && !u.lead) {
        await stretch('weighing a blow');
        await click(foe.at); await nap(700); s = await look();
        if (s.fc) {
          await snap('weighing a blow'); await stretch(blows++ ? 'a blow' : 'first blow');
          await p.keyboard.press('Enter'); await nap(700); await snap('a blow'); s = await free(); await nap(400); continue;
        }
        await p.keyboard.press('Escape'); await nap(200); s = await look();
      }
      if (u.lead) { await p.keyboard.press('Escape'); await nap(200); continue; }
      let gone = false;
      for (const h of s.hexes.slice(0, 5)) {
        await stretch('a march');
        await p.mouse.move(h[2][0], h[2][1]); await nap(100); s = await look();
        if (s.over) continue;                                  // a panel lies over it
        await click(h[2]); await nap(300); await snap('a march'); s = await free(); gone = true; break;
      }
      if (gone && s.sel) { await p.keyboard.press('x'); await nap(300); }
    }
    s = await free();
    if (s.done || s.running) break;
    if (s.sel) { await p.keyboard.press('Escape'); await nap(200); }
    await stretch('the enemy turn');
    // how long the button goes on saying End turn after it has been pressed, and how long before the enemy moves
    const pressed = Date.now(), wait = { heard: 0, moves: 0 };
    const both = (async () => {
      const first = (await look()).says;
      for (const end = Date.now() + 90000; Date.now() < end; await nap(30)) {
        const z = await look();
        if (!wait.heard && z.says !== first) wait.heard = Date.now() - pressed;
        if (/^Hurry/.test(z.says)) { wait.moves = Date.now() - pressed; return; }
        // his turn can be over before anybody has seen the button say Hurry, and then he has moved
        if (z.turn !== s.turn) { wait.moves = Date.now() - pressed; return; }
        if (z.done) return;
      }
    })();
    await corner(); await snap('the enemy turn'); await both;
    notes.push(`turn ${s.turn}: heard ${wait.heard} ms, moves ${wait.moves} ms`);
    s = await free(); await nap(300);
  }
  notes.push('turn ' + s.turn, blows + ' blows');
  await stretch('end');

  // the title's own buttons, by their words
  async function into_war() {
    const press = async word => {
      for (let i = 0; i < 40; i++) { const x = (await look()).buttons.find(k => k[0].startsWith(word)); if (x) return click(x[1]); await nap(300); }
      throw new Error('no button that says ' + word + '. ' + JSON.stringify((await look()).buttons));
    };
    await press('War for Sicily'); await nap(900);
    if (OLDWAR) return press('Continue the war');
    await stretch('the page of choices'); await nap(1500); await snap('the page of choices');
    await press('Begin');
  }
  // the king's ship, the shores and the way in. The first shore that can be chosen is
  async function land() {
    await stretch('the landing'); await nap(500);
    if (s.shores.length) { await snap('the shores'); const at = s.shores[0]; await p.mouse.move(at[0], at[1], { steps: 3 }); await nap(900); await click(at); await nap(1500); await snap('the way in'); }
    else await nap(400);
  }
  // over the fight and back with the keys, near and far, and into a town's page
  async function about() {
    await stretch('panning over it');
    await p.mouse.move(W * .5, H * .5);
    for (const far of [0, 1]) {
      for (const k of ['a', 'w', 'd', 'd', 's', 'a']) { await p.keyboard.down(k); await nap(900); await p.keyboard.up(k); await nap(60); }
      if (!far) for (let i = 0; i < 5; i++) { await p.mouse.wheel(0, -120); await nap(110); }
    }
    await snap('panning over it');
    for (let i = 0; i < 5; i++) { await p.mouse.wheel(0, 120); await nap(110); }
    await nap(700);
    s = await look();
    let at = null;
    for (const t of s.towns) { await p.mouse.move(t[0], t[1], { steps: 3 }); await nap(200); if (!(await look()).over) { at = t; break; } }
    if (at) {
      await stretch('a town\'s page');
      await click(at); await nap(1200); await snap('a towns page');
      s = await look(); if (!await button(s, 'Close')) notes.push('no town page');
      await nap(500);
    } else notes.push('no town in sight');
  }

  // a battle carried on, for the sake of one blow
  async function one_order() {
    await stretch('carried on'); s = await free(); await nap(2500);
    const { u, t } = save.order, me = () => s.ours.find(x => x.id === u), him = () => s.foes.find(x => x.id === t);
    s = await look();
    if (me().at && me().hit) { await click(me().at); await nap(300); s = await look(); }
    for (let i = 0; i < 9 && s.sel !== u; i++) { await p.keyboard.press('Tab'); await nap(300); s = await look(); }
    await nap(900); s = await look();
    if (s.sel !== u) throw new Error('the company could not be picked');
    for (let i = 0; i < 12; i++) {
      s = await look();
      const at = him().at;
      if (at && him().hit) { await click(at); await nap(600); s = await look(); if (s.fc) break; }
      await p.mouse.move(W * .55, H * .45); await p.mouse.wheel(0, i % 4 < 2 ? 120 : -120); await nap(400);
    }
    if (!s.fc) throw new Error('the blow could not be weighed');
    await nap(1200); await snap('before'); await stretch(process.env.CALLED || 'after the blow');
    await p.keyboard.press('Enter');
    for (let i = 0; i < 5; i++) { await nap(1600); if (process.env.SHOTS) await p.screenshot({ path: `${out}/${tag}-after-${i}.png` }); }
    s = await free(); await nap(1500);
    notes.push(s.done ? 'the battle is over' : s.running ? 'they are running' : 'the battle goes on');
    await stretch('end');
  }
}

const rank = (a, q) => { const s = [...a].sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.ceil(q * s.length) - 1)]; };
const mid = a => rank(a, .5);
(async () => {
  const all = [];
  // a different one goes first each time, or whichever comes last always gets the machine at its warmest
  for (let n = 1; n <= RUNS; n++) for (const i of builds.keys()) { const d = builds[(i + n - 1) % builds.length]; all.push(await play(d, path.basename(d), n)); }
  const names = builds.map(d => path.basename(d)), of = x => all.filter(r => r.build === x);
  if (FIRST) {
    for (const x of names) console.log(x, 'first download', (of(x)[0].first / 1e6).toFixed(2), 'MB, menu after', of(x).map(r => r.menu.toFixed(1)).join(' '), 's', of(x)[0].files.map(f => f[0] + ' ' + (f[1] / 1e6).toFixed(2)).join(', '));
    return;
  }
  // a shared machine changes speed by up to half in the middle of a run. `even` is every picture as it would have been at the
  // best speed seen, by the sum that was done beside it
  const best = rank(all.flatMap(r => (r.pace || []).slice(20).map(q => q[1])), .1);
  for (const r of all) {
    const c = r.pace || [];
    let i = 0;
    for (const q of r.pics || []) {
      while (i < c.length - 1 && c[i + 1][0] <= q[0]) i++;
      const near = c.slice(Math.max(0, i - 2), i + 3).map(x => x[1]);
      q[5] = near.length ? q[1] * Math.min(1, best / mid(near)) : q[1];
    }
  }
  const stretches = [...new Set(all.flatMap(r => (r.pics || []).map(q => q[4])))].filter(x => !['menu', 'loading', 'end'].includes(x));
  console.log('\nmilliseconds. longest: the longest picture of each run. even: the same at the machine\'s best speed, as is the median. 99%: all but one in a hundred were quicker. own: the longest without the calls to the driver. new: shaders put together during it');
  for (const s of stretches) {
    console.log('\n' + s);
    for (const x of names) {
      const runs = of(x).map(r => (r.pics || []).filter(q => q[4] === s)).filter(r => r.length);
      if (!runs.length) continue;
      const top = runs.map(r => Math.max(...r.map(q => q[1])));
      console.log('  ' + x.padEnd(12), 'longest', String(mid(top).toFixed(0)).padStart(4), ('(' + top.map(t => t.toFixed(0)).join(' ') + ')').padEnd(18), 'even', mid(runs.map(r => Math.max(...r.map(q => q[5])))).toFixed(0).padStart(4), ('(' + runs.map(r => Math.max(...r.map(q => q[5])).toFixed(0)).join(' ') + ')').padEnd(14), '99%', mid(runs.map(r => rank(r.map(q => q[1]), .99))).toFixed(0).padStart(4),
        ' own', mid(runs.map(r => Math.max(...r.map(q => q[1] - q[2])))).toFixed(0).padStart(4), ' median', mid(runs.map(r => mid(r.map(q => q[5])))).toFixed(1).padStart(5), ' pictures', runs.map(r => r.length).join(' '), ' new', runs.map(r => r.reduce((t, q) => t + q[3], 0)).join(' '));
    }
  }
})();
