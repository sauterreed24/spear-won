# Decisions

Design and technical calls made without stopping to ask, with one line of why. Newest at the bottom.

## December 2026: setup, R1 and R2

- **Merged `plan/godot-rebuild` into `main` as asked.** Its history carries one commit from the Unreal plan whose files a later commit removed, so the merge adds nothing from it. No other branch was touched.
- **Godot 4.7.2.** Reed asked for the latest 4.7.x. 4.8 stable is also out; moving up is a small step we can take at the start of R3 if it brings anything we need.
- **GUT 9.7.1 for tests** (MIT, vendored in `game/addons/gut`), because it runs headless from the command line with no editor.
- **Rules data comes straight from the web build.** `tools/godot/extract_data.js` evaluates the web build's tables and writes `game/data/rules.json`, so balance numbers are identical and can be edited as text.
- **Rules and view are separate.** The rules run synchronously and emit events; the view plays them back. This keeps tests fast (a bot game takes half a second) and lets R3 replace every visual without touching a rule.
- **Same save format as the web build**, field for field, so an old campaign save opens in the new game (there is a test with a real web save).
- **Bostar's scythe ability stays off.** In the web build it never fired (the code checked a list that didn't exist). Turning it on would change Chapter I's balance; that belongs to R4's depth pass if at all.
- **The bot counts flanks when judging danger** (melee threat x1.3). Without it the bot left Menon where two companies could flank him and lost on Recruit. It now wins every Recruit and Veteran game it plays and about half on Companion, which is where Companion should be.
- **Web build is single-threaded Compatibility** into `dist/new/`, committed as plain files (not Git LFS, because Vercel serves what is committed). It is about 40 MB, mostly the engine.
- **On phones the camera looks along the field** so its long side runs up the screen, and the interface scales so text is never smaller than a 440-point-wide layout.
- **Dialogue advances on a click or tap anywhere**, not only on the box, as in the web build.
- **Stand-in figures, not boxes.** R2 draws each company as small figures in formation, coloured by faction and shaped by kind (spear, pike, sword, bow, javelin, rider, elephant), so the rules can be played and judged before real models arrive.
- **No TurboSquid assets.** Its licence restricts use in web builds, and we ship a web build. See `docs/shopping-list.md`.
- **Fonts: Marcellus SC and Alegreya Sans**, both under the SIL Open Font License, which allows shipping them inside a paid game. Licence texts sit next to the fonts.
- **Fonts are plain files, not LFS.** They are under a megabyte, and this cloud session can't reach GitHub's LFS server yet. Models, textures and audio for R3 will need LFS, so that access is the first thing to sort out.
- **No `m1` release yet.** GitHub refuses release creation from this kind of cloud session. The Windows build exports fine (`tools/godot/export.sh windows`); it goes on a Release as soon as a session is allowed to make one. Until then the web build at /new/ is the way to play.
- **No purchases, ever** (Reed, Dec 20). He first approved the paid list, then decided the game is made without spending anything beyond his Claude subscription. The paid list and the buying checklist are retired; `docs/free-assets.md` replaces them.
- **Blender in the cloud is the art studio.** It installs from PyPI and runs headless, so models are built by scripts in `tools/art/` and can be rebuilt any time. This keeps the "real rigged, textured, animated models" rule without buying packs.
- **Soldiers start from MakeHuman bodies** (MPFB2 assets are CC0). One shared rig, so every animation fits every man.
- **Materials, skies and animations from CC0 libraries:** Poly Haven, ambientCG, Quaternius. Their sites have to be allowed on the cloud machine's network.
- **No commissioned armour.** The Carthaginian kit gets modelled in Blender like everything else.
- **Steam's $100 fee is flagged for R6.** It is the one cost the plan can't avoid if the game goes on Steam; it's Reed's call then.

## December 2026: R3a, smooth and real

