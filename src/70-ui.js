// ===== HUD, dialogue, portraits, forecast, overlays =====
const $ = id => document.getElementById(id);
let uiDirty = true;
// ---- red-figure portraits ----
const CHARS = {
  menon: { n: () => GS.heroName || 'Menon', helm: 'phryg', crest: '#9a74ff', age: 0 },
  alexander: { n: 'Alexander', helm: 'diadem', hair: 1, crest: '#eabd45', age: 0 },
  ptolemy: { n: 'Ptolemy', helm: 'boeot', beard: 1, crest: '#9a74ff', age: 1 },
  agathocles: { n: 'Agathocles', helm: 'cor', beard: 1, crest: '#45c0e0', age: 0 },
  akestes: { n: 'Akestes of Eryx', helm: 'band', beard: 1, crest: '#a6c450', age: 2 },
  bostar: { n: 'Bostar', helm: 'punic', beard: 1, crest: '#e0475a', age: 1 },
  ailymas: { n: 'Ailymas', helm: 'wrap', beard: 1, crest: '#e0475a', age: 0 },
  entellos: { n: 'Entellos', helm: 'wreath', beard: 1, crest: '#a6c450', age: 2 },
  gisgo: { n: 'Gisgo', helm: 'punic', beard: 1, crest: '#e0475a', age: 1 },
  hamilcar: { n: 'Hamilcar', helm: 'punic', beard: 1, crest: '#eabd45', age: 1 },
  scout: { n: 'Scout', helm: 'cap', crest: '#9a74ff', age: 0 },
  syr: { n: 'Syracusan envoy', helm: 'cor', beard: 1, crest: '#45c0e0', age: 1 },
  sosistratus: { n: 'Sosistratus', helm: 'cor', beard: 1, crest: '#45c0e0', age: 2 },
  postumius: { n: 'Spurius Postumius', helm: 'monte', beard: 1, crest: '#f2643f', age: 1 },
};
function portrait(id) {
  const c = CHARS[id] || CHARS.scout, T = '#d47b3f', K = '#1b1411', cr = c.crest;
  let s = `<svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="50" fill="${K}"/><circle cx="50" cy="50" r="46" fill="none" stroke="${T}" stroke-width="1.5" stroke-dasharray="4 3"/>`;
  s += `<path d="M38 100 L40 78 Q38 70 44 66 L58 66 Q62 74 60 82 L64 100Z" fill="${T}"/>`;
  s += `<path d="M44 68 Q34 66 34 52 Q34 34 50 30 Q64 28 68 40 L70 47 L76 54 L70 56 L71 60 Q69 61 70 63 Q68 66 66 66 Q63 70 56 70Z" fill="${T}"/>`;
  s += `<path d="M58 44 q4 -2 7 0" stroke="${K}" stroke-width="1.6" fill="none"/><path d="M60 47 q3 1 5 0" stroke="${K}" stroke-width="1.4" fill="none"/><path d="M66 61 h3" stroke="${K}" stroke-width="1.2"/>`;
  if (c.beard) s += `<path d="M48 64 Q52 74 62 72 Q67 70 67 66 L64 66 Q60 69 54 66Z" fill="${c.age > 1 ? '#c9b8a0' : K}"/>` + `<g fill="none" stroke="${T}" stroke-width="1">${[0, 1, 2].map(i => `<path d="M${52 + i * 4} 66 q2 3 0 6"/>`).join('')}</g>`;
  const helmets = {
    phryg: `<path d="M32 50 Q30 24 52 22 Q70 20 72 34 Q66 30 60 32 Q66 36 64 44 L36 48Z" fill="#c89548"/><path d="M40 22 Q56 4 76 16 Q62 14 52 24Z" fill="${cr}"/><path d="M60 44 L64 58 L58 58 L56 46Z" fill="#c89548"/>`,
    cor: `<path d="M32 56 Q28 26 50 24 Q70 22 72 40 L70 52 L64 52 L64 44 L58 44 L58 60 L48 62 Q38 62 32 56Z" fill="#c89548"/><path d="M30 26 Q50 2 72 20 Q52 12 34 30Z" fill="${cr}"/>`,
    punic: `<path d="M34 46 Q38 16 52 10 Q66 18 70 44Z" fill="#c89548"/><path d="M52 10 Q56 2 64 4" stroke="${cr}" stroke-width="4" fill="none"/>`,
    boeot: `<path d="M28 44 Q30 40 40 40 L66 40 Q76 40 78 46 L66 46 Q66 26 50 24 Q38 26 38 46Z" fill="#c89548"/>`,
    monte: `<path d="M34 50 Q32 24 52 22 Q70 22 70 44Z" fill="#c89548"/><path d="M52 22 V12" stroke="#c89548" stroke-width="3"/><path d="M52 12 Q44 2 40 8 M52 12 Q60 2 64 8" stroke="${cr}" stroke-width="3" fill="none"/>`,
    band: `<path d="M34 50 Q34 26 52 26 Q66 26 68 38 L60 36 Q48 32 40 46Z" fill="${K}"/><path d="M36 38 Q52 30 68 36" stroke="#f6ead0" stroke-width="3" fill="none"/>`,
    diadem: `<path d="M32 52 Q28 22 52 22 Q70 22 70 36 Q62 30 56 34 Q48 30 44 40 Q40 46 38 56Z" fill="${K}"/>${[0, 1, 2, 3, 4].map(i => `<circle cx="${38 + i * 6}" cy="${26 + (i % 2) * 3}" r="4" fill="none" stroke="${T}" stroke-width="1.2"/>`).join('')}<path d="M36 36 Q52 28 68 34" stroke="#eabd45" stroke-width="3.5" fill="none"/><path d="M36 36 Q30 46 26 54 M36 36 Q32 48 32 56" stroke="#eabd45" stroke-width="2" fill="none"/>`,
    wrap: `<path d="M32 48 Q30 22 52 22 Q70 22 70 38 L62 38 Q50 34 44 48Z" fill="#f6ead0"/><path d="M36 30 Q52 24 68 32 M34 38 Q50 30 66 38" stroke="#c4b296" stroke-width="1.5" fill="none"/>`,
    wreath: `<path d="M34 50 Q34 26 52 26 Q66 26 68 38 L60 36 Q48 32 40 46Z" fill="#c9b8a0"/>${[0, 1, 2, 3, 4, 5].map(i => `<ellipse cx="${36 + i * 6}" cy="${36 - Math.sin(i / 5 * 3.1) * 7}" rx="4" ry="2" transform="rotate(${-30 + i * 12} ${36 + i * 6} ${36 - Math.sin(i / 5 * 3.1) * 7})" fill="#7f934c"/>`).join('')}`,
    cap: `<path d="M34 46 Q32 24 52 24 Q68 24 68 40Z" fill="#8a6a46"/>`,
  };
  s += helmets[c.helm] || '';
  s += `<circle cx="61" cy="45" r="1.6" fill="${K}"/></svg>`;
  return s;
}
const charName = id => { const c = CHARS[id]; return c ? (typeof c.n === 'function' ? c.n() : c.n) : id; };
// ---- dialogue ----
let DLG = null;
function say(lines) {
  if (GS.auto) { GS.autoLog && GS.autoLog.push(...lines.map(l => l.c + ': ' + (typeof l.t === 'function' ? l.t() : l.t))); return Promise.resolve(); }
  return new Promise(res => {
    const box = $('dlg'); let i = 0, typing = null;
    const show = () => {
      if (i >= lines.length) { box.style.display = 'none'; box.onclick = null; DLG = null; document.body.classList.remove('talking'); res(); return; }
      const L = lines[i], side = (GS.war ? L.c === heroPort() : ['menon', 'alexander', 'ptolemy', 'agathocles', 'akestes', 'scout', 'syr'].includes(L.c)) && !L.r ? 'left' : 'right';
      box.className = side === 'right' ? 'right' : ''; box.style.display = 'flex';
      box.querySelector('.pt').innerHTML = portrait(L.c); box.querySelector('.pt').style.borderColor = (CHARS[L.c] || {}).crest || 'var(--terra)';
      box.querySelector('.nm').innerHTML = esc(charName(L.c)) + (L.sub ? `<small>${esc(L.sub)}</small>` : '');
      box.querySelector('.ch').innerHTML = ''; const tx = box.querySelector('.tx'); const txt = (typeof L.t === 'function' ? L.t() : L.t).replace(/\{H\}/g, GS.heroName || 'Menon'); let k = 0; tx.textContent = '';
      clearInterval(typing); typing = setInterval(() => { k += 2; tx.textContent = txt.slice(0, k); if (k >= txt.length) { clearInterval(typing); typing = null; } }, 16);
      box.onclick = () => { if (typing) { clearInterval(typing); typing = null; tx.textContent = txt; return; } sfx('click'); i++; show(); };
    };
    DLG = { next: () => box.onclick && box.onclick() }; document.body.classList.add('talking'); show();
  });
}
function choose(c, prompt, opts) {
  if (GS.auto) { const k = GS.autoPick ? GS.autoPick(prompt, opts) : (GS.autoChoices || []).shift() || 0; GS.autoLog && GS.autoLog.push('CHOICE ' + prompt + ' -> ' + opts[k].t); return Promise.resolve(k); }
  return new Promise(res => {
    const box = $('dlg'); box.className = ''; box.style.display = 'flex'; box.onclick = null; document.body.classList.add('talking');
    box.querySelector('.pt').innerHTML = portrait(c); box.querySelector('.nm').textContent = charName(c); box.querySelector('.tx').textContent = prompt.replace(/\{H\}/g, GS.heroName || 'Menon');
    const ch = box.querySelector('.ch'); ch.innerHTML = opts.map((o, i) => `<button data-i="${i}">${esc(o.t)}${o.s ? `<small>${esc(o.s)}</small>` : ''}</button>`).join('');
    ch.onclick = e => { const b = e.target.closest('button'); if (!b) return; e.stopPropagation(); sfx('order'); ch.innerHTML = ''; ch.onclick = null; box.style.display = 'none'; document.body.classList.remove('talking'); res(+b.dataset.i); };
  });
}
// ---- banners, modal ----
let bannerT = 0;
function turnBanner(t, s, cls = '') { const b = $('banner'); b.className = 'on ' + cls; b.querySelector('b').textContent = t; b.querySelector('span').textContent = s || ''; sfx('turn'); clearTimeout(bannerT); const short = !PACE.classic && (t === 'Enemy phase' || t === 'Standing orders'); // "Your orders" keeps its full second: it is the cue that you are back
  bannerT = setTimeout(() => b.className = '', (short ? 700 : 1100) / Math.max(1, SPEED * PACE.k())); return wait(GS.quick ? 0.5 : short ? 0.6 : 1.0); }
