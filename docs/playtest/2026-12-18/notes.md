# Playtest notes, 18 December 2026

Played and tested `main` at commit 43a0bde, built in a cloud container. Screenshots are in this folder: `phone-*` is 390x844 touch, `desk-*` is 1600x900 mouse.

## What I ran and what it showed

| What | Result |
|---|---|
| `tools/build.sh` | OK, 646 KB. The rebuilt `dist/index.html` is byte for byte the committed one. |
| `checks/adv.js` | 10 of 10 PASS. Worst kill-chance error 2.5 points over 41 pairs. |
| `checks/fuzz.js` | 0 errors in 4 runs: story chapter 1 (seed 1), story chapter 4 (seed 5), War on Veteran (seed 1), War on Companion (seed 7). |
| Story, Veteran, choices `0000000` | Won all 7 chapters, each on the first try. 195 s. |
| Story, Veteran, choices `1111111` | Won all 7, first try. Spared Carthage (see tool note 3). |
| Story, Veteran, choices `11111111` | Won all 7, first try. Destroyed Carthage. |
| Story, Companion, choices `0000000` | Lost White Tunis twice (Menon fell), won on the third try with Menon on 28 of 219. Won the rest first try. |
| War vs Rome, medium, Veteran | Bot lost Heraclea on turn 17. |
| War vs Carthage, medium, Veteran | No result after 45 turns. Carthage held 7 towns to the bot's 2 and grew to 30 companies, but never took Heraclea. |
| War vs Syracuse, medium, Veteran | No result after 45 turns. From turn 17 the bot held 7 of 8 towns and had 16 companies to Syracuse's 1, and still never took the capital. This may be the bot's siege play rather than the game; not proven either way. |
| `checks/overlap.js` | Clean on every screen I captured, both sizes (title, Library, camp, campaign map, prologue, rules screen, battle, selection, forecast, duel, War setup, War map, town). |

## Tools that did not run as documented

1. **Playwright's browser would not install here.** `pip install playwright` installs version 1.66, which wants Chromium build 1259. `python3 -m playwright install chromium` fails because this container's network blocks `cdn.playwright.dev`. The bare `playwright install chromium` command reports success, but it is a different, pre-installed Playwright checking its own browser. I ran every test with `CHROME=/opt/pw-browsers/chromium`, the option the README documents for this. On your own machine the normal steps should work; I have not checked that.
2. **The README's War example crashes.** `tools/war.sh carthage normal 1` stops with `TypeError: Cannot read properties of undefined (reading 'boss')`. The tool wants `car`, `rom` or `syr` and `s`, `m` or `l`. I used those.
3. **`tools/campaign.sh` takes one digit per choice, and path B has 8 choices**, because the Eryx treasury choice only comes up there. A 7-digit `1111111` quietly takes the first option at the end and spares Carthage. I ran `11111111` to cover the Destroy Carthage ending.
4. **The bot's duel log is off by one chapter** when a boss dies in the duel. The battle ends before the bot writes the duel down, so "Bostar" appears in the Eryx record after you executed him. The game is fine; only the log is wrong.
5. **No graphics card here.** The game renders at 1.7 frames a second at 1600x900 and 3.7 at 390x844, and picked the Fast graphics setting by itself. The screenshots are at Fast, not Ultra; on your machine it looks better. Because the game's pauses run on frame time, everything plays slowly here, so I timed turns with rendering switched off, which measures how long the animations are scripted to take.
6. **No sound in any test.** The test page loads from `file://`, which blocks the audio files (the known issue). I could not check music or effects at all.

## What feels thin, confusing, slow or repetitive

### The first fifteen minutes

