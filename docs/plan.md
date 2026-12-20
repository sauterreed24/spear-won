# Spear-Won: the Godot rebuild

Reed chose Godot 4 on Dec 19, 2026. It is free, runs on his laptop, and Claude Code can build, test and export it entirely in the cloud. The look comes from real models, animation, lighting and art direction, which is the gap between the web build and a commercial game.

Claude Code updates this file at the start of each milestone.

## Where things stand (Dec 20, 2026)

- **R1 is done.** `docs/art-direction.md` sets the look (painted realism, warm grade, true scale). Reed decided on Dec 20 that nothing gets bought. The art comes from free CC0 libraries and from Blender, run headless on the cloud machine, as set out in `docs/free-assets.md`. The earlier paid shopping list is retired.
- **R2 is done for the Beach.** The rules core (grid, units, terrain, combat and forecast, morale, fatigue, doctrines, XP, enemy AI, generals' phases, standing orders, supplies, relief, saves) is ported to GDScript in `game/rules/`, with 23 tests: forecast against the dice, flanks, rain, ZOC, woods screening missiles, undo after a trap, saves (including a save from the web build), a fuzzer, the bot winning on every difficulty, and the battle screen playing a whole battle through. Chapter I plays end to end at spear-won.vercel.app/new/ with stand-in figures, on desktop and phone.
- **Not ported yet, moved to R5:** the other six chapters, duels, the camp between battles, War mode, the Library. They reuse the same rules core, so each is content work, not engine work.
- **R3a is done** (real soldiers, horses, ground, sea, sound, close-ups). **Now: R3b and R3c** (below), built side by side, then the Beach goes to Reed as the quality gate. Terrain materials (CC0 photoscans), light, weather, camera, effects, HUD and the web build's music and sound can all start now. The soldiers, horses and elephants get built in Blender from MakeHuman's free bodies, starting in R3.

## R3b. The Beach as a place (started Dec 20, afternoon)

R3a put real men on real ground. The things they fight over are still boxes: Bostar's fort is a ring of textured blocks, the Macedonian camp three prisms, and an army that has just landed from the sea has no ships. The art direction's dawn mist and the beacons the scout talks about in the first line of the chapter aren't there.

- **Models built in Blender by script** (`tools/art/structures.py`, CC0 by construction, rebuilt any time): the Punic fort (ashlar tower with a beacon on top, rubble curtain wall, timber gate and walkway), the Macedonian beach camp (ridge tents with guy ropes, shield stacks, weapon racks, a cooking fire), beached warships and transports drawn up stern-first on the sand with ladders and cargo, more ships riding at anchor offshore, and Greek and Punic houses for later chapters.
- **Dawn that moves:** low mist lying on the sand and in the hollows that thins over the first three turns, beacon smoke rising from towers along the coast, gulls, the light warming as the sun climbs.
- **Lean:** the web build's data file must stay under GitHub's 100 MB limit, so the models share a few small baked textures.
- Decision it gives the player: none new; the Beach reads as the place in the story (land from the ships, take the fort on the rise), so the objective is visible at a glance.

## R3c. Battle scenes (started Dec 20, afternoon)

The melee close-up is a camera move. Fire Emblem's bar is a short scene for every blow that matters, with each kind of soldier fighting in his own way and a word from the men doing it.

- **A scene for the blows that matter:** kills, critical blows, generals striking or struck. A setting chooses Always, Big moments (the default) or Off. Whether a blow is big is decided from the dice the blow then uses, so the forecast still matches the dice.
- **Each kind fights its own way:** pikes come down level and the block shoves, hypaspists bash with the shield and stab, cavalry come in at the gallop and men are thrown, javelins and arrows arc in staggered volleys, the struck stagger, kneel or fall. A beat of hit-stop scaled by the damage.
- **Barks:** a short line from the company that strikes, chosen by kind and situation, in the house voice (the lines written for the web build's battle scenes come over).
- **A camera that frames the fight:** both companies in shot, never inside a tree or rock, filling a phone screen in portrait.
- Decision it gives the player: none new; it makes the stakes of each blow felt, which is what the forecast asks the player to weigh.

## R3a. Smooth and real (started Dec 20)

Reed played R2 and found it lagged badly, with low-quality figures and animation. Measured: about 800 draw calls and half a million triangles a frame, because every stand-in soldier was eight separate shapes. R3a fixes the frame rate and puts real soldiers on the field at the same time, since both come from the same change.

- **Soldiers drawn as crowds.** Real rigged men (Quaternius base body, CC0) wearing kit modelled in Blender: bronze helmets, linen and bronze cuirasses, round and oval shields in each army's colours, spears, pikes, swords, javelins and bows. Motion-captured animation (Quaternius Universal Animation Library, CC0): idle, march, run, thrust, slash, throw, block, hit, fall. Every soldier of a kind is drawn in one batch, with the animation played on the graphics card, so 300 men cost about what 30 shapes did.
- **Fuller companies.** Up to 16 men per infantry company in ranks, 6 riders per cavalry company. Men fall one by one as a company loses strength, and they march, fight and die in the animation that matches what the rules did.
- **Real ground, sea and sky.** Photographic sand, grass, earth and rock (Poly Haven, CC0) blended by terrain, a sky from a real photographed sky, a sea with depth, foam and sun glitter, rocks and trees from photoscans.
- **Quality settings** (Low, Medium, High) picked automatically from the machine, with a frame counter on F3. Target: 60 fps at 1080p on Medium on Reed's laptop, and smooth on the web.
- **Sound.** The web build's score, cut to seamless loops (orders on your turn, the Carthaginian theme on theirs, stings for victory and defeat), battle sounds placed where they happen (clash, shields, bows, javelins, marching feet, flank blows), and wind and surf under it all. Music and sound can be switched off on the title screen.
- **Close-ups.** When companies meet hand to hand the camera drops low beside the fight, then returns. Sparks and dust where blows land; critical blows slow the world for a moment. Zooming in tilts the camera toward the horizon.
- **Cavalry.** A horse modelled, rigged and animated by script (walk, trot, gallop, rear, hit, fall; six coats), with riders seated in the saddle: Companions with lances, Greek and Punic horse, scouts, and Numidians on bareback horses with javelins.
- **Cheap picking.** Finding the hex under the mouse no longer marches a ray in script on every mouse move.
- Decision it gives the player: none new; this milestone is about the battle reading clearly and running smoothly, so the decisions R2 already has (where to meet the landing, when to commit Menon) can be seen and felt.

## R2 as built

- `game/rules/`: the rules, synchronous and free of rendering. Every action appends events (`move`, `strike`, `die`, `say`, ...) that the view plays back in order. One seeded random generator per battle, saved with it, so a saved battle resumes exactly.
- `game/chapters/`: one script per story battle (map rows, armies, script, outcome). The Beach is done.
- `game/view/`: the battle screen. Terrain shaped from the hex heights, stand-in figures in formation per company, the tactics camera (mouse, keys, touch pinch and twist), the HUD, forecast, dialogue, the chronicle, threat display, autosave each turn, and a portrait layout for phones.
- `game/tests/`: GUT tests, run with `tools/godot/test.sh`. `tools/godot/export.sh` builds the web and Windows versions, `tools/godot/capture.sh` takes the milestone screenshots.

## R1. Art direction and the shopping list

- Pick one look and write `docs/art-direction.md`: palette, lighting mood per chapter (dawn mist on the Beach, noon glare at Eryx, storm at Lilybaeum), how stylized or realistic, camera height and angle, reference images.
- Shortlist assets that fit it and work in Godot: soldiers for each army (Macedon, Carthage, Rome, Syracuse, Elymians, Campanians), horses, elephants, chariots, Mediterranean terrain and plants, Greek and Punic buildings, walls and gates, ships, and an animation set for spear, pike, sword, bow, sling, javelin and cavalry. One page with prices, licences and links for Reed to approve. Include a cheap option and a best option.
- List what's worth commissioning (Menon, Alexander, the generals' portraits) with rough quotes.
- Nothing is bought without Reed's yes.

## R2. The rules core

- Set up `game/` as a Godot project with tests and a headless bot.
- Port the hex grid, units, terrain, combat, morale, XP, AI, turn flow and saves to GDScript from the web build (`src/10-core.js`, `src/50-rules.js`, `src/55-depth.js`, `src/56-terrain.js`).
- Port `checks/adv.js` and `checks/fuzz.js` as tests.
- Playable with placeholder models, so the rules are proven before art lands. Web export in `dist/new/`.

## R3. Vertical slice: the Beach (the quality gate)

One battle, finished to release quality: real terrain and sea, lighting and weather, both armies modelled and animated, a tactics camera that feels good, close-up combat scenes, the HUD and forecast, music and sound. Reed plays it. Nothing else gets built until he says this is the bar. When it passes, the Godot build replaces the old one at the Vercel link.

## R4. Depth

Find where battles go flat (Reed's playtest plus bot logs) and fix the battle design itself: enemy types that each force a different answer, map objectives beyond "kill the boss", terrain that changes the plan, reinforcements and timing, generals who fight in recognisable ways. Each change names the decision it adds.

## R5. The whole game

The remaining story chapters, camp, the campaign map and lasting choices, War mode with its four powers, Deeds, the Library.

## R6. Steam

GodotSteam, achievements from the Deeds, cloud saves, controller support, settings and scalability, Windows, Mac and Linux builds, the store page and trailer (Reed approves anything public), and the CC0 re-render of the Sonatina parts of the score. Phones after that.