function bigBanner(t, cls) { const b = $('banner'); b.className = 'on ' + (cls || ''); b.querySelector('b').textContent = t; b.querySelector('span').textContent = ''; clearTimeout(bannerT); bannerT = setTimeout(() => b.className = '', 1400); }
function modal(html, buttons) {
  if (GS.auto) { GS.autoLog && GS.autoLog.push('MODAL ' + html.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').slice(0, 140)); return Promise.resolve(GS.autoModal != null ? GS.autoModal : buttons.length - 1); }
  return new Promise(res => { const m = $('modal'); $('modalIn').innerHTML = html + `<div class="row" style="justify-content:flex-end;margin-top:12px">${buttons.map((b, i) => `<button class="btn mbtn ${b.c || ''}" data-i="${i}">${esc(b.t)}</button>`).join('')}</div>`; m.style.display = 'flex'; $('modalIn').onclick = e => { const b = e.target.closest('.mbtn'); if (!b || b.disabled) return; m.style.display = 'none'; sfx('click'); res(+b.dataset.i); }; });
}
async function flushLevelUps() {
  while (QUEUE_LV.length) {
    const q = QUEUE_LV.shift(), u = q.u;
    if (q.rank && GS.war && GS.war.lead) { await modal(`<h3>${esc(u.name)} \u00b7 more authority</h3><p>Command ${q.rank.cp} points a turn, radius ${q.rank.rad} hexes.</p>`, [{ t: 'Continue', c: 'gold' }]); continue; }
    if (q.rank) { await modal(`<h3>${esc(u.name)} is promoted</h3><p style="font:400 22px var(--hd);color:var(--cream)">${q.rank.n}</p><p>${q.rank.d}. Command ${q.rank.cp} points a turn, radius ${q.rank.rad} hexes${q.rank.mounted ? ', and a horse' : ''}.</p>`, [{ t: 'For the king', c: 'gold' }]); if (q.rank.mounted && u.m !== 'heroM') { u.m = 'heroM'; u.mv = 12; u.mounted = true; makeFigs(u); } continue; }
    const g = q.gains; floatTxt(u.vx, u.hy + 4, u.vz, 'LEVEL ' + u.lvl, 'lv');
    await modal(`<h3>${esc(u.name)} · Level ${u.lvl}</h3><div class="gains"><div><b>+${g.hp}</b><span>Strength</span></div><div><b>+${g.atk}</b><span>Attack</span></div><div><b>+${g.def}</b><span>Defence</span></div></div>${u.hero ? '<p>+1 skill point. Spend it in camp.</p>' : q.promo && u.lvl === 5 ? '<p>Ready for promotion. Choose a new class in camp.</p>' : ''}`, [{ t: 'Continue', c: 'gold' }]);
  }
}
// ---- top bar & boss bar ----
function renderTop() {
  const B = GS.battle; if (!B) return;
  $('turnT').textContent = (GS.phase === 'player' ? `Turn ${GS.turn} · Your orders` : GS.phase === 'enemy' ? `Turn ${GS.turn} · Enemy phase` : GS.phase === 'drill' ? 'Standing orders' : `Turn ${GS.turn}`) + (B.turnLimit ? ` / ${B.turnLimit}` : '') + (WX.k !== 'clear' ? ` · ${WXDEF[WX.k].n}` : ''); $('turnT').title = WX.k !== 'clear' ? WXDEF[WX.k].tip : '';
  $('objT').textContent = typeof B.obj === 'function' ? B.obj() : B.obj || '';
  $('cpP').innerHTML = Array.from({ length: GS.cpMax }, (_, i) => `<i class="${i < GS.cp ? 'on' : ''}"></i>`).join('');
  $('momP').innerHTML = Array.from({ length: 6 }, (_, i) => `<i class="${i < GS.mom ? 'on' : ''}"></i>`).join('');
  document.body.classList.toggle('inwar', !!GS.war);
  $('goldW').style.display = GS.war ? '' : 'none'; if (GS.war) { const n = netIncome('A'); $('goldT').innerHTML = `${COIN}${DR(GS.war.gold.A)} <small style="font-size:12px;color:${n >= 0 ? 'var(--ok)' : 'var(--bad)'}">${n >= 0 ? '+' : ''}${DR(n)}</small>`; }
  const boss = GS.units.find(u => u.boss && alive(u) && (u.seen || hdist(u, heroOf('A') || u) < 99));
  document.body.classList.toggle('bossup', !!boss);
  if (boss) { $('boss').style.display = 'block'; $('bossN').textContent = boss.name; $('bossT').textContent = `${boss.title} · ${Math.ceil(boss.hp)}/${boss.maxhp}`; $('bossB').style.width = (boss.hp / boss.maxhp * 100) + '%'; } else $('boss').style.display = 'none';
  $('endT').disabled = GS.phase !== 'player' || GS.busy;
}
// ---- unit card ----
const clsIcon = u => (u.hero || u.boss) ? portrait(u.hero ? (u.t === 'agathocles' ? 'agathocles' : u.side === 'A' ? heroPort() : 'menon') : BOSS[u.boss].port) : `<svg viewBox="0 0 40 40"><circle cx="20" cy="20" r="20" fill="#2a201a"/><text x="20" y="26" text-anchor="middle" font-size="16" font-family="Marcellus SC" fill="${FAC[u.fac].css}">${u.name[0]}</text></svg>`;
function renderCard() {
  const el = $('card'), u = UI.info || GS.sel;
  if (!u || !alive(u)) { el.classList.remove('on'); return; }
  el.classList.add('on'); const h = hexOf(u), own = u.side === 'A' && !u.ally;
  const hpc = u.hp / u.maxhp < 0.35 ? 'var(--bad)' : u.side === 'A' ? 'var(--ok)' : 'var(--car)';
  const status = [u.routed ? '<b style="color:var(--bad)">Routed</b>' : '', u.braced ? 'Braced' : '', u.acted && u.side === 'A' && GS.phase === 'player' ? 'Done' : '', u.mor < 30 && !u.routed ? '<span style="color:var(--gold)">Wavering</span>' : '', AB_NAME[u.d.ab] ? (u.cd[u.d.ab] ? `${AB_NAME[u.d.ab]} in ${u.cd[u.d.ab]}` : `<span style="color:var(--ok)">${AB_NAME[u.d.ab]} ready</span>`) : ''].filter(Boolean).join(' · ');
  let html = `<h2>${clsIcon(u)}<span>${esc(u.name)} <small>Lv ${u.lvl}</small></span></h2><div class="who">${u.title ? esc(u.title) + ' · ' : ''}${CLS[u.cls]} · <span style="color:${FAC[u.tint || u.fac].css}">${FAC[u.tint || u.fac].n}</span>${status ? ' · ' + status : ''}</div>`;
  html += `<div class="bar2"><i style="width:${u.hp / u.maxhp * 100}%;background:${hpc}"></i></div><div class="bar2" style="height:5px"><i style="width:${clamp(u.mor / u.morMax, 0, 1) * 100}%;background:var(--gold)"></i></div>`;
  if (own) html += `<div class="bar2" style="height:4px"><i style="width:${u.xp}%;background:var(--sky)"></i></div>`;
  const [mn, mx] = rangeOf(u);
  html += `<div class="st"><span>Str <b class="num">${Math.ceil(u.hp)}/${u.maxhp}</b></span><span>Atk <b>${u.atk}</b></span><span>Def <b>${u.def}</b></span><span>Move <b>${Math.floor((u.mv + (u.mvBuff || 0)) / 2)}</b></span><span>Range <b>${mn === mx ? mx : mn + '\u2013' + mx}</b></span><span>Morale <b>${Math.max(0, Math.round(u.mor))}</b></span></div>`;
  html += `<div class="who">${TER[h.t].n}${TER[h.t].def ? ` · defence ${TER[h.t].def > 0 ? '+' : ''}${Math.round(TER[h.t].def * 100)}%` : ''}${own && !u.hero ? ` · order costs ${inRadius(u) ? 1 : 2} command` : ''}</div>`;
  if (u.boss) html += `<div class="who desc" style="color:#ffb0a0">${BOSS[u.boss].abil.map(a => ABIL_TXT[a]).filter(Boolean).join(' ')}</div>`;
  else html += `<div class="who desc">${esc(u.desc || u.d.desc || '')}</div>`;
  if (own && !u.hero) html += `<div class="chips" id="ordC">${Object.keys(ORDERS).map(k => `<button data-o="${k}" aria-pressed="${u.order === k}" title="${ORDERS[k].d}">${ORDERS[k].n}</button>`).join('')}</div>`;
  el.innerHTML = html;
}
const ABIL_TXT = { oath: 'Shield oath: below 60% his guards harden.', ships: 'Calls ships with reinforcements when hurt.', storm: 'Javelin storm every other turn, two hexes around him.', twice: 'Moves twice a turn.', favor: 'Heals 25 each turn on the sanctuary.', rocks: 'Rolls stones from the walls.', scythe: 'Scythed wheels cut every unit beside him.', whip: 'When hurt, his chariots move further.', fire: 'Sets the field on fire when hurt.', reserves: 'Commits his reserves when badly hurt.', stampede: 'When hurt, his elephants stampede.' };
// ---- forecast ----
function showForecast(a, d, h, opts = {}) { document.body.classList.add('fcopen');
  const f = forecast(a, d, h), el = $('fc'); const aAfter = f.c ? Math.max(0, a.hp - f.c.dmg) : a.hp;
  const modTxt = f.a.mods.map(([n, k]) => `<span class="${k >= 1 ? 'up' : 'dn'}">${esc(n)} ${k >= 1 ? '+' : '\u2212'}${Math.round(Math.abs(k - 1) * 100)}%</span>`).join('');
  el.innerHTML = `<div class="vs"><div class="side"><b>${esc(a.name)}</b><span class="num">${Math.ceil(a.hp)} \u2192 <b class="big" style="display:inline;color:${aAfter <= 0 ? 'var(--bad)' : 'var(--cream)'}">${Math.ceil(aAfter)}</b></span><div class="small">Deals <b style="color:var(--cream)">${f.lo}\u2013${f.hi}</b> · crit ${f.a.crit}%</div>${f.dieP > 0.005 ? `<div class="small" style="color:var(--bad)">Risk of losing them ${pct(f.dieP)}</div>` : ''}</div><div class="mid">${f.ranged ? 'Volley' : 'Melee'}${f.vantage ? '<br><span style="color:var(--bad)">They strike first</span>' : ''}</div><div class="side r"><b>${esc(d.name)}</b><span class="num"><b class="big" style="display:inline;color:${f.killP >= 0.995 ? 'var(--ok)' : 'var(--cream)'}">${Math.max(0, Math.ceil(d.hp) - f.hi)}${f.hi !== f.lo && Math.max(0, Math.ceil(d.hp) - f.lo) !== Math.max(0, Math.ceil(d.hp) - f.hi) ? '\u2013' + Math.max(0, Math.ceil(d.hp) - f.lo) : ''}</b> \u2190 ${Math.ceil(d.hp)}</span><div class="small">${f.killP > 0.005 ? `<b style="color:var(--ok)">Kill ${pct(f.killP)}</b> · ` : ''}${f.c ? `Counters <b style="color:var(--cream)">${Math.round(f.c.dmg * 0.92)}\u2013${Math.round(f.c.dmg * 1.08)}</b>` : 'No counter'}</div></div></div><div class="mods">${modTxt || '<span>No modifiers</span>'}</div><div class="row" style="justify-content:flex-end"><button class="btn" id="fcNo">Back</button>${opts.alt ? `<button class="btn" id="fcAlt">${esc(opts.alt.label)}</button>` : ''}<button class="btn gold" id="fcGo">${opts.label || 'Strike'}</button></div>`;
  el.style.display = 'block';
  $('fcNo').onclick = () => { sfx('click'); hideForecast(); UI.plan = null; if (UI.mode === 'target') { UI.mode = UI.moved ? 'act' : 'move'; } refreshFlags(); uiDirty = true; };
  $('fcGo').onclick = () => { hideForecast(); opts.go && opts.go(); };
  if (opts.alt) $('fcAlt').onclick = () => { sfx('click'); opts.alt.go(); }; // switch the order shown, nothing spent
}
function hideForecast() { $('fc').style.display = 'none'; document.body.classList.remove('fcopen'); }
// ---- action row ----
const AB_NAME = { rush: 'Shield rush', fire: 'Fire arrows', wedge: 'Wedge charge', volley: 'Javelin storm', trample: 'Trample', brace: '' };
function renderActs() {
  const row = $('actRow'), u = GS.sel; let b = [];
  if (u && !GS.busy && UI.mode !== 'target') u.wedgeNow = u.trampleNow = false;
  if (GS.phase === 'player' && !GS.busy && u && u.side === 'A' && !u.acted) {
    const h = hexOf(u), tg = targetsFrom(u, h), gates = structTargets(u, h);
    if (UI.mode === 'act' || UI.mode === 'move') {
      if (tg.length || gates.length) b.push(['atk', 'Attack', 'red']);
      if (u.d.ab === 'brace' && !UI.moved) b.push(['brace', 'Brace']);
      if (u.d.ab === 'rush' && !u.cd.rush && tg.some(t => hdist(h, t) === 1)) b.push(['rush', 'Shield rush']);
      if (u.d.ab === 'fire' && !u.cd.fire && tg.length) b.push(['fire', 'Fire arrows']);
      if (u.d.ab === 'wedge' && !u.cd.wedge && tg.some(t => hdist(h, t) === 1)) b.push(['wedge', 'Wedge charge']);
      if (u.d.ab === 'volley' && !u.cd.volley && tg.length) b.push(['volley', 'Javelin storm']);
      if (u.d.ab === 'trample' && !u.cd.trample && tg.some(t => hdist(h, t) === 1)) b.push(['trample', 'Trample']);
      if (u.hero) { const boss = neighbors(h).map(unitAt).find(o => o && o.boss && o.side !== 'A'); if (boss && !GS.duelUsed[boss.id + ':' + (boss.ph || 0)]) b.push(['duel', 'Challenge ' + boss.name, 'gold']); }
      b.push(['wait', UI.moved ? 'Wait' : 'Hold here']); if (UI.moved) b.push(['undo', 'Undo']);
    }
  }
  if (GS.phase === 'player' && !GS.busy && u && u.hero && u.side === 'A') for (const k of ['c2', 'c3', 's5']) if (hasSkill(k)) { const s = SKILLS[k]; b.push(['sk:' + k, `${s.n} (${s.cost})`, GS.mom >= s.cost ? '' : 'dis']); }
  if (GS.phase === 'player' && !GS.busy && u && u.hero && u.side === 'A') b.push(['skills', 'Skills' + (GS.sp ? ` (${GS.sp})` : ''), GS.sp ? 'gold' : '']);
  if (GS.war && GS.phase === 'player' && !GS.busy && u && u.hero && u.side === 'A' && !u.acted && canFoundAt(hexOf(u))) { const c = foundCost('A'); b.push(['found', `Found a city · ${DR(c)}`, GS.war.gold.A >= c ? 'gold' : 'dis']); }
  if (GS.war && GS.phase === 'player' && !GS.busy) { const th = UI.townHex; if (th && th.side === 'A' && (!u || hexOf(u) === th)) b.push(['town', 'Town ' + th.name]); }
  row.innerHTML = b.map(([k, t, c]) => `<button class="btn ${c === 'red' ? 'red' : c === 'gold' ? 'gold' : ''}" data-a="${k}" ${c === 'dis' ? 'disabled' : ''}>${esc(t)}</button>`).join('');
}
// ---- hex flags ----
function refreshFlags() {
  if (!MAP) return; clearFlags(0); clearFlags(2);
  const hero = heroOf('A');
  if (hero && GS.phase === 'player') { const R = cmdRadius(); for (const h of MAP.hex) if (hdist(h, hero) <= R) setFlag(h, 2, 255); }
  if (UI.danger) for (const i of dangerHexes()) setFlag(MAP.hex[i], 0, 5);
  const u = GS.sel;
  if (u && UI.mode === 'move' && UI.range) { for (const [, v] of UI.range) setFlag(v.h, 0, 1); for (const i of UI.atkSet || []) if (!UI.range.has(i)) setFlag(MAP.hex[i], 0, 2); for (const t of GS.units) if (alive(t) && t.side !== 'A' && UI.atkSet && UI.atkSet.has(hexOf(t).i)) setFlag(hexOf(t), 0, 8); }
  if (u && (UI.mode === 'act' || UI.mode === 'target')) { for (const t of targetsFrom(u, hexOf(u))) setFlag(hexOf(t), 0, 8); for (const g of structTargets(u, hexOf(u))) setFlag(g, 0, 8); }
  if (UI.info && UI.info.side !== 'A' && alive(UI.info) && !u) { const rg = moveRange(UI.info); for (const [, v] of rg) setFlag(v.h, 0, 5); }
  if (UI.plan) { for (const h of UI.plan.path || []) setFlag(h, 0, 3); if (UI.plan.t) setFlag(hexOf(UI.plan.t), 0, 8); }
  if (u) setFlag(hexOf(u), 0, 4);
  flagTex.needsUpdate = true;
}
// ---- overlay bars ----
let OV, OX;
function drawOverlay() {
  const dpr = OV.dpr || 1; OX.setTransform(dpr, 0, 0, dpr, 0, 0); OX.clearRect(0, 0, innerWidth, innerHeight);
  if (!GS.battle || CAM.cine) return; const zk = clamp(40 / CAM.dist, 0.65, 1.3);
  for (const u of GS.units) {
    if (!alive(u)) continue; const s = toScreen(u.vx, u.hy + (FIGM[u.m] ? FIGM[u.m].h : 2.5) * (u.boss ? 1.25 : 1) + 0.6, u.vz); if (!s) continue;
    const w = (u.boss ? 54 : 34) * zk, x = s[0] - w / 2, y = s[1];
    OX.fillStyle = 'rgba(15,10,8,.8)'; OX.fillRect(x - 1, y - 1, w + 2, 7);
    OX.fillStyle = u.side === 'A' ? (u.ally ? '#45c0e0' : '#86c95c') : u.side === 'N' ? '#c2ae86' : '#e0475a'; OX.fillRect(x, y, w * u.hp / u.maxhp, 3.5);
    OX.fillStyle = '#eabd45'; OX.fillRect(x, y + 4, w * clamp(u.mor / u.morMax, 0, 1), 1.5);
    OX.font = `800 ${Math.round(10 * zk + 1)}px "Alegreya Sans",sans-serif`; OX.textAlign = 'right'; OX.fillStyle = u.side === 'A' ? '#f6ead0' : '#ffc0b0'; OX.fillText(u.boss ? '\u2655' : u.hero ? '\u2605' : u.lvl, x - 3, y + 6);
    if (u.routed) { OX.textAlign = 'center'; OX.fillStyle = '#ffb35c'; OX.fillText('ROUTED', s[0], y - 4); }
    else if (u.side === 'A' && GS.phase === 'player' && !u.acted && !u.hero && !u.ally) { OX.textAlign = 'left'; OX.fillStyle = '#c4b296'; OX.fillText(ORDERS[u.order].n[0], x + w + 3, y + 6); }
  }
  if (GS.war) { OX.textAlign = 'center'; OX.font = '400 13px "Marcellus SC",serif'; for (const h of MAP.hex) if (h.t === 'town') { const s = toScreen(h.x, h.y + 4.2, h.z); if (!s) continue; OX.fillStyle = 'rgba(15,10,8,.7)'; const tw = OX.measureText(h.name).width + 10; OX.fillRect(s[0] - tw / 2, s[1] - 11, tw, 15); OX.fillStyle = h.side === 'A' ? '#6fb6ff' : h.side === 'B' ? '#ff7a66' : '#c2ae86'; OX.fillText(h.name, s[0], s[1]); } }
}
