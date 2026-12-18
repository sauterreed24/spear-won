# Roadmap: from a good browser game to a Steam release people replay

Written 18 December 2026 after a full playtest. The evidence behind every point is in `docs/playtest/2026-12-18/notes.md`, with screenshots next to it.

Rules for every milestone: one branch, small commits, `dist/index.html` rebuilt with every source change, the checks in CLAUDE.md run and reported, and screenshots at 390x844 touch and 1600x900 mouse for anything you can see. Nothing is called done until it has been run and seen to work.

**Needs a decision from Reed** is marked on the milestones that need one. Each one names the decision.

## The order, and why

| # | Milestone | Size | Your decision? |
|---|---|---|---|
| 1 | Quick enemy turns | Small | No, only the go-ahead |
| 2 | The first fifteen minutes | Medium | Yes: how much history comes before the first battle |
| 3 | A battlefield you can read at a glance | Medium | Yes: how your army is marked (art direction) |
| 4 | War as any of the four powers | Medium | Yes: which starts, and what counts as winning |
| 5 | A second campaign worth playing | Large | Yes: story changes and what Legend unlocks |
| 6 | The desktop build for Steam | Large | Yes: platforms, and whether to support controllers now |
| 7 | A soundtrack you own outright | Medium | Yes: you approve the new score by ear |
| 8 | Next Fest demo and store page | Medium | Yes: price, demo contents, capsule art |

Milestones 1 to 3 come first because every player feels them in every session, and they are what a demo player sees in the first ten minutes. Milestones 4 and 5 give people a reason to come back after the credits. Milestones 6 to 8 are the Steam release. The score is re-rendered before the demo because a public demo is a release too.

---

## 1. Quick enemy turns (small)

**What a player notices.** After End turn you are back in command in about half the time, and you can hurry any enemy turn to a few seconds without missing what happened.

**Why first.** It is the wait a player sits through most. Today it takes 21 to 34 seconds per turn in chapter 1 and 15 to 30 in the final battle. The time is spread over marching (about 1.8 s per company), attacks (about 3 s each) and banners (about 1 s each, two or three per turn). There is no way to speed up a turn already under way.

**What changes.** A Hurry button where End turn sits during the enemy's turn; quicker marches when nobody fights; shorter turn banners; "Mine only" battle scenes that actually skip the enemy's close-ups. Detail in the last section of this file.

**Risk to what works.** Turn flow and quitting mid-turn (adv check 9), the bot's timing, and hit-stop or slow motion getting stuck at the wrong speed. The enemy's decisions themselves do not change.

**How I'll prove it.** A new `checks/pace.js` times enemy turns before and after, and checks that a hurried turn ends with every company on the same hex and at the same strength as an unhurried one. Plus adv, fuzz, both Veteran story paths, one Companion run, two War games, and screenshots.

---

## 2. The first fifteen minutes (medium)

**What a player notices.** You are moving soldiers within a minute of pressing Story. Each rule is explained when it first matters, in a line or two, on the field, and the opening camera shows what you are fighting for.

**Why.** Today a new player reads about 630 words over 11 screens before the first move, then gets a 180-word rules screen covering eight systems at once. Turn 2 brings another one, and War opens with 280 words. When control arrives, neither the enemy nor the fort is on screen.

**What changes.**
- The two history screens become one short scene with the rest a tap away in the Library. Which lines stay is your call.
- "How to command" is split into short prompts that each appear once, at the moment they apply: the first time you select a company, the first time an enemy is in reach, the first time you could hit a flank, the first time command runs out, the first time you end a turn with companies unordered. The same for War's first turns.
- The opening camera frames Bostar's fort and your army together before handing over.
- The phone title shows some of the diorama. The camp uses the full width on desktop. "New campaign" asks before it overwrites a saved campaign.
- Every tutorial prompt can be read again from the menu ("Field manual"), so nothing is lost by cutting the walls of text.

**Risk to what works.** Tutorial flags in saves (`sw-tut`, `sw-tut3`, `sw-wtut2`) must keep working for players who have already seen them. Prompts must never block the bot or a hurried enemy turn. Text overlap on phones.

**How I'll prove it.** A `checks/firstrun.js` that plays the opening the way a new player would and counts words and taps before the first move (today: about 630 words, 19 taps; the target is under 120 words and under 8 taps). Screenshots of every new prompt at both sizes, the overlap check on each, and the usual checks.

**Needs a decision from Reed:** how much of the Babylon and Last Plans history stays before the first battle, and the wording of the shortened scene.

---

## 3. A battlefield you can read at a glance (medium)

**What a player notices.** You can always see your companies and the one you are attacking, tell yours from theirs at a glance, and feel each hit land.

