// The fight. No drawing in here, so node can run it.
// Two lines of men face each other across x. A "row" is one file of men, front to back.
// Side 0 is ours (left, faces right). Side 1 is theirs (right, faces left).
export const W = 360, ROWS = 17, RANK = 15.5;
const PACE = .32;
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const K = ROWS / 24;
const bell = (d, w) => { w *= K; return Math.exp(-(d * d) / (2 * w * w)); };

export function rng(seed) { let s = seed >>> 0 || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }

export class Battle {
  constructor(o = {}) {
    this.r = rng(o.seed || 7);
    this.t = 0; this.over = null; this.events = [];
    this.power = [o.mine ?? 1, o.theirs ?? 1];
    this.nerve = [o.myNerve ?? 1, o.theirNerve ?? 1];
    this.aggro = o.aggro ?? 1;
    this.x = new Float32Array(ROWS).fill(W * 0.44);
    this.fear = [new Float32Array(ROWS), new Float32Array(ROWS)];
    this.broke = [new Uint8Array(ROWS), new Uint8Array(ROWS)];
    this.file = [[], []]; this.men = []; this.beasts = []; this.gone = [];
    this.wind = 1; this.held = false; this.thumb = ROWS / 2; this.press = 0; this.spent = false;
    this.cap = { row: ROWS / 2, state: 'wait', t: 2.2, stun: 0 };
    this.shift = 0; this.acc = [new Float32Array(ROWS), new Float32Array(ROWS)];
    this.night = false; this.rain = false; this.river = 0; this.sea = 0; this.king = null; this.cav = null; this.sun = 0; this.arrows = 0; this.arrowT = 0; this.chariot = null; this.chariots = 0;
    this.songT = 0; this.guard = 1; this.lungs = 1; this.weary = 0; this.pig = 0; this.knack = 0; this.drunk = 0; this.heat = new Float32Array(ROWS); this.giant = null; this.cap.down = 0; this.fallen = [0, 0]; this.start = [0, 0]; this.grow = 1;
    for (let s = 0; s < 2; s++) for (let i = 0; i < ROWS; i++) this.file[s].push([]);
    this.fill(0, o.depth ?? 5); this.fill(1, o.foeDepth ?? 5);
  }
  // Everyone in place with a gap between, before a word is said.
  drawUp(gap = 58) { for (let s = 0; s < 2; s++) for (let i = 0; i < ROWS; i++) this.file[s][i].forEach((m, k) => { m.x = this.x[i] + (s ? 1 : -1) * (gap + 9 + k * RANK + (i & 1) * 3 + this.r() * 5); m.y = i + .5; m.mv = 0; }); this.beasts.forEach(q => q.x = W - 18); }
  say(type, d = {}) { this.events.push({ type, ...d }); }
  man(s, row, kind = 'man') {
    const m = { s, row, rank: 0, x: s ? W + 20 + this.r() * 50 : -20 - this.r() * 50, y: row + 0.5 + (this.r() - .5) * .5, st: 'line', t: this.r() * 9, seed: this.r(), kind, lunge: 0 };
    this.men.push(m); return m;
  }
  fill(s, depth) { for (let k = 0; k < Math.round(depth * ROWS); k++) { const i = k % ROWS; this.file[s][i].push(this.man(s, i)); this.start[s]++; } }
  count(s) { let n = 0; for (const f of this.file[s]) n += f.length; return n; }
  // How far each side's line has gone. 0 none, 1 all.
  gap(s) { let n = 0; for (let i = 0; i < ROWS; i++) n += this.broke[s][i]; return n / ROWS; }

