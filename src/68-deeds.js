// ===== DEEDS: goals that carry from one game to the next =====
// Saved apart from the campaign under 'sw-deeds' as { got: { id: time }, best: { power: fewest turns to win a war } }.
// Each deed is checked at the end of a story battle or a war; deedGain() is the one place a deed is earned (a Steam achievement can hook in there).
const DEEDS = [
  { id: 'first', g: 'Story', n: 'Blooded', d: 'Win your first battle of the story.' },
  { id: 'swift', g: 'Story', n: 'Swift as the king', d: 'Win a story battle by its target turn.' },
  { id: 'whole', g: 'Story', n: 'Every man home', d: 'Win a story battle without losing a company.' },
  { id: 'story', g: 'Story', n: 'Sons of Opis', d: 'Finish the story.' },
  { id: 'spare', g: 'Story', n: 'The city stands', d: 'Finish the story with Carthage spared.' },
  { id: 'burn', g: 'Story', n: 'Fire on the Byrsa', d: 'Finish the story with Carthage burned.' },
  { id: 'laurels', g: 'Story', n: 'Full honours', d: 'Finish the story with both honours in every battle.' },
  { id: 'comp', g: 'Story', n: 'Companion of the King', d: 'Finish the story on Companion.' },
  { id: 'w_win', g: 'War', n: 'Spear-won', d: 'Win a war.' },
  { id: 'w_mac', g: 'War', n: 'For Macedon', d: 'Win a war as Macedon.' },
  { id: 'w_car', g: 'War', n: 'For Carthage', d: 'Win a war as Carthage.' },
  { id: 'w_rom', g: 'War', n: 'For Rome', d: 'Win a war as Rome.' },
  { id: 'w_syr', g: 'War', n: 'For Syracuse', d: 'Win a war as Syracuse.' },
  { id: 'w_four', g: 'War', n: 'Lord of Sicily', d: 'Win a war as each of the four powers.' },
  { id: 'w_cap', g: 'War', n: 'The gates are open', d: 'Win a war by taking the enemy capital.' },
  { id: 'w_towns', g: 'War', n: 'Three quarters', d: 'Win a war by holding the towns for three turns.' },
  { id: 'w_army', g: 'War', n: 'To the last company', d: 'Win a war by destroying the enemy army.' },
  { id: 'w_fast', g: 'War', n: 'A short war', d: 'Win a war in 15 turns or fewer.' },
  { id: 'w_large', g: 'War', n: 'The whole island', d: 'Win a war on a large island.' },
  { id: 'w_comp', g: 'War', n: 'Against the odds', d: 'Win a war on Companion.' },
  { id: 'w_found', g: 'War', n: 'Founder of cities', d: 'Found two cities in one war.' },
  { id: 'w_gen', g: 'War', n: 'Old soldier', d: 'Bring your commander to level 10 in a war.' },
];
const DEED_BY = Object.fromEntries(DEEDS.map(x => [x.id, x]));
function deedData() { const s = store.get('sw-deeds'); return { got: (s && s.got) || {}, best: (s && s.best) || {} }; }
function deedSave(D) { store.set('sw-deeds', D); }
function deedCount() { const D = deedData(); return DEEDS.filter(x => D.got[x.id]).length; }
// earns every id in the list that is not yet earned; returns the newly earned ones
function deedGain(ids) { const D = deedData(), now = []; for (const id of ids) if (DEED_BY[id] && !D.got[id]) { D.got[id] = Date.now(); now.push(id); } if (now.length) deedSave(D); return now; }
// the next goal to suggest: the first one not yet earned in the group just played, else in the other
function deedNext(g) { const D = deedData(); return DEEDS.find(x => x.g === g && !D.got[x.id]) || DEEDS.find(x => !D.got[x.id]) || null; }
function deedBlock(now, g) {
  const nx = deedNext(g), rows = now.map(id => `<p class="up">\u25c6 <b>${DEED_BY[id].n}</b> \u00b7 ${DEED_BY[id].d}</p>`).join('');
  if (!rows && !nx) return '';
  return `<div class="honours deeds"><p class="dh">${now.length ? (now.length > 1 ? 'Deeds done' : 'Deed done') : 'Deeds'} \u00b7 ${deedCount()} of ${DEEDS.length}</p>${rows}${nx ? `<p class="dn">\u25c7 Next: <b>${nx.n}</b> \u00b7 ${nx.d}</p>` : ''}</div>`;
}
// ---- the end of a story battle ----
function deedsStory(swift, whole, final) {
  const ids = ['first']; if (swift) ids.push('swift'); if (whole) ids.push('whole');
  if (final) { const f = CAMP.flags || {}, st = CAMP.stars || {}; ids.push('story'); if (f.carthSpared) ids.push('spare'); if (f.carthBurned) ids.push('burn'); if (CHAPTERS.every(c => (st[c.id] || 0) >= 2)) ids.push('laurels'); if ((GS.diff || 1) > 1.1) ids.push('comp'); }
  return deedBlock(deedGain(ids), 'Story');
}
// ---- the end of a war, won or lost ----
function deedsWar(win) {
  const W = GS.war, ids = [], h = heroOf('A'), lvl = h ? h.lvl : W.hero.lvl;
  if (W.founded >= 2) ids.push('w_found'); if (lvl >= 10) ids.push('w_gen');
  if (win) {
    ids.push('w_win', 'w_' + W.pfac); const why = W.why || 'cap'; ids.push(why === 'towns' ? 'w_towns' : why === 'army' ? 'w_army' : 'w_cap');
    if (GS.turn <= 15) ids.push('w_fast'); if (W.size === 'l') ids.push('w_large'); if ((GS.diff || 1) > 1.1) ids.push('w_comp');
    const D = deedData(); D.best[W.pfac] = Math.min(D.best[W.pfac] || 999, GS.turn); deedSave(D);
    if (['mac', 'car', 'rom', 'syr'].every(k => k === W.pfac || D.got['w_' + k])) ids.push('w_four');
  }
  return deedBlock(deedGain(ids), 'War');
}
// ---- the Deeds page ----
function openDeeds() {
  const D = deedData(), row = x => `<li class="${D.got[x.id] ? 'up' : 'dn'}"><i>${D.got[x.id] ? '\u25c6' : '\u25c7'}</i><b>${x.n}</b><span>${x.d}</span></li>`;
  const best = ['mac', 'car', 'rom', 'syr'].filter(k => D.best[k]).map(k => `${WFAC[k].n} in ${D.best[k]} turns`).join(', ');
  return modal(`<h3>Deeds</h3><p>${deedCount()} of ${DEEDS.length} done. They stay with you from one game to the next.</p>${['Story', 'War'].map(g => `<h4 class="dg">${g}</h4><ul class="deedl">${DEEDS.filter(x => x.g === g).map(row).join('')}</ul>`).join('')}${best ? `<p class="small">Fastest victories: ${best}.</p>` : ''}`, [{ t: 'Close', c: 'gold' }]);
}
function deedsTitle() { const s = $('deedsSub'); if (s) s.textContent = `${deedCount()} of ${DEEDS.length} done. Goals that stay with you from one game to the next.`; }
document.head.insertAdjacentHTML('beforeend', `<style>
.honours.deeds .dh{color:var(--cream);font-weight:700}
h4.dg{font:400 18px var(--hd);color:var(--gold);margin:12px 0 4px}
ul.deedl{list-style:none;margin:0;padding:0;display:grid;gap:4px}
ul.deedl li{display:grid;grid-template-columns:18px minmax(0,11em) minmax(0,1fr);gap:8px;align-items:baseline;padding:5px 8px;border-radius:6px;background:#1f1812;border:1px solid #3a2c20}
ul.deedl li i{font-style:normal;color:var(--dim)}ul.deedl li.up i{color:var(--gold)}
ul.deedl li b{color:var(--cream);font-weight:700}ul.deedl li.dn b{color:var(--dim)}
ul.deedl li span{color:var(--dim);font-size:14px}
@media (max-width:560px){ul.deedl li{grid-template-columns:18px minmax(0,1fr);row-gap:1px}ul.deedl li span{grid-column:2}}
</style>`);
// the title card shows how many deeds are done whenever the title comes back
{ const _sts = setupTitleScene; setupTitleScene = function (...a) { deedsTitle(); return _sts.apply(this, a); }; }