**Why.** Trees hide both sides of a fight in the forecast shots. My Cretan archers wear red like the Carthaginians. On a phone the forecast panel covers Attack and Shield rush. In the duel shot the fort tower stands between Menon and Bostar.

**What changes.**
- Trees thin out (fade or shrink) around the selected company, its target, and any fight in progress.
- Every company of yours gets the same mark that reads at phone size, such as a coloured shield rim, banner or ground ring. Enemy companies get theirs.
- On phones the forecast panel and the action buttons share the space instead of overlapping.
- The duel and battle-scene cameras pick an angle with a clear line between the two fighters.
- Hit feedback gets louder where it is thin today: a clearer flash and number on a kill or a rout, and a distinct sound and shake for flank and rear hits so the bonus is felt as well as read. To be tuned on your machine, because I can't hear or see full-speed play in this container.

**Risk to what works.** Frame rate on phones (fading trees must not add draw calls or allocate each frame), the terrain concealment rules (a tree that fades for readability must still hide units as the rules say), screenshots and the overlap check.

**How I'll prove it.** The same battle positions shot before and after at both sizes, a frame-time check on the phone size with and without the change, adv check 1 (hiding AI) still passing, and the overlap check.

**Needs a decision from Reed:** how your army is marked (shield rims, banners, ground rings or something else). That is art direction.

---

## 4. War as any of the four powers (medium)

**What a player notices.** On the War setup screen you can be Carthage, Rome or Syracuse as well as Macedon, each starting from its own city with its own traits and army, and a war that is clearly won ends with a proper victory.

**Why this, for replay.** War is the open-ended mode, and the islands are already random. The three enemy powers already have traits, unit lists, bosses and AI personalities, but nobody can play them, so each new faction is a new way to play that costs little new art or story. It also fixes something the playtest found: two of the three bot wars were still going after 45 turns, one of them with the bot holding 7 of 8 towns.

**What changes.**
- Pick your power and your enemy (any pair), and the island size.
- Each power starts from its historical base: Carthage at Lilybaeum, Syracuse at Syracuse, Rome landing at Messana (Rome in Sicily in 322 BC is alternate history and the Library will say so).
- Two or three named starts with their own setup, for example "Agathocles' coup" (Syracuse, 317 BC, one city and a grudge).
- A war also ends when one side holds most of the island's towns for a few turns, or the other side has no army left.
- The unit encyclopaedia and the Library cover each power's view.

**Risk to what works.** The AI was tuned with Macedon as the player and may play badly as Macedon. Faction-specific code may assume the player is Macedon. Saves from older builds must still open. Envoys, sieges, supply lines and unrest have to work for every side.

**How I'll prove it.** Bot War games for every pair of powers on medium and at least one large island, fuzz runs as each power, adv checks 6 and 7 (sieges, envoys), and screenshots of setup and each starting city.

**Needs a decision from Reed:** which named starts, and what should count as winning a war (town share, turns held).

---

## 5. A second campaign worth playing (large)

**What a player notices.** Finishing the story unlocks Legend: a harder campaign where the battles shift from run to run, honours earn rewards you carry into the next run, and more of your choices change the battlefield instead of only the epilogue.

**Why this, for replay.** Today a second run plays the same seven maps with the same enemy positions, and only one choice of eight changes which battle you fight. The ingredients for a better second run are already here: battle honours are tracked, choices set flags that later chapters read, and defeats already change enemy levels.