  // ---- thumb ----
  hold(row) { if (!this.held) { this.held = true; this.press = 0; this.say('press', { row }); const c = this.cap, near = Math.abs(row - c.row) < 2.4; if (c.state === 'shove' && c.t > this.open() && near && !c.met) this.meet(); else if (c.state === 'shove' && near && !c.met) this.say('late', { row }); else if (c.state === 'gather' && c.t < .6 && Math.abs(row - c.row) < 2.1) this.say('early', { row }); } this.thumb = clamp(row, 0, ROWS - 1); }
  // How long the chance to throw a shove back lasts.
  open() { return this.knack ? 1.5 : this.easy ? 1.6 : 1.85; }
  let() { if (this.held) { this.held = false; this.say('release'); } }
  // Pressing just as their shove lands throws it back.
  meet() { const c = this.cap; c.met = true; c.state = 'tired'; c.t = 2.6; for (let i = 0; i < ROWS; i++) { const g = bell(i - c.row, 2.2); this.fear[1][i] += g * (this.knack ? .56 : .4); this.x[i] += g * 15; if (g > .5) this.kill(1, i); } this.say('meet', { row: c.row }); }

  step(dt) {
    if (this.over && this.over.t > 6) return;
    this.t += dt;
    const S = this;
    if (!S.over) { S.foe(dt); S.flow(dt); S.fight(dt); S.beastStep(dt); S.extras(dt); }
    else { S.over.t += dt; S.beastStep(dt); }
    S.walk(dt);
  }

  // Their captain. He gathers men, everyone can see it, then he shoves.
  foe(dt) {
    const c = this.cap; if (this.sun > 0) return;
    c.t -= dt * (c.state === 'wait' ? this.aggro : 1);
    if (c.t > 0) return;
    if (c.state === 'wait' || c.state === 'tired') {
      if (c.state === 'tired') { c.state = 'wait'; c.t = .8 + this.r() * 1.6; return; }
      let best = -1, bi = 0;
      for (let i = 2; i < ROWS - 2; i++) { const thin = 7 - this.file[0][i].length + this.fear[0][i] * 2 + this.r() * 2.5; if (thin > best && !this.broke[1][i]) { best = thin; bi = i; } }
      c.row = bi; c.state = 'gather'; c.t = 1.5; c.met = false; this.say('gather', { row: bi });
    } else if (c.state === 'gather') { c.state = 'shove'; c.t = 2.4; this.say('shove', { row: c.row }); }
    else { this.say('landed', { row: c.row }); c.state = 'tired'; c.t = 1.4; }
  }

  // Men drift along the back of the line toward where they're wanted, one file at a time.
  flow(dt) {
    this.press = this.held ? Math.min(1, this.press + dt * 3) : Math.max(0, this.press - dt * 4);
    this.shift += dt; if (this.shift < .07) return; this.shift = 0;
    for (let s = 0; s < 2; s++) {
      const c = this.cap, on = s ? (c.state === 'gather' || c.state === 'shove') : this.held, at = s ? c.row : this.thumb, F = this.file[s];
      let want = [], sum = 0, tot = 0;
      if (s) for (let i = 0; i < ROWS; i++) this.heat[i] = clamp(this.heat[i] + (this.held ? .02 * bell(i - this.thumb, 2) : 0) - .004, 0, 1.3);
      for (let i = 0; i < ROWS; i++) { const w = this.broke[s][i] ? 0 : (on ? .62 + 2.0 * bell(i - at, 2.1) : 1) + (s ? this.heat[i] * .9 : 0); want.push(w); sum += w; tot += F[i].length; }
      const k = tot / (sum || 1);
      for (let n = 0; n < 5; n++) {
        let best = .75, bi = -1, bj = -1;
        for (let i = 0; i < ROWS; i++) for (const j of [i - 1, i + 1]) {
          if (j < 0 || j >= ROWS || !F[i].length || this.broke[s][j] || this.broke[s][i]) continue;
          const d = (F[i].length - want[i] * k) - (F[j].length - want[j] * k); if (d > best) { best = d; bi = i; bj = j; }
        }
        if (bi < 0) break; const m = F[bi].pop(); m.row = bj; F[bj].push(m);
      }
    }
  }