- **Soldiers are drawn as crowds, not as scene nodes.** Every man of one kit in one company is a single instanced draw, skinned on the graphics card from a baked animation table. R2 drew each stand-in soldier as eight shapes (about 800 draw calls); the crowd draws 300 real men in about 160.
- **Quaternius base body over MakeHuman for now.** Its skeleton matches the free Universal Animation Library (two packs of motion-captured clips, CC0), so every clip fits every man with no retargeting. MakeHuman stays an option for faces and named characters later.
- **Soldier state lives in a float texture, not instance data.** The web renderer stores per-instance custom data at half precision, which garbled clip numbers and start times; a small float texture read by instance number avoids it on every renderer.
- **Two detail levels per soldier.** Companies far from the camera swap to a lighter body and kit (about 1,300 triangles a man instead of 4,200). The switch distance depends on the graphics setting.
- **Weapons ride on virtual bones** (spear, pike, javelin) with a per-clip mode: upright at rest, levelled to fight, raised to throw. Following the raw hand made spears twist with the wrist.
- **Graphics settings: Low, Medium, High,** picked from the machine (web, Intel and software renderers start on Medium) and changeable on the title screen. They set anti-aliasing, render scale, shadow detail and soldier detail distance. F3 shows the frame rate.
- **The camera tilts with zoom:** steep for the overview, close to the ground and looking along the lines when zoomed in, so the men are seen from the side.
## December 2026: R3a environment

- **Ground is a splat of photo materials, not per-hex colours.** Hex borders blend over about two metres with noise, so the field reads as land; the hex grid is drawn on top in the shader and stays faint.
- **Water depth is baked from the ground, not read from the depth buffer,** so the sea looks the same on the web renderer as on Forward+.
- **Trees thin out in front of the fight** with a screen-door dither (near the lens, and round the line from camera to the point it looks at), so close-ups never lose the soldiers to a canopy.
- **Forest hexes carry three or four smaller trees at the edges,** so a company inside stays readable from the tactics camera.

