// ===== unit and building encyclopaedia: what each thing does, what it is good and bad at, and where it comes from =====
const UINFO = {
  hypaspist: { role: 'Elite heavy infantry', plus: ['Fast for heavy foot', 'Shield rush breaks morale', 'Good on rough ground'], minus: ['Costly to raise and pay'], hist: 'The \u201cshield-bearers\u201d were the king\u2019s own foot guard, 3,000 strong. They held the hinge between the phalanx and the Companion cavalry, and they were the men Alexander sent up the walls of Tyre and the cliffs of Aornos.' },
  argyraspid: { role: 'Veteran heavy infantry', plus: ['Toughest foot soldiers in the army', 'Never broken', 'Shield rush'], minus: ['Very expensive', 'Needs a gymnasion and level 3 barracks'], hist: 'After India the hypaspists carried shields plated in silver and took the name Argyraspides. Diodorus says that by the 310s many were over sixty, and no army could stand in front of them.' },
  agema: { role: 'Royal guard infantry', plus: ['Hardest-hitting foot company'], minus: ['Few in number'], hist: 'The agema was the senior company of the hypaspists, the king\u2019s personal guard on foot.' },
  phalanx: { role: 'Pike phalanx', plus: ['A wall from the front: +30% defence there', 'Shreds charging cavalry and elephants', 'Cheap, steady line holder'], minus: ['Helpless if struck in the flank or rear', 'Slow; hates forest and broken ground'], hist: 'Philip II armed the farmers of Macedonia with the sarissa, a pike five to six metres long, and drilled them until sixteen ranks moved as one. The points of five ranks reach past the front man.' },
  asthetairoi: { role: 'Elite pike phalanx', plus: ['Heavier and steadier than ordinary pikemen'], minus: ['The same open flanks'], hist: 'Pike battalions from the upland cantons of Upper Macedonia. The meaning of their name is still argued over; they may have been the best-born of the foot.' },
  agrianian: { role: 'Javelin skirmishers', plus: ['Move through forest like open ground', 'Throw from two hexes', 'Wreck elephants and chariots'], minus: ['Fragile against heavy infantry'], hist: 'Hillmen from the upper Strymon in Thrace and Alexander\u2019s favourite light troops. They led the way over the Persian Gates and climbed the Sogdian Rock.' },
  agrhunter: { role: 'Veteran skirmishers', plus: ['Longer move, harder javelins'], minus: ['Still fragile in a melee'], hist: 'The Agrianians who survived twelve years of campaigning from Thrace to the Punjab.' },
  archer: { role: 'Archers', plus: ['Shoot from three hexes', 'Punish phalanxes and elephants'], minus: ['Do not fight back up close', 'Cavalry rides them down'], hist: 'Crete sold its archers to every army in the Mediterranean. They carried a small bronze shield and a powerful composite bow, and were paid more than most foot soldiers.' },
  cretanmaster: { role: 'Veteran archers', plus: ['Range four'], minus: ['Fragile'], hist: 'Bowmen whose fathers had fought for Philip.' },
  companion: { role: 'Shock cavalry', plus: ['After a three-hex run the charge hits 30% harder', 'Rides down archers and engines', 'The hammer of the hammer and anvil'], minus: ['Do not charge a pike or spear wall from the front', 'Expensive'], hist: 'The Hetairoi, the king\u2019s Companions: Macedonian nobles on the best horses in Greece, with the xyston lance. They fought in a wedge, and Alexander led them himself at Granicus, Issus and Gaugamela.' },
  royalile: { role: 'Royal cavalry squadron', plus: ['The strongest horsemen in the game'], minus: ['Rare'], hist: 'The basilike ile, the first squadron of the Companions, which rode at the king\u2019s side.' },
  prodromoi: { role: 'Light cavalry', plus: ['Fastest horse in the army', 'Hunts slingers, archers and engines'], minus: ['Breaks against formed infantry'], hist: 'The \u201crunners ahead\u201d scouted for the army; some carried a long cavalry sarissa and were called sarissophoroi.' },
  lithobolos: { role: 'Siege engine', plus: ['Triple damage to walls and gates', 'Long range'], minus: ['Slow, and helpless if caught'], hist: 'Torsion stone-throwers, the work of engineers like Diades of Pella, who built the towers and rams that took Tyre. Torsion artillery was the newest weapon of the day.' },
  elephantM: { role: 'War elephants', plus: ['Massive strength', 'Horses will not face them'], minus: ['Skirmishers and archers sting them badly', 'Pikes and spears hold them off'], hist: 'Alexander met elephants at Gaugamela and fought two hundred of them at the Hydaspes. In this telling the herd that came back from India marches west with him.' },
  hoplite: { role: 'Hoplite spearmen', plus: ['Solid line infantry', 'Good against cavalry'], minus: ['Slower than light troops'], hist: 'Citizen spearmen of Syracuse with the round aspis. Syracuse was a colony of Corinth, and under Timoleon it struck Corinthian-style coins with Pegasus on them.' },
  peltast: { role: 'Javelin skirmishers', plus: ['Throw from two hexes', 'Move well in forest'], minus: ['Light armour'], hist: 'Light infantry named after the pelte, a light crescent shield first carried by Thracians and copied all over the Greek world.' },
  syrcav: { role: 'Cavalry', plus: ['Fast and well armed'], minus: ['Not as heavy as the Companions'], hist: 'Sicily bred famous horses. The cavalry of Syracuse came from the families rich enough to keep them: the same men who sat among the Six Hundred.' },
  campanian: { role: 'Mercenary swordsmen', plus: ['Hit hard', 'Available to several powers'], minus: ['Mercenaries: expensive to keep, and loyal to pay'], hist: 'Oscan-speaking soldiers from Campania hired by Syracuse and Carthage alike. In 404 BC Campanian mercenaries seized Entella for themselves; in 288 BC others would seize Messana and call themselves Mamertines, the sons of Mars.' },
  militia: { role: 'Town militia', plus: ['Defend their walls'], minus: ['Do not leave home'], hist: 'Sicels and Sicanians, the native peoples of the hill country, defended their own towns against every invader.' },
  elymian: { role: 'Javelin skirmishers', plus: ['Hill fighters', 'Forest movement'], minus: ['Light armour'], hist: 'The Elymians of Eryx, Segesta and Entella claimed to be Trojans. Their mountain sanctuary of the goddess at Eryx was famous across the sea.' },
  libyan: { role: 'Spearmen', plus: ['Steady and cheap', 'Good against cavalry'], minus: ['No special strengths'], hist: 'Conscripts and volunteers from the Libyan villages that Carthage ruled in Africa. They were the solid core of nearly every Punic army.' },
  sacred: { role: 'Elite heavy infantry', plus: ['Very hard to break', 'Citizens of Carthage, not hirelings'], minus: ['Small in number and slow to replace'], hist: 'About 2,500 citizens with white shields and the best armour money could buy. Most were killed at the river Crimissus in 339 BC, fighting in a hailstorm against Timoleon. Carthage raised the Band again; it fought Agathocles in 310 BC.' },
  slinger: { role: 'Slingers', plus: ['Range three', 'Lead bullets crack helmets'], minus: ['No armour; cavalry rides them down', 'Mercenary pay'], hist: 'From Majorca and Minorca. Each man carried three slings for different ranges, and Strabo tells that boys were not given bread until they hit it with a sling.' },
  numidian: { role: 'Javelin cavalry', plus: ['Strike from two hexes and ride away', 'Very fast'], minus: ['Cannot hold a line'], hist: 'Riders from the kingdoms west of Carthage who rode without bridles and fought with javelins and a small shield.' },
  punicCav: { role: 'Cavalry', plus: ['Good all-round horsemen'], minus: ['No match for the Companions'], hist: 'Citizen and Liby-Phoenician horsemen, the gentlemen of Carthage on campaign.' },
  chariot: { role: 'Chariots', plus: ['Devastating charge on open plain'], minus: ['Useless in forest, hills and towns', 'Skirmishers pick them apart'], hist: 'Carthage still fielded four-horse war chariots in the 4th century; they led the army that Timoleon beat at the Crimissus. Within a lifetime they would be replaced by elephants.' },
  iberian: { role: 'Mercenary swordsmen', plus: ['Good fighters with the falcata'], minus: ['Mercenary pay'], hist: 'Hired in southern Spain, they carried a long oval shield and the falcata, a heavy curved sword that could split a helmet.' },
  celt: { role: 'Mercenary warband', plus: ['Furious first charge: extra morale damage'], minus: ['Light armour', 'Mercenary pay'], hist: 'Gauls had already sacked Rome in 390 BC, and Dionysius of Syracuse hired them. Carthage would use them in every war to come.' },
  elephant: { role: 'War elephants', plus: ['Massive strength', 'Horses panic'], minus: ['Skirmishers and archers sting them'], hist: 'Our sources first show Carthaginian war elephants in 262 BC. In this telling Carthage hurries to catch forest elephants in the Atlas when it hears of Alexander\u2019s.' },
  hastati: { role: 'Line infantry', plus: ['Cheap citizen levy', 'Scutum: 15% less from missiles'], minus: ['Young and green'], hist: 'The youngest men of the legion\u2019s front line. Their name comes from the hasta, the spear they once carried; the heavy javelin and short sword came as the legion learned from the Samnites.' },
  principes: { role: 'Line infantry', plus: ['Men in their prime', 'Scutum'], minus: ['More expensive than hastati'], hist: 'The second line of the legion: men in their prime, who stepped forward through the gaps when the hastati tired.' },
  triarii: { role: 'Veteran spearmen', plus: ['Very hard to break', 'Good against cavalry', 'Scutum'], minus: ['Slow'], hist: 'Veterans kneeling behind the other lines. \u201cIt has come to the triarii\u201d meant the battle hung by a thread.' },
  velites: { role: 'Javelin skirmishers', plus: ['Cheap', 'Throw from two hexes'], minus: ['Fragile'], hist: 'Livy calls the legion\u2019s light troops of this age leves and rorarii; the name velites, and the wolf-skin caps, belong to the next century. We use the familiar name.' },
  equites: { role: 'Cavalry', plus: ['Reliable citizen horse'], minus: ['Few and lighter than Greek cavalry'], hist: 'The richest Roman citizens served on horseback. Rome\u2019s cavalry was never its strength.' },
  hero: { role: 'Officer', plus: ['Commands the companies around him', 'Learns skills as he levels'], minus: ['If he falls, the battle is lost'], hist: 'Menon is invented. Men like him were real: the file leaders and company commanders whom Alexander promoted for courage he had seen with his own eyes.' },
};
const BINFO = {
  hall: 'A Greek town met in its bouleuterion, Carthage in the hall of its two suffetes, Rome in the curia. Here a village becomes a town, and a town a city.',
  market: 'The agora was market, law court and meeting place in one. Coins changed hands, and taxes on them paid for wars.',
  barracks: 'Drill grounds and armouries. Better barracks train better infantry.',
  stables: 'Horses were the most expensive part of any army; Sicily bred some of the best.',
  workshop: 'Engineers and carpenters for towers, rams and torsion artillery.',
  walls: 'Ashlar curtain walls with towers. Lilybaeum\u2019s walls and ditch would hold off Pyrrhus and then Rome for nine years.',
  temple: 'Soldiers sacrificed before battle and gave thanks after it. A temple also meant priests who knew some medicine.',
  gymnasion: 'Where Greek and Macedonian youths trained naked in running, wrestling and arms. Alexander\u2019s new cities always had one.',
  harbour: 'Phoenician towns dug sheltered basins for their ships, and Motya\u2019s little cothon is one of the oldest known. Carthage made its fortune on the water.',
  mercs: 'Carthage\u2019s recruiting officers ranged from Spain to Gaul to the Balearics. An army bought with silver went home when the silver ran late.',
  forum: 'Rome\u2019s market square and meeting place. Every Roman town and colony was laid out around one.',
  arsenal: 'In 399 BC Dionysius I gathered craftsmen from all over the Greek world to Syracuse. They built the first catapults, and the first quadriremes and quinqueremes.',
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
      ${cost ? `<p class="icost">${COIN}${DR(cost)} to raise${GS.war ? ` \u00b7 ${DR(Math.ceil(cost * 0.06 * (GS.war.pfac === 'car' && MERCS.has(k) ? 1.4 : 1)))} a turn in wages` : ''}</p>` : ''}
      ${(I.plus || []).map(x => `<p class="up">+ ${x}</p>`).join('')}${(I.minus || []).map(x => `<p class="dn">\u2212 ${x}</p>`).join('')}
      ${m.beats.length ? `<p class="small"><b>Strong against</b> ${m.beats.join(', ')}</p>` : ''}${m.weak.length ? `<p class="small"><b>Beware</b> ${m.weak.join(', ')}</p>` : ''}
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
const AB_INFO = { wedge: 'Wedge charge: +35% damage, the enemy cannot strike back, and it shakes their morale (every 3 turns)', volley: 'Javelin storm: the target and every enemy beside it are hit (every 3 turns)', trample: 'Trample: the elephants hit their target and everyone next to them (every 3 turns)' };
for (const k in UT) { const ab = UT[k].ab; if (AB_INFO[ab] && UINFO[k] && !UINFO[k].plus.some(p => p.startsWith(AB_INFO[ab].split(':')[0]))) UINFO[k].plus.push(AB_INFO[ab]); }