- **About 630 words over 11 screens before the first move.** Two history screens (132 and 130 words, `phone-1-prologue`), eight lines of dialogue, then "How to command" (about 180 words, `phone-2-tutorial`), which covers command points, standing orders, facing, flanks, woods blocking missiles, momentum, abilities and weather all at once. Getting through it took 19 taps, because tapping a line while it types finishes the line instead of moving on.
- Turn 2 brings a second rules screen ("Reading the field"). War opens with "Running a war": 7 paragraphs, about 280 words (`desk-10-war-rules`).
- **When you get control, the enemy is not on screen** at either size. On the phone you see Menon's corner of the beach and a wall of trees; Bostar's fort, the goal, is off the top (`phone-3-battle-start`, `desk-3-battle-start`). The red intent arrows run off screen.
- On a phone a move takes two taps on the hex. The rules screen says so in brackets; nothing on the field shows it.

### Reading the battlefield

- **Trees hide companies.** In both forecast shots the attacker and the target are half behind the canopy (`desk-5-forecast`, `phone-5-forecast`).
- **Team colour is not consistent.** My Cretan archers wear red, like the Carthaginian infantry. I had to list the units to be sure the red company at the bottom right of `desk-3-battle-start` was mine.
- **On the phone the forecast panel covers the action buttons** (Attack, Shield rush, Hold here). To use Shield rush on the target you are looking at, you have to press Back first. Compare `phone-5-forecast` with `desk-5-forecast`.
- **Duel camera.** The fort tower stands between Menon and Bostar (`desk-6-duel`), and on the phone a rock sits in front (`phone-6-duel`). Caveat: I placed Menon next to Bostar by script, so a real approach might frame better.
- **"Battle scenes: Mine only" does not do what it says.** It only skips fights where neither side is yours, so in the story, where every enemy attack hits you, it plays like "Every attack" (`src/40-view.js:216`).

### Slow

- **The enemy turn takes 21 to 34 seconds in chapter 1** from End turn until you can order again (6 enemy companies plus your own companies acting on standing orders). In the final chapter, with 15 enemy companies, it takes 15 to 30 seconds.
- Over three turns of chapter 1: walking took 35 s (19 marches, about 1.8 s each), attacks 45 s (15 attacks, about 3 s each), turn banners 8 s. Turning battle scenes off saves about 4 s a turn.
- Pace has Normal and Fast (1.8x) only. There is no way to hurry an enemy turn already under way. The code has a `GS.quick` flag that marches and banners check, but nothing ever sets it.

### Thin and repetitive

- **Nothing comes after the credits.** The ending sends you to the campaign map, where every chapter says Won and none can be replayed; the message says to start a new campaign from the title. Doing that (Story, then New campaign) overwrites your only save with one tap and no second confirmation.
- **A second run plays the same battles.** Every battle is a hand-built map with fixed enemy positions. Of the 8 choices, only one (Eryx) changes which battle you fight; the others change gold, allies, enemy levels, dialogue and the epilogue.
- No achievements, stats, unlocks, or harder mode above Companion. Battle honours (two diamonds per chapter) pay a drachmae bonus and are shown on the campaign map, but lead to nothing else.
- **Every duel is the same three-button guess** (3 rounds, one line of text as the tell). The bot fought 7 to 10 duels per campaign.
- **In War you are always Macedon at Heraclea.** You pick the enemy and the island size. Carthage, Rome and Syracuse already have traits, units, bosses and AI personalities that the player never gets to use. A war that is decided does not end (the Syracuse game above).
- **Menus are text on a dark background.** On desktop the camp uses the left two-thirds of the screen and leaves the rest empty (`desk-camp`). On the phone the title card covers the whole diorama (`phone-title`).

### Steam gaps (all known)

three.js and the fonts come from CDNs; audio is fetched; saves live in the browser; settings are sound and music on or off, with no volume levels; no fullscreen or resolution setting; no controller code; no achievements.

## Works well, keep it

- The forecast panel: damage ranges, crit chance, counter, and the reasons ("Heavy infantry beats spearmen +15%", "Attack from the rear +50%") (`desk-5-forecast`).
- Enemy intent arrows with damage numbers on them.
- The Library: writing, layout and the "What really happened / In this story" boxes (`desk-library`).
- War setup faction cards (`desk-7-warsetup`) and random islands (`desk-8-warmap`, `desk-8b-warmap-another-island`).
- Story balance: both branches win on Veteran first time; Companion makes the bot lose and retry.
