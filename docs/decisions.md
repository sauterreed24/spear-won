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

## December 2026: R3a, smooth and real

- **Soldiers are drawn as crowds, not as scene nodes.** Every man of one kit in one company is a single instanced draw, skinned on the graphics card from a baked animation table. R2 drew each stand-in soldier as eight shapes (about 800 draw calls); the crowd draws 300 real men in about 160.
- **Quaternius base body over MakeHuman for now.** Its skeleton matches the free Universal Animation Library (two packs of motion-captured clips, CC0), so every clip fits every man with no retargeting. MakeHuman stays an option for faces and named characters later.
- **Soldier state lives in a float texture, not instance data.** The web renderer stores per-instance custom data at half precision, which garbled clip numbers and start times; a small float texture read by instance number avoids it on every renderer.
- **Two detail levels per soldier.** Companies far from the camera swap to a lighter body and kit (about 1,300 triangles a man instead of 4,200). The switch distance depends on the graphics setting.
- **Weapons ride on virtual bones** (spear, pike, javelin) with a per-clip mode: upright at rest, levelled to fight, raised to throw. Following the raw hand made spears twist with the wrist.
- **Graphics settings: Low, Medium, High,** picked from the machine (web, Intel and software renderers start on Medium) and changeable on the title screen. They set anti-aliasing, render scale, shadow detail and soldier detail distance. F3 shows the frame rate.
- **The camera tilts with zoom:** steep for the overview, close to the ground and looking along the lines when zoomed in, so the men are seen from the side.
## December 2026: R3a environment

- **Ground is a splat of photo materials, not per-hex colours.** Hex borders blend over about two metres with noise, so the field reads as land; the hex grid is drawn on top in the shader and stays faint.
- **Water depth is baked from the ground, not read from the depth buffer,** so the sea looks the same on the web renderer as on Forward+.
- **Trees thin out in front of the fight** with a screen-door dither (near the lens, and round the line from camera to the point it looks at), so close-ups never lose the soldiers to a canopy.
- **Forest hexes carry three or four smaller trees at the edges,** so a company inside stays readable from the tactics camera.

- **The horse is modelled by script, not taken from a pack.** No free horse matched the soldiers' style and rig budget, so `tools/art/horses.py` builds one in Blender (body, tack, bone weights, and every gait made by procedure with planted hooves). Six coats and random markings come from each horse's seed.
- **Riders sit in a seat that moves.** The horse bake writes where the saddle is on every frame, and each rider is placed there every frame, so he rises and falls with the gait and leans back when the horse rears. The rider's legs come from a riding pose built in the soldier bake; his upper body plays the usual clips.
- **Companies that march one after another march together.** Standing orders and advancing lines used to move one company at a time; now they start a beat apart and move at once, which cuts the wait between turns.
- **Exit cleanup lives in an always-loaded node.** Freeing the shared soldier data before shutdown fixed a crash on quit that also hit the test runner.
- **The web build now carries the soldier and horse data files** (the export filter lists them; they are raw binary tables Godot doesn't import on its own). The web download is about 86 MB of game data plus 40 MB of engine. GitHub refuses single files over 100 MB, so before the web build grows much more it needs splitting (a second pack loaded on demand) or lighter skies and music for the web only.

## December 2026: R3b, beasts and engines

- **Elephants, chariots and the stone-thrower are modelled by script, like the horse.** `tools/art/elephants.py` and `tools/art/machines.py` build them in Blender, bake their clips and write them as crowd data, so they draw through the same instanced path as the soldiers.
- **Two elephant kinds.** Carthage fields the small African forest elephant with big ears, a mahout and one javelin man on a pad, and no tower (it was too small to carry one). Macedon's elephants are Indian, bigger and rounder with small ears, carrying a tower with a javelin man and a pikeman behind the mahout. Seleucid elephants are drawn as Indian too.
- **Chariots are two-horse cars, three to a company.** The rules text says "four-horse"; two horses keep the hex readable and match what Punic war cars mostly were. The description in the rules should follow.
- **Crews are their own soldier set** (`tools/art/humans.py --crew`): drivers, javelin men, pikemen and engine crew with clips for driving, winding, loading and releasing, so they don't swell the soldiers' animation table.
- **A beast and its crew are one BeastRig.** The beast bakes where each seat is on every frame; the crew are placed there every frame, so a mahout sways with the stride and the tower men fall when the elephant goes down.
- **The engine stands drawn and loaded at rest.** It fires on its first frame of the shot, the crew then wind it back and load the next stone, so the release and the stone's flight line up with the attack.
- **The stone is a single heavy shot with its own arc and dust,** not a volley: one engine, one stone, a thud you can see.
- **Elephant hide and timber get their own shader paths:** cracked, mottled skin with a fine bump near the camera, and wood with grain running along each beam.
- **Tower elephants don't rear.** The African elephant sometimes rears and trumpets as it attacks; the Indian one with a tower gores and sweeps instead, since rearing would pitch its crew off (and the tower can't follow the back's bend that far).
- **The tower and the rider's pad ride on the back's own blend of bones,** the same mix that moves the skin under them, and the crew's seats are baked from that blend. Riding one spine bone left the tower floating off the back whenever the elephant lowered its head to gore.
