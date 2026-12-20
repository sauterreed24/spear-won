# Spear-Won: the Unreal rebuild

Starts after the current web-build quality pass is merged. The web build stays live at spear-won.vercel.app as the reference until the Unreal build passes it.

## Why Unreal

- Highest visual ceiling of the engines a small team can ship on Steam: Lumen lighting, Nanite, landscape and foliage tools, real skeletal animation, a large marketplace (Fab) with rigged, animated ancient soldiers.
- Since UE 5.8 the editor ships its own MCP server (Unreal MCP) with Claude Code as the default client, so Claude Code can drive the editor, run the game and take screenshots itself.
- Royalty: 5% of gross only past the first US$1,000,000 per game. Check the current EULA before release.
- Trade-offs: needs a Windows PC with a real GPU for development, big downloads, and phones become a later port at best.

## R0. Setup (Reed, about an hour)

1. Confirm the PC: Windows 10/11, a dedicated NVIDIA or AMD GPU with 8 GB or more of video memory, 32 GB RAM, 200 GB free on an SSD. If the laptop falls short, decide on a desktop or a cloud GPU machine before anything else.
2. Install the Epic Games Launcher and Unreal Engine 5.9, Visual Studio 2022 with the "Game development with C++" workload, Git and Git LFS, and Claude Code.
3. Create a new private GitHub repo, `sauterreed24/spear-won-unreal`. Put `docs/rebuild/CLAUDE.md` from this folder in it as `CLAUDE.md`, and this plan as `docs/plan.md`.
4. Open Claude Code in that folder and say: "Read CLAUDE.md and docs/plan.md, then start R1."

## R1. Art direction and the shopping list

- Pick one look and write `docs/art-direction.md`: palette, lighting mood per chapter, how stylized or realistic, reference images.
- Shortlist assets on Fab and elsewhere that fit it: soldiers for each army (Macedon, Carthage, Rome, Syracuse, Elymians, Campanians), horses, elephants, chariots, Mediterranean terrain, Greek and Punic buildings, an animation set for spear, sword, bow, sling and cavalry. Prices and licences on one page for Reed to approve.
- Decide what gets commissioned (Menon, Alexander, the generals' faces and portraits) and get quotes.

## R2. The rules core

- Port the hex grid, units, terrain, combat, morale, XP, AI and turn flow to C++ from the web build (`10-core.js`, `50-rules.js`, `55-depth.js`, `56-terrain.js`).
- Automated tests from day one, ported from `checks/adv.js` and `checks/fuzz.js`.
- Playable with plain placeholder shapes, so the rules are proven before art lands.

## R3. Vertical slice: the Beach (the quality gate)

One battle, finished to release quality: real terrain and sea, Lumen lighting, the Macedonian and Carthaginian armies modelled and animated, a tactics camera that feels good, close-up combat scenes, the HUD and forecast, music and sound. Reed plays it. Nothing else gets built until he says this is the bar.

## R4. Depth

Find where battles go flat (Reed's playtest plus bot logs) and fix the battle design itself: enemy types that each force a different answer, map objectives beyond "kill the boss", terrain that changes the plan, reinforcements and timing, and generals who fight in recognisable ways. Each change names the decision it adds.

## R5. The whole game

Remaining story chapters, camp, the campaign map and lasting choices, War mode with its four powers, Deeds, the Library.

## R6. Steam

Steamworks, achievements from the Deeds, cloud saves, controller support, settings and scalability, the store page and trailer (Reed approves anything public), the CC0 re-render of the Sonatina parts of the score.
