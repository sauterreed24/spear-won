# Spear-Won pass 4 plan (user request 2026-12-17 01:25)
User asks: hover/tap unit explanations in recruit lists; Menon skill tree (War too); currency instead of "talents";
more graphics detail; music; badass fight animations; playtest Story + War repeatedly; historical accuracy;
huge lore section (empires, real vs alt timeline, other parties); natural period dialogue; leader personalities;
civ strengths/weaknesses in town hall/base + city upgrades; found more cities; perfect economy; ideas from
Fire Emblem, Great Conqueror, Total War. "Make me a masterpiece."

## Decisions
- Currency: drachmae, shown as DR(n) = n*10 with thousands separators. Internal values unchanged (CAMP.talents field kept).
- War factions: player Macedon vs Carthage / Rome / Syracuse. Traits:
  - Macedon "Spear-won": cavalry charge, phalanx; Founder of cities (city founding -30%, new city walls 1); Gymnasion unique (+1 recruit level); income -10%.
  - Carthage "Queen of the Sea": income +25%; Harbour unique (coastal); Mercenary market (merc units without barracks tiers); mercenary upkeep x1.4; elephants (alt-history: historically from 260s BC).
  - Rome "Citizens in arms": levies -25% cost, routed units rally, +10% def if unmoved; Colonia (cheap founding); weak cavalry.
  - Syracuse "City of Dionysius": walls and engines cheaper (catapult invented at Syracuse 399 BC), stasis (revolts).
- Economy: hall tiers Village/Town/City (+income, caps building levels); upkeep 6% of cost/turn; negative treasury -> morale loss/desertion; markets; founding cities on clear land >=3 hexes from towns.
- Skill tree: 4 branches (Valor, Command, Strategy, Statecraft); Skills button with badge on hero card/HUD.
- Unit info: details pane in recruit/build lists (hover desktop, first tap on touch).

## Research notes (sources from web, Dec 2026)
- Diodorus 18.4: 1000 warships larger than triremes (Phoenicia, Syria, Cilicia, Cyprus) vs Carthage and coasts of Libya, Iberia, Sicily; road along Libya to Pillars of Heracles; harbours and shipyards.
- Hamilcar: Carthaginian governor in Sicily when Agathocles rose (319-317 BC), mediated, later recalled; died before successor arrived. Hamilcar son of Gisco: 311 BC Himera.
- Syracuse c.322: oligarchy of the Six Hundred led by Sosistratus and Heraclides; Agathocles exiled as mercenary leader.
- Lilybaeum: founded 397 BC after Dionysius I sacked Motya; walls with towers and deep broad ditch; three harbours; withstood Pyrrhus (277) and Rome (250-241).
- Sacred Band: citizen elite, white shields, destroyed at Crimissus 341 BC, revived by 310 BC.
- Rome: 2nd Samnite War 326-304; Caudine Forks 321 (Gavius Pontius); maniples adopted c.315 BC.
- Eryx: Elymian sanctuary of Astarte/Aphrodite Erycina; sacred doves, Anagogia/Katagogia festivals (doves leave for Libya 9 days).
- Game feel: hit-stop scaled by damage (~0.04-0.15 s), trauma-squared shake, weapon trails, anticipation/strike/recovery speed ramp, VFX at contact point, secondary motion, layered sound. FE: crit flourish + flash, crit quotes, boss quotes. TW Shogun 2: unique clan strengths, generals with skills, encyclopedia, mission milestones. GC: generals ranks, sub-goals per episode; criticism: rote repetition.

## Progress after compaction (Dec 17)
- Combat camera tightened (dist 11.5, pitch .36, dolly-in on contact); trails normal-blended and wider; dust thinned.
- Dialogue rewritten in natural period voice; Alexander/Tyre oath; Hamilcar's offer and the Hundred and Four; Agathocles' wit; prologue (2 modals); interludes before Halycus and Lilybaeum; FE-style boss meet lines (MEET in 42-combat); duel lines use MEET.
- Library (src/72-lore.js): 52 entries in 6 categories, search, related links, portraits; title button, campaign button, pause menu.
- Ultra graphics: supersampling (prMax), 4096 shadows, denser grass/terrain/flora; ground micro-relief de-gridded.
- Ambience (src/87-ambience.js): wind, surf, cicadas, crickets, birds; -8 dB under music.
- New cue music/war.mp3 (6/8 Andalusian cadence, 87.27 s loop) for War mode when armies are apart (warTense()).
- War AI personalities PERS (car merchant/massing, rom aggressive levies, syr walls+market); town buildings shown as a 4-branch upgrade tree.
- Test bot plays War more like a person (masses before attacking, recruits 2/turn).
