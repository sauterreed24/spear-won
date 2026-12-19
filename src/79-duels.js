// ===== duels worth reading: every general has a habit, you learn it by fighting him, and Momentum buys a sure read =====
// A habit only decides which stance a general takes. How often his tell is honest does not change, so trusting the
// tell is worth exactly what it was before (the bot plays that way, and story balance rests on it); knowing the man
// is worth more. What you have learned is kept under its own key, across campaigns and wars, like the deeds.
const DUELK = 'sw-duels';
const DSTANCE = ['strike', 'feint', 'guard'];
const DBEATS = { strike: 'feint', feint: 'guard', guard: 'strike' }; // each stance beats the one it names
const DBEATER = { feint: 'strike', guard: 'feint', strike: 'guard' }; // the stance that beats the one named
// m: what happened so far in this duel. Each returns the stance the habit calls for, or null when it says nothing.
const HABITS = {
  stubborn: m => (m.last && m.held ? m.last : null), // a move that was not beaten, he makes again
  restless: m => (m.last ? pick(DSTANCE.filter(k => k !== m.last)) : null), // never the same move twice running
  vengeful: m => (m.hurt && m.you ? DBEATER[m.you] : null), // the move that hurt him, he answers next time
  cautious: m => (m.round === 0 || m.low ? 'guard' : null), // opens behind his shield, and goes back to it when hurt
  bold: m => (m.round === 0 || m.ahead ? 'strike' : null) // opens with a strike, and strikes while he is the fresher man
};
const DHABIT = {
  bostar: ['stubborn', 'Bostar holds a gate for a living. A move that held, he makes again.'],
  ailymas: ['restless', 'Ailymas fights from the saddle and never makes the same move twice running.'],
  entellos: ['cautious', 'Entellos opens behind his shield, and goes back to it when he is hurt.'],
  gisgo: ['bold', 'Gisgo opens with a strike, and keeps striking while he is the fresher man.'],
  hamilcar: ['vengeful', 'Hamilcar answers the move that hurt him the moment he can.'],
  hanno: ['bold', 'Hanno opens with a strike, and keeps striking while he is the fresher man.'],
  bomilcar: ['restless', 'Bomilcar is never where you left him. He does not make the same move twice running.'],
  sosistratus: ['cautious', 'Sosistratus opens behind his shield, and goes back to it when he is hurt.'],
  ptolemy: ['vengeful', 'Ptolemy remembers what hurt him and answers it with the next move.'],
  postumius: ['stubborn', 'Sp. Postumius fights by the drill book. A move that held, he makes again.'],
  naravas: ['restless', 'Naravas rides like his cousins and never makes the same move twice running.'],
  hasdrubal: ['vengeful', 'Hasdrubal answers the move that hurt him the moment he can.']
};
const DHABIT_K = 0.7; // how often a habit wins over the moment
function duelData() { const d = store.get(DUELK); return d && typeof d === 'object' && d.seen && typeof d.seen === 'object' ? d : { seen: {} }; }
function duelKnown(boss) { return !!(DHABIT[boss] && duelData().seen[boss]); }
function duelLearn(boss) { const d = duelData(); const first = !d.seen[boss]; d.seen[boss] = (d.seen[boss] || 0) + 1; store.set(DUELK, d); return first; }
// the general's stance this round: his habit most of the time, otherwise as before (a little more guarding when hurt)
function duelStance(b, m) {
  const H = DHABIT[b.boss], want = H && HABITS[H[0]] ? HABITS[H[0]](m) : null;
  if (want && Math.random() < DHABIT_K) return want;
  return Math.random() < (b.hp / b.maxhp < 0.4 ? 0.45 : 0.33) ? 'guard' : pick(DSTANCE);
}
