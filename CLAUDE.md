# Spear-Won: notes for Claude Code

These are the house rules for the Godot rebuild. They replace the web build's rules, which are kept in `docs/web-build-CLAUDE.md` for reference only.

## What this is

Spear-Won: Sons of Opis Tactics, rebuilt in Godot 4 for Steam (Windows, Mac, Linux) and later phones. Turn-based hex tactics in an alternate 323 BC: Alexander lives, turns west, lands on Sicily. You command Menon through a seven-chapter story (Act I Sicily, Act II Africa) and a sandbox War mode for Sicily.

The new game lives in `game/` (the Godot project). Everything else at the root (`src/`, `dist/`, `checks/`, `music/`, `sfx/`) is the old three.js web build. It is frozen: don't add features to it. It is the design reference. Take its story, characters, Library, rules, balance numbers, music, sound and writing. Rebuild everything a player sees and feels: models, animation, terrain, lighting, camera, combat scenes, UI, effects.

Reed owns the game. He directs and plays every build. He does not read code.

## How you work: no leash

Reed has given you full latitude. You don't need his go-ahead for design, code, structure or milestones.

- Plan your own milestones, build them, test them, merge them to `main` and start the next one. Write each plan in `docs/plan.md` before you start so Reed can follow along, then go.
- Rewrite, replace or delete anything that holds quality back, including rules ported from the web build. Nothing is protected for its own sake.
- When a design question comes up, make the call a strong tactics designer would make, note it in `docs/decisions.md` with one line of why, and keep moving.
- Big changes are fine. Ten small polish commits that change nothing a player notices are not.

Stop and ask Reed only for:

1. **Spending money:** Reed's budget is zero beyond his Claude subscription. Use free tools and free assets only (see `docs/free-assets.md`) and don't bring him purchase lists. Anything that would truly need money (the Steam fee when we ship) goes to him as a question.
2. **Anything public:** the Steam page, store submissions, trailers, posts.
3. **Anything that can't be undone:** deleting the repo or branches with work in them, force-pushing `main`, rewriting history.
4. **Licences:** any asset, sample or font whose licence is unclear for a paid commercial game made in Godot.

## The quality bar

The target is a commercial PC tactics game, judged next to Total War battles for the look, Fire Emblem for characters and combat scenes, and Great Conqueror: Rome for campaign scope.

- **Every milestone must be visibly or playably different.** If a player wouldn't notice it, it isn't a milestone. Fold it into one that is.
- **Prove it with captures.** End each milestone with screenshots (and short clips for animation work) saved under `docs/captures/<milestone>/`, plus a short before/after note.
- **Depth means decisions.** Every gameplay milestone names the new decision it gives the player ("hold the ford or wheel the cavalry around"). More systems without new decisions don't count.
- **Real art, one style.** Characters, horses, elephants, buildings and terrain are real rigged, textured and animated models, not shapes built in code. One art direction for the whole game (`docs/art-direction.md`). Don't mix asset styles that clash.
- Keep `main` playable. Every merge updates the web export Reed plays (below).

## Tech

- **Godot 4.7 or later, GDScript with static types.** Scenes and resources as text (`.tscn`, `.tres`) so everything is diffable. Data (units, terrain, chapters, dialogue) in resources or JSON you can read and edit as text.
- **Renderers:** Forward+ for the Steam build, with Godot's lighting, shadows, fog and post-processing pushed as far as the art direction wants. The web export uses the Compatibility renderer; make it look as good as it can, but the Forward+ build is the real one.
- **Assets:** glTF (`.glb`) preferred, FBX fine. Store binaries (models, textures, audio) with Git LFS. Only use free assets whose licence allows a paid game in Godot (CC0 preferred). Many Fab listings are Unreal-only formats; skip those.
- **Running in the cloud:** download the Godot editor and export templates from GitHub releases. Run tests and the bot with `--headless`. For screenshots without a GPU, use software rendering (Mesa llvmpipe or lavapipe); it's slow, so keep capture scenes short.
- **Tests from day one** (GUT or gdUnit4): combat odds match the forecast, AI never stalls, saves round-trip, a bot can win each story chapter on the middle difficulty. Port the checks from the web build's `checks/` as the rules come over.
- **Performance floor:** 60 fps at 1080p on medium settings on a laptop with Intel integrated graphics like Reed's (Core Ultra 5, 16 GB RAM). Scalability settings for low, medium and high. Phones come later on Godot's Mobile renderer.
- **Steam:** GodotSteam for Steamworks when we get there.

## How Reed plays it

- Reed plays in the browser from the Play link at the top of the README: https://sauterreed24.github.io/spear-won/ (GitHub Pages). He doesn't want to download anything. Every push to `main` that changes the game rebuilds it (`.github/workflows/play.yml`). Keep that link working.
- The same run also replaces the Windows build at https://github.com/sauterreed24/spear-won/releases/tag/play.
- The repo is public (Reed's choice, Dec 22, 2026). Never commit a key, a private address or anything personal.
- To let him try something before it is merged, build it with `tools/godot/export.sh windows` and send him the zip.
- Judge the look and speed in the browser build first, since that is what he plays.
- The Vercel site is parked (Reed, Dec 22, 2026: he hit the free limit and cares about the game, not the site). `vercel.json` switches its deployments off. Don't turn them back on, and don't commit a new web export with each change: `dist/` is about 125 MB every time. The old web game stays in `dist/old/`.

## Writing (every string a player can read)

Follow `docs/voice.md` and keep a voice check like the web build's `checks/voice.js`.

- Reads as if a person wrote it: plain, specific, in period. No em dashes or en dashes. No AI tells: no "not just X but Y", no "testament", "tapestry", "delve", "crucial", no one-line dramatic closers, no lists of three for rhythm.
- Alexander proud and generous, Ptolemy dry, Menon wry, enemies dignified. Historical facts accurate; alternate history marked as such in the Library.

## Reporting to Reed

At the end of each milestone, write him a few plain sentences: what changed that he'll see or feel, where to play it, and what's next. No jargon, no lists of files.