**What changes.**
- **Legend difficulty**, unlocked by finishing the story. Enemies are promoted and bring extra reserves, and there is no easing after a defeat (today each loss lowers the enemy's levels, up to two).
- **An Iron option**: one save, and a company that falls is gone for good instead of losing a level.
- **Battles that shift.** Each chapter gets two or three variants of enemy deployment, reserves, weather and time of day, picked per run.
- **Choices with battlefield consequences.** Two or three existing choices change the next battle as well as its dialogue. Today sparing Bostar already opens a postern at Carthage; hiring Agathocles could open a harbour approach at Lilybaeum.
- **Laurels.** Honours earn laurels across runs. They buy a starting fortune for the next campaign (a veteran company, Agathocles' gold, an extra deployment slot) and cosmetic shield blazons. They also unlock "what if" entries in the Library.
- **A records page**: fastest wins, honours, endings seen, choices made.
- These give natural Steam achievements for milestone 6.

**Why not the other replay ideas, yet.**
- *A fully branching second storyline* is the biggest hook in theory. But every new battle has to be balanced on three difficulties and both paths, and it needs a lot of new writing. It's too expensive before launch, and better as a later update.
- *Challenge battles* (short puzzles with set forces) are good and suit a demo, but each one is hand-built. Legend variants and War starts give more replay for the work. They're a strong first free update after launch.

**Risk to what works.** Story balance is the big one: the bot must still win all seven chapters on Veteran down both paths, Recruit must stay easy, and Companion hard but fair, for every battle variant. Saves: new fields with defaults, old saves load. Menon dying must still lose the battle.

**How I'll prove it.** Bot campaigns on Recruit, Veteran, Companion and Legend, both paths, with each battle variant forced in turn; fuzz on every variant; the old-save check (adv 5); screenshots of the records page and Legend setup.

**Needs a decision from Reed:** which choices should change battles and how (story), what laurels buy, and whether Iron is offered at all.

---

## 6. The desktop build for Steam (large)

**What a player notices.** A Windows (and possibly Mac and Linux) app that starts offline with music and sound, has a proper settings screen, saves to a file, shows Steam achievements and syncs saves through Steam Cloud.

**What changes.**
- **Electron, not Tauri.** Electron ships its own Chromium, the same engine every test here runs on, so the WebGL, Web Audio and layout we have tested are what players get. Tauri uses each system's own web view (WebKit on Mac and Linux, including the Steam Deck), which would need a second round of testing for graphics and audio. The cost is a larger download, around 150 MB.
- **Offline audio.** The app serves the game from a custom `app://` protocol, so the existing `music/` and `sfx/` fetches work unchanged.
- **three.js and both fonts bundled locally**, with the MIT and OFL notices in the app. The web build switches to the local copies too, so Vercel stops depending on CDNs.
- **Settings:** master, music and effects volume sliders (the mixer already has separate channels), fullscreen, window size, resolution scale, graphics quality, battle scenes and pace. Existing settings are carried over.
- **Saves in a real file** in the user's app data folder, written safely with a backup copy, plus a one-time import of any browser save. Keys and format stay the same, so old saves open.
- **Steamworks:** achievements (list drafted from milestones 4 and 5), Steam Cloud on the save folder, the overlay.
- **Controllers.** The Steam Deck has a touch screen, and the game already works with taps alone, so it is playable on Deck from day one with touch plus Steam Input's trackpad mouse. Full gamepad play (a hex cursor and menu focus) is a medium job of its own, needed for "Deck Verified". My recommendation is after launch, unless you want Verified at launch.

**Risk to what works.** Saves (the biggest: a lost save is the worst bug a player can meet), audio start-up rules, the bot and tests (the test page must keep working in a browser), and window resizing on the HUD layout.

**How I'll prove it.** Launch the packaged app with networking switched off and check that every track and effect decodes; the save round-trip and old-save import as new checks; adv and fuzz inside the packaged app; overlap check at 1280x720, 1920x1080 and the Deck's 1280x800. Steamworks can only be fully tested with your Steam partner account, so that part is tested by you, with a checklist from me.

**Needs a decision from Reed:** platforms (Windows only first, or Mac and Linux too; Mac needs a paid Apple developer account for signing), whether to aim for Deck Verified at launch, and the app's name and icon.

---

## 7. A soundtrack you own outright (medium)

**What a player notices.** Ideally nothing. The score sounds as good as before, and the credits no longer need the Sonatina attribution.

**What changes.** Re-render every part that uses Sonatina Symphonic Orchestra (basses, choir, horns, trombones, timpani, cymbal, plus the `glint` and `collapse` effects) from CC0 samples, using the scripts in `audio-src/`. VSCO-2 Community Edition is already used and is CC0; it may cover the brass, timpani and basses. Choir is the likely gap. The options are a CC0 choir set, or moving those lines to strings and winds. I have not checked the VSCO-2 CE instrument list from here; that is the first step.

**Risk to what works.** The music's character changes; loop points (`music/loops.json`) must stay seamless; file sizes.

**How I'll prove it.** The render scripts reference only CC0 libraries (checked by a script), every loop is checked for a seamless join, and CREDITS.md is updated. Then the part only you can do: listen to old and new side by side.

**Needs a decision from Reed:** approval of the new score by ear, and what to do about the choir if no CC0 choir is good enough.

---

## 8. Next Fest demo and store page (medium)

**What a player notices.** A free demo on Steam with Act I's first two battles and a small War island, and a store page with screenshots that show the game at its best.

**What changes.**
- A demo build from the same code: chapters 1 and 2 (both Eryx paths), War on a small island capped at a number of turns, a closing screen that points to the full game, and demo saves that carry into the full game.
- A capture tool for store screenshots at 1920x1080 on Ultra, built on `tools/shot.py`. This has to run on a machine with a real graphics card: this container manages under 2 frames a second on the Fast setting.
- A short brief for the capsule art and trailer: what to show and in what order.
- Steam's dates: the store page has to be live before a Next Fest, and registration closes weeks ahead. We check the current dates in Steamworks before choosing a festival.

**Risk to what works.** A demo flag must not leak into the full build. Demo saves must open in the full game.

**How I'll prove it.** The demo built and played through by the bot, a check that it cannot reach chapter 3, the save carry-over tested, and screenshots.

**Needs a decision from Reed:** price, which Next Fest, what the demo contains, and capsule art (who makes it, what it shows).

---

## Milestone 1 in detail: quick enemy turns

### What you will see

- **Hurry.** While the enemy (and your own standing orders) move, the End turn button turns into **Hurry**. Tap it, or press Enter or Space, and the rest of that turn plays at about three times the speed, with battle-scene close-ups skipped. Damage numbers still appear and the Chronicle still records every blow. Your next turn starts at normal speed again. Panning and zooming during the enemy turn keep working and never trigger it.
- **Quicker marches.** A company that only moves, without fighting, walks faster, and the camera stops chasing marches that end far from your army.
- **Shorter banners.** "Standing orders" and the enemy's turn banner are shown for about 0.6 seconds instead of 1. "Your orders" stays as it is, because it is the cue that you are back.
- **Battle scenes that match their names.** The menu choices become "Every attack", "My attacks" and "Off". "My attacks" gives your strikes the close-up and skips the enemy's. Anyone who chose "Mine only" before will now get exactly that, so they will see fewer scenes than they did.

### Targets, measured the same way as today

| | Today | Target |
|---|---|---|
| Chapter 1 enemy turn, no input | 21 to 34 s | under 15 s on average |
| Chapter 1 enemy turn, Hurry tapped at once | not possible | under 6 s |
| Final chapter enemy turn, no input | 15 to 30 s | under 18 s on average |

These are targets, not promises. I'll report the real numbers.

### Files

- `src/57-pace.js` (new): the Hurry state, the button and key, and resetting it at the start of your turn and when you quit or restart. It wraps the existing turn functions in the house style.
- `src/40-view.js`: the animation, projectile and marching clocks take a pace factor (one multiply each, nothing new allocated per frame); the battle-scene rule for "My attacks".
- `src/50-rules.js`: marches without a fight use the quicker pace, and the camera follow is limited to marches that end near your army.
- `src/70-ui.js`: banner timing, and the End turn button showing Hurry during the enemy turn.
- `src/60-modes.js`: the menu labels for battle scenes.
- `dist/index.html` rebuilt.
- The existing `GS.quick` flag, which marches and banners already check but nothing sets, becomes the Hurry switch instead of adding a new one.

### Tests

- **`checks/pace.js` (new).**
  1. Times three enemy turns in chapter 1 and in the final chapter, with no input and with Hurry pressed at once. Prints the numbers and fails if they miss the targets.
  2. Plays the same turns with the same random seed, hurried and unhurried, and checks that every company ends on the same hex with the same strength. That proves Hurry changes only how fast you watch, not what happens. If per-frame effects draw from the same random numbers and make this comparison unreliable, I'll tell you and compare the enemy's chosen moves and targets instead.
  3. Checks that Hurry resets when your turn starts, and after quitting to the title mid-turn.
- **`checks/fuzz.js`** gains a random Hurry press among its actions; story and War runs must end with 0 errors.
- **`checks/adv.js`**: all 10 PASS, especially quitting mid-turn and undo.
- **Bot:** `tools/campaign.sh` on Veteran down both paths (`0000000` and `11111111`), one Companion run, and `tools/war.sh` against two enemies. The results should match today's: Veteran 7 of 7 on the first try.
- **Overlap check** on the Hurry button and the menu at 390x844 and 1600x900.

I'll take today's numbers again on `main` with the same script before changing anything, so before and after are measured the same way.

### What I'll show you

- The enemy turn in progress with the Hurry button, on phone and desktop.
- The menu with the renamed battle-scene choices, on phone and desktop.
- A before and after table of turn times.
- What I could not test here: how it feels at full frame rate and with sound. That part is yours.

### What to try when you play it

1. Start chapter 1, end your first turn and just watch. Is it quicker but still easy to follow? Can you tell who hit whom?
2. Next turn, tap Hurry as soon as it appears. Then open the Chronicle (top right) and check that everything that happened is there.
3. On desktop, press Enter during an enemy turn.
4. Menu, Battle scenes, "My attacks": your strikes should get the close-up and the enemy's should not.
5. Tap Hurry, then quit to the title from the menu before the enemy finishes. Start a battle again: the speed should be normal.
6. Tell me if Hurry is too fast, or the marches feel rushed. Those numbers are easy to tune.
