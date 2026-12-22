// Four ways to play, many fights. Finds broken or runaway fights, says nothing about fun.
import { Battle, ROWS } from '../js/sim.js';
export const bots = {
  idle: () => { },
  mash: (b, m) => { m.k = (m.k || 0) + 1; if (m.k % 8 === 0) b.held ? b.let() : b.hold(Math.random() * ROWS); },
  middle: b => { b.hold(ROWS / 2); },
  pulse: b => { if (b.spent || b.wind < .15) b.let(); else if (b.wind > .85 || b.held) b.hold(ROWS / 2); },
  // Reads the field: meets shoves, then leans on the spot where they are weakest.
  reader: (b, m) => { m.d = (m.d || 0) - 1; const c = b.cap; if (b.raid && b.raid.off === null && b.raid.t < .8) { b.hold(b.raid.end ? ROWS - 2 : 1); return; } if (c.state === 'gather') { if (b.held) b.let(); return; } if (c.state === 'shove' && !c.met) { if (c.t < 2.4 - (m.lag ?? .22)) b.hold(c.row); return; } if (b.wind < .12) { b.let(); return; } if (!b.held && b.wind < .5) return; if (m.d < 0) { m.d = 14; let w = -9; for (let i = 1; i < ROWS - 1; i++) { if (b.broke[1][i]) continue; const v = b.fear[1][i] * 3 + (b.broke[1][i - 1] + b.broke[1][i + 1]) * 2 - b.file[1][i].length * .5; if (v > w) { w = v; m.row = i; } } } b.hold(m.row); }
};
export function run(bot, opt, setup) { const b = new Battle(opt), m = {}; if (setup) setup(b); let n = 0; while (!b.over && b.t < 180) { if (n++ % 3 === 0) bots[bot](b, m); b.step(1 / 30); b.events.length = 0; } return { win: b.over ? b.over.win === 0 : null, t: b.t, lost: b.fallen[0], b }; }
if (process.argv[1].endsWith('bots.mjs')) {
  const N = 60;
  for (const th of (process.argv[2] || '.95,1.05,1.15').split(',').map(Number)) for (const k in bots) { let w = 0, st = 0, t = 0, l = 0; for (let i = 0; i < N; i++) { const r = run(k, { seed: 100 + i * 77, theirs: th }); w += r.win === true; st += r.win === null; t += r.t; l += r.lost; } console.log(th, k.padEnd(7), 'win', (w / N * 100).toFixed(0).padStart(3) + '%', 'stall', st, 'sec', (t / N).toFixed(0), 'lost', (l / N).toFixed(0)); }
}