- **The horse is modelled by script, not taken from a pack.** No free horse matched the soldiers' style and rig budget, so `tools/art/horses.py` builds one in Blender (body, tack, bone weights, and every gait made by procedure with planted hooves). Six coats and random markings come from each horse's seed.
- **Riders sit in a seat that moves.** The horse bake writes where the saddle is on every frame, and each rider is placed there every frame, so he rises and falls with the gait and leans back when the horse rears. The rider's legs come from a riding pose built in the soldier bake; his upper body plays the usual clips.
- **Companies that march one after another march together.** Standing orders and advancing lines used to move one company at a time; now they start a beat apart and move at once, which cuts the wait between turns.
- **Exit cleanup lives in an always-loaded node.** Freeing the shared soldier data before shutdown fixed a crash on quit that also hit the test runner.
- **The web build now carries the soldier and horse data files** (the export filter lists them; they are raw binary tables Godot doesn't import on its own). The web download is about 86 MB of game data plus 40 MB of engine. GitHub refuses single files over 100 MB, so before the web build grows much more it needs splitting (a second pack loaded on demand) or lighter skies and music for the web only.

## R3b

- Campaign before polish: Reed asked for the most fun game, and one polished battle is not a game, so Act I and the camp come before the last coat on the Beach.
- The camp sits over a live view of the next battlefield with the enemy in place, so choosing who marches is planning against what the scouts see. A "Look over the field" button hides the camp and frees the camera.
- A lost battle restores the campaign from the camp save before counting the defeat, so a company's levels and doctrines can't be farmed by losing.
- Eryx's road choice happens in camp before the march, as in the web build; the storm road rebuilds the backdrop so you see the walls you chose.
- Act I's end is a stopping point until Act II lands; the save stays at chapter 5 and carries over.
- Duels come across now (R3d brought forward): three rounds of strike, feint and guard, a tell that's honest most of the time, a point of momentum for a sure read, and each general's habit learned by fighting him and kept across campaigns. It gives Menon's turn a real choice next to a general: duel him for big damage and a known habit, or hit his company normally.
- Enemy companies with no target in reach now walk by real path distance, not straight-line distance, so they find fords and gates instead of waiting on the bank opposite you. The Halycus is the battle this changes most: Gisgo's chariots come through the water, which is exactly the fight the chapter's lines promise.
- An army reduced to Menon (and engines, and routed men) has lost. Without this a player could hide Menon in woods the enemy can't enter and stall forever.
- A garrison that outnumbers what's left of the attack two to one after turn 8 sallies out. Sieges no longer end in a staring match.
- Engines close on a gate by straight-line range, not walking distance. The walking change for fords had left Diades' engines parked one hex out of range at Lilybaeum, so the gate took 17 turns; now it falls around turn 5 and the fight is for the city.
- Speaker portraits are painted as Attic red-figure vase heads (clay figure, black ground, relief line, added white for grey hair, added colour for crests). The models are realistic, but portraits sit in the glazed-pottery interface, and the period's own way of drawing a face beats a low-detail 3D bust. They're SVG built from parts, so a new character is one line.

## R3c

- Act II ports the web build's three battles, interludes and epilogue as written, with the Act II general stats (Hanno 480 hp, Bomilcar 380, Naravas and Hasdrubal new). Act I's end now sails straight on to the camp before the Landing; the campaign ends with the Act II epilogue and the title.
- Bomilcar's wing at the White Tunis watches instead of charging: it neither moves nor strikes until one of its companies is hurt, then it all joins in. That is what the real Bomilcar did at White Tunis in 310 BC, it is what his line ("I'll be watching from the right") promises, and it gives the battle its decision: leave his horse alone and fight twelve companies, or hit it and fight sixteen. In the web layout the wing sat on top of the player's corner and crushed the flank; the bot lost Tunis more than half the time.
- The wing stands a hex further back and to the left, so the march on Hanno doesn't brush it. Standing orders, the enemy-intent forecast and the threat display all leave watching companies out, since they won't strike.
- Bomilcar's squadron is called Bomilcar's Guard, so cutting it down doesn't kill the man who writes the letter after the battle.
- The Tunis centre is a level lower on Recruit and Veteran (Lv 7, the web's was 8); Companion keeps its extra elephants at 8. With the wing quiet it is still twelve companies against ten, and the lower level brings the bot to about four wins in five on both story paths.
- A general knocked through both thresholds by one blow now plays both phases at once. Before, the second waited for another hit, so Hanno could stand at a sixth of his strength with Bomilcar still on the field and no reserves called.
- Burning the ships raises every company a level, as in the web build. Keeping the fleet pays 3,000 drachmae and lands marines in Carthage's harbour on turn 3.
- The test bot walks Menon up to a general and calls him out when he is fresh, as the web build's bot did; and a company with nothing else in reach batters a gate. Without that the bot sat under a gate at Lilybaeum with five strength left for thirty turns.

## R3e

- **The War map is Sicily, not a random island.** The grid is laid over the real coast, high ground and rivers, and the towns sit where they stood, so the island reads as Sicily and each pairing plays differently. Macedon against Carthage and Rome against Syracuse start as border wars a few days' march apart. The other four pairings are long marches. It gives the player a reason to pick an enemy: a fast war on the doorstep or a long one across the island.
- **The two seats that aren't at war are walled free cities.** Messana or Syracuse (or Heraclea or Lilybaeum) stand with stronger militia and a wall. A great city now has to be won with a siege or a long courtship, which makes the free seats the prize of the middle game.
- **Macedonian engineers take two turns off a siege, not one.** Macedon's card promised stone-throwers that hit walls three times as hard, but the War map has no gates to batter, so in War the promise did nothing. Now a stone-thrower beside a siege is worth hauling for Macedon, which is the choice that card is selling.
- **Event costs read in the same units as the chest.** The web build checked whether you could afford an event in full drachmae but charged in tens, so the mercenary captain asked when you couldn't pay. Fixed so an event only appears when you can say yes.
- **Sending the deserters back now pays you.** The web build took the ransom from the enemy and paid it to no one. The gold now comes to you, so keeping the turncoats or the ransom is a real choice.
- **Militia who join you by treaty wear your colours.** They kept the neutral tan in the web build, which made a friendly garrison look like an enemy one.
- **A routed company can't take a town.** A broken company running through an open town used to capture it. Now only a company in order can.
- **Guards far from home walk back.** The enemy picked its garrison by who was nearest the capital, even ten hexes away, and those men then stood still wherever they were. Now they march home, so the enemy capital is held and taking it is a fight.
- **A harbour needs the sea next to the town.** "Coastal" now means a sea hex touches the town, since the island's shape makes the old row test meaningless.
- **Roads join each town to its neighbours once.** The web build drew each road twice when two towns were each other's nearest. Fewer duplicate roads keep the map readable.
- **Island sizes count every town.** Small, medium and large mean 6, 9 and 12 towns in all, as the setup screen says, including the four seats.
- **The rest is ported as written:** the four powers' numbers, buildings and costs, wages, income, the enemy's treasury bonus by difficulty, each enemy commander's habits, sieges, supply, unrest, revolts, envoys, founding and the eight events. The test for money runs the web build's own functions on the same towns and companies and gets the same numbers.

