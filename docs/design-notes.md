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

# Quality pass (Reed's Dec 19 phone playtest), started 2026-12-20
Reed approved M1 to M7 up front. Each milestone: plan here, build on its own branch, all checks, code review, merge --no-ff to main.

## Baseline (main at b229860, before any change)
- Story bot, Veteran, path 0000000: all 7 won. Turns: Beach 7, Eryx 3, Halycus 4, Lilybaeum 6, Landing 4, Tunis 4, Carthage 7.
- Story bot, Veteran, path 1111111: all 7 won (Tunis on the second try). Turns: 6, 16, 5, 11, 3, 3 (lost) then 4, 8.
- Story bot, Companion, 0000000: won 1 to 5, lost Tunis three times. Companion, 1111111: stalled on the Beach at turn 25.
- Perf probe (checks/perf.js, high quality, SwiftShader at 640x400): Walls of Carthage 255 draw calls, 2281k triangles, 578 ms a frame; War large island 69 draw calls, 2183k triangles, 387 ms.
- Screenshots: tools/scenes.py (dialogue, map, selected, forecast, cutaway, enemy phase, War map, town) at 390x844 touch and 1600x900 mouse.

## M1 plan: phone layout and readability (branch fix/phone-hud)
New module src/84-hud.js (after 83-phone.js, wraps in place) plus small CSS and shader edits.
- Portrait phone top: one slim bar the width of the screen. Row 1: turn and weather, objective on one line (tap for the whole text), the four icon buttons. Row 2: command diamonds, momentum, drachmae, and the boss as a name and a thin bar. About 74 px instead of about 125. Hints and the "While you waited" report sit under it.
- Unit card folded (default on a phone) is one line: icon, name, level, strength, command cost, chevron. Tap to unfold for stats and standing orders. Action buttons stay where they are.
- Town panel on a phone is a bottom sheet over the map with a drag handle: drag up to expand, down to close; a tap on the map above closes it.
- bigBanner notices are short single-line toasts (Need 2 command), under the top bar, 2 s. Victory, Defeat and big moments keep the large banner.
- Unit markers drawn on the 2D overlay (no draw calls): a badge per company with a side-coloured ring and a type icon (pike, spear and shield, sword, bow, sling, javelins, horse, chariot wheel, elephant, engine), a thick strength bar with morale under it, level pip. Menon: larger gold badge with a star and his name, plus a gold ground ring from the terrain shader.
- Threat fills: enemy reach (danger toggle, enemy tapped) and attack reach drawn at half the old opacity with a thinner edge; danger stays behind the eye button.
- Floating combat text and intent numbers: heavier outline, 6 px gap when stacked, at least 1.6 s on screen, nothing under 11 px on a phone.
Proof: overlap.js and hudclash.js at 390x844 and 844x390 on battle, selected, forecast, town, War; screenshots before/after; adv, fuzz, 3 war games, campaign Veteran both paths (no rules change, but HUD wrappers touch renderCard and bigBanner).

### M1 result (merged)
- Done as planned. Review fixes: full objective on tap (two-line toast), outline on DESTROYED/FLANK/rout text, sheet heights in px (iPhone Safari vh), desktop toast under the boss bar, card warning for enemy intent, cached badge fonts.
- Map share at 390x844 with nothing selected: top bar 76 px, so about 91% of the screen is map (End turn floats over it). Before: about 125 px of panels plus the boss bar.
- overlap.js, hudclash.js and fontsize.js clean on all eight screens at 390x844 and 844x390; desktop 1600x900 clean, toast under boss bar checked by eye.
- adv 10/10, fuzz 0 errors (story and war), old save from b229860 opens and plays.
- Bot: Veteran 1111111 won all 7. Veteran 0000000 won all 7 with Tunis on the third try. A second run of each side by side: main itself lost the White Tunis three times (Menon killed by Naravas), and so did this branch. No rules changed in M1; the bot's story results swing from run to run, and Tunis is the weak spot. M6 should look at Tunis on Veteran.
- War: 5 of 6 games won (one loss to Syracuse on towns at turn 16; a rerun won at turn 15). Baseline 3 of 3.