  fight(dt) {
    const N = ROWS, x = this.x, c = this.cap, f = this.file, nx = Float32Array.from(x);
    const tired = this.wind <= .02; if (tired && !this.spent) { this.spent = true; this.say('spent'); } if (this.wind > .3) this.spent = false;
    const going = this.held && !this.spent;
    // Men with nobody pushing them start looking over their shoulders. Doing nothing isn't a plan.
    this.lull = this.held ? 0 : (this.lull || 0) + dt; const slack = clamp((this.lull - 4) / 8, 0, 1);
    this.wind = clamp(this.wind + dt * (this.held ? -.155 : (this.rain ? .19 : .27) * this.lungs * (this.weary ? .7 : 1)), 0, 1);
    if (this.songT > 0) this.songT -= dt; if (this.sun > 0) this.sun -= dt;
    for (let i = 0; i < N; i++) {
      const a = f[0][i].length, b = f[1][i].length;
      const g = bell(i - this.thumb, 2.0) * this.press;
      let me = Math.pow(a, .75) * this.power[0] * (this.held ? (going ? .92 + 1.25 * g : .75) : 1 - .24 * slack);
      let sh = c.state === 'shove' ? 1.35 * bell(i - c.row, 2.2) : c.state === 'gather' ? -.12 : c.state === 'tired' ? -.42 * bell(i - c.row, 4) : 0;
      let them = Math.pow(b, .75) * this.power[1] * (1 + sh);
      if (this.sun > 0) them *= .35; if (this.songT > 0) me *= 1.35;
      if (this.king) me *= 1 + 1.5 * bell(i - this.king.row, 2.4);
      if (this.giant && this.file[1][i].includes(this.giant)) them *= 1.45;
      for (const q of this.beasts) if (!q.mad && Math.abs(q.row - i) < 1.3) them += q.push * (this.held && Math.abs(this.thumb - q.row) < 1.6 ? .55 : 1);
      if (this.river) { const d = x[i] - W * .5; me *= d > 9 && d < 60 ? .64 : 1; them *= d < -9 && d > -60 ? .86 - .2 * (1 - slack) * (1 - slack) : 1; }
      if (this.band && i > 5 && i < 11) them *= 1.22; else if (this.band) them *= .9;
      if (this.hill && i < 5 && !this.top) them *= 1.28;
      if (this.broke[0][i]) me = 0; if (this.broke[1][i]) them = 0;
      let v = clamp((me - them) * 4.2, -34, 34) * (this.rain ? .7 : 1);
      const L = x[Math.max(0, i - 1)], R = x[Math.min(N - 1, i + 1)];
      nx[i] = x[i] + (v + (L + R - 2 * x[i]) * 2.6) * dt;
      // Whoever sticks out past his neighbours gets stabbed from the side.
      const wide = (x[Math.max(0, i - 2)] + x[Math.min(N - 1, i + 2)]) / 2, out = x[i] - wide;
      const meHurt = clamp(out - 9, 0, 40) / 26, themHurt = clamp(-out - 9, 0, 40) / 26;
      const kb = (this.held ? 1 + .25 * g : .8);
      if (a && b && this.t > 1.1) {
        this.acc[0][i] += this.guard * PACE * dt * (.10 * kb + clamp(them - me, 0, 6) * .075 + meHurt * .7 + (this.giant && f[1][i].includes(this.giant) ? 1.1 : 0));
        this.acc[1][i] += PACE * dt * (.10 + clamp(me - them, 0, 6) * .085 + themHurt * .8);
      }
      // Fear runs along the line from man to man.
      for (let s = 0; s < 2; s++) {
        const F = this.fear[s], B = this.broke[s]; if (B[i]) continue;
        const n = f[s][i].length, push = s ? me - them : them - me, near = (B[Math.max(0, i - 1)] + B[Math.min(N - 1, i + 1)]);
        let up = clamp(push, 0, 5) * .034 + (n < 3 ? (3 - n) * .10 : 0) + near * .30 + (s ? themHurt : meHurt) * .32 + (this.dread || 0);
        const back = s ? (x[i] - W * .44) / (W * .5) : (W * .44 - x[i]) / (W * .44); up += clamp(back - .35, 0, 1) * .3;
        if (s === 0 && this.king) up *= .3; if (s === 0 && this.songT > 0) up *= .3;
        F[i] = clamp(F[i] + (up / this.nerve[s] - .085) * dt * PACE, 0, 2);
        while (this.acc[s][i] > 1) { this.acc[s][i]--; this.kill(s, i); }
        if (F[i] >= 1 || (!f[s][i].length)) this.crack(s, i);
      }
    }
    for (let i = 0; i < N; i++) x[i] = clamp(nx[i], 22 + (this.sea || 0), W - 22);
    if (this.river && !this.over && this.t > 3) { let a = 0; for (let i = 0; i < N; i++) a += x[i] / N; const w = a > 196 ? 1 : a < 164 ? 2 : 0; if (w && !(this.waded & w)) { this.waded |= w; this.say('wade', { s: w - 1 }); } }
    for (const s of [0, 1]) if (!this.over && this.gap(s) > .46) this.end(1 - s);
  }
  kill(s, i) {
    const F = this.file[s][i]; if (!F.length) return; const m = F.shift();
    if (m === this.giant) { m.hp = (m.hp ?? 5) - 1; if (m.hp > 0) { F.unshift(m); this.say('giantHit', { m }); return; } this.giant = null; this.say('giantDown', { m }); for (let k = 0; k < ROWS; k++) this.fear[1][k] += .5 * bell(k - i, 5); }
    m.st = 'fall'; m.t = 0; m.fx = m.x; this.fallen[s]++; this.fear[s][i] += .045 / this.nerve[s]; this.gone.push(m); this.say('fall', { s, m });
  }
  crack(s, i) {
    this.broke[s][i] = 1; const F = this.file[s][i]; for (const m of F) { m.st = 'run'; m.t = this.r(); m.v = 60 + this.r() * 50; } this.gone.push(...F); F.length = 0;
    for (const d of [-1, 1, -2, 2]) { const j = i + d; if (j >= 0 && j < ROWS) this.fear[s][j] += Math.abs(d) === 1 ? .24 / this.nerve[s] : .1 / this.nerve[s]; }
    if (this.giant && this.giant.st === 'run') this.giant = null;
    // Whoever clears the top of the hill comes down on the rest.
    if (this.hill && !this.top && !this.over && i < 5) { let n = 0; for (let k = 0; k < 5; k++) n += this.broke[s][k]; if (n > 2) { this.top = 1; for (let k = 0; k < ROWS; k++) this.fear[s][k] += s ? .42 : .2; this.say('top', { s }); } }
    if (this.band && s && !this.broken2 && i > 5 && i < 11) { this.broken2 = 1; this.say('band'); for (let k = 0; k < ROWS; k++) this.fear[1][k] += .15; }
    this.say('crack', { s, row: i });
  }
  end(win) { this.over = { win, t: 0 }; const s = 1 - win; for (let i = 0; i < ROWS; i++) if (!this.broke[s][i]) this.crack(s, i); this.held = false; this.say('end', { win }); }

