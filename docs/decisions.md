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
- A duel can break a general but not finish him: below a fifth of his strength he gives ground and the battle has to finish him. One lucky duel was ending the Landing on turn 2. Now the decision is when to spend Menon's duel, softening a general before the charge that kills him.
- Winning a duel shakes the general's army: if he loses a quarter of his strength and more than Menon did, every company of his loses heart, those near him most. Since a duel can't kill him any more, this is what makes calling him out worth Menon's turn.

## December 2026: after R3a

- **The web build's last quality pass stays on its branch.** M4 (per-type strikes, a cutaway camera clear of scenery, Always / Big moments / Off, barks) was built on `feat/battle-anim` but not verified when the Godot rebuild took over. The web build is frozen, so it is not merged; its designs and its bark lines carry over to R3c.
- **R3b and R3c run side by side.** One is the place (models, mist, ships), the other the fight (scenes, strikes, barks); they touch different files.

## R3b: the places (walls, towns, light, mountains)

- **Walls are one curtain, not a wall per hex.** Neighbouring wall and gate hexes are joined into runs, the zigzag of the hex rows is smoothed out, and towers stand at ends, bends and every few hexes, because a city wall that steps with the grid reads as a board game.
- **Houses stand on the corners of town hexes.** Each hex keeps a small square in the middle for the company standing there, and neighbouring hexes share the corner houses, so a town reads as streets rather than boxes on tiles.
- **All architecture shares one material and one texture array.** Eight photo layers (ashlar, plaster, whitewash, rubble, limestone, timber, tiles, leather) are laid in each piece's own axes, so a whole city is a handful of draw calls and courses of stone stay level as a wall turns.
- **Gate damage shows on the doors.** Above two thirds the gate is whole, then a leaf splits and sags, then both are smashed, and when it breaks one leaf lies flat in the passage. The player can read how close the gate is to falling without the number.
- **Night is lit by fire, but cheaply.** A few real lights on the brightest braziers (one on Low, four on Medium, eight on High), and every other torch lights the stone and ground round it in the shaders; some windows glow, so the city reads as lived in.
- **Mountains rise as a massif.** Where mountain and hill hexes crowd together the land itself lifts by up to nine metres, peaks and ridges rise from that, and a town or temple among them sits on a levelled shelf near the top, so Eryx reads as a mountain with a sanctuary on it, not three table tops.
- **Each chapter has its own light.** Dawn on the beach, a hard white noon on Eryx, an orange dusk with river mist on the Halycus, moonlight and fire at Lilybaeum, a cold storm with rain and lightning at Carthage. Units keep their rings and banners readable in all of them.
- **Camp tents are drawn smaller than life** so a company standing in the camp hex is not buried under leather.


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
- Wiping out the enemy army only ends a war when they can't pay for a new company in any town they hold. Neighbouring powers were ending wars by turn 7; now a beaten army buys time and the choice is whether to chase the remnants, march on the capital, or squeeze their towns until the money runs out.

## December 2026: R3b, beasts and engines

- **Elephants, chariots and the stone-thrower are modelled by script, like the horse.** `tools/art/elephants.py` and `tools/art/machines.py` build them in Blender, bake their clips and write them as crowd data, so they draw through the same instanced path as the soldiers.
- **Two elephant kinds.** Carthage fields the small African forest elephant with big ears, a mahout and one javelin man on a pad, and no tower (it was too small to carry one). Macedon's elephants are Indian, bigger and rounder with small ears, carrying a tower with a javelin man and a pikeman behind the mahout. Seleucid elephants are drawn as Indian too.
- **Chariots are two-horse cars, three to a company.** The rules text says "four-horse"; two horses keep the hex readable and match what Punic war cars mostly were. The description in the rules should follow.
- **Crews are their own soldier set** (`tools/art/humans.py --crew`): drivers, javelin men, pikemen and engine crew with clips for driving, winding, loading and releasing, so they don't swell the soldiers' animation table.
- **A beast and its crew are one BeastRig.** The beast bakes where each seat is on every frame; the crew are placed there every frame, so a mahout sways with the stride and the tower men fall when the elephant goes down.
- **The engine stands drawn and loaded at rest.** It fires on its first frame of the shot, the crew then wind it back and load the next stone, so the release and the stone's flight line up with the attack.
- **The stone is a single heavy shot with its own arc and dust,** not a volley: one engine, one stone, a thud you can see.
- **Elephant hide and timber get their own shader paths:** cracked, mottled skin with a fine bump near the camera, and wood with grain running along each beam.
- **Tower elephants don't rear.** The African elephant sometimes rears and trumpets as it attacks; the Indian one with a tower gores and sweeps instead, since rearing would pitch its crew off (and the tower can't follow the back's bend that far).
- **The tower and the rider's pad ride on the back's own blend of bones,** the same mix that moves the skin under them, and the crew's seats are baked from that blend. Riding one spine bone left the tower floating off the back whenever the elephant lowered its head to gore.

## R4: depth pass on the story battles

- Story generals command from behind their line. Each holds his ground, falling back out of reach when threatened, until he is wounded, his army has lost its share of companies (a third, three quarters for Ailymas) or the chapter's turn comes, and a banner says when he comes on. Before this every general charged on turn 1 and died by turn 3, so Eryx's hold, the Halycus fords and the Landing's beachhead never mattered. Now the question each battle asks gets asked: break his line to reach him, or play the objective while he waits.
- A general who hasn't come on won't accept a duel. The Duel button shows, greyed, with the reason. Otherwise walking Menon up to him on turn 2 was the dominant play in every battle.
- War's generals are exempt: they're the player's opposite number, not a set-piece boss.
- Eryx A gets waves: Ailymas sends riders up both flanks for the sanctuary door on turns 3, 5 and 7 while he waits below. The battle was a seven-company raid that was gone by turn 2.
- The Landing's late Libyan levies are a level lower (the scout says they don't look keen) and the extra rider only comes on Companion. With Naravas no longer dying early, the battered-army route (Bostar executed, Lilybaeum sacked) was winnable for the bot only three times in ten.
- **Soldiers and horses keep their modelled normals on faces seen from behind.** The baked crowd meshes mix windings, and Godot flips the normal of any back face when culling is off, so most of every man and horse was lit from the wrong side: armies read dark and muddy and a dead horse lying in the sun went black. Undoing the flip in the crowd shader fixes all of it at no cost; re-winding the meshes would have meant re-baking every kit.
- **A tree faded for the camera clears completely in the middle and dithers only at its rim.** The old 92% fade left a scatter of leaf dots on the ground that looked like a rendering fault.


## R4: teaching, pace and deeds

