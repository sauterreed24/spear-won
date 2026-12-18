# Spear-Won: notes for Claude Code

Read README.md first for the build, the test tools and the source map. This file is the house rules.

## What this is

A finished, playable turn-based tactics game in one HTML page (three.js r128, plain JavaScript, no framework, no bundler). The owner, Reed, wants to sell it on Steam. He directs the work and plays every build; he doesn't read code. Protect what already works before adding anything.

## Workflow

1. **One milestone at a time.** Before coding, write a short plan (what changes, which files, how you'll prove it works) and wait for Reed's go-ahead. Don't bundle unrelated changes.
2. **Branch per milestone** off `main` (`feat/...`, `fix/...`). Small commits with plain messages. Merge only when the milestone's checks pass.
3. **Rebuild and commit `dist/index.html` with every source change**, so `main` is always playable. Never commit `dist/test.html`.
4. **Prove it before you call it done.** Run `tools/build.sh`, `checks/adv.js` (all PASS), `checks/fuzz.js` (0 errors, story and war), and look at real screenshots of anything visual at both 390x844 touch and 1600x900 mouse. For balance or AI changes, run `tools/campaign.sh` on Veteran and Companion with both story paths and a few `tools/war.sh` games. Say what you ran and what it showed; if something was not tested, say so.
5. **New tests go in `checks/`.** Anything in `test/` is bundled into `dist/test.html`.
6. **Reed plays at https://spear-won.vercel.app** (private, Vercel sign-in). Vercel redeploys it on every push to `main`, and every other pushed branch gets a preview link. When a milestone is ready for him to try, push its branch and tell him where to find its preview; after merging, tell him main is live. Commit `dist/index.html` rebuilt, because Vercel serves `dist/` as committed and does not run the build.

## Code conventions

- Modules are concatenated in file-name order inside one strict-mode IIFE, so later files can use and wrap anything earlier. Extensions wrap functions in place: `const _f = f; f = function (...) { ... return _f(...); };`. Keep that style; never edit a function in two places without checking its wrappers (`grep -n "_name = name"`).
- Game state lives in `GS`. `GS.gen` is the battle generation token: async work must bail when it changes (quit, restart). `GS.phase` is `idle | player | enemy | drill`. `GS.busy` blocks input during animations.
- Saves use `store.get/set` with keys `spearwon-tactics-v1` (campaign) and `sw-*` (settings, tutorials). Old saves must keep loading; add fields with defaults, never rename.
- `GS.auto`, `NORENDER` and `SPEED` exist for the bot. Don't remove them.
- Hot loops and per-frame code: no allocation in the render loop, reuse vectors, keep draw calls down. Phones are the floor for performance.

## Writing (every string a player can read)

- Reads as if a person wrote it: plain, specific, in period. No em dashes or en dashes. No AI tells: no "not just X but Y", no "testament", "tapestry", "delve", "crucial", no one-line dramatic closers, no lists of three for rhythm.
- Characters speak like people: Alexander proud and generous, Ptolemy dry, Menon wry, enemies dignified. Keep historical facts accurate and mark alternate history as such in the Library.
- Check new UI text for overlap and overflow with `checks/overlap.js` on a phone-size screen.

## Do not break

- Story: the bot wins all 7 chapters on Veteran down both story branches (checked December 2026). Keep that true, and keep Recruit easy and Companion hard but fair. Menon dying loses the battle.
- The forecast's kill % matches the dice (adv check 3).
- Enemy intent arrows, Menon lethal warning, chronicle, fatigue and relief, supplies, doctrines, terrain matrix and concealment, sieges, envoys, supply lines, unrest.
- Undo is locked after any move that changes state (captures, reveals). Quitting mid-turn leaks nothing.
- Touch first: every action works with taps alone. Mouse and the existing keys (Tab, A, W, Z, D, Q/E, arrows, Enter, Space, L, I) keep working.
- Saves from older builds open cleanly.
- No text overlaps at 390x844 or 1600x900.

## Known issues to plan around

- Audio is fetched, so `file://` (and a naive Electron `loadFile`) is silent. A desktop build needs a custom protocol or inlined audio.
- three.js and the fonts come from CDNs. A store build must vendor them.
- Part of the score uses Sonatina Symphonic Orchestra samples (CC Sampling Plus 1.0). Re-render those parts from CC0 samples before a paid release. See CREDITS.md.
