// ===== unit and building encyclopaedia: what each thing does, what it is good and bad at, and where it comes from =====
const UINFO = {
  hypaspist: { role: 'Elite heavy infantry', plus: ['Moves 4 hexes, one more than the phalanx', 'Shield rush. +20% damage and the target loses 10 morale', '+10% attack in towns, ruins and forts'], minus: ['Costly to raise and to pay'], hist: 'The \u201cshield-bearers\u201d were the king\u2019s foot guard, 3,000 men. They stood between the phalanx and the Companion cavalry. Alexander sent them up the walls of Tyre and the cliffs of Aornos.' },
  argyraspid: { role: 'Veteran heavy infantry', plus: ['Defence 20, the best of any foot company', 'Morale 100', 'Shield rush'], minus: ['Very expensive', 'Needs a gymnasion and level 3 barracks'], hist: 'After India the hypaspists carried silver-plated shields and took the name Argyraspides. Diodorus says many of them were over sixty by the 310s, and no army could stand against them.' },
  agema: { role: 'Royal guard infantry', plus: ['Attack 29, the highest of any foot company'], minus: ['Few in number'], hist: 'The agema was the senior company of the hypaspists, the king\u2019s own guard on foot.' },
  phalanx: { role: 'Pike phalanx', plus: ['+30% defence from the front on open ground', 'Does 45 to 60% more to cavalry, chariots and elephants', 'Cheap. Holds a line'], minus: ['Flank attacks do 45% more to them, rear attacks 80% more', 'Moves 3 hexes, and fights badly off open ground'], hist: 'Philip II gave the farmers of Macedonia the sarissa, a pike five to six metres long, and drilled them hard. The phalanx stood sixteen ranks deep, and the points of the first five ranks stuck out past the front man.' },
  asthetairoi: { role: 'Elite pike phalanx', plus: ['Strength 126 and morale 95. Ordinary pikemen have 110 and 85'], minus: ['Flanks as weak as any phalanx'], hist: 'Pike battalions from the hill cantons of Upper Macedonia. Nobody is sure what the name means. They may have been the best-born of the foot.' },
  agrianian: { role: 'Javelin skirmishers', plus: ['Forest costs them no more than open ground', 'Range 1 to 2', '+60% against elephants, +50% against chariots'], minus: ['Defence 7. Heavy infantry takes 15% less from them'], hist: 'Hillmen from the upper Strymon in Thrace, and Alexander\u2019s favourite light troops. They led the way over the Persian Gates and climbed the Sogdian Rock.' },
  agrhunter: { role: 'Veteran skirmishers', plus: ['Moves 6 hexes instead of 5', 'Attack 19 instead of 15'], minus: ['Defence 9. Still no good in a melee'], hist: 'The Agrianians who lived through twelve years of campaigning, from Thrace to the Punjab.' },
  archer: { role: 'Archers', plus: ['Range 2 to 3', '+30% against the phalanx, +25% against elephants'], minus: ['Can\u2019t strike back at anyone next to them', 'Cavalry does 50% more to them'], hist: 'Cretan archers hired out all over the Mediterranean. They carried a small bronze shield and a composite bow, and were paid more than most foot soldiers.' },
  cretanmaster: { role: 'Veteran archers', plus: ['Range 2 to 4'], minus: ['Defence 7'], hist: 'Bowmen whose fathers had fought for Philip.' },
  companion: { role: 'Shock cavalry', plus: ['Move 3 hexes or more before attacking and the charge does 30% more', '+50% against archers, double against siege engines'], minus: ['40% less against a phalanx, and no charge bonus against its front', 'Expensive'], hist: 'The Hetairoi, the king\u2019s Companions. Macedonian nobles on the best horses in Greece, armed with the xyston lance. They fought in a wedge, and Alexander led them himself at the Granicus, Issus and Gaugamela.' },
  royalile: { role: 'Royal cavalry squadron', plus: ['Attack 31 and strength 104, the best of any cavalry'], minus: ['Rare'], hist: 'The basilike ile, the first squadron of the Companions. It rode next to the king.' },
  prodromoi: { role: 'Light cavalry', plus: ['Moves 7 hexes', '+40% against archers, +80% against siege engines'], minus: ['40% less against a phalanx'], hist: 'The name means \u201crunners ahead\u201d. They scouted for the army. Some carried a long cavalry sarissa and were called sarissophoroi.' },
  lithobolos: { role: 'Siege engine', plus: ['Triple damage to walls and gates', 'Range 2 to 4'], minus: ['Moves 2 hexes, and can\u2019t move and shoot in one turn', 'Defence 4 and no strike back'], hist: 'Torsion stone-throwers, built by engineers like Diades of Pella, who made the towers and rams that took Tyre. Torsion artillery was new in Alexander\u2019s day.' },
  elephantM: { role: 'War elephants', plus: ['Strength 140', 'Cavalry does 40% less to them'], minus: ['Skirmishers do 60% more to them, archers 25% more', 'Pikes and spears do 20 to 45% more to them'], hist: 'Alexander met elephants at Gaugamela and fought two hundred of them at the Hydaspes. In this story the herd he brought back from India marches west with him.' },
  hoplite: { role: 'Hoplite spearmen', plus: ['Defence 15. Holds a line', '+35% against cavalry'], minus: ['Slower than light troops'], hist: 'Citizen spearmen of Syracuse with the round aspis. Syracuse was a colony of Corinth, and under Timoleon it struck Corinthian-style coins with Pegasus on them.' },
  peltast: { role: 'Javelin skirmishers', plus: ['Range 1 to 2', 'Forest costs them no more than open ground'], minus: ['Defence 8'], hist: 'Light infantry named after the pelte, a small crescent shield first carried by Thracians and copied all over the Greek world.' },
  syrcav: { role: 'Cavalry', plus: ['Moves 6 hexes'], minus: ['Attack 21. The Companions have 26'], hist: 'Sicily bred famous horses. The cavalry of Syracuse came from families rich enough to keep them, the same men who sat in the Six Hundred.' },
  campanian: { role: 'Mercenary swordsmen', plus: ['Attack 24', 'More than one side can hire them'], minus: ['High mercenary wages'], hist: 'Oscan-speaking soldiers from Campania, hired by Syracuse and Carthage both. In 404 BC Campanian mercenaries took Entella for themselves. In 288 BC others seized Messana and called themselves Mamertines, sons of Mars.' },
  militia: { role: 'Town militia', plus: ['Fight for their own town'], minus: ['Do not leave home'], hist: 'Sicels and Sicanians were the native peoples of the hill country. They defended their own towns against every invader.' },
  elymian: { role: 'Javelin skirmishers', plus: ['Fight better in forest and on hills', 'Forest costs them no more than open ground'], minus: ['Defence 8'], hist: 'The Elymians of Eryx, Segesta and Entella said they came from Troy. Their sanctuary of the goddess on the mountain at Eryx was famous across the sea.' },
  libyan: { role: 'Spearmen', plus: ['Cheap', '+35% against cavalry'], minus: ['Nothing special'], hist: 'Conscripts and volunteers from the Libyan villages Carthage ruled in Africa. Nearly every Punic army was built around them.' },
  sacred: { role: 'Elite heavy infantry', plus: ['Morale 95 and defence 17', 'Citizens of Carthage, not hired men'], minus: ['Few, and slow to replace'], hist: 'About 2,500 citizens with white shields and the best armour money could buy. Most were killed at the river Crimissus in 339 BC, fighting Timoleon in a hailstorm. Carthage raised the Band again, and it fought Agathocles in 310 BC.' },
  slinger: { role: 'Slingers', plus: ['Range 2 to 3', '+30% against the phalanx'], minus: ['Defence 4. Cavalry does 50% more to them', 'Mercenary wages'], hist: 'From Mallorca and Menorca. Each man carried three slings for different ranges. Strabo says boys got no bread until they hit it with a sling.' },
  numidian: { role: 'Javelin cavalry', plus: ['Range 1 to 2', 'Moves 7 hexes'], minus: ['Defence 8. They can\u2019t hold a line'], hist: 'Riders from the kingdoms west of Carthage. They rode without bridles and fought with javelins and a small shield.' },
  punicCav: { role: 'Cavalry', plus: ['Move 3 hexes or more before attacking and the charge does 30% more'], minus: ['Attack 22. The Companions have 26'], hist: 'Citizen and Liby-Phoenician horsemen from Carthage and its towns in Africa.' },
  chariot: { role: 'Chariots', plus: ['+15% attack on plain and road', '+50% against archers'], minus: ['Can\u2019t enter forest, hills or marsh. Half attack in towns', 'Skirmishers do 50% more to them'], hist: 'Carthage still fielded four-horse war chariots in the 4th century, and they led the army Timoleon beat at the Crimissus. Within a lifetime elephants took their place.' },
  iberian: { role: 'Mercenary swordsmen', plus: ['Attack 21 with the falcata'], minus: ['Mercenary wages'], hist: 'Hired in southern Spain. They carried a long oval shield and the falcata, a heavy curved sword that could split a helmet.' },
  celt: { role: 'Mercenary warband', plus: ['Their first hit in a battle costs the enemy 15 more morale'], minus: ['Defence 8', 'Mercenary wages'], hist: 'Gauls sacked Rome in 390 BC, and Dionysius of Syracuse hired them soon after. Carthage hired them too, in war after war.' },
  elephant: { role: 'War elephants', plus: ['Strength 150', 'Cavalry does 40% less to them'], minus: ['Skirmishers do 60% more to them, archers 25% more'], hist: 'Our sources first show Carthaginian war elephants in 262 BC. In this story Carthage hurries to catch forest elephants in the Atlas when it hears about Alexander\u2019s.' },
  hastati: { role: 'Line infantry', plus: ['Cheap citizen levy', 'Scutum. 15% less damage from missiles'], minus: ['Young and green'], hist: 'The youngest men, in the legion\u2019s front line. The name comes from the hasta, the spear they once carried. The heavy javelin and short sword came later, as the legion learned from the Samnites.' },
  principes: { role: 'Line infantry', plus: ['Attack 23 and morale 90', 'Scutum. 15% less damage from missiles'], minus: ['Cost more than hastati'], hist: 'The second line of the legion. Men in their prime, who stepped forward through the gaps when the hastati tired.' },
  triarii: { role: 'Veteran spearmen', plus: ['Morale 100', '+35% against cavalry', 'Scutum. 15% less damage from missiles'], minus: ['Moves 3 hexes'], hist: 'The oldest soldiers, kneeling behind the other two lines. Romans said \u201cit has come to the triarii\u201d when a fight was nearly lost.' },
  velites: { role: 'Javelin skirmishers', plus: ['Cheap', 'Range 1 to 2'], minus: ['Defence 6'], hist: 'Livy calls the legion\u2019s light troops of this period leves and rorarii. The name velites and the wolf-skin caps belong to the next century. We use the familiar name.' },
  equites: { role: 'Cavalry', plus: ['Move 3 hexes or more before attacking and the charge does 30% more'], minus: ['Attack 20. The Companions have 26'], hist: 'The richest Roman citizens served on horseback. Rome won its wars with infantry.' },
  hero: { role: 'Officer', plus: ['Commands the companies around him', 'Learns skills as he levels'], minus: ['If he falls, the battle is lost'], hist: 'Menon is invented. Alexander did promote file leaders for courage he saw himself. Alexander promoted file leaders and company commanders for courage he had seen himself.' },
};
const BINFO = {
  hall: 'The council house. Greeks called it the bouleuterion and Romans the curia. Carthage was run by two suffetes. Raise it to turn a village into a town, then a town into a city.',
  market: 'The agora held the market, the law courts and the public meetings. Taxes on trade paid for the wars.',
  barracks: 'Drill grounds and armouries. Better barracks train better infantry.',
  stables: 'Horses were the most expensive part of any army, and Sicily bred some of the best.',
  workshop: 'Engineers and carpenters for towers, rams and torsion artillery.',
  walls: 'Stone curtain walls with towers. Lilybaeum\u2019s walls and ditch later held off Pyrrhus, and then Rome for nine years.',
  temple: 'Soldiers sacrificed before battle and gave thanks after it. A temple also meant priests who knew some medicine.',
  gymnasion: 'Where Greek and Macedonian youths trained naked in running, wrestling and arms. Alexander\u2019s new cities always had one.',
  harbour: 'Phoenician towns dug sheltered basins for their ships, and Motya\u2019s little cothon is one of the oldest known. Carthage got rich on sea trade.',
  mercs: 'Carthage hired soldiers in Spain, Gaul and the Balearics. When the pay ran late, mercenaries went home or mutinied.',
  forum: 'Rome\u2019s market square and meeting place. Every Roman town and colony was laid out around one.',
  arsenal: 'In 399 BC Dionysius I brought craftsmen from all over the Greek world to Syracuse. They built the first catapults, and the first quadriremes and quinqueremes.',
};
function clsGlyph(c) { return { heavy: '\u2694', spear: '\u2191', pike: '\u21c8', skirm: '\u27b6', missile: '\u27b3', cav: '\u265e', lcav: '\u2658', ele: '\u2689', chariot: '\u2699', siege: '\u2302', hero: '\u2605' }[c] || '\u25c6'; }
function matchups(cls) {
  const beats = [], weak = [];
  for (const [d, k] of Object.entries(TRI[cls] || {})) if (k > 1.05) beats.push(CLS[d]);
  for (const [a, row] of Object.entries(TRI)) if ((row[cls] || 1) > 1.05) weak.push(CLS[a]);
  return { beats: [...new Set(beats)], weak: [...new Set(weak)] };
}
function infoHTML(key) {
  const [kind, k] = key.split(':');
  if (kind === 'u') {
    const d = UT[k], I = UINFO[k] || {}, m = matchups(d.cls), fac = FAC[d.f] || FAC.neu;
    const cost = GS.war ? unitCost(k, GS.war.pfac, GS.war.bld[UI.townHex?.i] || {}) : d.cost;
    const req = GS.war ? (WAR_UNITS[GS.war.pfac].find(([x]) => x === k) || [])[1] : null, have = req && UI.townHex ? reqMet(req, GS.war.bld[UI.townHex.i]) : true;
    return `<div class="uinfo"><h4><span class="oi big">${clsGlyph(d.cls)}</span>${d.n}<small style="color:${fac.css}">${fac.n} \u00b7 ${I.role || CLS[d.cls]}</small></h4>
      <div class="ist"><span>Str <b>${d.hp}</b></span><span>Atk <b>${d.atk}</b></span><span>Def <b>${d.def}</b></span><span>Move <b>${Math.floor(d.mv / 2)}</b></span><span>Range <b>${d.r[0] === d.r[1] ? d.r[1] : d.r[0] + '\u2013' + d.r[1]}</b></span><span>Men <b>${d.N}</b></span></div>
      ${cost ? `<p class="icost">${COIN}${DR(cost)} to raise${GS.war ? ` \u00b7 ${DR(wageOf(k, GS.war.pfac, 'A'))} a turn in wages` : ''}</p>` : ''}
      ${(I.plus || []).map(x => `<p class="up">+ ${x}</p>`).join('')}${(I.minus || []).map(x => `<p class="dn">\u2212 ${x}</p>`).join('')}
      ${m.beats.length ? `<p class="small"><b>Good against</b> ${m.beats.join(', ')}</p>` : ''}${m.weak.length ? `<p class="small"><b>Beware</b> ${m.weak.join(', ')}</p>` : ''}
      ${req && !have ? `<p class="dn">Needs ${reqText(req, GS.war.pfac)}</p>` : ''}
      <p class="ih">${I.hist || d.desc || ''}</p>${COARSE && GS.war && have ? `<button class="btn gold" data-rec="${k}" data-info="u:${k}">Recruit for ${DR(cost)}</button>` : ''}</div>`;
  }
  if (kind === 'b') {
    const fac = GS.war ? GS.war.pfac : 'mac', B = BLD[k], b = GS.war && UI.townHex ? GS.war.bld[UI.townHex.i] : {}, lv = b[k] || 0, max = B.cost.length - 1;
    const next = lv < max ? bldCost(k, lv + 1, fac) : 0, cap = bldMax(k, b);
    const lvTxt = k === 'hall' ? `Now a ${BLD.hall.lv[(lv || 1) - 1]}.` : `Level ${lv} of ${max}.`;
    return `<div class="uinfo"><h4>${bldName(k, fac)}<small>${lvTxt}</small></h4><p>${B.d}</p>${lv < max ? (lv >= cap ? `<p class="dn">Raise the council house first.</p>` : `<p class="icost">Next level ${COIN}${DR(next)}</p>`) : '<p class="up">Complete.</p>'}<p class="ih">${BINFO[k] || ''}</p>${COARSE && lv < max && lv < cap ? `<button class="btn gold" data-up="${k}" data-info="b:${k}">Build for ${DR(next)}</button>` : ''}</div>`;
  }
  return '';
}
// camp recruit screen uses the same pane
document.addEventListener('click', e => { const b = e.target.closest('#scr [data-info]'); if (!b) return; const pane = $('cInfo'); if (!pane) return; pane.dataset.k = b.dataset.info; pane.innerHTML = infoHTML(b.dataset.info); });
(function injectCSS() {
  const s = document.createElement('style'); s.textContent = `
  .coin{display:inline-block;width:.85em;height:.85em;border-radius:50%;background:radial-gradient(circle at 35% 35%,#fff3b0,#e2b13c 45%,#8a5d12);box-shadow:inset 0 0 0 1px #6b450c;vertical-align:-.08em;margin-right:.28em}
  #modalIn:has(.town),#modalIn:has(.fcards){max-width:1060px;width:94vw}
  .fcards{display:grid;grid-template-columns:repeat(3,1fr);gap:8px}.fmine .fcard{opacity:.95}
  .fcard{display:flex;flex-direction:column;align-items:flex-start;text-align:left;background:#21180f;border:1px solid #4a3828;border-radius:10px;padding:10px 12px;color:#d9c7a8;cursor:pointer;font:inherit}
  .fcard[aria-pressed=true]{border-color:var(--gold);box-shadow:0 0 0 1px var(--gold),0 6px 18px #0008}.fcard b{font:400 20px var(--hd)}.fcard i{color:#bfa77f;font-size:13px;margin-bottom:4px}
  .fcard ul{margin:4px 0 0 16px;padding:0;font-size:12.5px;line-height:1.35}.fcard li.up{color:#bfe39a}.fcard li.dn{color:#f0a493}
  @media (max-width:760px){.fcards{grid-template-columns:1fr}}
  .town h3 small{font:400 14px var(--bd);color:#bfa77f;margin-left:6px}.tmoney{display:flex;flex-wrap:wrap;gap:4px 16px;font-size:13.5px;color:#cbb895;margin-bottom:8px}
  .tgrid{display:grid;grid-template-columns:minmax(0,1fr) 300px;gap:14px}.tl{color:var(--cream);margin:8px 0 4px}
  .opts{display:grid;grid-template-columns:repeat(auto-fill,minmax(170px,1fr));gap:6px}
  .opt{position:relative;text-align:left;background:#2a1f15;border:1px solid #4d3a28;border-radius:8px;padding:7px 9px 7px 36px;color:#e9dcc2;cursor:pointer;font:inherit;min-height:48px}
  .opt:hover,.opt:focus-visible{border-color:var(--gold);background:#33261a}.opt b{display:block;font-size:14px}.opt small{color:#c7b28f;font-size:12px}
  .opt.bld{padding-left:10px}.opt .lv{position:absolute;right:8px;top:7px;color:var(--gold);font-size:12px}
  .opt[aria-disabled=true]{opacity:.55}.opt.lockd{border-style:dashed}
  .oi{position:absolute;left:8px;top:9px;width:22px;height:22px;border-radius:50%;background:#3d2d1f;color:var(--gold);display:grid;place-items:center;font-size:13px}.oi.big{position:static;display:inline-grid;width:30px;height:30px;font-size:17px;margin-right:8px;vertical-align:middle}
  .tinfo{background:#1b140e;border:1px solid #3e2f21;border-radius:10px;padding:10px 12px;align-self:start;position:sticky;top:0;max-height:70vh;overflow:auto}
  .uinfo h4{margin:0 0 6px;font:400 19px var(--hd);color:var(--cream)}.uinfo h4 small{display:block;font:600 12.5px var(--bd);margin-top:2px}
  .ist{display:flex;flex-wrap:wrap;gap:3px 10px;font-size:13px;color:#cbb895;margin-bottom:6px}.ist b{color:#fff0d2}
  .uinfo p{margin:3px 0;font-size:13.5px;line-height:1.4}.uinfo .up{color:#bfe39a}.uinfo .dn{color:#f0a493}.uinfo .icost{color:var(--gold)}.uinfo .ih{color:#bba88a;font-style:italic;margin-top:8px}.uinfo .btn{margin-top:8px;width:100%}
  @media (max-width:760px){.tgrid{grid-template-columns:1fr}.tinfo{position:static;order:-1;max-height:none}}
  .tree .col{position:relative}.tree .node{position:relative}.tree .node.own{box-shadow:0 0 0 1px var(--gold) inset,0 0 14px #eabd4540}
  .tree .node::before{content:'';position:absolute;left:50%;top:-9px;width:2px;height:9px;background:#5a4430}.tree .col h4+.node::before{display:none}
  .camp-rec{display:grid;grid-template-columns:minmax(0,1fr) 320px;gap:14px}@media (max-width:760px){.camp-rec{grid-template-columns:1fr}}
.btree{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px}
.btree .bcol{display:flex;flex-direction:column;gap:0;position:relative}
.btree h5{margin:0 0 6px;font:400 15px var(--hd);color:var(--gold);letter-spacing:.05em;text-align:center}
.btree .opt{width:100%;margin:0 0 12px;position:relative}
.btree .opt + .opt::before{content:"";position:absolute;left:50%;top:-13px;height:12px;border-left:2px solid #6b5240}
.btree .opt.has{border-color:#8a6d2c;background:#2c2216}
.bpips{display:flex;gap:6px;margin:3px 0 2px}.bpips i{width:9px;height:9px;transform:rotate(45deg);border:1.5px solid var(--gold);display:block}.bpips i.on{background:var(--gold)}
.honours{margin:8px 0;padding:8px 12px;border:1px solid #5a4636;border-radius:8px;background:#1f1812}.honours p{margin:3px 0}.honours .up{color:#bfe39a}.honours .dn{color:#b9a58a}.stars{color:var(--gold);letter-spacing:2px}
.acth{margin:12px 0 4px;font:400 17px var(--hd);color:var(--gold);letter-spacing:.05em}
  `; document.head.appendChild(s);
})();
// active abilities added in the weather pass
const AB_INFO = { wedge: 'Wedge charge. +35% damage, no strike back, and the enemy loses 15 morale. Once every 3 turns', volley: 'Javelin storm. Every enemy next to the target also takes 40% of the hit. Once every 3 turns', trample: 'Trample. +15% damage, and every enemy next to the elephants takes 30% of the hit. Once every 3 turns' };
for (const k in UT) { const ab = UT[k].ab; if (AB_INFO[ab] && UINFO[k] && !UINFO[k].plus.some(p => p.startsWith(AB_INFO[ab].split(':')[0]))) UINFO[k].plus.push(AB_INFO[ab]); }