- **Prompts describe the Godot screen, not the web one.** Every prompt was rewritten against what this build shows: gold command pips, the Threats button and its Threat numbers instead of red arrows, special orders as a second button in the forecast, Relieve on the card. A prompt that names a button the player can't find teaches nothing.
- **Standing orders explains Follow only.** The Godot build has no picker for Follow, Advance, Hold and Skirmish; every company you leave alone follows Menon. The prompt says what actually happens instead of naming choices that aren't on the card.
- **No green and red ground arrows.** The Godot build doesn't draw them, so the Ground prompt points at the forecast, which names the ground whenever it helps or hurts a blow.
- **The special orders prompt says the charges need contact.** Shield rush, Wedge charge and Trample only appear when the company already stands next to its target. A player who aims from three hexes away would never see the button, so the prompt tells them to march up first.
- **Prompts sit top left, under the top bar (and under War's treasury bar).** The forecast and chronicle own the right, the unit card the bottom left, so the prompt covers the least of the field and never sits over a button.
- **A prompt counts as seen when it is shown, and goes away at End turn.** As in the web build: no rule is explained twice, and a prompt the player ignored doesn't follow them into the next turn. The Field manual has them all, and a button there brings them back.
- **Seen prompts and deeds live in their own small files in user://,** apart from campaign and war saves, so starting a new campaign doesn't reteach the rules or wipe a deed.
- **Hurry speeds the existing Speed setting by three, and drops close-ups.** It multiplies whatever Speed is set to, only while the computer moves, so the two never fight. It holds for the rest of the battle once pressed, and Space does the same.
- **The same 22 deeds as the web build.** The brief said 21 and the plan mentions sparing Bostar and taking the sea gate. The web list has 22 and no Bostar deed, and the Lilybaeum chapter is being reworked, so the list stays as ported. A Bostar deed is a one-line addition once the sea gate settles.
- **Founding and commander level count even in a lost war.** As in the web build: a player who built two cities earned that, whatever happened to the capital.
- **The title packs Library with Deeds and Graphics with Sound on shared rows,** and drops the build note on short windows, so the menu fits a 720-pixel window with both Continue buttons showing.

## R5: ready for battle

- **Battles open on the enemy, then sweep to your own line.** The old opening framed the whole map from 70 metres up, where no company can be told from another. The first thing a player sees is now who they're up against, and the second is what they have to beat him with.
- **The camera starts behind your army, whichever way that faces,** as in Total War. At Lilybaeum that means looking west. Eryx A turns side-on because the sanctuary stands right behind the line.
- **Camps open toward the camera.** The palisade and tents moved to the enemy's side of the hex, which is where a palisade belongs, so the general in his camp shows.
- **Bronze is drawn as half metal.** True metal only mirrors its surroundings, and from above that is dark ground: shields went black everywhere but at dawn.
- **Trees thin only in front of a close view.** From the overview there's no single fight to clear, and the cleared patch looked like a fault.
- **Tab, F, C, X, U, T.** One hand on the mouse, one on the keys, listed in the Field manual. Enter does not end the turn, since a slip there costs a battle.
- **You draw up your own line before turn 1.** The ground is what the chapter gives you plus one hex round it, never within four hexes of an enemy. The enemy's line is in plain view and Threats shows what it can reach on turn 1, so this is a real answer to a real question: pikes across from the chariots, slingers on the rise, the horse on the open flank. Allies pick their own ground. War mode skips it, since there you place companies by raising them.
- **The fleet lies where the camera sees it.** Galleys were beached stern first, so the hulls run from the waterline out to sea and frame the army from behind. No hull covers a hex anyone can stand on.
- **Burning the ships is a scene, not a line.** It's the boldest choice in the story, so the camera turns its back on the land and you watch the fleet go up before Ptolemy speaks. Keeping it gets the same shot with the oars out.
- **Carthage's quarters feed its defence.** The old finale was break a gate, run up the street, kill Hasdrubal, in 5 to 7 turns. The stables send elephants on turns 4, 7 and 10, the arsenal arms citizens every other turn from turn 4, and the vow at the temple takes a fifth off all damage to the Sacred Band and Hasdrubal. The main street passes none of them, so taking them is a choice and never an errand.
- **Taking all three brings Hasdrubal down with everyone he has left.** Otherwise clearing the city would be the safe answer every time. It also means Menon can only call him out to a duel once he's down or wounded.
- **The stables give you an elephant.** They pay for the detour at once, and an early prize teaches the player to look for the other two. The wall of Carthage really did hold stables for 300 elephants (Appian, Libyca 95).
- **Copper light under the storm.** One flat blue-grey made the city unreadable. The sun has got under the edge of the cloud for the last battle, as the art direction always said.

## R6: the road

- **A road is chosen before the evening's talk and the camp,** so you know what you're walking into when you hire and spend. What it pays goes into the war chest at once.
- **Every road helps with one thing and hurts with another, and says so in the same numbers the battle uses.** A map that hints would make the choice a guess.
- **Companies you get ahead of arrive on turn 3.** Turn 4 was too kind: half the African battles were already won by then, so they never fought at all.
- **The road stays taken if you lose the battle and try again.** The money has been spent by then, and a free second pick would turn the choice into trial and error.
- **The map is painted in code as a red-figure cup:** clay land, black sea, a running key round the rim. It matches the portraits, stays sharp on any screen and adds nothing to the download.
- **Coasts are drawn as they lay in 321 BC where we know better.** The gulf of Utica was still open water, and Carthage stands between two lakes.
- **The web check can open any capture scene in the browser,** so screens deep in the campaign get the same test as the title.

## R7: the men

- **A captain has one trait worth about 8 to 14 percent in one situation.** More would make the roster a lottery. Less and nobody would miss him. It goes through the same list of reasons the forecast shows, so you can see what he's worth.
- **He dies about one time in three when his company breaks.** Half was too often: the bot buried ten captains in seven battles and no name lasted long enough to know.
- **Half the losses heal by themselves.** All of them would keep the old problem. None would punish a player who's already behind.
- **New men cost experience as well as money,** so a rich player still has a reason to rest a veteran company.
- **A winter in Sicily refills everyone between the acts.** Nobody should start Africa crippled by a bad night at Lilybaeum.
- **The wreath goes to one of three companies picked for different deeds,** so it's a choice between a killer, a wall and a survivor. The bonus fits the deed.
- **Marching without answering a captain counts as a no.** Otherwise ignoring him would be the best answer every time.
- **Refusals and broken promises lower the ceiling on morale for the whole battle.** Lower starting morale alone is gone by turn 3.
- **Captains shout at most once a turn and never the same thing twice in a battle.** It should be a surprise each time.
- **No captains in War mode.** Its companies are raised and spent by the dozen.

## R8: any field, any army

- **You see the enemy's army before you buy yours.** Buying blind would make it a guess. He gets a purse a third bigger to make up for it.
- **On Companion his men hit harder and his purse is a little smaller than on Veteran.** Both at once lost the bot 109 battles of 120.
- **You can fight from either end of a field.** It doubles the battles and costs nothing to draw. Crossing the Halycus from the north is the hardest, so the enemy there has 16% less to spend.
- **No walled cities yet.** Storming Lilybaeum needs its own rules about who holds the gate.
- **The frame-rate watch lowers the sharpness of the field first and the graphics level last.** The first is hard to notice in a battle. A level the player picked himself is never touched.
- **The title menu puts the three difficulties in one row.** With a third way to play it had grown past the bottom of a 720p window.
- **A victory stays saved as a battle until you've given the wreath.** Before, closing the game during the talk after a win lost the win.
- **Every company keeps hold of the field it was made for.** One shared field meant an old battle on its way out could write into the new one.

## R9: the sea

- **Ships are hired for one voyage, not built and kept.** A second army of ships would need its own battles. The choice worth having is where to land.
- **You can see everything about an enemy landing: who, where and when.** A raid you couldn't see coming would only teach you to garrison every town.
- **What a voyage costs is certain and shown first.** Only a storm is luck, and you can see the weather before you sail.
- **Carthage sails 12 hexes a turn and everyone else 8.** It's the one power that should feel at home on the water.
- **A pass is always cut to a town that mountains shut off.** 45 of 120 small and medium maps had Messana cut off from the rest, and wars with Rome there ended in a stalemate.
- **The enemy general stays home until turn 9 or until he has an army.** He used to be under your walls on turn 3, before you had built anything. He still fights anyone who comes within his reach.

## R10: shield to shield

- **Being driven back is settled by the forecast, never by luck.** You can plan around it, and the panel is never wrong about it.
- **The blow has to take 30% of a full company's strength.** At 24% it happened in a third of all hand-to-hand attacks and stopped meaning anything. Now it's about a fifth.
- **Friends right behind hold a company up.** It gives a reason to stand two deep, which nothing did before.
- **Officers, elephants and engines don't give ground.** Pushing a general around the map would make him a toy.
- **Stepping forward costs no command but tires the men a little.** The real price is where it leaves them.
- **The enemy makes the same choice.** He steps up unless it means leaving better ground or facing three companies.
- **On Companion the Beach hits 2% harder.** The new rule had made the hardest level easier for the bot, from 33 wins in 60 to 44. It's back to 31.

## R11: every people its own soldiers

- **Macedon wears purple, Carthage red.** The two sides you see most often must never be mistaken for each other.
- **The Sacred Band keeps white and gold in any army.** They were the citizens of Carthage and should look like money.
- **Gauls fight bare to the waist, each man in his own check.** Ancient writers say so, and nobody else on the field looks like it.
- **The Roman lines differ by armour:** a square chest plate, then mail, then mail with a long spear and a pale shield. You can see which line you've reached.
- **Silver Shields and hypaspists differ by metal.** Silver faces and gilded helmets for the veterans, purple faces for the rest.
- **Clothes hide the body under them.** Hips and thighs used to push through tunics in motion.

## R12: Rome's war

- **Every capital has two ways in that share no hex.** One company in a gap should cost the attacker a detour, never the war.
- **Filling in the sea for a road costs four times what cutting a mountain does.** The island keeps its shape wherever it can.
- **First companies spread out until everyone has a place.** A cramped capital was a hidden handicap that no player could have known about.
- **Stepping through costs no command, but the men who come out are done for the turn.** Rome's strength is depth, and it has to be paid for with companies.
- **Only hastati, principes and triarii do it.** Every other army still has the ordinary relief, which takes command and the whole turn.
- **The enemy's Rome sends in a fresh company once the one in front is under 60% and clearly worse off.** Sooner than that, he'd waste the first line.
- **The elephants stay under 7,000 faces.** Their fault was the shape, and more faces didn't mend it.

## R13: the general's hand

- **Momentum also comes from the first flank or rear attack each turn.** Kills alone gave it to whoever was already winning.
- **Each command once a turn.** Otherwise the best one is the only one.
- **Every tree ends in one of two.** A general who can have everything has nothing to decide. Taking points back in camp is free, so trying things out costs nothing.
- **A company chooses from its own pair, and the pairs never change.** It used to be offered two at random, so you couldn't plan. Changing your mind costs 600 drachmae.
- **Companies from older saves keep what they learned,** even where it isn't in their tree.
- **Turning on the spot is free.** Paying command to look at the enemy was never an interesting price.
- **A shield wall has no flank.** It gives up its blow and its march for the turn, so it should be worth it.
- **Taking a second look at the forecast never rolls a die.** The special orders sit in the forecast as switches and the numbers change as you press them.
- **Town panels open on the left.** End turn stays in reach on the right.
- **Icons from game-icons.net.** They're free for a paid game if the artists are credited, which the title screen does.

## R13: The land

- **The grass follows the camera.** One patch wraps round the view, so it stands thick wherever you look and costs the same on every map.
- **Roads join up.** Loose road hexes are linked into one worn track that leads somewhere, because broken stretches looked like stains.
- **The reach has one bright border and hardly any lines inside.** You're asking how far they can go, and the edge is the answer.
- **The camera sits lower at the distance most turns are played.** You see the men's fronts and the country behind them instead of the tops of helmets.
- **Reach goes back to a filled tile for each hex** (this replaces "one bright border"). Reed plays by picking hexes, and he shouldn't have to count them himself.
- **Men are drawn up to a third larger when the camera is high.** True scale is right close up and unreadable from where orders are given.
- **Builds are judged in motion in the browser, next to the old web game,** because still pictures hid how the marching looked.
- **The game is handed over as a Windows download on GitHub, not a website.** It is private, free, has no visit limit, and shows the full graphics. Pages would need the repo to be public.
- **The game is played from a link in the README, on GitHub Pages** (this replaces the Windows download as the main way in). Reed didn't want to download it, and chose to make the repo public so the page is free.

## R15: quick on a laptop

- **Work out once what never changes.** The ground, seen from above, is one painted picture for each battle. High on the Windows build still works it out live.
- **The browser starts with the cheap edge smoothing and earns the dear one.** A slow first minute is worse than a slightly softer edge.
- **A lighter picture that buys no speed is given back.** Then something else sets the pace, such as a browser saving the battery.
- **Charging on costs two momentum, once a turn for each company, and it can't march again.** It should be a bold stroke, with the men left tired and out ahead of the line.
- **Only the player charges on.** Momentum is Menon's, and the enemy has none to pay with.

## R16: no waiting, no freezing

- **Judge smoothness by the longest picture, not the average.** 50 a second with a half-second freeze is worse than a steady 40.
- **The browser build runs on our own engine build.** Stock Godot compiles four forms of every shader up front and the rest in the middle of a fight, and no setting changes that. The patch is small and `engine/web/` can rebuild it. Windows stays on stock Godot.
- **A loading card before every battle.** A few seconds of waiting where it's expected beats a freeze in a charge. The card carries tips that are true to the rules.
- **The title is a painting, not a live battlefield.** The menu comes up at once and the laptop stays cool.
- **The picture is only made finer between battles.** Changing it mid-fight is itself a hitch.
- **The page plays the music.** The engine unpacks a whole track in one go, and the game stands still while it does.

## R17: the title, the camp and the towns

- **The camp's list and sheet stand at the sides and the middle stays open.** The army is already on the field behind, and it's the best thing we have to show.
- **The camera picks its own side of a company:** in front if it can, with the sun on the men and no wall or neighbour in between.
- **Resting a company takes effect on the field at once,** so the line you see is the line that marches.
- **The scouts' count only shows who stands on the field now.** Companies that arrive later in a battle stay a surprise.
- **Town orders are sorted by what you can do now** instead of by kind of building, because that is the question the panel is opened to answer.
- **A new campaign warns before it replaces the old one.** It used to go without a word.

## R18: never stuck

- **The show never holds the rules.** If a step of the show fails, the turn goes on without it. A missed animation is a small thing and a lost war isn't.
- **A choice can't be closed without choosing.** It covers the field, so its buttons have to be on the screen at every size, and a test holds every one of them to that.

## R19: the king on the field

- **You are the king in the opening.** The writers' room had three pitches. This one won because it is one sentence to a friend: you lie there while your generals rob you, and then you open your eyes.
- **The spear is a bet on your own reach.** A short throw is safe and pays little. A long one pays more momentum, and the enemy may get to it first. The red dots are the hexes he can reach.
- **Generals and the king don't fetch the spear.** It costs one of your companies its march.
- **The king's everyday blow is light and his charge is heavy.** An outsider found he could kill a company a turn for nothing and never needed the charge. Now the charge is the strongest blow in the game, and it's the only strong one he has. He may charge after a march, so what limits him is the seven, not the luck of a straight line.
- **A company at the spear stays there without being told, and any of ours can win it back.** Only the first one to reach it has to be a company.
- **End turn says how many will move by themselves, and Hold the rest stops them.** People read "can still act" as "will stand still", and lost archers by it.
- **Being struck down costs two of his seven charges, and kills him with fewer than two left.** With seven battles and one charge in each he could never have run out. Now a careless ride can cost three.
- **A lost battle gives the charge back.** You fight it again, so it hasn't happened yet.
- **His death never ends the campaign.** Morale has a lower ceiling, the talk changes and so does the ending.
- **The enemy's companies are 6 to 16 percent fuller in the first five chapters than in R18,** because the spear and the king both help you and the bot had stopped losing.
- **The king's hour is shown after the result of the battle and before the camp or the act's ending.** You should know you won before you learn what it cost.
- **It is owed until it has been seen.** The debt is in the save, so closing the game on the result panel doesn't lose it, and a battle that was lost never owes it.
- **Its lines are captions with a name over them.** The talk box would cover his face.
- **The king comes ashore empty handed.** He has just thrown his spear, and he is the same man you command a minute later.
- **The king's plumes let some light through.** In their own shade white feathers took the blue of the sky.

## R20: the armies break

Where the rules differ from `docs/r20-the-look.md`, and why.

- **Losing a whole army costs 100 morale and not 120.** At 120 most battles were over by the third turn, before anyone had a chance to use the ground.
- **Companies that are certain to come count from the start.** Otherwise the first five men at Eryx were the whole army, and it broke in two turns with the waves still on the road. They also keep his last company fighting until they arrive.
- **An army of one or two companies fights until the last one is gone.** The one company rule would have beaten it before the first blow.
- **The general's 20 morale to those near him takes the place of the 10 any death costs them.** It isn't added to it, so the number on the card is the number they lose.
- **Engines, the watching wing at Tunis and men who march off unhurt aren't part of an army's strength.** None of them can be routed by fighting them. A bribed company counts as lost, because you paid to have it gone.
- **Our own tents are a camp too, wherever the map already had them.** It gives the enemy the same thing to aim at that we have, and a reason to leave somebody behind.
- **Eryx has a camp on both slopes and no tents of ours.** We climbed up with nothing, and the sanctuary already does that job.
- **What we take from his camp during the battle is paid when the battle is won.** A lost battle is fought again, and it could have been robbed twice.
- **A choice that can't be carried out is closed and says why.** Sending men to a camp nobody can reach would waste the only turn there is.
- **Taking the camp ends the turn at once.** Nothing else in it pays.
- **Companies missing from the next battle are always plain ones, and he keeps five at least.** Elephants, chariots and the Sacred Band are what a chapter is about.
- **The debt is only used up by winning the battle it was for.** If you lose and fight it again, the men you caught are still dead.
- **On Companion the Beach has one more company of Libyans.** Bostar no longer has to be dug out of his fort, and the bot went from winning 25 of 40 to 32. With them guarding the fort it wins 18.
- **A battle saved before this opens with at least 25 morale on each side.** Nobody should load a fight and be told it's over.
- **War keeps its old rules, the general's 35 morale included.** It gets its own milestone.

The general's plans and commands:

- **Companies of ours within two hexes free his men to fight, whatever the plan says.** An army that let itself be hacked down while it got into position looked stupid. The two who run as bait never stop for us, and the thin end only does when we're beside it.
- **His companies take a fifth less while a plan of his is under way.** Battles were over before a plan could come to anything, so holding together had to be worth something. Every blow in these battles also does a fifth less, for the same reason.
- **Men a broken plan hung on do nothing but strike back on his next turn.** Losing 8 morale wasn't something you'd risk a company for.
- **Strikers hit 75% harder on the turn it is sprung, and springing or breaking a plan moves 12 morale.** The design said 25% and 8, and told us to raise it if breaking hinges didn't pay. It still pays the bot about 8 points on Companion, not 15.
- **A plan that dies because its men were killed catches nobody out.** Nobody read it.
- **Hinges in woods are the two hexes his men are in, not the whole wood.** You'd have broken half of them by accident.
- **The hidden reserve comes out on its fourth turn, or on the third if there's a hole in our line or we're close.** Waiting for a gap that never opens is no plan.
- **The envelopment goes when both wings have somebody to strike.** Otherwise one wing charged alone.
- **At Eryx and Lilybaeum "behind the wall" means there's a wall between them and the killing ground.** You can walk round Eryx's wall over the hill.
- **Commands that make companies move farther or hit harder are settled as his turn begins.** The danger display works them out the same way, so it can't be wrong about them.
- **Riders sent in a second time only strike from hexes they could have reached at the start of the turn.** Same reason.
- **A general comes on when he's wounded, when his army is under 35, or when the chapter has a reason.** The turn clock is gone. He's worth watching while he stands there.
- **The Libyans at Halycus, the citizens and the elephants at Carthage have to be paid for.** The companies that used to come up when a general was wounded are gone, except the ones a command brings.
- **Bomilcar's wing defends itself when it's hurt, and comes on when Hanno pays to send for it.** One stray javelin used to bring the whole wing down on you.
- **What he opened with last time is remembered even if you lose.** The rest of a lost battle is forgotten.
- **Marines at Lilybaeum land on the sand.** They used to be put down in the water, and longer battles showed it.
- **The red beads for a chosen company go by his plan too.** They used to show everywhere he could possibly go.
- **A battle saved before this gets a plan at the end of his next turn.** Only companies already out of our sight can go into hiding once a battle has begun.

The boat, the drill, the wagons and the lanes:

- **"It goes home" means the guard company, and the boat can still land.** After two feints the men it drew off walk back to their posts. Taking the sixth company away from a player who used it too well would have punished him for it.
- **Only a guard with none of ours within two hexes goes to look at the boat.** The same rule his plans go by.
- **The sixth company fights from the turn after it lands, and it's lent for the day.** If it had joined the army for good, every later battle would have had to be made harder for it.
- **A wagon stands there during our turn and rolls as his begins.** So you always get one turn to see it and move, and it's the first thing that happens to you if you don't.
- **Anyone caught standing stops the wagon.** That is what makes stepping aside a question: whoever is behind them gets it.
- **Any foot in the wagon's way can lock shields for it, without the doctrine.** Otherwise most players would never have a company that could.
- **His own men get out of the wagon's way, and it stops for woods.** Running over his own bait would have looked like a mistake.
- **The shout takes the company's turn, and riders who hear it go half as far on their next one.** Two hexes back is nothing to a horse that covers seven.
- **Foot means men with shields and pikes for all three.** Javelin men and archers have no ranks to open or to shout from.
- **After the first shout, riders keep clear of foot who are standing too quietly.** They heard what happened to the others.
- **Open ranks take a quarter more from anyone on foot or horseback.** Without that it was always right to open them.
- **A driver judges open ranks as closed, and the danger display says his blow comes to nothing.** He's the one who is fooled, not the player.
- **A chariot that has gone through the lanes can't be turned round by Gisgo's order either.** It would have undone the one good thing about it.

The set pieces at Lilybaeum, Cape Hermaeum, the White Tunis and Carthage:

- **The climbers can open the gate on turn 5, the second turn they're inside.** Waiting two full turns after they came up made it turn 6, and by then the engines had usually broken it down.
- **Daylight gives the climbers away on turn 8.** An unseen company that sat in the town all battle would have been a spy with no price.
- **Nobody can strike the climbers, or be slowed by them, until they are seen.** Hidden men who block a street aren't hidden.
- **Only a company of foot that is ours can climb.** Riders can't, and we don't send an ally up a rope.
- **The ships' stones fall as our turn begins, and the mark can be moved until ours ends.** His men get one turn to walk off it, which is the whole point of marking it.
- **The stones find hidden men and break no walls.** Shooting at a wood you've been watching should pay.
- **An elephant that has nowhere to run stays put and hurts whoever stands in front of it.** It has to go somewhere, and penning one in shouldn't be free.
- **Being trampled doesn't set another elephant off.** One blow, one bolt, so the forecast can be true.
- **Elephants bolt in every story and single battle and not only at the White Tunis.** A beast that behaves differently from one field to the next can't be learned. War waits for R21.
- **An elephant whose heart breaks at the same blow routs and doesn't bolt.** It is already running.
- **Drivers Hold is worth his momentum when a beast is near half strength, not only when it's near breaking.** It is the answer to this, so he should use it for this.
- **The king can jump after marching to the wall, and it ends his turn.** Asking him to spend a turn waiting beside it would give it away.
- **Somebody has to be beside him when either of the two turns ends, and once is enough.** His men came through the wall to him and stayed.
- **While the king lives nobody else may jump.** When he is only out of today's battle, nobody can either.
- **His captains and generals don't go for the king with the rest.** They have their own reasons to move, and a general drawn off his hill for free would be too good.

Tuning by the probes (tables in `docs/probes/r20-*.txt`):

- **Every blow in a story or single battle does 0.45 of what it does in War, not 0.8.** Battles were over in four turns, before a plan could be seen and answered.
- **Blows from the side, shocks and neighbours running shake a line 0.4 as much, and the army loses 1 heart for a blow from the side and not 2.** Slower blows alone changed little, because battles were ending on morale and not on losses.
- **Losing the whole army costs 66 heart and not 100.** An army now breaks when it is beaten and shaken, not when it is a bit over half dead. The last-company rule still ends a battle nobody has broken in.
- **A company nobody is within two hexes of gets some strength back each turn, up to seven tenths.** It is the new decision in long battles: pull a mauled company out, or go after his before it recovers. His worn companies pull out too.
- **An order to the whole of his army to fall back was tried and dropped.** On maps twelve rows deep it only gave us a free turn, and battles got shorter.
- **Calling his plan makes breaking it worth 24 heart and not 6, and makes it cost us 6 and not 16 if he springs it.** Breaking a plan you haven't read is mostly luck, so that is where the prize shouldn't be.
- **A blow from the side doesn't break a plan while he is still drawing up.** Fast riders were breaking plans on turn 1 that nobody had seen.
- **His companies take 0.7 of a blow while a plan of his is under way, not 0.8.** It makes the plan the thing to go for first.
- **The king's charge hits for three ordinary blows, not 2.1, and the bot takes a slightly worse one.** Blows were cut and his charge had stopped being worth a day of his life.
- **From Chapter II his companies are a level up on Veteran too, as they were on Companion, and on Companion they hit 0.91 as hard as ours and not 0.95.** Veteran was too easy (92 of 96) and the two were too far apart.
- **Two of Naravas' riders and two or three companies of Iberians at Tunis come later instead of standing in line at the start.** Reserves make a battle longer and turn it round, and the White Tunis was too hard because everyone hit us at once. On Companion their elephants are two levels lower for the same reason.
- **At Lilybaeum the garrison loses 4 heart when the first gate goes, and 3 a turn from turn 8 once one is down.** It was 10 and then 4 a turn from turn 11. Most of its heart should be lost to fighting.
- **When both armies break at once we don't win it with one company left.** One bot win in 183 came that way, and the design says none should.
- **A scenario that has lost its campaign takes the chapter from the battle when it sets levels.** Reinforcements in a battle opened that way came a level lower.
- **The White Tunis Iberians now come by the road on every difficulty.** They used to be Companion's extra, standing in line.
- **Each lost try lowers his levels by one up to three times, not two.** The fourth try should be winnable.

The break and the pursuit on screen:

- **The camera stays where it pulled up to when an army breaks.** The next thing you decide is who to catch, and you need to see all of them for that.
- **A company leaves 14 shields on the ground at most, whatever its size.** One for every man paved the field and hid the hexes.
- **In the pursuit one press rides a company down, with no forecast.** The result is certain, so there is nothing to weigh.
- **The wind stays up until the pursuit is over, with no music.** The fighting is done and it should sound like it.
- **The ships are aimed from a button over End turn, not from a company's card.** The volley belongs to no company, and it has to be thought of every turn.
- **The king is drawn on foot while he is alone inside Carthage, and gets his horse back when one of ours reaches him.** Nobody jumps a horse off a wall.
- **The first volley from the ships is a whole film and the other five are the stones only.** Six long ones would be skipped.
- **City walls had their battlements on the town side. They face the enemy now.** The ropes at Lilybaeum showed it.

The words:

- **A prompt on the field is one sentence, and the first battle only explains what you need to win it.** The long versions moved to the field manual. Flanks, facing, momentum and the rest come up in Chapter II, ground and special orders in III, fatigue and supplies in IV.
- **The look, the call and the bar each explain themselves the first time they matter.** The look on turn 1, the call from turn 2, the bar the first time it moves.
- **When a battle is lost within three turns of a plan nobody read, two of our men say which plan it was before the defeat screen.** Losing to something you can't name teaches nothing.
- **A second try at a battle opens with two lines about the last one and not the whole talk again.** Nobody wants to hear it twice.
- **Each general is introduced with one habit to watch for, and says something afterwards about how his plan went.** It makes reading him a thing between two people.
- **The marshals argue about the last beaten army in camp.** Perdiccas wants them ridden down, and Ptolemy wants them let go. The choice after the rout should be heard about.
- **The promise to bring down the general now says that he stays behind his line.** It is much harder to keep than it was, and the terms should say so.

After R20 was played through by reviewers, the rules:

- **A charge that reaches men in hiding stops on the last free hex before them and finds them.** If he had struck nobody yet it is a march and costs no charge, because the player couldn't have known and he has only seven. He has had his march, though, and can only strike or charge from there.
- **A company that is shoved or bolts onto a camp or the spear takes it only if it is still there after a turn of its own.** Ground should change hands when somebody means it to.
- **Routed men leave their camp before we choose the pursuit.** Men running away shouldn't be able to hold it.
- **A company that lost its turn by bolting can't be given it back by a command.** Losing the turn is the price of bolting.
- **Striking the gate gives the climbers away.** Everyone on the wall hears it.
- **The promise to bring down the general is also kept by the last company to strike him before he is taken.** If he gets away, only the blow at him that broke his army counts, because then nobody brought him down.
- **Naming a plan rightly takes half the steadiness out of his men at once (0.7 to 0.85).** Calling it pays before you act on it.
- **The forecast counts what breaking his plan would add only once the plan is named.** Otherwise the figure would give the plan away.
- **The danger figure for Menon and the king leaves out lucky blows and second blows, and lets only one company stand on a hex.** It is what he should expect at worst and not a scare.
- **On the hex he already stands on, the danger figure is never lower than the warning at the top of the screen.** The two are worked out differently, and two numbers for one hex would only make people doubt both.
- **A company picks a striking hex that keeps it on the spear when it has one.** Giving the spear up should be the player's choice.
- **In single battles the enemy's purse is 1.1, 1.18 and 1.21 times yours on Recruit, Veteran and Companion.** It was 1.3, 1.3 and 1.22, and the bot had fallen to 12 wins in 40 on Veteran. It now wins 93%, 69% and 38% over 120 battles each.
- **The far end of the Beach got a smaller enemy purse in single battles (0.93), and the far end of the Halycus less help than before (0.9, was 0.84).** The bot found the first too hard and the second too easy.
- **The enemy's companies in the story are fuller (1.22, 1.18, 1.14, 1.06, 1.13, 1.13 and 1.1 by chapter).** The fairer rules had put the bot at 90% of its Veteran battles. It now wins 86%.
- **On Companion the Beach hits harder (1.05, was 0.92).** The bot was winning 28 of 30 there. At 1.0 it won 23 of 30 and at 1.08 it won 13, so 1.05 sits between.

What you see and press:

- **Letting go of a company that has marched never ends its turn.** It waits where it stands and can still strike, because a turn lost to Escape or a click elsewhere feels like a bug.
- **A dropped march can be taken back later only if nothing else on the field has changed since.** Nobody should be able to march, let another company profit from it, and then undo it.
- **Escape and right click do the same thing in the same order: aim, blow, march, company.** One rule is easier to learn than two.
- **A company with no orders left goes dim and wears no Done tag.** The tags piled up where the lines meet.
- **The dead thin to half after one turn, a few after two and none after three.** There is still a price to see, but the living can be told apart.
- **Our rims lean to blue violet and theirs to orange red.** Purple and crimson met in the middle at the height the game is played.
- **The view moves to a company picked from the roll or with Tab only when it can't be seen well already.** It was jumping about for nothing.
- **Turn 1 opens with two seconds on the enemy general, and after that his standard stands at the edge of the screen whenever he is out of view.** A plan you read from him is no use if you can't find him.
- **His standard shows faintly through walls and towers and nowhere else.** It is walls that hide him.
- **While the wax tablet is open the camera stays high over his whole line.** His line is what gives the plan away.
- **A lesson and a spoken line take turns, and a line whose turn has passed is dropped.** Nobody can read two things at once.
- **Cards and the tablet ignore presses for half a second after the last one.** A click meant to hurry a scene can't make a choice.
- **When a company has more orders than one row can hold, the buttons get short, with the sign beside the name.** Two tall rows covered the field on a small laptop.
- **The army bar shows how much a blow would take while it is being weighed up.** The player can see whether it is worth more than the one company he is hitting.
- **The bar's reasons say companies lost and not strength lost.** Wounds never moved it.
- **When Menon or the king goes down, the defeat sheet says who got to him, how many, and which plan was running.** Losing to something you can't name teaches nothing.
- **A missed bonus on the result sheet says it was missed and by how much.** An empty diamond beside "Companies were broken" told nobody what they had missed.
- **Taking back every skill point asks first and stands at the top of the panel, away from Learn it.** One wrong click threw away a player's points.
- **The Library gives the real wings at the White Tunis and says that ours are different.** The battle is alternate history and the entry about 310 isn't.

## R20: seeing the men

- **Walls, houses and trees open up in front of any company we can see, and in front of a hex an order can go to.** The garrisons at Lilybaeum, Eryx and Byrsa were name plates on blank stone. A wall keeps its lowest metre, so it still reads as a wall.
- **Nothing opens over a company that is still hidden from us, and no wall opens during a film.** An opening would give an ambush away, and the films set up their own view.
- **At the Halycus the men give back about four times as much of their own colour at a distance as the light alone would allow, and at dawn not quite twice.** The sun stays low behind the enemy, which Reed likes, but every man was showing us his dark side.
- **Beaten men who have stopped turn for the nearest way off the field, some doubled up, some down with an arm over the face, one in four looking back.** They stood about like men waiting for a ferry. The rules still count their facing as before.

## R20: lessons, first views and warnings

- **Advice comes before lessons.** When there's a way to break the plan he has read, that line shows and any lesson is put away and kept for another turn, because the advice is about this turn and the lesson isn't.
- **One new lesson a turn at most, and none for what he already does.** A lesson leaves when he does the thing, does not come up if he did it first, and the basic ones stop being news after turn 2 to 5. On the first turn only marching is taught.
- **A battle opens on both armies.** The camera tries eleven directions and takes the nearest view with our line below, his front and standard above, and no roof or wood over our men. Drawing up and throwing the spear use the same rule. The Beach is seen along the shore on turn 1, since that is the only near view with both the boat and Bostar in it.
- **A mouse has to be moved before a pursuit card can be clicked.** Someone clicking through the break shouldn't choose by accident. A finger needn't, and the number keys work at once after the half second.
- **"Takes about N off their army" shows from 3 up.** Almost every blow takes one or two, so the line said nothing.
- **One danger figure for Menon and the king.** The top line, the sign over his head and the pointer all use the most that could reach him, or the arrows' figure if that is higher. In 15 bot battles the top line came up 7 times out of 247 looks, against 6 before.
- **Being struck from two sides is taught on the field from the first battle.** It comes up when one of theirs has been hit and another of ours can still reach a different side. It is the main thing to do with an army now, and the forecast's line for it is small.
- **A captured general has his name over him** ("Bostar, prisoner"), because he stands among our own men until the battle closes.

## R20: two sides at once, and a pursuit that can be won

- **Men struck hand to hand from a second side in the same turn take 40% more and lose heart, and twice that from a third side.** It is the same for both armies. Putting two companies on one of theirs should beat trading blows all along the line, and the middle of a battle had gone flat because nobody had a reason to.
- **Locked shields and open ranks are proof against it, and shots don't count.** Someone who sees it coming should have an answer.
- **The general pace of blows went from 0.45 to 0.40 with it.** A lone blow is worth a little less and a second side a good deal more.
- **Breaking a called plan costs his army 16 and not 24.** It was the biggest single drop on the bar, it came in the first four turns, and it left the middle flat.
- **A company that has run counts for 0.7 of its strength on the bar and not half, and losing the whole army costs 70 and not 66.** Breaking a company in the middle of a battle should show.
- **A broken army runs apart, the men in good order fast and the worn ones half as far.** The companies worth most are the hardest to catch, so there is somebody to choose between.
- **A worn company caught is worth half of one in good order, and part of a company is paid as men missing from one of theirs.** Any catch pays something, and the card never asks for more than can be had that turn.
- **Ride them down is closed when nobody can be reached or their next army is already two companies short.** It would cost morale and pay nothing.
- **Tunis has one more Libyan company, and the enemy at the Landing and Tunis is a level higher.** The two-sides rule ended those battles too soon.

## R20: after a fresh player's three battles

The rules:

- **A plan named rightly isn't sprung until somebody of ours could have got to where it is broken, up to three turns later.** Naming it used to be followed by the blow before anyone could march there, and advice nobody can follow is worse than none.
- **When nobody can get there in time, the advice says so and gives the next best thing.** Then no hexes are lit to march to, because the lit hexes would tell him the opposite of the words.
- **An army with 3 or less at the end of either side's turn breaks by itself.** The bar stood at 2 for two turns at the Halycus with nothing left to decide. The bar says so when you point at it.
- **Once a gate at Lilybaeum is down Hamilcar comes to it with everyone in the town, and his men get no more rest or healing.** The end of Act I had been its quietest battle.
- **Hand to hand blows inside Lilybaeum tell for more, ours by 1.4 and his by 1.8.** A breach one hex wide had turned into a queue.
- **Lilybaeum always has a sea gate, and sparing Bostar tells you where it's cracked.** With one way in the middle turns were dull. The town also has one more Libyan company, and its companies are 1.22 fuller and not 1.14.
- **Opening the gate from inside costs his army 12 more than breaking it down and shakes everyone near, and so do the flags.** Sending the climbers had made the bot win less often than keeping them back.
- **Carthage wants terms from turn 14 once a gate is down, 4 heart a turn.** One battle there went past turn 30.
- **On Companion the first try at Lilybaeum is won about 9 times in 16 over 96 tries, and 3 in 16 in the saved table.** The larger number is the one the rules were left on.

What you see:

- **A guess at his plan is saved the moment it's made, right or wrong.** Closing the game used to take back either kind.
- **A company is struck and then falls, in that order.** The rules send the fall first, and the man who struck was never told to go home. The view puts them right, because the breaks, the charges and the clashes rely on the order the rules use.
- **A man more than 8 m from his place when his company stops is put there.** After a break that was cut short he would have run 37 m on his own.
- **When something has to be decided the view goes to it.** That means the men who can be caught, the camp and who can reach it, the ringed ground with our nearest company, and both armies when the spear is thrown. A click on the advice goes back to its ground.
- **Men turned away from the sun keep some light of their own at any distance.** It goes only on their dark side, so those in full sun don't go flat.
- **The sounds of battle come with the art and not with the menu.** The menu is a quarter smaller to download. The march and the horn stay with it because the road map uses them.
- **The page hands its title picture to the game.** It was being fetched twice.
- **The browser build is judged by its longest picture and never by the average.** One picture of a quarter of a second is what the hand feels, and an average hides it.
- **After an order the hexes light up first, then the card, then the rest, each in a picture of its own.** All of it at once was the longest picture of a march.
- **Reading the enemy, weighing up Menon, the advice and the save stand in line, one to a picture.** The old advice stays up for the few pictures the new one needs.
- **The first look at a field is searched for over several pictures, and the camera doesn't move until it's found.** At Eryx, while the spear is thrown, it settles a little closer than it did. The other fifteen views tried are the same.
- **A machine that drops to Low in the middle of a fight keeps its shadows until the next one.** Changing them asked the card for every shader again, half a second at a time.

## R21, War for Sicily

- **The enemy prepares in one town, in the open.** Mules for cutting the island, empty carts for starving you, hulls for the coast, an open gate for bait. You learn his aim by going to look. A list of enemy intentions on the screen would have been a thing to read and not a thing to do.
- **Taking a capital no longer ends a war by itself.** Each power has a will to go on, and losing towns, armies and schemes wears it down until somebody asks for peace.
- **No king's charges in War.** With four to six field battles in a war, seven were never scarce, so they brought no decision.
- **Small is now 24 by 18.** At 20 by 15 there were only three shores far enough from Syracuse to land on.
- **Shores are fixed places and not any beach.** Each one can then offer something, and the ground can be made ready before the game starts drawing it.
- **A company with no order stays with the army.** It used to go at the nearest enemy, so players lost horse and stone-throwers to choices they never made. Hold and Go at them are still there for whoever wants them.
- **No company strikes a town's militia, or empties a town, unless you said so.** The preview runs the same code as the end of the turn, so what it says is what happens.
- **He goes round the free towns in parties of two and three before his first scheme.** He used to call everybody home on turn 3 to prepare one, and sat at Messana behind his own reserve while you took the island.
- **He settles on one road to a town and keeps to it.** Weighing your army afresh every turn sent him to and fro between the two coast roads.
- **Holding only his capital, he waits two turns longer before his first scheme.** The first party on the road goes on to its town, and isn't called home while another sets out.
- **Two towns behind, he comes for the ones you left empty.** Running ahead now costs you garrisons. His money went down, not up.
- **A militia fights from its own streets: horse hits half as hard there and shots a third less.** So a town is a choice between storming it with foot, sitting beside it for three turns, courting it, or paying 1,800.
- **Each horse company bought at Akragas makes the next dearer by a quarter of its price, and one is forgotten every two turns.** The third in a row costs the full price, so Akragas is a good first town and no longer the only one.
- **Kale Akte's free city comes as a town with a market and a company.** It was the weakest shore, and a bare village on turn 3 was worth less than the timber at Naxos.
- **Naming a scheme he has already pulled off makes him hold it a turn longer and halves what it costs you.** Being right should always be worth something.
- **His stores can be taken from two hexes away, by as many companies as he has beside them.** From one hex they were robbed in 7% of ruined schemes, since every company he raised there stood guard by accident.
- **A side down to its last company is warned, and the capital arms two companies of townsmen once.** A war ended with three towns and a walled capital in his hands, and nobody saw it coming. Whoever's turn the last company falls in, that side has the whole of its next one.
- **A destroyed company costs 2 will and a lost general 12.** One point was too small to see on the bar. An army now breaks sooner, so more of the will goes in battles and less in tiredness.
- **The terms cost more than any winner can pay.** You get a third of the table after a narrow war and at most four fifths after a crushing one, so there is always something to give up.
- **A restless town left empty warns you for one turn before it can revolt.** The odds after that went from 12% to 25%.
- **A captured general is replaced by a named second.** Ptolemy was signing treaties from a cell.
- **In War the sun always stands on our side of the mountains.** War borrowed the story's dusk, where the sun is low behind the far bank, and over an island seen from the south that left four pixels in ten of the land black. Dawn is now in the south-east and dusk in the west, both higher.
- **Macedon chooses its beach on a bright morning, whatever hour the war is fought at.** It's the first look at the island. The hours go by in the dark moment while the camp is made.
- **A town keeps its walls round a company and loses its roofs, cut clean.** Thinned roofs left a haze of dots over the men. The walls stay, since a town cut down to its foot looked burnt.
- **A march is drawn on the floor of its hex and not up the cliff behind it.**
- **In War a company's plate is its badge from far off and shows its strength only close to.** Forty bars on one screen hid the men they were about.
- **End turn counts the companies without orders and asks once.** It used to say how many would "move by themselves", which was wrong for the ones told to hold.
- **The view stays where you left it while his army marches,** unless he strikes or takes something. Following every march made people lose their place.
- **An army that's losing breaks sooner.** The pursuit is the best moment of a field battle and too few battles got that far.
- **His extra silver differs for each power and grows more from Veteran to Companion.** The two felt alike, and Rome needs more men to be the danger it should be.
- **Rain, storm and mist in War change the sky as well as the rules.** The line in the news was the only sign of them.
- **The last page can be pressed after four seconds even by somebody clicking the whole time.** It guards against a stray click, and it had been locking impatient people out.
- **The ring round the town he wants, and his road, are thin lines in War.** Broad ones ran up the cliffs like red walls.
- **An empty wood in War keeps its crowns.** Only trees with men behind them go thin. The middle of the screen used to be a bare black patch under every look.
- **Shields left on the field lie in their owner's colours, and none floats.** They were lit from below, so a river after a fight was full of black discs.
- **The arrows of standing orders go straight from hex to hex.** Laid over the crags between them they looked like smoke.
- **The words about a company go away when the pointer moves on to a button.** They used to follow it and stand over End turn.
- **Shields on the ground are scuffed and dusty, and go to the bottom of a river.** In clean paint, a broken army's looked like pink domes floating by the bank.
- **The arrows for what a company will do by itself come a few pictures after its hexes and its card.** Working them out for a big army all at once stopped the game for a moment on every click.
- **War is seen from 16 degrees steeper than the story, close in.** At the old angle the rear rank of a crowded fight stood behind the front one. High up over the island the angle comes back to nearly what it was.
- **Trees in the middle of a fight are drawn at under half their size.** Thin ones still hid the men, and a wood with no trees at all wouldn't look like cover.
- **A company's outline stops where the ground climbs.** It ran up crags and looked like a wall.
- **A click in a crowd goes first to somebody it makes sense for.** With one of yours chosen, that's an enemy it can strike. With nobody chosen, it's one of yours with orders still to take.
- **Alike companies have numbers, and keep them until they die.** A number that changed when another company fell would be worse than none. The only one of its kind has none.
- **The strip has the left edge to itself and the card stands beside it.** The strip used to fold whenever the card opened, so the tile you were going for moved.
- **When a company has more orders than one row can name, the everyday ones become pictures.** Surgeon, wine, hold and the like are on every company and known by sight. Orders about somebody or some town keep their names. Two rows, tried first, covered the field.
- **The bar over a fight goes away while somebody is speaking there.**
- **A town's flag, roofs and outer walls open its page, unless the chosen company could go where you clicked.** They stand up in front of other hexes, and a march there is what was meant.
- **The weather takes two and a half seconds to turn.** It comes between turns, and its skies and mist are made while the war is loading.
- **A war ends in a last throw, not a countdown.** Losing 8 will a turn for holding too few towns was a war won by waiting, with nothing for either side to decide.
- **A last throw can also be called at 30 will.** On towns alone it came up in hardly any war, and a beaten side with half the island has as much reason to risk it.
- **From the second free town a power takes, the two nearest arm.** The opening was the same walk over militia for ten turns.
- **A general shut in behind his mountain goes round by sea with half his men and hits the weakest place in the line with the rest.** Rome used to stand at Messana with twenty companies for a whole war.
- **Slingers and archers on "Stay with the army" keep behind the line, and a company cut to pieces falls back.** They used to walk into ten of his to throw one volley.
- **A scheme that only ran out of days costs him 3 will instead of 6.** You hadn't done anything.
- **The place a last throw is aimed at wears one round mark with a red ring and his road drawn to it.** It uses the sign his stores hang under, so there is never a second one. The words are on it when you point.
- **Your own last throw is on the page behind his face, and only when you can call it.** A button that is grey for twenty turns teaches nobody anything.
- **His ships wait a day when he has just called everybody in.** Both came on the same turn and the ships took the view.
- **A last throw that ran out of days is told in the morning.** The mark used to stay up for a turn after its last day.
- **The top of the screen doesn't say a war is won until the last turn has been shown.** It gave the end away while his men were still marching.
- **The last page tells how a last throw came out before it tells about any scheme.**
- **After the spear the view climbs to the camp, over any hill beside it.** It used to end over the middle of the island and slide back, and on a mountain shore it went through a boulder.
- **A page left open is put away when a question comes up.**
- **An order to march and strike that can't be carried out is refused before it is paid for, and says why.** A stone-thrower was sent to a safer hex to shoot from, and an engine that has rolled can't shoot, so the command was spent on nothing.
- **Men who run into somebody hidden on the way to a blow keep the blow.** They have paid for it and can still strike whoever is in reach.
- **In War only the first read in a duel is certain, then 80%, then 65%.** After the first he drops his habit and hides his hand better. Three certain rounds for 3 momentum had no risk in them.
- **A duel in War costs the general at most 30% of his full strength, and a hurt man hits softer on both sides.** It wounds him and shakes his army. Killing him takes the army.
- **The story keeps its older duel.** With the same seeds Veteran came out the same, but Companion needed 29 tries at Tunis where it had needed 18, and that chapter was already at the edge.
- **The peace table waits for the pursuit, whoever struck the blow and whenever it fell.** The war closed on End turn before the player had been asked what to do with a beaten army.
- **Gates cost 1,000, four turns of what the town will pay you, 900 for each wall, and 200 or 600 for its gift.** A walled city used to open for the price of a village. Each town bought still puts up the next by 600.
- **A free town's militia comes out at a company beside its walls that is hurt or on its own, as that side's turn ends.** Taking a town takes two companies or a clean blow, and one alone pays for it. Generals and friends of the town are left alone.
- **A free town that is struck and holds gets one company from the nearest free town within 4 hexes.** Each town sends one once a war, so the island doesn't end up full of militia. It goes home when nobody has struck the town for two turns.
- **Companion gives Carthage and Rome one more company each and a little more silver.** The new rules cost him more lone companies than they cost the bot, and Companion had gone to 50%.
- **A company that has had its orders keeps its colours and only its plate goes dim.** With its outline faded too, half the line seemed to have left.
- **A duel in War ends once the general has given all the ground he will.** A third round after that could only hurt Menon, and nothing on the page said so.
- **Men stopped short of a gate keep their blow, as they do short of a company.**
- **What a free town asks is worked out from what it would pay the side that asks.** Messana was 100 drachmae too cheap, because its harbour silver counted as asleep while nobody held it.
- **A company that shares its name with another is called by its number on the orders too.** Rome had two buttons that both said "Step through Hastati".
- **Militia who come out of a walled town are watched from above, and a fight beside a town from the side with fewer houses in the way.** The close view showed a wall and a roof.
- **When the pursuit is all that stands before a peace, the cards say so.**

## R22, the wing and the count

- **The king weighs the marshal's two companies against the best one you have, where the plan said your best two.** With two against two the best of nine beat him nine times in ten, and the count was never in doubt. Now he earns between a third and a half of the days. (Changed again below: one company against one company, his or yours.)
- **A marshal's men are picked: three levels above the rest of the army and a quarter fuller.** At the army's own level they were spent by the time you had finished, and a debt to somebody useless is no debt.
- **Perdiccas goes for a company he can break now before he goes for the nearest one.** Going only for the nearest, he struck fresh spearmen all day and broke nobody.
- **The enemy is a quarter fuller in Sicily and up to four fifths fuller in Africa when a marshal is with you.** Two more companies made the short battles shorter.
- **Only a blow you order yourself can save a marshal or take his kill.** The forecast warns you first, so an answer to an enemy's blow that nobody chose doesn't put you in debt.
- **A save when you owe him squares you, and so does a theft when he owes you.** A half bone moves one step at a time, as it does when you shout.
- **A blow that would be both a save and a theft is a save.** You got his men out, and he would sooner have them than the credit.
- **His men go before your standing orders and before the enemy looks at the field.** The line you were shown was drawn on the field as it stood when you ended the turn.
- **His men never stop on the spear, in a camp or in a quarter of a town.** Those are yours to win, and being beaten to one by a man you can't command would only annoy.
- **Borrowed men you give no order to do what their line showed.** Borrowing should never cost you the blow he was going to strike.
- **A favour nobody answers is a yes, a secret nobody answers is kept, and a day nobody shouts goes to whoever earned it.** A player can never be stuck on a question he hasn't seen.
- **Seleucus names the company nearest his elephants.** It is the one that can do what he asks from the first turn.
- **At Carthage the day's wreath goes to whoever earned it and the one shout is for the heir.** Two shouts on one page would have hidden the one that matters.
- **Ptolemy doesn't call in his debt at Carthage.** There is only one name left to shout, and it is too much to have promised.
- **The marshal passed over at Carthage only minds if he has a wreath.** A man who has earned nothing has nothing to be passed over for.
- **A marshal you gave away to the king asks no favours and gives none.** You can still owe him.
- **A wreath bestowed on a company is now called the company's wreath.** The king's belongs to the Funeral Games.
- **A captain's own men stand aside for him.** A hex one of his friends holds is a way out unless we're beside it. Counting friends as a wall would have caught every captain who stood in a line, and you'd have had nothing to do with it.
- **A captain is a prisoner for good once he's taken, and with all four taken nobody leads.** Clearing them out is something you earned, so no fifth man turns up.
- **A captain who isn't due yet comes early when everybody else is met or taken.** A battle without one is duller than a battle that comes a chapter soon.
- **A friend beside him takes away the extra damage from the side and rear and nothing else.** The hit still lands from behind and still frightens his men, so going round him is worth less and never worthless.
- **What becomes of the rearguard is settled by the battle's seed and the company, whatever else you did that day.** Loading the battle again gives the same answer.
- **An envoy nobody answers is paid if there's money for it.** Nobody should lose a company to a page he never saw.
- **Naravas doesn't come over to us after a lost landing.** He won, so he has no reason to change sides.
- **When fewer than three companies are still on their feet, the page offers broken ones at the odds of a company under half.** A lost battle often leaves one or two, and a page with one card on it is no choice.
- **After a retreat the evening's talk and the news of the war stop calling the last field a win.**
- **A company away in enemy hands keeps its captain's name.** A new man with the same name would have been standing in his place when he came back.
- **A captain who has got away is only caught by the pursuit.** His men run for a turn or two and can still be cut down. Letting a second blow on them take him made liars of the forecast and left almost nobody to come back.
- **A captain starts in the open and never leads the men hidden in a wood.** They come out into the middle of our line, and at Lilybaeum he was taken nine times in nine.

## R22, captains in War

- **A captain in War leaves his company when it breaks, and the pursuit can still catch him if it rides down the men he ran with.** The card for the pursuit names him, so going after him is a choice.
- **When his whole army breaks, his captain gets away or is taken by the same rule as when his company breaks alone.** Two of yours on opposite sides of him do it either way.
- **His captains' companies are 15% fuller on Recruit and Veteran and no fuller on Companion.** Companion War was already at the bottom of what we want.
- **A captain who is due back joins the next force while it is still making ready.** Waiting for it to march, he came back in one war out of five.
- **In your next war against the same power a captain's grudge is against that kind of company.** The company that broke him isn't there any more.
- **A captain you hold goes home if you lose the war.** You aren't the one writing the terms.
- **The two captains a power keeps are the two you have beaten most.** They are the ones you'd know by name.
- **Captains stay on file until the next war against that power is over.** Leaving a war halfway shouldn't wipe out people you know.
- **Nobody asked is a captain kept.** Handing him back is worth 10 to spend and has to be chosen.
- **Rome raises one company fewer on Companion than it did.** It won four wars in five there, and with a captain in each force nothing should be harder than it was. A little less silver changed nothing that could be told from luck.

## R22, the words

- **Seleucus tells Menon what the bone from Opis is for on the crossing to Africa.** The king has said his part at Lilybaeum by then, and Seleucus calls the debt in at the next battle, so you hear the reason before you have to pay.
- **What Craterus confesses is that the king told him never to speak of Philotas' mistress.** The king knew the rest. What you'd be telling him is that Craterus talked.
- **In Seleucus' secret a sailor was flogged for wearing the diadem and Seleucus let it happen.** Aristobulus has a sailor flogged for it. Letting another man take it is ours.
- **The king gives a reason read off the count.** He says who had the general, who reached the spear, or how many a company broke, so the page agrees with what you saw.
- **Seleucus wears a helmet with a bull's horn, as on his coins.** The coins are later than this story. At the size of a thumbnail he needs something nobody else has.
- **A captain's scar is where he was hurt.** The jaw for a blow from the side, a bandaged eye for missiles, the brow for a charge and the nose for anything else.

## R22, joined and tuned

- **There is one rule for getting away, and his own men are never a wall in either mode.** It was written twice, once for the story and once for War, and two rules would have made two games.
- **His company is in trouble under two thirds of its men, or when it is wavering.** At under half the bot saved nobody in 16 campaigns, because companies that far gone broke before you could get there.
- **A favour you call works twice in its battle.** Shouting your own name every time won 6 more of the next battles in 100 than giving it away, so what you get for a gift had to be worth more.
- **From the Landing on, the enemy stands up to more of a beating when a marshal is with you.** Fuller companies alone made those battles hardly any longer. They end when an army loses heart, and that is now slower.
- **The enemy who comes up late is as full as the enemy who was there from the start.** A marshal's two companies used to meet the late ones at their old size.
- **Hanno has one more company of Iberians on the road at the Tunis.** It is the shortest battle in the story and most of all wants a second half.
- **A marshal's companies are picked men, four levels above the army and five on Companion, and a third fuller.** Without it he earned the day too seldom for the shout to be a question.
- **Craterus hits a company under half 50% harder.** He waits until turn 4 and was earning one day in five.
- **The men on the walls of Eryx town stand longer than the ones at the temple.** That road was won at the first try every time.
- **The bot borrows a marshal's company whenever it can break somebody he isn't going for.** A person would. It used to wait until things were going badly.
- **The enemy is stiffened less when a marshal's friends have taken one of your places.** On Companion, giving the shout away every time won 57 of the next battles in 100 and keeping it won 70. You had paid a company for the marshal's men and the enemy was padded as if you hadn't.

## R22, after somebody tried to break it

- **Telling the king a marshal's secret takes the wreath off his head as well.** If he was wearing it, nobody wears it until the next battle, so you get your place and your road back. He used to keep both while saying he'd lost it.
- **When the day was promised to Ptolemy, it's Ptolemy who thanks you.** The marshal who earned it says what he thinks of that, and the king names the man who did earn it.
- **An enemy captain who beat you and never ran says so the next time.** He used to be written down as a man who got away.
- **A marshal's men can't be sent up the wall at Lilybaeum.** The climb is a price you pay with a company of your own.
- **The file of War's captains is read as if anybody could have written it.** What can't be a captain is left out and a missing face is drawn again, so a bad file never stops a war from starting.
- **A marshal draws the same line when a saved battle is opened again.** He was weighing up the danger from before you had moved, so the line could change when you came back to it.
- **The battle's log says so when a favour ties up a company of yours.** It names the company that fights under Craterus or stays by the elephants, and what it costs to break your word.
- **A marshal never stops beside the wood or the hollow where the enemy's hidden men are.** Standing there breaks the plan, and that is for you to find. At the Landing Ptolemy comes ashore two hexes from it and could do it by accident.

## R22, the wing that matters

- **You save a marshal's company by relieving it or by driving the enemy off it, and no longer only by breaking that enemy.** A blow that saved him was on offer in 18 of 274 battles where his men were in trouble. Your company takes the place of his and gives up its own blow. If his men would still have an enemy beside them where they step back to, it doesn't count.
- **You may march up and relieve his men in the same turn.** Your own companies have to be standing beside each other already. His are out on the wing, and a man who is calling for help is worth a march.
- **Strike an enemy and the marshal hits that one 30% harder this turn.** It's any enemy, and not only the one his line points at, because his line swings round to follow. Leave him the kill, take it, or set it up for him.
- **The forecast says when he finishes them, and only when it's certain.** "Craterus finishes them" holds at the bottom of your dice and of his. When it's only likely it says he may.
- **Craterus walks up a hex behind your line from turn 2 and goes from turn 3.** He stood until turn 4 and struck on a third of his turns. If nobody is in reach he keeps behind you and doesn't march off alone. He also goes for anybody you've struck this turn, so you can point him at a man.
- **A marshal keeps off the hex the enemy means to close on from both ends.** Standing there breaks that plan, and it's yours to break.
- **No marshal's company lets an enemy in reach be for more than two turns running.** After that it takes the best blow there is, unless the answer could well destroy it.
- **Perdiccas takes more care once half his men are gone.** He still goes in first. Then he strikes only where it pays and no more than one of them can get at him, or where he can break somebody, and otherwise he falls back towards you. He was losing both companies in half his battles.
- **When a marshal's friends have a place of yours the enemy keeps 55% of his padding, where it was 70%.** With the marshals doing more, shouting your own name every time won 6 more of the next battles in 100 than giving it away.
- **The enemy at the Halycus and the Tunis on Veteran is a little stiffer.** A marshal who does more made both shorter.

## R22, on the battle screen

- **A marshal's men stay in our purple and wear his sign beside their plate.** Craterus has a lion, Perdiccas a ring, Seleucus an anchor and Ptolemy an eagle. A second army colour would have looked like a third side.
- **His lines are faint until you point at him or at the man he's after.** Two arrows drawn at full strength every turn would hide the ground you're trying to read.
- **The count sits under our half of the army bar.** The names of what each leaf was won for are on the hover, because you want the score all day and the reasons once.
- **Borrowing is on his card and nowhere else.** You're looking at his men when you want them, and the row of orders stays as it was.
- **Favours are one button at the top, there only while somebody owes you.** Most players will meet it once they've earned it.
- **The danger marks still show where a marshal's men stand now.** What the enemy could do after he moves is a guess, and the hover says so.
- **End turn asks about Seleucus' company with the cost on the button.** It is the question the button already asks in War, so nobody has to learn a new box.
- **A captain who comes back stops the picture for four seconds.** He is the only one who does. A leaf flies to the count, and a captain falling or getting away has his face and a line.

## R22, between the battles

- **The king's word comes right after the battle, before the wreath for your best company.** Two names are on the table and what each one brings is written under it. You pick, Menon turns round and shouts it, and the army answers. A click hurries it and Skip passes over the rest.
- **A name you promised away stays on the table, with what it costs under it.** It was greyed at first. You may break your word now, and pay for it.
- **A battle that is over stays over.** Close the game at the king's table and it opens at the king's table. Until the page is finished the old camp is kept too, so nothing is handed out twice.
- **The defeat page has three ways out: back to camp, sound the retreat, and fight again.** Fight again stays the bright one, because most people want that.
- **Not yet, on the page for the rear, goes back to the defeat page.** Leaving men behind should never happen by a slip.
- **The evening's question sits in the camp as a card, and you can change your answer until you march.** A window in the way would have come up seven times in a story.
- **The standing is five faces with wreaths and half bones, and the words come when you point at one.** A cream half is owed to you and a red half you owe.
- **A click on a face gives him the wing at Carthage.** It uses the faces you've been reading all along, so there is no page to learn.
- **When a marshal wears the wreath, both roads stay on the map and his is lit.** You see what you missed.
- **His captains sit at the edge of the peace table as tiles.** Click one and he goes home, and two pebbles are added to yours. He can't be taken back once those are spent.
- **A captain who remembers you speaks on the first turn of the next war, in one line.** When the war opens at sea he waits until the landing title has gone.

## R22, played through by hand

- **The five faces in camp have their names under them.** They were pictures only, and a new player can't tell Craterus from Perdiccas.
- **When a marshal's men are waiting, their card says for what.** Craterus goes on turn 4 or once he's struck, and Seleucus' elephants wait for a company of yours to come close. Before that they only said they would stay where they were.
- **When a blow only might break them, the forecast says "If they break".** It used to say you'd be taking his kill, or that Himilco gets away, on a blow with 7 chances in 100.
- **A leaf still in the air never brings an old count down with it.** One lost while another was flying left the count at the top wrong until the next one.

## R22, after a hard look at the fighting

- **In the story a blow from the rear lands at 2.25 times one from the front, where it was 1.5 times.** From the side it is 1.6 times, and pikes suffer more for both. The right troops in the enemy's rear used to take about 17 in 100 of a full company, and a frontal blow took 8. Going round was twice the work for very little. Now it takes about 30. War keeps its old numbers because its blows were always full size.
- **His plan steadies his men against a blow from the front and from nowhere else.** Steadied men used to take less from every side, so his best companies could be surrounded and hardly notice.
- **Every blow in the story was made a little smaller to pay for that, and an army stands more dead before it breaks.** Shoving at the front is as slow as it was, and a battle still lasts about 8 turns.
- **When a marshal is with you the enemy brings more companies, and each of them is less swollen.** It is one more at Eryx, the Halycus and Lilybaeum, two at the Landing and Carthage and three at the Tunis. A company with a third too many men in it hides every good blow you land.
- **The day goes to the company that broke the most of them, his or yours.** His two were added together and set against your best one, he won a level count, and a leaf went missing when his men ran. Nobody could work that out from the screen.
- **A company that has run doesn't count until it rallies, and that goes for both sides.** It gives you a reason to pull your best company out before it breaks, and to look after his or not.
- **If it's level, the man wearing the wreath keeps it.** That is as easy to say as giving it to the marshal, and you can earn it.
- **Every company is one leaf, the general's as well.** He was three and a captain was two. Three for the general was most of what you needed to win a day, and he usually falls to Menon.
- **Ptolemy no longer starts a battle with one leaf.** His men hit 30% harder from the side or the rear instead, which is what they're for.
- **Any marshal hits an enemy you've struck this turn 50% harder, where it was 30%.** On the plain count he needed it to earn his share, and it makes giving him an enemy a real gift.
- **You can always shout your own name.** If you owe the marshal who earned the day, or you promised it to Ptolemy, your army starts the next battle 15 morale down and you still owe him. The button says so. It's the same price as turning down a favour, so there is one number to remember.
- **Left alone, a promise to Ptolemy is kept.** Nobody should break his word by closing the game.
- **Eryx is won when the last enemy turn is over.** It used to be won as the turn after that began, so eight turns of holding came out as nine and the honour for speed couldn't be had by holding.
- **The page after a battle counts your own companies and your allies' apart.** Only yours count for bringing everybody home.
- **In the story he looks again at where your men stand after every order.** War did already. Without it a battle you had saved and opened could go another way.
- **Men guarding the king's spear stay by it even when there's a blow from behind to be had.** Leaving it is your order to give.
- **The Tunis and Carthage stay at 7 turns.** Stouter men in Africa were tried and only the Landing got longer, so the numbers were left alone.

## R22, telling who is who in a crowd

- **In the story a sign gives way to its neighbours, as it does in War.** Where there's room you get the whole plate, and where there isn't you get only the sign. The company you point at, the one you've picked and those it could strike always have the whole plate.
- **A sign that had to move has a thin line to its men.** At the ford a plate could end up over somebody else's heads.
- **Pikes and standards come down when they stand in front of another company, and only then.** A battle line with nobody behind it keeps its pikes up, because that is what a phalanx looks like. They're up again for a blow.
- **Companies packed together close up by an eighth.** That leaves a strip of ground between them, and nobody is drawn smaller.
- **Walls between you and a fight sink to their foot.** They used to have oval holes cut in them with the edges showing. Now a whole stretch goes down and comes up when the fight has moved on. A garrison nobody has reached stays behind its walls. More is left of a gate than of a wall, because the doors are what you have to break.
- **What glows red takes the click.** A gate stands up in front of the town, so a click on its doors used to land on the town behind them.
- **A click on nothing keeps the company you picked, and says so.** Right click lets them go.
- **The guess at his plan is a low strip along the foot of the screen.** It lay over the right of the field, which was often the part you had to look at.
- **The forecast is two large figures and three lines.** What the blow brings about comes first, and one line always says what the numbers rest on. The rest is there when you point at it.
- **When the count of leaves moves, one line under it says why, for four seconds.** The whole list is still on the hover.
- **A free town you've sent envoys to has its goodwill beside its name.** What they did is said when they go and again when the next turn begins.
- **A tip about a place you can't see has a button that takes you there.**
- **Alexander's plumes lie back along his helmet.** They stood up and out, and from behind they were the ears of a hare.

## R22, what they say between the battles

- **After a retreat the lost field is spoken of before anything else.** The king or Ptolemy opens the evening with it, then whoever held the rear, and only then the talk about the next battle. The old evenings began with oxen and jokes as if you'd won.
- **When the king is struck down somebody says so the next evening, with what it cost him.** The coins were going into the cup and nobody had said why.
- **An enemy who counts what you've taken counts only what you took.** Hamilcar leaves out the river if you were driven off it.
- **A marshal you've wronged brings it up once, the next time he has anything to say to you.** It comes before his secret, his favour or his first words on the wing. Shouting his name afterwards settles it. He doesn't go on about it, because a man who does is a chore to listen to.
- **A broken promise has its own words from each marshal and from the king.** Nothing else is said at the table that night.
- **The defeat card says who stayed behind and that nobody has heard from him.** Whether he lived is for the evening. The marshal who got the army away still has the wreath, and the card no longer says anybody shouted.
- **Each card on the page for the rear has a few words under the odds.** Half their men gone, a hill, a wood, a ford or open ground is all the odds are made of.
- **Menon gives orders to companies you've got.** He names your best foot by the name in your list. Without pikes he doesn't call for any.
- **The page after a win counts your own losses once.** Companies lost by the marshal or an ally are given separately, and only when there were some.
- **A name that costs you your word is in amber on the choice.** You can still shout it.
- **In War the king, Ptolemy and the enemy general send word in the first days.** Each has one line for each thing, one a morning at the start of your turn, and none on a morning with other news. The king stays at his table and never speaks on the field. After turn 12 it stops.

## R22, the three parts put together

- **When the count of leaves moves, the line under it gives the change and the reason.** "Craterus -1" and whose men ran. It used to be worked out from the battle's log and could name the wrong company. If a company with no leaves runs, it says nothing.
- **Nothing is laid over that line.** The warning about your general and the enemy's order both stand below it.
- **The camp says drill everywhere.** One button said drill and the page behind it said doctrine.
- **In War a word from the king waits seven seconds for a lesson and then he's heard.** It used to wait until the lesson was closed, and a player who left the lesson up never heard from anybody. It also waits while a town's page is open, because the bubble was behind the page.
- **What envoys did stays on the screen after the town's page is drawn again.** Sending them from that page wiped the answer out at once.
- **A plate takes the click even when it lies over another company's men.** It is what the player sees under the pointer. A click on men no plate covers always picks them.
- **The browser's engine stays without Godot's deprecated calls,** and a test looks for the one that crept in. Put back, they would make the first download bigger for everybody.
- **The card of whoever you clicked makes way for the five drawings of his plan.** They're meant to lie along the foot of the screen, and clicking the general put up his card and pushed them into the middle of the field.

## R22, after the second outsider

- **End turn says it heard you.** The button reads "Ending turn" at the press, because the enemy's turn is thought out before any of it is shown (0.9 to 1.5 seconds at the Landing in the browser). Pressed during a blow it is remembered, and a second press takes it back.
- **A miss with the ships keeps the aim.** It says "Out of reach" and you point again. Escape, a right click or the button puts it down.
- **A marshal's second company going down gets a banner,** as loud as a captain's death, with what it cost you. It can leave a debt that lasts the campaign.
- **The flank tips give the figures of the battle you're in:** 60 and 125 in 100 in the story, 25 and 50 in War.

## R22, what they do when you say nothing, and when to be afraid

- **A company you leave alone keeps with the army in the story as well.** It used to go for the nearest enemy whatever came of it. An outsider's new Companions rode into the Halycus at two blocks of spears by themselves, went again when they were hurt and came out as one man of ninety. Now it stays by Menon or by a company you've moved, whichever is nearer, or in the fight it's already in. The words on the button had promised that all along.
- **It starts no fight the forecast says it loses, in the story and in War.** Horse don't ride at the front of spears, and nobody marches off to strike without a friend near where they'd fight. If the blow will most likely break them it may still be struck.
- **Nobody wades a river by himself.** They cross when there are friends on the other side, or when the army has gone on and nobody can strike them in the water.
- **A company under 55 in 100 of its men doesn't march to a fight and doesn't go nearer the enemy.** It may strike whoever is beside it.
- **Shooters go nowhere they could be caught unless there's a line in front of them.** In War the only archers used to walk up to a town's wall. It took two enemies in reach to stop them, and now it takes one.
- **The faint arrows on End turn are in the story too.** They are worked out one company to a picture, and only while the pointer is on the button.
- **They do less for you than they did, and that is the price.** Left alone, half an army deals about a tenth less than it used to in the story, and a player who leaves it alone wins a few battles fewer (220 of 256, where it was 230). If he also throws Menon at the enemy by himself it's 109 of 192, where it was 124. A first version that never let them leave the line won 200 of 256, so they may join friends who are already fighting.
- **The bot still sends its own companies on in the story,** as it always has. No player can give that order. It keeps the old figures good for comparing, and tools/godot/untold_probe.sh plays the way people do.
- **The red line about Menon is for when he may well go down.** It used to go by the worst alone, as if everybody in reach struck him and nobody else. Now seven parts in ten are what they mean to do and three are the worst, and it takes 55 in 100 of his strength. Both figures are given, the likely one first.
- **Under that there is a grey line.** It comes up at 25 in 100 and says they can reach him, with the same two figures. In careful play about one turn in eight has it in the story and one in 25 in War.
- **On a hex he might march to, the words are red when the worst is 1.6 times what he has.** Nobody has asked what they'd mean to do there, so it goes by the worst alone.

## R23, the Caudine Forks

- **One company beside a top doesn't hold it. One on it does, or two beside it.** With one enough, sixteen companies on the rim held all six ways and hardly anybody ever got out. Now it matters who is where, and the count of who has got away is what makes the last turns tight.
- **Whoever is driven back leaves the path open.** That's the game's own rule about giving ground, and here it is the main danger. Pikes and hoplites stand, and archers, scouts and horse get pushed off and somebody climbs past them. The bot that puts anybody anywhere wins half its first tries on Companion, and the one that puts heavy foot on the paths wins nearly all of them.
- **Men with others climbing behind them hit three tenths harder for each one, and men who are shut in eight tenths harder on top.** They have one go at it. Without that nobody on the rim was ever in trouble.
- **A company that gets out costs us 8 as well as giving them 6.** They're forming up on the road behind us, and our men can hear it. It lets the bar show the one thing that can lose this battle.
- **Laying down shields costs them 4 on top of losing the company, where the design said 8.** With 6 it was over in eight or nine turns, often before either consul had learned the second thing. Now it takes nine to thirteen.
- **He looks once.** A consul who has been caught sends one company up, and if that way is still the thinnest after they have reported, he goes at it with men who fight. He used to send the same riders up the same path every turn.
- **What his scouts saw stays seen** until his men look at that way again, so a way can't be cleared under his eyes and used twice.
- **Our backs are believed only after he has been shut in twice.** It's on his card, and before that he has no reason to need them. A company that is driven off a top counts, as well as one you pull back.
- **A consul who has seen our backs goes up himself,** third in the column. It's the only sure way to catch one, and it's the prize for letting somebody take a beating.
- **A company lying in the grass does nothing until you tell it to or it's struck.** Its first blow is worth what any ambush in the game is worth. Without that, companies nobody had spoken to stood up and gave the trap away.
- **Companies nobody has spoken to never go down into the bowl,** and neither do Craterus' two. He goes round the rim after anybody who's limping, and leaves the path he was on, which is trouble enough.
- **No Roman steps on to the rim, even after driving somebody off it.** He stays on the top, and he's out when his turn ends if there aren't two of ours beside him.
- **The opening has four ways standing and two lying down.** It shows what the two look like before anybody has touched anything, and the consuls are already looking at the two in the south.
- **Nobody chases anybody and the king's spear isn't thrown.** The rim is ours and the bowl is theirs. There's nothing between them to throw it at.
- **The consuls have two commands each and no plans.** They're led, and a hidden plan on top of a line that never lies would make a liar of the line.
- **A retreat can be sounded from Carthage now that something comes after it.** Perdiccas starves it out and burns it. The king names nobody that evening.
- **A field lost with nobody shut in is told as that.** Craterus has no prisoners to be generous with, and nobody at Luceria owes anybody anything.
- **"By themselves" under End turn counts only companies that may leave their hex.** In the Forks that's none of them, and a player who read otherwise pressed Hold the rest every turn for nothing. The button goes away when it would do nothing.
- **A turn at the Forks opens on the view the player left,** and only goes somewhere else when neither consul is making for anything in it. Going back to Menon made sense where the fighting is round him, and here he's on the south rim.
- **The top of each way and the rim beside it are ringed while a company is in hand or a sign is pointed at.** Who stands where is what this battle turns on, and the hexes looked like any others.
- **The talk about the prisoners is held beside them, with the sun going down.** It's the biggest choice of the act and it was made over a map.
- **A company laying down its shields is watched up close once a turn.** The second and third in the same turn are seen from where you are.

## R24, Papirius at Luceria

- **What he's ready for does half, not seven tenths.** With 30 in 100 off, a player could take no notice and hardly feel it. And they strike back harder, so it costs men as well.
- **He's worst off in the turn after he changes.** Without that, turning him round was only a way to get back to normal. Now there's a prize to work for: his men have moved and they're facing the wrong thing, and for one turn the old way does half as much again.
- **The tablet is always right.** Whatever it says he'll do if you stop now is what he does, and so is the line that shows where the reserve would go. Outsmarting him only means something if you can see it coming.
- **While you weigh up a blow the tablet shows which of the four it is, and what he'd be ready for after it.** You learn the rule by pointing at things.
- **His spearmen show it as well.** They kneel for horse, stand at the ends and face outwards for a blow from the side, and all his foot put their shields over their heads for shooting.
- **He doesn't change for a scratch, and he keeps to a thing for two turns.** Otherwise two slingers could have had his army spinning round all day.
- **It starts from your own last four battles.** An old save has none written down, so he counts who marches with you.
- **He has no hidden plan.** Everything he means to do is on the tablet, and a secret on top would make a liar of it.
- **Looking at the tablet makes less difference than the design asked for** (8 to 15 in 100 on Companion, where we wanted 25). Harsher numbers made him a wall for armies that have only one way to fight, and those already lose nearly half their chances. It stays where it is.
- **The men you let go at the Forks stand and watch until one of them is struck.** They're four companies you can beat by leaving them alone, and the worst thing you can do is ride one down by accident, so pointing at them says so.
- **If you killed them all, no town will sell you a new man or mend an old one.** That lasts to the end of the campaign.
- **The town starves from turn 12.** Without it a careful player could stand back and shoot.
- **A turn opens on the fight, in every battle on one field.** It used to go to Menon, who is often standing in empty grass by then. If the fight is in the picture already the view stays as you left it.
- **A click within six tenths of a second of the last one doesn't answer a question that has just come up.** The tester clicked through the evening's talk and had promised Seleucus something without seeing it.
- **Only a garrison sallies.** At Luceria the garrison is on your side, so the enemy's last push has its own words there.
- **A Menon who goes down is down, not dead,** because you can sound the retreat after it. They carry him off, and he starts the next battle hurt.
- **The marshal with the wreath still picks the road.** The tester wanted the drove road and couldn't have it. That's the price of the wreath, and it's the one time the standing costs you something you can see.

## R25, Decius Mus under Vesuvius

- **He rides only at your own companies.** A line that could swing to a marshal's men you don't command would be a rule you can't use. They were told to keep out of his way, and they don't strike back.
- **Any company can let him through, horse and the king too.** He picks whoever would hurt him most, and that is often a company that isn't foot. A rule that forbade them to step aside would have made the choice for you.
- **Three blows on every difficulty.** Two on Companion left no room for a mistake that wasn't yours. Companion has its bite from the legions instead.
- **None of his army runs while he's riding.** Otherwise a good player broke them in four turns and never had to think about him.
- **Whoever the line points at when you end your turn is who he rides at,** even if a marshal's company moves in between. The line never lies.
- **Taking him is 30 off his army, and taking the spear 15.** Catching him is worth more and wins more often, and the spear is there for the player whose line has been pushed off the middle.
- **The two armies start out looking at each other, in every story battle.** Everybody used to look up or down the map wherever the enemy was, and at Lilybaeum, Carthage and Luceria they stood sideways on to him. Eight stories played by the bot on Companion came out the same with it and without.
- **He puts the cloak over his head when he makes the vow and not before,** so you can see from the highest zoom that something has changed.
- **Your own men leave him alone unless you tell them otherwise.** Companies on standing orders killed him for the tester and lost them the battle. They don't strike him, stand on his road or close round him by themselves.
- **He pulls up where the fewest of your men are.** He used to land among three of them and be caught by nobody's choice. Letting him by is half of it now, and closing the ring is your next turn.
- **A pace you choose stays chosen,** in the next battle too.

## R26, Rome and the Pillars

- **Rome's army can't be broken, and its half of the bar is drawn in stone.** Every other battle ends when somebody's heart goes. This one ends when you say so, and the screen has to tell you that on the first turn.
- **The two places are worth more the longer you hold them,** so there's always a reason to stay, and your own men lose heart every turn, so there's always a reason to go.
- **Boys never run, and cutting them down costs your army heart.** Nothing on the screen tells you off for it.
- **No order to stop before turn 6.** A bot that could stop earlier was away with half the prize before the city had sent anybody out.
- **Shouting the halt is a button and a question, and never a hotkey.** It ends the battle.
- **There's no battle at the Pillars.** The story has been about who gives the orders, so the last thing in it is an order. A fight after it would have been about something else.
- **You can always shout your own name, or nobody's,** whatever the wreaths say. The count changes how it's taken.
- **A story lost at Rome still gets to the Pillars.** The retreat has never ended the story and it doesn't at the last battle.
- **If the king dies in a battle his last hour comes before anything else that evening,** in every chapter. The outsider heard Philo joke about a fence first, and Perdiccas talk of the king as dead before anybody had looked.
- **The evening after Rome is painted.** The question is asked with everybody else sent out, so it can't be asked on a field with the enemy standing in it.
- **Calling the halt sends the army walking.** A line of talk saying they left wasn't enough when they could still be seen fighting.
- **The question before the halt says what one more turn would add and what it takes.** That's the whole choice, so it's on the page and not in a hover.
- **After Rome you hear about the rearguard at once,** because there's no camp left to hear it in. Losing there finishes the story, and counts as finishing it.
- **A battle never ends while the menu is open.** The last blow waits for you to close it, so "Start this battle over" can't be answered by the defeat you were starting over from.

## December 2026: R27, the Dead King rides

- **The king leaves his table once in a war.** R21 kept him off the field and called king's charges a story thing. One ride a war, seen coming a turn ahead, is the biggest thing a war can have in it, so both of those calls are overturned.
- **Every power has one, and they aren't alike.** A ride, a death, three animals that stay and three volleys of stone are four different questions about when.
- **It can only be called where your general has three companies round him.** Otherwise the best use of the king is to ride down a lone garrison.
- **His road is on the ground a whole turn before.** Being hit by something you couldn't have seen isn't a decision, and getting off the road costs you your line.
- **Closed ranks stop a rider.** It gives the slow pikes and hoplites something only they can do.
- **The computer thinks of his from turn 10, 8 or 5, by level.** In the first trials he had it out by turn 7 on every level, before there was a war to swing. On Companion that's what he should do.
- **Rome's consul marches with his legions** from turn 12, 10 or 7. Consuls did, and one who sits at home never gets the chance to vow himself.
- **The old engines wait for men who can't get away.** Everybody can see where they're aimed, so stones at an open field hit nothing.
- **A consul gets a horse when he says the words.** On foot he rarely found anybody to ride at, and the gods refused him nearly every time.
- **A consul who died of his vow is nobody's prisoner.** The officer after him does the talking, and an oath costs what a free man's does.
- **Battles are named for the ground,** river first, then town, then what the ground is. A second fight on it is the Second Battle, because that's what people would call it.
- **The name comes up as two armies meet and a click puts it away.** It's two seconds, and it's when a player looks up from the pieces and sees there's a battle.
- **A duel is a scene, and somebody loses it.** The player who tried this said you can walk up to the enemy's wall and call him out, and that's what they'd tell a friend. The camera finds a side nobody is standing in, both armies watch, and the loser's side loses 5 will.
- **A fight with a general in it, or one that ends a company, is seen close at any speed.** Before, setting the game to 2x switched all of it off.
- **A company told to stay with the army walks past a free town's militia.** It used to stop beside them for good, because it called that a fight and wasn't allowed to fight it.

## December 2026: R28, the fall of a city

- **A town that had to be fought for asks you one question.** Bought and starved towns were the common way to win one and they aren't scenes. Storming one is.
- **You can go over the walls the same day and pay in men.** Sitting outside a town for three turns was the only way in, and nobody tells a story about it.
- **Men who have been over a wall sack the place unless your general is near.** It makes where you stand with him matter, and it's what happened.
- **Your name is one number with a word for it.** It works at three either way and never as a list of modifiers.
- **Fear and trust each cost something.** A feared side finds gates open and walls that fight a third harder. A trusted one has half the towns it could have and nobody to watch them.
- **A town given back isn't one of yours when terms are drawn up.** Otherwise it would be the right answer every time.
- **A sacked town burns for two turns and smokes for six more,** high enough to see from anywhere on the island. The map should look like the war you fought.
- **He burns towns as well, each of them for his own reasons.** When he burns one of yours the men who got out of it come to you as a company.
- **The company that kills a garrison may step into the town it was holding.** Before, you'd emptied the place and had to wait a turn to walk in.
- **Some of the men of a town you give back march with you.** Bots that always spared or always sacked won 16 wars of 30 and one that always gave towns back won 7. With a company to show for it, it wins 13.
- **A town you gave back takes no envoys from you.** The player gave Kamarina back, got a company, 170 a turn and 60 goodwill, and one embassy the next morning made it theirs again. You gave your word, so that way is shut.
- **The ladders are offered on the panel that opens when you break the men outside,** with what they cost. It was the best thing in the update and the player who tried it never found it.
- **A company raised this turn can be sent home for what it cost.** Asking twice before some purchases and not others was worse than asking about none, so nothing asks now and a mistake can be undone.
- **The card says what each answer does to your name.** It used to be left for the player to guess.
- **For the film a town's wall stands as high as a city's.** On the map it's low so that you can see over it, and nobody needs a ladder for a wall as high as his chin.

## December 2026: R29, the king's table

- **Three or four people argue in front of you and only one of them can be right.** The enemy has had grand plans since R21 and you had a list of towns. A plan with a face on it is something to agree with.
- **It's laid on turn 4 and not at the start.** By then you've landed and seen the island, so you've an opinion before anybody gives you his.
- **Each plan runs out,** in six to nine turns, and if it does your side loses 5 will. If a plan could never fail, taking one wouldn't be a choice.
- **The plans come off the map you're playing,** and one that can't be done in the days there are isn't offered.
- **Pass a man over twice and he goes by himself, with one of your companies.** The marshals want the credit, and it's the only way they'd let you know it. Put a company beside him and he comes back.
- **Every power has its own people.** Philo really did talk Naples into opening its gates, Antandros really did write his brother's history, and nobody at Carthage's table trusts anybody else there.
- **Your general can be won back, and theirs can't.** Somebody who knew nothing of the game lost Menon on turn 10 and was bored until 16. He's with the baggage of the army that has him, so any army of theirs broken in the field gives him back. That makes the worst day of the war the start of something to do. Taking theirs is the prize for riding him down, so that stays as it was.
- **Paying for him costs 2,500 drachmae and gives them 4 will.** It's about a turn and a half of a good income, so it hurts and it can be done.
- **You're asked before you end a turn that could lose him.** Only when the army he's in is one company from breaking, so it isn't asked often.
- **Two free towns next door are worth half what a road through enemy country is,** and get fewer days. The tester took that plan because they were doing it anyway.
- **He won't ride off with a company that's more than half gone.** It could never have come to anything, so there was nothing to decide.

## December 2026: R30, whoever holds Sicily

- **The next war is on the same island.** A war ended with a treaty and then everything you'd done was thrown away. Burning Henna means something when you need its wall two years later.
- **Three wars and then it's over.** An endless reign gets easier or duller. Three is long enough to know your companies by name and short enough to finish in a week of evenings.
- **You keep five companies and no more.** If the whole army stayed there'd be nothing to choose, and the next man would have to be made absurd to be worth fighting.
- **They take the name of a field they won.** It's how a player tells one company of pikes from another, and back on that field they do 20% more damage.
- **Old fields count.** Everybody of yours does 10% more damage near a field you won and 8% less near one you lost, so it matters where you make him fight. Break him where he broke you and the armour on the post is his, for 6 will.
- **People remember.** Whoever marches past a trophy, a burned town or an old friend says something about it once. Without that the second war was the first war with different walls.
- **Two winters, two things.** All seven works are wanted by somebody, so whatever you do there's something you'll wish you had done.
- **Your men get tired of it.** You start the second war with 85 will and the third with 75, because a holder with a full heart and all his towns won nearly every time. Sending them home for the harvest buys some of it back.
- **Trophies stand where armies broke, and yours stand there too when it was you.** The Greeks really did this, a post with the beaten side's arms on it, and it was impious to pull one down.
- **Whoever fears you least comes first.** Syracuse, Carthage, Rome, Macedon, leaving out your own.
- **Lose the second or third and you fight that war again.** Going back to the first would mean weeks thrown away over one bad battle.
- **Syracuse has more money and more companies, and Carthage and Rome less money on Companion.** Against Syracuse the bot won 13 of 15 on Companion and against the other two 2 of 15, so who you'd picked mattered more than how you played. It wins 30% to 43% against each of them now.
- **The winter page says what you'll have.** An outside player ended a war with seven towns and began the next with four, after being told they were as they'd left them. The page makes the next war once, looks at it and says which towns you begin with and which go over to him.
- **His old capital stays yours if you took it.** It used to go free between the wars, which was a mistake and felt like theft.
- **Starting a war over asks twice.** One click lost the tester eight turns.
- **Men in a town don't walk out of it to strike** unless it's a good deal better, and the forecast says so when they do.
- **The red line at the top is for likely deaths.** It used to go by the worst case, came up most turns and stopped being read.
- **A war ends where it was decided.** The view goes to the last blow, the men there lay their arms down and yours cheer, before anybody sits at a table. The tester's war ended off the screen and they had to read that they'd won.
- **Leaving from the menu leaves the last page too.** It used to turn up later over the next war.
