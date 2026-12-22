# Improve: a creative notebook

## The heart

Menon is a wry old file leader, and Spear-Won was always his story. The older games called their Alexander-goes-west history "alternate" and kept saying "in this telling". So who's telling it? **Menon is, in a wine shop in Syracuse around 300 BC, and he's lying.** Every lie he tells turns up on the battlefield and he has to win it.

The feeling to protect: you say something stupid to impress a child, and two seconds later you have to fight it.

## The current vision (Dec 22, 2026)

- **One thumb, one line.** Hold to push, slide to move the push, let go to breathe. Press as their ring closes to throw a shove back.
- **Wine is the only money.** The room pours when Menon makes it worse. He drinks to make it better.
- **Lies that don't fit cancel each other** ("holes in the story"). A good liar plans them.
- **Losing is a joke that costs something.** The pot breaks ("So you died."), gets stapled, and the story starts again. The fourth break ends the evening.
- **The regulars remember.** What you won with last time is in the story next time, and it grows.
- **Two styles of pot painting, and they mean something.** The room is red-figure, because it's real. The story is black-figure, because it isn't. Night flips the story to red-figure for looks. One other scene is red-figure for the first reason.

## How to run and test it

- Source is `tale/` (plain JavaScript and canvas, nothing to install). `tools/tale.sh` copies it to the front of `dist/`.
- Play: `cd dist && python3 -m http.server 8000`, then http://localhost:8000. The first web game is at `/classic/`, the Godot game at `/new/`.
- `node tale/checks/bots.mjs`: five simple players against plain fights.
- `node tale/checks/evening.mjs pulse brave 20`: whole evenings. Players `idle mash middle pulse reader`, liars `brave mixed truth regulars`.
- `node tale/checks/lies.mjs lies|gifts|turns`: what each one is worth.
- `node tale/checks/voice.mjs`: the mechanical voice rules.
- `node tale/checks/play.cjs URL OUTDIR`: plays the real page and takes pictures. `node tale/checks/wreck.cjs URL OUTDIR`: tries to break it. Both need Playwright.
- `tale/checks/sheet.html` and `busts.html` show every figure and face.
- Saves are under `sw-tale`. The older games' saves are never touched.

## What Reed said after playing

- Dec 19, 2026: a phone playtest of the first web game led to a quality pass (see `docs/design-notes.md`). Nothing yet on this version.

## What was tried

- **Pass It Down** (orders garble from man to man on the way to the army). Prototyped. Funny once, then homework: with five men's faults and 60 puzzles, the order of the men only mattered in 6. Dropped.
- **Asking questions by stopping the fight.** Now hands go up and you choose whose question to take, so you can steer toward two lies that cancel. Only the first question of the first evening still stops you.
- **24 files of small men.** Changed to 17 bigger ones. You can see a man step up when the one ahead falls.
- **An elephant always in the middle.** Players push the middle, so it always got turned and was a present. It turns up on a wing now.
- **"Twice what we had" doubling them.** Too much at the first battle, where new players are most tempted by it. It's a bit over a quarter more now, and still the hardest answer.

- **Doing nothing used to win the river battle.** The enemy stood in the water and died there. A new player found it. Men left without orders lose heart now, and both armies start in the middle.
- **Two new players couldn't tell who was winning.** So there are eight shields a side on the lower border, wavering men shake, and a shove you throw back sends the arrows the other way.
- **The first battles all felt the same under the thumb.** Now the mountain has a top worth taking, at the river you back off, at Tunis riders come round your ends, and at Carthage you go round the Sacred Band.

## Best ideas not built

- **Somebody else's version.** Finish an evening and send it as a link. Your friend plays your lies, as heckled by you, and sends it back worse.
- **Dexias tells one.** The sceptic was really at Cape Hermaeum. One evening he stands up and tells it straight: no wine, no lies, and it's the hardest fight in the game.
- **PANIC.** You're Pan. An army stands on a hillside and you get one tap to make all of them run. Fear spreads by who's watching whom. The fear in `sim.js` already runs from man to man like this.
- **Lantern.** The night after the battle, your thumb is a small light, and you're looking for your men. Another lantern is out there doing the same for the other side.
- **A liar's duel.** Another old soldier comes in who fought for Carthage. You take turns making it worse for each other.