## M2 plan: every line in Reed's voice (branch feat/voice)
- docs/voice.md: the house voice (rules, habits to kill, the people, history).
- checks/voice.js (node, uses acorn from devDependencies): parses every src/*.js and 00-head.html, pulls out every string a player can read (dialogue lines `{ c, t }`, UI text, HTML text, titles and labels), and fails on dashes (number ranges excepted), semicolons, colons in dialogue, mid-sentence colons, the banned words, "not just X but Y", and more than a dozen "sir". `--list` prints all of them. Added to tools/premerge.sh.
- Rewrite by area, each file read whole: the Library (72-lore), Act I and camp (60-modes), Act II with barks, boss and duel lines (74-act2, 42-combat, 79-duels), unit and building text (71-info, 10-core), War (65-war, 66-wardepth, 68-deeds, 90-main, 00-head), and rules and HUD text (50, 55, 56, 57, 70, 80, 82, 83, 84 and small ones).
- Strings that code matches on (Victory, Enemy phase, "Means to", "Tap again to march", order names whose first letter is drawn on the badge) change together with their matcher or not at all.
Proof: voice.js PASS; build; adv, fuzz, firstrun (word counts), overlap and fontsize on dialogue, camp, town and forecast screens at 390x844; bot campaign both paths (text only, but the bot runs every modal).

### M2 result (merged)
- 1,734 player-facing strings, all rewritten by area against docs/voice.md; voice.js PASS (it found 106 hard findings before). "sir" is down to 2 in the whole game.
- Fixed facts while there: Friend of the King pays 100 drachmae (said 10), market and harbour incomes shown in drachmae, Polybius described (did not watch) the legion beating the phalanx, Agathocles' return to Syracuse dated right, spy event says a third (code takes 35%).
- Checks: adv 10/10, fuzz 0 errors story and war, duels 10/10, warwin 10/10, deeds 9/9, pace 11/11, firstrun all pass (94 words on screens before the first order), old save opens, overlap and fontsize clean on dialogue, forecast, town, camp and the Library at 390x844.
- Bot: Veteran 0000000 all 7 won (Tunis second try), 1111111 all 7 won first try. Companion as before (hard: stalls at Eryx path B, loses the Landing or Tunis on path A). War 3 of 3 won.
- Before and after, for Reed:
[Act II / barks]
BEFORE: Hanno: "My beast has killed better men than you, and he has never once been tired."
AFTER: Hanno: "Mind the tusks, Macedonian. This elephant has killed better men than you."
BEFORE: "Tell him yes. A man who abandons one master will abandon two, so we'll keep him where we can see him."
AFTER: "Tell him yes. Then put two men on him who don't sleep."
BEFORE: "Harbour stairs again, {H}. Every city in the world forgets to guard its harbour stairs."
AFTER: "Harbour stairs again, {H}. I brought the Campanians. They're good at stairs."
[Rules/hints]
BEFORE: Level ${lvl}. The company has fought enough to learn something. Choose what they make their own; it stays with them for the rest of the campaign.
AFTER: Level 3. Pick a doctrine. They keep it for the rest of the campaign.
BEFORE: ${name} battered the gate: ${n} damage, and it gave way.
AFTER: ${name} hit the gate for ${n}. It broke.
BEFORE: Every general has his habits. Fight Bostar once and you will know his.
AFTER: Bostar fights the same way every time. Duel him once and you'll see it.
[Act I]
BEFORE: He'll talk, sooner or later. They always talk to the man who spared them.
AFTER: He'll talk. Give him a week and some decent wine.
BEFORE: Kings remember the men they raise. They remember the ones who disappoint them even better. Ask Philotas. Oh, you can't. He was stoned to death in Drangiana.
AFTER: Kings remember the men who let them down. Ask Philotas. Oh, wait. You can't. They stoned him to death in Drangiana.
BEFORE: Ten years ago, at Tyre, I found Carthage's envoys hiding in the temple of Melqart. I let them go home and told them I would follow. I keep my promises.
AFTER: At Tyre I caught Carthage's envoys hiding in the temple of Melqart. I sent them home and told them I'd follow. It took me ten years and a fever that should have killed me, but here I am.
[War]
BEFORE: Walls cost 30% less: Syracuse is the best-fortified city of the Greeks.
AFTER: Walls cost 30% less. Dionysius walled in the whole plateau above the city.
BEFORE: A scarred Oscan officer and three hundred swords have walked in from the hills. Their last employer stopped paying. Yours, he says, looks like a man who pays.
AFTER: An Oscan captain has walked in from the hills with three hundred men. Their last employer stopped paying them. He wants 1,200 drachmae to sign on with you.
[Units]
BEFORE: Active, 2 momentum: troops in radius regain 40 morale, and routed units return to the line.
AFTER: Active. 2 momentum. Companies in the command circle get 40 morale back. Routed companies return to the line but can't act this turn.
BEFORE: Four-horse chariots. Deadly on open plain, useless in forest or hills.
AFTER: Four-horse chariots. +15% attack on plain and road. They can't enter forest, hills or marsh.
BEFORE: Carthage's recruiting officers ranged from Spain to Gaul to the Balearics. An army bought with silver went home when the silver ran late.
AFTER: Carthage hired soldiers in Spain, Gaul and the Balearics. When the pay ran late, mercenaries went home or mutinied.

## M3 plan: graphics (feat/graphics)
What the baseline shows (tools/looks.py, every chapter at 390x844): the ground is one flat mustard-beige everywhere, washed out by day and orange in mist, with the hex grid printed on it; night is a dark navy where units and ground disappear; trees are round green blobs; every Macedonian soldier wears a bright magenta tunic, so companies read as toys rather than men in bronze and linen.
Three parts, each in its own files so they can be built side by side:
1. World look (20-gfx.js light, sky, fog, post grade and time of day; 21-world.js terrain shader and ground colours; buildWater in 20-gfx.js). Warm Mediterranean grade with cooler shadows, so sunlit ground glows and shade reads blue-grey. Each chapter's time of day gets its own clear mood (dawn gold, midday clean, dusk amber with mist, night blue moonlight that still shows units). Ground variety from large-scale noise: dry straw grass, green scrub patches, red Sicilian earth, pale limestone, darker farmland, sand, and wet darker mud in rain. No visible tiling at battle height. Water: shoreline foam, shallows over fords lighter and visibly crossable.
2. Vegetation (24-veg.js): olive with a gnarled trunk and silver-green clumps, umbrella stone pine, narrow cypress, holm oak, lentisk scrub, dwarf palm, reeds, rocks. Same or fewer triangles per instance.
3. Figures (30-figs.js and the figure part of 22-mat.js): better proportions, linen cuirass and bronze helmets with crests, team colour on cloak, crest and shield emblem instead of the whole tunic, shield devices drawn in the atlas, better horse anatomy, plumes and cloaks that move, more variety in a company.
Budget, measured with checks/perf.js on Walls of Carthage and the large War island (baseline at high: 255 draw calls, 2281k triangles, 578 ms; War 69 calls, 2183k triangles, 387 ms in SwiftShader): no more than 5% more draw calls, 15% more triangles or 10% more frame time. If Ultra needs more, Ultra gets it and High stays in budget.
Proof: looks.py before/after at 390x844 and 1600x900, scenes.py screens with CHECKS=1, perf.js before/after, premerge (build, adv, fuzz, oldsave, voice, bot campaigns, 3 War games), code review.

## M3 result (merged)
- World look: new time-of-day presets (gold dawn, clean blue midday, amber dusk, readable blue night with torch pools), a tone curve that keeps colour, cool shade and warm light, sun glow in the sky, distance haze. Ground patches over several hexes (bleached and golden grass, green maquis, red earth, pale limestone), softer hex lines, damp green river banks, paler stony fords with white water, flow on rivers. Mist reads lilac-grey, rain slate.
- Vegetation: olive, stone pine, cypress, holm oak, lentisk, dwarf palm, reeds and limestone rebuilt with real silhouettes, on fewer triangles.
- Figures: bronze helmets by culture with crests, linen corselets, natural-dyed tunics that vary man to man, team colour on cloaks, crests and shields, shield devices (Macedonian star, Roman thunderbolt and others), new horses and elephants, cloak and crest sway.
- Perf (SwiftShader, high): Walls of Carthage 255 calls, 2281k tris, 562 ms before; 255 calls, 1946k tris, 542 ms after. War large 71 calls, 2069k, 382 ms before; 73 calls, 1490k, 297 ms after (the War map is random). Ultra Carthage 944 ms to 957 ms with fewer triangles. Torchlight is compiled into shaders only on night maps.
- Checks: adv 10/10, fuzz 0 errors story and war, oldsave pass, voice pass, overlap/hudclash/fontsize clean on all 8 screens at 390x844 and 844x390. Veteran both branches all 7 won first try (a: 6,4,3,8,3,9,7; b: 6,7,4,14,10,13,11). Companion as before (a loses White Tunis; b stalls at Eryx). War: Carthage won 18, Syracuse won 23; Rome side by side, main W/L/stall, branch W/W/stall plus W21 and L32: the bot's usual variance.
- Review findings fixed: rain/storm/mist desaturation restored (a line had slipped into a comment), river flow continues to the map edge and never cancels to zero, torch code gated to night maps (uniform budget on older phones).
- Left for later: elephant tower is a plain box; mist is subtle now; storm shade has a slight purple cast.

## M4 plan: battle animations (feat/battle-anim)
What the baseline shows: a strike is one lunge of the whole company and a generic hit flinch; every type fights alike. The cutaway camera can end up inside a rock or tree (it checks companies and hex types but not scattered rocks and trees), and in portrait the letterbox bars leave a black band at the bottom. The setting is Every attack / My attacks / Off, default Every attack, which slows the game.
Two parts, built side by side in separate files:
1. Strikes (figure animation in 40-view.js, figure shader poses in 22-mat.js, impact effects in 41-particles.js and 42-combat.js, animStrike in 50-rules.js). Each blow has anticipation, strike and recovery. Pikemen lower pikes and the phalanx pushes forward in step; hypaspists close and bash with shields; cavalry come in as a wedge and hit with a visible impact; archers, slingers and javelins loose volleys that arc and land; elephants and chariots crash in. Hit-stop scaled by damage. Varied staggers and falls, dust and debris, and a routed company scatters.
2. Cutaway camera and setting (camera code in 40-view.js, doAttack in 50-rules.js, the menu in 60-modes.js, settings load in 90-main.js). The camera tests scattered rocks, trees and buildings as well as companies, never sits inside or behind one, keeps both companies in frame, and in portrait fills the screen with no black band. Setting: Always / Big moments / Off, default Big moments (a kill, a critical, a duel, a blow by or on a general or a boss). Whether a blow is big is decided from the same dice the blow then uses, so the forecast still matches the dice. Saved settings from older builds still load (Every attack becomes Big moments once, My attacks becomes Big moments).
3. Barks: a short line from the striking company in the cutaway, picked by unit type and situation (charge, kill, critical, hurt, rout, counter, against a general), in the house voice (docs/voice.md).
Proof: scenes.py cutaway at 390x844 portrait, 844x390 and 1600x900, a few cutaways per unit type, the rock case, adv check 3 (forecast matches dice), premerge, code review.

## RESUME HERE ("continue the quality pass")
- Merged to main: M1 (fix/phone-hud), M2 (feat/voice), M3 (feat/graphics).
- STOPPED HERE (Dec 20): M4 is built on feat/battle-anim (pushed, commit 4b57910) but not merged. Done on the branch: strike animations per unit type, hit reactions, volleys, hit-stop, rout scatter; cutaway camera clear of scenery and full-screen in portrait; Always / Big moments / Off (Big moments = kill, critical, duel, blow by or on an enemy general); soldiers' lines (src/46-cutaway.js). Agents' own runs: adv 10/10, fuzz 0, duels, pace, cutset, cutdice pass, Veteran both paths won.
- Next for M4: run tools/premerge.sh in full (it was stopped part way), a code review of f998cef..feat/battle-anim (it was stopped before reporting), CHECKS=1 scenes.py and checks/cutcam.py at 390x844, 844x390, 1600x900, fix findings, merge --no-ff to main, push main and main:claude/awesome-feynman-yipwdw. Then M5 to M7 in order.
- tools/looks.py W H OUT [chapters] shoots every chapter's look; good for any visual milestone.
- Tools for every milestone: `tools/premerge.sh OUT` (all checks and bot runs, prints a summary; `quick` skips the bot), `CHECKS=1 python3 tools/scenes.py 390 844 touch OUT phone-` (screens plus overlap, hudclash, fontsize; repeat at 844 390 and 1600 900 mouse), `python3 tools/run.py @checks/perf.js` (draw calls and frame time).
- Set `CHROME=/opt/pw-browsers/chromium` in a cloud session; run `npm install` once (three and acorn).
- The bot's story results vary run to run, even on unchanged main (Tunis on Veteran is the weak spot). Compare against a main run made the same day, side by side, before blaming a change.
