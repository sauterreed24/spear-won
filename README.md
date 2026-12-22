# Spear-Won: Sons of Opis Tactics

**Spear-Won, as told by Menon** is the front page now: an old soldier in a wine shop tells a war story, and every lie he tells turns up on the battlefield. One thumb, portrait phone, about 360 KB. Source in `tale/`, build with `tools/tale.sh`, notes in `IMPROVE.md`.

The two older games are still here and keep their saves: the first web game at `/classic/` (source in `src/`) and the Godot rebuild at `/new/` (source in `game/`). The rest of this page is about them.

## The first web game

A turn-based tactics game set in an alternate 323 BC. Alexander lives, turns west, and lands on Sicily. You command his file leader, Menon, through a seven-chapter story (Act I in Sicily, Act II in Africa), or fight a sandbox War for Sicily against Carthage, Rome or Syracuse. A Library of about fifty entries covers the real and alternate history behind it.

The whole game is one HTML page built with three.js. Music and sound effects are separate mp3 files next to it.

## The Godot rebuild

The game is being rebuilt in Godot 4 for Steam, in `game/`. The web build described below is frozen as the design reference; `CLAUDE.md` has the rules for the rebuild and `docs/plan.md` the milestones.

- **Play it:** [spear-won.vercel.app/new/](https://spear-won.vercel.app/new/) (same Vercel sign-in). Chapter I, the Beach, with stand-in figures.
- **Layout:** `game/rules/` (the rules, no rendering), `game/chapters/` (story battles), `game/view/` (the battle screen), `game/data/rules.json` (balance tables taken from the web build), `game/tests/` (GUT tests).
- **Tests:** `tools/godot/test.sh` runs every test headless. Needs Godot 4.7 on the path as `godot`.
- **Builds:** `tools/godot/export.sh web` writes `dist/new/`; `tools/godot/export.sh windows` writes `build/windows/SpearWon.exe`.
- **Screenshots:** `tools/godot/capture.sh docs/captures/<milestone>` (needs Xvfb; uses software rendering).
- **Bot:** `godot --headless --path game -s res://tools/bot_run.gd -- 1.0 20` plays 20 Beach games on Veteran.

## Play it

**[Play Spear-Won](https://spear-won.vercel.app)** in any browser, phone or desktop. It updates itself a minute or two after every push to `main`. The site is private: sign in to Vercel as sauterreed24 when it asks.

Every other branch pushed to GitHub gets its own preview link too, listed under Deployments in the Vercel project, so a change can be played before it reaches `main`.

## Running it locally

Open `dist/classic/index.html` through any web server, for example:

```
cd dist && python3 -m http.server 8000
```

then visit http://localhost:8000. It runs on desktop and phone browsers. Opening the file straight from disk (`file://`) works but plays silently, because browsers block audio fetches from `file://` (see Known issues).

## Building

```
tools/build.sh
```

`build.py` joins every `src/*.js` file in name order into one script, wraps it in `src/00-head.html`, and writes:

- `dist/classic/index.html`: the game, loading three.js r128 from cdnjs.
- `dist/classic/test.html`: the same game plus `test/*.js` (the bot) and a `window.__T` hook, loading three.js from `node_modules`. Not committed.

`build.sh` also syntax-checks both pages. There is no bundler and no framework.

## Testing

Needs Python 3, Playwright (`pip install playwright` then `playwright install chromium`) and Node (run `npm install` once; the test page loads three.js from `node_modules`). Set `CHROME=/path/to/chrome` to use a real Chrome instead of Playwright's Chromium.

| Command | What it does |
|---|---|
| `python3 tools/run.py @checks/adv.js` | 10 adversarial rule checks (hiding AI, supplies, kill odds, saves, sieges, envoys, rain, quitting mid-turn, undo) |
| `python3 tools/run.py @checks/fuzz.js` | Random actions with invariant checks; must end with 0 errors |
| `python3 tools/run.py @checks/pace.js` | Times enemy turns, with and without Hurry, and checks that quicker pacing leaves battles unchanged |
| `python3 tools/run.py @checks/deeds.js` | Deeds: what a story battle or a war earns, the end-screen list, the Deeds page, and old or broken deed data |
| `python3 tools/run.py @checks/duels.js` | Duels: each general's habit, learning it by fighting him, Read him with Momentum, pressing the attack, and broken duel records |
| `python3 tools/run.py @checks/firstrun.js` | A new player's first run: taps and words before the first order, the opening view, the field prompts. Needs a fresh browser |
| `python3 tools/shot.py 390 844 touch "js:..." "js:@checks/overlap.js"` | Text that overlaps or spills inside a panel, on whatever screen the steps reach |
| `python3 tools/shot.py 844 390 touch "js:..." "js:@checks/hudclash.js"` | Battle panels that cover each other (card, forecast, prompts, the commander's bar) |
| `python3 tools/shot.py 1600 900 mouse "js:@checks/firstrun.js" "js:@checks/flank.js"` | Flank and rear attacks deal the damage the forecast shows |
| `tools/campaign.sh 1 0000000 vet-a` | Bot plays the full story (DIFF 0.8 Recruit, 1 Veteran, 1.25 Companion; one digit per story choice) |
| `tools/war.sh car m 1` | Bot plays one War game as Macedon against Carthage on a medium island, Veteran. Powers: `mac car rom syr`; sizes `s m l`; a fourth argument picks the bot's power, e.g. `tools/war.sh mac l 1 rom` |
| `tools/matrix.sh /tmp/mx 4 m 1` | Bot plays every War pairing (each power against each other power) REPS times and prints a win table by player power and by enemy power. Arguments: output folder, reps, size, difficulty, games at once. Run it again on the same folder to reprint the table |
| `python3 tools/run.py @checks/warwin.js` | War as each power: seats, generals and armies for all 12 pairings, the three ways a war ends, and the wording |
| `python3 tools/shot.py 1280 720 mouse "js:..." "shot:/tmp/a.png"` | Scripted screenshots at any size, mouse or touch |
| `python3 tools/scenes.py 390 844 touch OUT phone-` | Screenshots of the screens players see most: dialogue, map, selected, forecast, cutaway, enemy phase, War map, town. `CHECKS=1` also runs overlap, hudclash and fontsize on each |
| `python3 tools/shot.py 390 844 touch "js:..." "js:@checks/fontsize.js"` | Visible text under 11 px |
| `python3 tools/run.py @checks/perf.js` | Draw calls, triangles and frame time on the heaviest story map and a large War island (`window.__PQ` picks the quality) |
| `python3 tools/run.py "window.__SAVE = $(cat checks/fixtures/save-b229860.json); $(cat checks/oldsave.js)"` | A save from an older build opens in camp and plays two turns |
| `tools/premerge.sh OUT [quick]` | Build, adv, fuzz (story and war), old save, voice, then both story paths on Veteran and Companion and three War games; prints a summary |

The bot lives in `test/bot.js` and only exists in `test.html`. Scenario scripts belong in `checks/`, never in `test/`, because everything in `test/` is bundled into the test page.

## Source map

| File | Contents |
|---|---|
| `00-head.html` | Page shell, CSS, HUD markup, title screen |
| `05-lib.js` | Geometry helpers and building models |
| `10-core.js` | Math, hex grid, unit and terrain data, saves |
| `20-gfx.js` | Renderer, post-processing, sky, battlefield |
| `21-world.js` | Real geography beyond the battlefield |
| `22-mat.js` | Materials, emblem atlas, lighting |
| `23-arch.js` | Period architecture on hexes |
| `24-veg.js` | Sicilian vegetation |
| `25-sea.js` | Ships offshore |
| `30-figs.js` | Soldiers, horses and elephants: anatomy and kit per unit |
| `40-view.js` | Animation, projectiles, camera |
| `41-particles.js` | Particles |
| `42-combat.js` | Combat feel: hit-stop, shake, duel lines |
| `43-weather.js` | Mist, rain and storms |
| `44-cull.js` | Scenery culling |
| `50-rules.js` | Units, movement, combat, morale, XP, AI, turns |
| `55-depth.js` | Kill odds, fatigue, doctrines, supplies, relief, enemy intent, chronicle |
| `56-terrain.js` | What each kind of soldier can do on each kind of ground |
| `60-modes.js` | Story campaign, camp, campaign map, menus |
| `65-war.js` | War mode |
| `66-wardepth.js` | Sieges, supply, envoys, unrest |
| `68-deeds.js` | Deeds: goals that carry from one game to the next, saved under `sw-deeds` |
| `70-ui.js` | HUD, dialogue, portraits, forecast, overlays |
| `71-info.js` | Unit and building encyclopaedia |
| `72-lore.js` | The Library |
| `74-act2.js` | Act II: Africa |
| `79-duels.js` | Duel habits for each general, and what you have learned about them (`sw-duels`) |
| `80-input.js` | Taps, orders, duels, camera, keys |
| `83-phone.js` | Phone layout: folding unit card, short field prompts, thin War boss bar |
| `84-hud.js` | Slim phone top bar, one-line unit card, town sheet, toasts, unit badges |
| `85-audio.js` | Audio engine and synthesized effects |
| `86-tracks.js` | Recorded score with seamless loops |
| `87-ambience.js` | Wind, surf, insects, birds |
| `90-main.js` | Boot, title diorama, main loop |

`audio-src/` holds the Python scripts that rendered the score (`music/`) and effects (`sfx/`) from sample libraries. They have hard-coded paths and need the libraries downloaded first; they are kept for reference and re-rendering.

## Known issues

- **No sound from `file://`.** The game fetches `music/*.mp3` and `sfx/*.mp3`, which Chromium blocks on `file://`. A desktop build (Electron, Tauri) has to serve them over a custom protocol or inline them.
- **Network needed on first load.** three.js comes from cdnjs and the two fonts from Google Fonts. A store build should vendor both.
- **One sample library needs replacing before a paid release.** See `CREDITS.md`.

## License

All rights reserved. This repository is private and not open source.
