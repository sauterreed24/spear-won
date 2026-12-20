# Spear-Won: the Godot rebuild

Reed chose Godot 4 on Dec 19, 2026. It is free, runs on his laptop, and Claude Code can build, test and export it entirely in the cloud. The look comes from real models, animation, lighting and art direction, which is the gap between the web build and a commercial game.

Claude Code updates this file at the start of each milestone.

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