  // Elephants, lions, oxen.
  beast(kind, row) { const q = { kind, row, x: W + 70, t: this.r() * 5, hurt: 0, mad: false, push: { elephant: 4.2, ox: .3, lion: 0 }[kind], tx: 0, dir: 1, side: this.r() < .5 ? 0 : 1 }; this.beasts.push(q); this.say('beast', { q }); return q; }
  beastStep(dt) {
    for (const q of this.beasts) {
      q.t += dt; const i = clamp(Math.round(q.row), 0, ROWS - 1);
      if (q.kind === 'lion') {
        q.bite = (q.bite || 1.5) - dt; q.row = clamp(q.row + Math.sin(q.t * .9 + q.side * 3) * 1.6 * dt, 1, ROWS - 2); const prey = this.beasts.find(o => o.kind === 'ox'); if (prey) { q.row += clamp(prey.row - q.row, -3 * dt, 3 * dt); if (Math.abs(prey.row - q.row) < .5 && Math.abs(prey.x - q.x) < 24) { prey.eaten = 1; this.say('eaten', { q }); for (let k = 0; k < ROWS; k++) this.fear[1][k] += .22 * bell(k - i, 5); } } const to = prey ? prey.x : this.x[i] + Math.sin(q.t * 1.7) * 34; q.dir = to > q.x ? 1 : -1; q.x += clamp(to - q.x, -90 * dt, 90 * dt);
        if (q.bite < 0 && !this.over) { q.bite = 1.5 + this.r(); const s = this.r() < .5 ? 0 : 1; this.kill(s, i); this.fear[s][i] += .16; this.say('roar', { q, s }); }
        continue;
      }
      if (q.mad) { q.x += 74 * dt; q.dir = 1; if (!this.over && q.x < W + 10) for (const j of [i - 1, i, i + 1]) if (j >= 0 && j < ROWS) { this.fear[1][j] += .5 * dt; this.acc[1][j] += 2.2 * dt; } continue; }
      const to = this.x[i] + (q.kind === 'ox' ? 34 : 26); if (q.kind === 'elephant' && this.bath) q.push = .9; q.x += clamp(to - q.x, -46 * dt, 60 * dt); q.dir = -1;
      // Pikes held against him turn him round, and then he belongs to nobody.
      if (q.kind === 'elephant' && !this.over && q.x < to + 12) {
        const g = this.held && !this.spent && Math.abs(this.thumb - q.row) < 1.6 && this.file[0][i].length >= 4;
        q.hurt = clamp(q.hurt + ((g ? .22 : -.04) + (this.pig ? .2 : 0)) * dt, 0, 1); if (this.pig && !this.pigged) { this.pigged = 1; this.say('pig'); } q.pike = g;
        if (q.hurt >= 1) { q.mad = true; this.say('mad', { q }); for (let k = 0; k < ROWS; k++) this.fear[1][k] += .24 * bell(k - i, 3); }
      }
    }
    if (this.spook) for (const q of this.beasts) if (q.kind === 'elephant' && !q.mad) q.hurt = Math.min(1, q.hurt + .13 * dt);
    this.beasts = this.beasts.filter(q => q.x < W + 120 && !q.eaten);
  }

