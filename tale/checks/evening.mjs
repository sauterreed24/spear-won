// Whole evenings without the screen: who gets how far, and which lies and gifts are out of line.
// node tale/checks/evening.mjs [bot] [policy] [evenings]
import { Battle } from '../js/sim.js'; import * as D from '../js/data.js'; import { bots } from './bots.mjs';
const pick = a => a[Math.random() * a.length | 0];
export function battle(ch, bot, told, gifts, st, policy, asks = true) {
  const C = D.CHAPTERS[ch], b = new Battle({ seed: Math.random() * 1e9 | 0, theirs: C.theirs }), m = { lag: .3 }; if (C.sea) b.sea = C.sea; for (const g of gifts) D.GIFTS[g].go(b); for (const l of [...C.base, ...told]) D.LIES[l].go(b); b.drawUp();
  const Q = asks ? D.ASKS.filter(q => (q.from || 0) <= ch && !(q.not || []).some(x => C.base.includes(x)) && !(q.id === 'sling' && C.base.includes('sling'))).sort(() => Math.random() - .5).slice(0, C.asks) : []; let n = 0; const used = new Set(), when = [6, 15, 25];
  while (!b.over && b.t < 200) {
    if (Q.length && b.t > when[C.asks - Q.length]) { const q = Q.shift(), a = policy === 'brave' ? q.a[0] : policy === 'truth' ? q.a[q.a.length - 1] : pick(q.a); st.wine = Math.min(12, st.wine + a[2]); st.poured += a[2]; if (a[1]) { told.push(a[1]); D.LIES[a[1]].go(b); } }
    if (C.eclipse) b.dread = b.t > 13 && b.t < 21 ? .2 : 0;
    if (st.wine >= 2 && (b.gap(0) > .1 || st.wine > 9) && b.t > (b.dr || 0)) { const L = Object.keys(D.TURNS).filter(k => !used.has(k) && D.TURNS[k].ok(b)).sort(() => Math.random() - .5).slice(0, 3).filter(k => D.TURNS[k].w <= st.wine); if (L.length) { const k = L[0]; used.add(k); st.wine -= D.TURNS[k].w; D.TURNS[k].go(b); b.dr = b.t + 3; } }
    if (n++ % 3 === 0) bots[bot](b, m); if (b.cap.down > 0) b.cap.down -= 1 / 30; b.step(1 / 30); b.events.length = 0;
  } return b;
}
const [, me, bot = 'reader', policy = 'brave', N = 40] = process.argv;
if (me.endsWith('evening.mjs')) {
  const reach = Array(8).fill(0), lose = Array(7).fill(0), play = Array(7).fill(0); let sec = 0, poured = 0; for (let e = 0; e < N; e++) { const st = { wine: policy === 'regulars' ? 6 : 3, poured: 0 }, gifts = policy === 'regulars' ? [pick(Object.keys(D.GIFTS))] : []; let staples = 0, ch = 0; for (; ch < 7;) { const told = policy === 'regulars' ? D.ASKS.filter(q => (q.from || 0) <= ch && !(q.not || []).some(x => D.CHAPTERS[ch].base.includes(x))).sort(() => Math.random() - .5).slice(0, ch < 2 ? 1 : 2).map(q => q.a[0][1]) : []; let b; while (true) { b = battle(ch, bot, told, gifts, st, policy, told.length < 1 || policy === 'regulars' && !b); sec += b.t; play[ch]++; if (b.over && b.over.win === 0) break; lose[ch]++; if (++staples > 3) break; st.wine = Math.min(12, st.wine + 2); st.poured += 2; } if (staples > 3) break; st.wine = Math.min(12, st.wine + 2); st.poured += 2; ch++; const g = pick(Object.keys(D.GIFTS).filter(x => !gifts.includes(x))); if (g) gifts.push(g); if (g === 'jar') st.wine = Math.min(12, st.wine + 4); } reach[ch]++; poured += st.poured; }
  console.log(bot, policy, '| finished', (reach[7] / N * 100).toFixed(0) + '%', '| stopped at', reach.slice(0, 7).join(' '), '| lost%', lose.map((l, i) => play[i] ? Math.round(l / play[i] * 100) : '-').join(' '), '| fighting min', (sec / N / 60).toFixed(1), '| poured', (poured / N).toFixed(0));
}
