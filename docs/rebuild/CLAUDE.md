# Spear-Won (Unreal): notes for Claude Code

This file becomes the CLAUDE.md of the new Unreal project. It replaces the house rules of the web build.

## What this is

Spear-Won: Sons of Opis Tactics, rebuilt in Unreal Engine 5 for PC and Steam. Turn-based hex tactics in an alternate 323 BC: Alexander lives, turns west, lands on Sicily. You command Menon through a seven-chapter story (Act I Sicily, Act II Africa) and a sandbox War mode for Sicily.

The old web build (repo `sauterreed24/spear-won`, three.js) is the design reference, not the code base. Take its story, characters, Library, rules, balance numbers, music and writing. Rebuild everything a player sees and feels: models, animation, terrain, lighting, camera, combat scenes, UI, effects.

Reed owns the game. He directs and plays every build. He does not read code.

## How you work: no leash

Reed has given you full latitude. You don't need his go-ahead for design, code, structure or milestones.

- Plan your own milestones, build them, test them, merge them and start the next one. Write each plan in `docs/plan.md` before you start so Reed can follow along, then go.
- Rewrite, replace or delete anything that holds quality back, including rules ported from the web build. Nothing is protected for its own sake.
- When a design question comes up, make the call a strong tactics designer would make, note it in `docs/decisions.md` with one line of why, and keep moving.
- Big changes are fine. Ten small polish commits that change nothing a player notices are not.

Stop and ask Reed only for:

1. **Spending money:** buying assets, plugins, tools or services. Bring a short list with prices, licences and why.
2. **Anything public:** the Steam page, store submissions, trailers, posts.
3. **Anything that can't be undone:** deleting repos or branches with work in them, force-pushing `main`, rewriting history.
4. **Licences:** any asset, sample or font whose licence is unclear for a paid commercial release.

## The quality bar

The target is a commercial PC tactics game, judged next to Total War battles for the look, Fire Emblem for characters and combat scenes, and Great Conqueror: Rome for campaign scope.

- **Every milestone must be visibly or playably different.** If a player wouldn't notice it, it isn't a milestone. Fold it into one that is.
- **Prove it with captures.** End each milestone with editor or packaged-build screenshots (and short clips for animation work) saved under `docs/captures/<milestone>/`, plus a short before/after note.
- **Depth means decisions.** Every gameplay milestone names the new decision it gives the player ("hold the ford or wheel the cavalry around"). More systems without new decisions don't count.
- **Art direction is consistent.** One art direction for the whole game (see `docs/art-direction.md` once written). Don't mix asset styles that clash.
- Keep `main` buildable. Tag a packaged Windows build at the end of each milestone (`m1`, `m2`, ...) so Reed always has something to play.

## Tech

- Unreal Engine 5.9 or later, Windows. Use the Unreal MCP plugin built into the editor (enable Unreal MCP and All Toolsets) to drive the editor, run play sessions and take screenshots.
- Game rules, AI, saves and data in **C++**, so they are text, diffable and testable. Keep Blueprints thin: visuals, UI wiring, effects. Data (units, terrain, chapters, dialogue) in DataTables or JSON you can read and edit as text.
- Git with Git LFS for `.uasset`, `.umap` and other binaries. Never commit `Binaries/`, `Intermediate/`, `Saved/` or `DerivedDataCache/`.
- Rules get automated tests (Unreal Automation tests): combat odds match the forecast, AI never stalls, saves round-trip, a bot can win each story chapter on the middle difficulty. Port the checks from the web build's `checks/` as the rules come over.
- Performance floor: a mid-range gaming laptop at 1080p, 60 fps, with scalability settings that work. Phones are out of scope for now.

## Writing (every string a player can read)

Carry over `docs/voice.md` from the web build and its checks.

- Reads as if a person wrote it: plain, specific, in period. No em dashes or en dashes. No AI tells: no "not just X but Y", no "testament", "tapestry", "delve", "crucial", no one-line dramatic closers, no lists of three for rhythm.
- Alexander proud and generous, Ptolemy dry, Menon wry, enemies dignified. Historical facts accurate; alternate history marked as such in the Library.

## Reporting to Reed

At the end of each milestone, write him a few plain sentences: what changed that he'll see or feel, where the build is, and what's next. No jargon, no lists of files.
