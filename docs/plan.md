# Spear-Won: the Godot rebuild

Reed chose Godot 4 on Dec 19, 2026. It is free, runs on his laptop, and Claude Code can build, test and export it entirely in the cloud. The look comes from real models, animation, lighting and art direction, which is the gap between the web build and a commercial game.

Claude Code updates this file at the start of each milestone.

## Where things stand (Dec 20, 2026)

- **R1 is done.** `docs/art-direction.md` sets the look (painted realism, warm grade, true scale). `docs/shopping-list.md` has a cheap column (about $360) and a best column (about $975) with licences checked for a paid Godot game; the full research is in `docs/research/assets-2026-12.md`. Reed approved the best column on Dec 20 (about $945, without the siege pack). He buys on his own accounts; the step-by-step list, including how the files reach the cloud session, is `docs/buying-checklist.md`.
- **R2 is done for the Beach.** The rules core (grid, units, terrain, combat and forecast, morale, fatigue, doctrines, XP, enemy AI, generals' phases, standing orders, supplies, relief, saves) is ported to GDScript in `game/rules/`, with 23 tests: forecast against the dice, flanks, rain, ZOC, woods screening missiles, undo after a trap, saves (including a save from the web build), a fuzzer, the bot winning on every difficulty, and the battle screen playing a whole battle through. Chapter I plays end to end at spear-won.vercel.app/new/ with stand-in figures, on desktop and phone.
- **Not ported yet, moved to R5:** the other six chapters, duels, the camp between battles, War mode, the Library. They reuse the same rules core, so each is content work, not engine work.
- **Next is R3**, the Beach finished to release quality. Terrain materials (CC0 photoscans), light, weather, camera, effects, HUD and the web build's music and sound can all start now. The soldiers, horses and elephants need the first purchase from the shopping list.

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