  extras(dt) {
    if (this.arrows) { this.arrowT -= dt; if (this.arrowT < 0) { this.arrowT = 3.4 / this.arrows; let row = 0, b = -1; for (let i = 1; i < ROWS - 1; i++) { const n = this.file[0][i].length + this.r(); if (n > b) { b = n; row = i; } } this.volley = { row, t: 1.1 }; this.say('volley', { row }); } }
    if (this.volley) { this.volley.t -= dt; if (this.volley.t < 0) { const r = this.volley.row, z = this.blind ? (this.blindN = (this.blindN || 0) + 1) % 3 ? 1 : 0 : 0; for (const j of [r - 1, r, r + 1]) if (j >= 0 && j < ROWS && this.file[z][j].length > (z ? 1 : 4)) { this.kill(z, j); if (z) this.fear[1][j] += .12; else if (this.file[0][j].length > 6) this.kill(0, j); } this.say('arrows', { row: r, s: z }); this.volley = null; } }
    if (this.chariots) { this.chT = (this.chT ?? 3) - dt; if (this.chT < 0 && !this.chariot) { this.chT = 7.5 / this.chariots; const row = clamp(Math.round((this.held ? this.thumb : ROWS / 2) + (this.r() - .5) * 8), 2, ROWS - 3); this.chariot = { row, x: W + 60, warn: 1.5, hit: 0 }; this.say('chariot', { row }); } }
    // Riders come round one end of the line. Hold spears there when they arrive, or they're in behind us.
    if (this.riders) {
      const q = this.raid; if (!q) { this.raidT = (this.raidT ?? 5) - dt; if (this.raidT < 0) { this.raidT = 5.5 + this.r() * 3; this.raid = { end: this.r() < .5 ? 0 : 1, t: 2.6, off: null }; this.say('raid', { row: this.raid.end ? ROWS - 2 : 1 }); } }
      else {
        q.t -= dt; const e = q.end ? ROWS - 1 : 0, d = q.end ? -1 : 1;
        if (q.t < 0 && q.off === null) { q.off = this.held && !this.spent && Math.abs(this.thumb - e) < 4.5; for (let k = 0; k < 5; k++) { const i = e + d * k; if (q.off) this.fear[1][i] += .2; else { this.kill(0, i); this.fear[0][i] += .2; } } this.say(q.off ? 'raidOff' : 'raidOn', { row: e + d }); }
        if (q.t < -1.1) this.raid = null;
      }
    }
    const h = this.chariot; if (h) { if (h.warn > 0) h.warn -= dt; else if (this.rain && h.x < W * .74) { h.mired = (h.mired || 0) + dt; if (h.mired > 2.2) this.chariot = null; } else { h.x -= 250 * dt; const f = this.file[0][h.row]; if (h.x < this.x[h.row] && h.x > this.x[h.row] - f.length * RANK && f.length > 2 && !h.stop) { h.hit += dt * 17; while (h.hit > 1 && f.length > 2) { h.hit--; this.kill(0, h.row); } } if (h.x < -60) this.chariot = null; } }
    if (this.king) { this.king.t -= dt; const i = Math.round(this.king.row); if (this.held) this.king.row += clamp(this.thumb - this.king.row, -5 * dt, 5 * dt); this.kc = (this.kc || 0) + dt; if (this.kc > .55) { this.kc = 0; this.kill(1, clamp(i, 0, ROWS - 1)); } if (this.king.t < 0) { this.king = null; this.say('kingGone'); } }
    const v = this.cav; if (v) { v.row += v.dir * 5.4 * dt; const i = Math.round(v.row); if (i !== v.last && i >= 0 && i < ROWS) { v.last = i; const f = this.file[1][i]; for (let k = 0; k < 2 && f.length > 1; k++) { const m = f.pop(); m.st = 'fall'; m.t = 0; this.gone.push(m); this.fallen[1]++; } this.fear[1][i] += .42; this.say('ride', { row: i }); } if (v.row < -5 || v.row > ROWS + 5) this.cav = null; }
  }

