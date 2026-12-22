// What each lie, drink and gift is worth: win rate of an average player (the pulse bot) in one plain battle.
import { Battle } from '../js/sim.js'; import * as D from '../js/data.js'; import { bots } from './bots.mjs';
const N = 70, run = (f, turn) => { let w = 0; for (let i = 0; i < N; i++) { const b = new Battle({ seed: 50 + i * 991, theirs: 1.16 }), m = { lag: .3 }; if (f) f(b); b.drawUp(); let n = 0, u = 0; while (!b.over && b.t < 150) { if (turn && !u && b.t > 14 && D.TURNS[turn].ok(b)) { u = 1; D.TURNS[turn].go(b); } if (b.cap.down > 0) b.cap.down -= 1 / 30; if (n++ % 3 === 0) bots.pulse(b, m); b.step(1 / 30); b.events.length = 0; } w += b.over && b.over.win === 0; } return Math.round(w / N * 100); };
const base = run(); console.log('nothing', base + '%'); const part = process.argv[2] || 'lies';
if (part === 'lies') for (const k in D.LIES) { const w = Math.max(0, ...D.ASKS.flatMap(q => q.a).filter(a => a[1] === k).map(a => a[2])); console.log(k.padEnd(9), '+' + w, 'wine', String(run(D.LIES[k].go)).padStart(4) + '%'); }
if (part === 'gifts') for (const k in D.GIFTS) console.log(k.padEnd(9), String(run(D.GIFTS[k].go)).padStart(4) + '%');
if (part === 'turns') for (const k in D.TURNS) console.log(k.padEnd(9), D.TURNS[k].w, 'wine', String(run(null, k)).padStart(4) + '%');
