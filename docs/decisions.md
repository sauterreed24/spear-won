# Decisions

Design and technical calls made without stopping to ask, with one line of why. Newest at the bottom.

## December 2026: setup, R1 and R2

- **Merged `plan/godot-rebuild` into `main` as asked.** Its history carries one commit from the Unreal plan whose files a later commit removed, so the merge adds nothing from it. No other branch was touched.
- **Godot 4.7.2.** Reed asked for the latest 4.7.x. 4.8 stable is also out; moving up is a small step we can take at the start of R3 if it brings anything we need.
- **GUT 9.7.1 for tests** (MIT, vendored in `game/addons/gut`), because it runs headless from the command line with no editor.
- **Rules data comes straight from the web build.** `tools/godot/extract_data.js` evaluates the web build's tables and writes `game/data/rules.json`, so balance numbers are identical and can be edited as text.
- **Rules and view are separate.** The rules run synchronously and emit events; the view plays them back. This keeps tests fast (a bot game takes half a second) and lets R3 replace every visual without touching a rule.
- **Same save format as the web build**, field for field, so an old campaign save opens in the new game (there is a test with a real web save).
- **Bostar's scythe ability stays off.** In the web build it never fired (the code checked a list that didn't exist). Turning it on would change Chapter I's balance; that belongs to R4's depth pass if at all.
- **The bot counts flanks when judging danger** (melee threat x1.3). Without it the bot left Menon where two companies could flank him and lost on Recruit. It now wins every Recruit and Veteran game it plays and about half on Companion, which is where Companion should be.
- **Web build is single-threaded Compatibility** into `dist/new/`, committed as plain files (not Git LFS, because Vercel serves what is committed). It is about 40 MB, mostly the engine.
- **On phones the camera looks along the field** so its long side runs up the screen, and the interface scales so text is never smaller than a 440-point-wide layout.
- **Dialogue advances on a click or tap anywhere**, not only on the box, as in the web build.
- **Stand-in figures, not boxes.** R2 draws each company as small figures in formation, coloured by faction and shaped by kind (spear, pike, sword, bow, javelin, rider, elephant), so the rules can be played and judged before real models arrive.
- **No TurboSquid assets.** Its licence restricts use in web builds, and we ship a web build. See `docs/shopping-list.md`.
- **Fonts: Marcellus SC and Alegreya Sans**, both under the SIL Open Font License, which allows shipping them inside a paid game. Licence texts sit next to the fonts.
- **Fonts are plain files, not LFS.** They are under a megabyte, and this cloud session can't reach GitHub's LFS server yet. Models, textures and audio for R3 will need LFS, so that access is the first thing to sort out.
- **No `m1` release yet.** GitHub refuses release creation from this kind of cloud session. The Windows build exports fine (`tools/godot/export.sh windows`); it goes on a Release as soon as a session is allowed to make one. Until then the web build at /new/ is the way to play.
- **No purchases, ever** (Reed, Dec 20). He first approved the paid list, then decided the game is made without spending anything beyond his Claude subscription. The paid list and the buying checklist are retired; `docs/free-assets.md` replaces them.
- **Blender in the cloud is the art studio.** It installs from PyPI and runs headless, so models are built by scripts in `tools/art/` and can be rebuilt any time. This keeps the "real rigged, textured, animated models" rule without buying packs.
- **Soldiers start from MakeHuman bodies** (MPFB2 assets are CC0). One shared rig, so every animation fits every man.
- **Materials, skies and animations from CC0 libraries:** Poly Haven, ambientCG, Quaternius. Their sites have to be allowed on the cloud machine's network.
- **No commissioned armour.** The Carthaginian kit gets modelled in Blender like everything else.
- **Steam's $100 fee is flagged for R6.** It is the one cost the plan can't avoid if the game goes on Steam; it's Reed's call then.

## December 2026: R3a environment

- **Ground is a splat of photo materials, not per-hex colours.** Hex borders blend over about two metres with noise, so the field reads as land; the hex grid is drawn on top in the shader and stays faint.
- **Water depth is baked from the ground, not read from the depth buffer,** so the sea looks the same on the web renderer as on Forward+.
- **Trees thin out in front of the fight** with a screen-door dither (near the lens, and round the line from camera to the point it looks at), so close-ups never lose the soldiers to a canopy.
- **Forest hexes carry three or four smaller trees at the edges,** so a company inside stays readable from the tactics camera.