  // Everyone walks to his place. A man steps up when the man ahead of him falls.
  walk(dt) {
    for (let s = 0; s < 2; s++) for (let i = 0; i < ROWS; i++) { const F = this.file[s][i], d = s ? 1 : -1; for (let k = 0; k < F.length; k++) { const m = F[k]; m.rank = k; const big = m === this.giant ? 8 : 0, tx = this.x[i] + d * (9 + k * RANK + big + (i & 1) * 3), ty = i + .5; const sp = 78; const dx = clamp(tx - m.x, -sp * dt, sp * dt), dy = clamp(ty - m.y, -5.5 * dt, 5.5 * dt); m.x += dx; m.y += dy; m.mv = Math.abs(dx) + Math.abs(dy) * 14 > sp * dt * .35 ? 1 : Math.max(0, (m.mv || 0) - dt * 5); m.t += dt; m.lunge = Math.max(0, m.lunge - dt * 3.4); if (k < 2 && !m.mv && this.r() < dt * (k ? .5 : 1.1)) m.lunge = 1; } }
    const keep = []; for (const m of this.gone) { m.t += dt; if (m.st === 'run') { m.x += (m.s ? 1 : -1) * m.v * dt; m.y += Math.sin(m.seed * 20 + m.t) * .5 * dt; if (m.x < -50 || m.x > W + 50) continue; } keep.push(m); } this.gone = keep; if (this.gone.length > 260) this.gone.splice(0, this.gone.length - 260);
  }
  // "Nobody died there. I said wounded."
  rise(n = 26) { let k = 0; for (let j = this.gone.length - 1; j >= 0 && k < n; j--) { const m = this.gone[j]; if (m.s || m.st !== 'fall') continue; this.gone.splice(j, 1); let row = clamp(Math.floor(m.y), 0, ROWS - 1), g = 0; while (this.broke[0][row] && g++ < ROWS) row = (row + 1) % ROWS; m.st = 'line'; m.row = row; m.up = 1; this.file[0][row].push(m); this.fallen[0]--; k++; } this.say('rise', { k }); return k; }
  mend(s, a) { for (let i = 0; i < ROWS; i++) this.fear[s][i] = Math.max(0, this.fear[s][i] - a); }
}
