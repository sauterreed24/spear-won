# Spear-Won: the Godot rebuild

Reed chose Godot 4 on Dec 19, 2026. It is free, runs on his laptop, and Claude Code can build, test and export it entirely in the cloud. The look comes from real models, animation, lighting and art direction, which is the gap between the web build and a commercial game.

Claude Code updates this file at the start of each milestone.

## Where things stand (Dec 21, 2026, night)

- **R3b, R3c and R3e are on main:** both story acts, the camp, duels, the Library, portraits, War for Sicily, walls and towns, a light for each chapter, elephants, chariots and the stone-thrower. **R4 to R16 are on main, and Reed plays in the browser from the link in the README, which rebuilds itself after every change to main. The Vercel site is parked. The old web game is in `dist/old/`.** The next plan goes at the top of the list below.

- **R1 is done.** `docs/art-direction.md` sets the look (painted realism, warm grade, true scale). Reed decided on Dec 20 that nothing gets bought. The art comes from free CC0 libraries and from Blender, run headless on the cloud machine, as set out in `docs/free-assets.md`. The earlier paid shopping list is retired.
- **R2 is done for the Beach.** The rules core (grid, units, terrain, combat and forecast, morale, fatigue, doctrines, XP, enemy AI, generals' phases, standing orders, supplies, relief, saves) is ported to GDScript in `game/rules/`, with 23 tests: forecast against the dice, flanks, rain, ZOC, woods screening missiles, undo after a trap, saves (including a save from the web build), a fuzzer, the bot winning on every difficulty, and the battle screen playing a whole battle through. Chapter I plays end to end at spear-won.vercel.app/new/ with stand-in figures, on desktop and phone.
- **Not ported yet, moved to R5:** the other six chapters, duels, the camp between battles, War mode, the Library. They reuse the same rules core, so each is content work, not engine work.
- **R3a is done** (real soldiers, horses, ground, sea, sound, close-ups). **Now: R3b and R3c** (below), built side by side, then the Beach goes to Reed as the quality gate. Terrain materials (CC0 photoscans), light, weather, camera, effects, HUD and the web build's music and sound can all start now. The soldiers, horses and elephants get built in Blender from MakeHuman's free bodies, starting in R3.

## The war you're in (from Dec 30)

Reed asked for the War for Sicily to be as immersive, fun and badass as it can be, and not only mended. Three milestones, each bringing something great from the story into War, for both sides.

1. **R27, The Dead King rides.** Once a war, each power's great stroke.
2. **R28, The fall of a city.** Taking a town is a banner today. It becomes a scene and a choice: spare it, sack it, or hand it back to its people. Your name goes ahead of you, and towns open their gates or fight to the last man because of it.
3. **R29, The king's table.** Only the enemy has grand plans today. The marshals sit down in the evening, each with a plan of his own for your war, and you pick whose to follow. Full design: `docs/r29-the-kings-table.md`.
4. **R30, Whoever holds Sicily.** The war you won is the first of three, and the island stays as you left it.

## R30. Whoever holds Sicily (in progress)

Full design: `docs/r30-whoever-holds-sicily.md`. A won war isn't the end of the island: keep it through two more, each worse than the last, on the ground as you left it.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by whole reigns (`docs/probes/r30-reign.txt`), [x] the winter, the trophies and the painted ending, [x] Library, [ ] random clicks and an outsider, [ ] smoothness and the download, [ ] captures and a clip, [ ] merge.

## R29. The king's table (in progress)

Full design: `docs/r29-the-kings-table.md`.

- **The table** is laid on turn 4 and again after each plan has ended. Three of your people put their plans on the map and you follow one, or none.
- **A plan is a promise with a date.** It pays if it comes off and costs will if it doesn't, and the forecast says when a blow is part of it.
- **Whoever you pass over twice goes by himself** and takes one of your companies with him.
- **New decisions:** whose war you're fighting, what you leave alone meanwhile, and what to do about the one you didn't listen to.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the war probe (`docs/probes/r29-war.txt`), [x] on screen, talk and Library, [ ] random clicks and an outsider, [ ] smoothness and the download, [ ] captures and a clip, [ ] merge.

## R29. The king's table (in progress)

Full design: `docs/r29-the-kings-table.md`.

- **The table** is laid on turn 4 and again after each plan has ended. Up to four of your people put their plans on the map and you follow one, or none.
- **A plan is a promise with a date.** It pays if it comes off and costs will if it doesn't, and the line at the top says how it stands and how long there is.
- **Whoever you pass over twice goes by himself** and takes one of your companies with him, until you put another beside him.
- **A general who's taken isn't gone.** Break an army of theirs and he's back, or pay for him. You're told when your army is a company from breaking with him in it.
- **New decisions:** whose war you're fighting, what you leave alone meanwhile, what to do about the one you didn't listen to, and whether to fight for your general or pay.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the war probe (`docs/probes/r29-war.txt`), [x] on screen, talk and Library, [x] an outsider, [ ] random clicks, [ ] smoothness and the download, [x] captures and a clip, [ ] merge.

## R28. The fall of a city (done Dec 30)

Full design: `docs/r28-the-fall-of-a-city.md`.

- **Go over the walls** the same day instead of waiting outside them, and pay for it in men. Ladders, a man who doesn't get there, and your standard on top.
- **Then it's yours to spare, sack or give back.** A sacked town pays at once and burns, and its smoke stands over the island for eight turns. A town given back holds itself, pays you half and sends a company of its men along with you.
- **Your name goes ahead of you.** Feared, small towns open their gates and walled ones fight a third harder. Trusted, your envoys get twice as far and his towns may send for you.
- **He does it too,** each of them for his own reasons.
- **New decisions:** wait or climb, what to do with the people inside, and what name to have by the time you reach his capital.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the war probe (`docs/probes/r28-war.txt`), [x] on screen, films and sound, [x] talk and Library, [x] random clicks and an outsider, whose top five are fixed, [x] smoothness and the download, [x] captures and a clip, [x] merge.

## R27. The Dead King rides (done Dec 30)

Full design: `docs/r27-the-dead-king-rides.md`.

- **Macedon sends for the king, a Roman consul vows himself, Carthage lands its elephants and Syracuse brings up the engines of Dionysius.** Once each in a war, and the computer has his too.
- **The other side sees it a turn ahead** and can answer it by where he stands: get off the line, or close ranks behind the pikes.
- **Battles get their names** when two armies meet.
- **New decisions:** which battle is worth the one time, and what you give up to get out of the way of his.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the war probe (`docs/probes/r27-war.txt`), [x] on screen, films and sound, [x] talk and Library, [x] random clicks and an outsider, whose top five are fixed, [x] smoothness and the download, [x] captures and a clip, [x] merge.

## R26. Rome, and the Pillars of Heracles (done Dec 29)

The last battle and the end of the story. Rome can't be broken, so somebody has to say stop. Full design: `docs/r26-rome.md`.

- **For every company you break another comes out of the gates,** first the city legion, then men over fifty, then boys of seventeen, then men out of the debtors' prison.
- **The ford and the ground outside the Colline Gate are worth more every turn you hold them.** What they're worth when you stop is what you come away with.
- **Your own men lose heart every turn,** and the king keeps saying "Not yet".
- **Call them off.** The button ends the battle, and nobody has given you leave to press it. Perdiccas won't hear it if he's under the wall.
- **At the Pillars** the king leans over to give you the name of his heir, and he hasn't got one. You shout it anyway. The last page is made out of what you did.
- **New decisions:** one more turn or enough, what Perdiccas is worth to you, and whose name.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the probe (`docs/probes/r26-rome.txt`), [x] talk, portraits, Library, [x] the battle and the scene on screen, [x] random clicks and an outsider, whose top five are fixed, [x] smoothness and the download, [x] captures and a clip, [x] merge.

This is the end of Menon's story.

## R25. Decius Mus under Vesuvius (done Dec 29)

The consul gives himself to the gods of the dead and rides at you alone, trying to be killed. Full design: `docs/r25-vesuvius.md`.

- **He rides first, every turn, at whichever of your companies would hurt him most,** out of those he can reach. A white line shows who it is as things stand, and it moves as you move.
- **Three blows kill him, whoever strikes them, and then his army never runs again.** A company that is ridden at strikes back by itself, so standing still can cost you the battle.
- **Any company can let him through.** They step apart, he goes straight by and pulls up behind them with nobody hurt.
- **Three companies beside him take him alive.** That breaks the heart of his army.
- **The spear he stood on lies behind his line** with old soldiers round it. Take that instead and the vow is no good.
- **Perdiccas wants him too,** and what happened at Luceria is here: Papirius' note about the spear, or his horsemen, or nobody who has read about you.
- **New decision:** who gets hit without hitting back, and whether to catch the man or go through his army for the spear.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the probe (`docs/probes/r25-vesuvius.txt`), [x] talk, portraits, Library, [x] the battle on screen, [x] random clicks and an outsider, whose top five are fixed, [x] smoothness and the download, [x] captures and a clip, [x] merge.

## R24. Papirius at Luceria (done Dec 29)

Rome sends the general who has written down how you win. Full design: `docs/r24-luceria.md`.

- **He has a tablet, and you can read it.** It names the kind of harm he has made ready for: the flank, the shot, the charge or the push from the front. A blow he is ready for does less. A company broken in a way he isn't ready for shakes his whole army.
- **It starts from your own campaign.** He opens with whatever has broken the most enemies for you so far, and changes his mind when you change yours.
- **His spears show it on the field,** by where they stand and whether they kneel.
- **He keeps a reserve and commits it once,** to whichever end of his line you've hurt more. A line on the ground shows which end that is.
- **What you did at the Forks is standing there:** freed men who won't lift a hand, yoked men who won't run, or a Rome that is short of men and owes you nothing.
- **New decision:** win the way you always win against a man who's ready for it, or learn another way in the middle of a battle.

Steps: [x] design, [x] rules, tests, bots, saves, [x] tuning by the probe (`docs/probes/r24-luceria.txt`), [x] talk, portraits, Library, [x] the battle on screen, [x] random clicks and an outsider, [x] smoothness and the download, [x] captures and a clip, [x] merge.

## R23. The Caudine Forks (done Dec 28)

Act III opens. Two Roman armies have walked into a bowl in the hills with six ways out, and you haven't enough men to stand on all six. Full design: `docs/r23-the-forks.md`.

- **You move his eye.** Click a way out and your men stand up with their shields or lie down in the grass. Each consul marches for the way where he sees fewest shields, and a dashed line shows which one.
- **The trees are sawn nearly through.** Let them climb, then drop the trees behind them. Men who are shut in have one go at cutting their way out before they lay down their shields. Each way can be dropped once.
- **The consuls learn,** each from his own mistakes: first an empty ridge is enough, then he sends riders to look, then he only believes your backs.
- **Five companies out loses it.** It's won when the rest sit down.
- **That night old Herennius says free them all or kill them all.** There's a third choice, and it looks the best. All three are remembered at Luceria.
- **The story goes on after Carthage.** Two roads into Italy, and a finished campaign carries on from where it stopped.
- **New decisions:** which ways to guard with men and which with a show of shields, and how long to wait before the trees come down.

Steps: [x] writers' room and design, [x] rules, tests, bots, saves, [x] tuning by the probe (`docs/probes/r23-forks.txt`), [x] talk, portraits, Library, [x] Italy on the map, [x] the battle on screen, [x] joined and tested whole, [x] random clicks and an outsider, whose top five are fixed, [x] smoothness and the download (`docs/captures/r23/README.md`), [x] captures and a clip, [x] merged Dec 28.

- **In the browser:** the first fetch is 15.8 MB against R22's 15.6. The Beach is level with R22 or smoother. In War the landing and the marches are 5 to 8 ms longer at their longest.
- **Left open:** the horsemen stay in the saddle when both armies sit down. From high up the pines look like any other tree. On a touch screen there is no way to see what a sign would change before it is pressed. Standing still for the first eight turns is safer than it should be. The other two fates of the prisoners can only be seen by playing the campaign again.

## R22. The Funeral Games (done Dec 28)

The king has no voice. After each battle he tells you who earned it, and you shout that man's name to the army, or your own. Full design: `docs/r22-the-funeral-games.md`.

- **Four rivals:** Perdiccas, Craterus, Seleucus and Ptolemy. From Eryx on, one of them brings two companies to each story battle and moves them his own way. A line on the ground shows what he'll do before you end your turn.
- **Credit is counted.** The man who earned the day is judged by it, and the name you shout wears the wreath. The wreath picks the road and a place in the line.
- **Half a bone** is a debt with a man's name on it. Save his wing, take his kill, borrow his men, give him your credit. He calls it in, and so can you.
- **Enemy captains who get away come back** with a scar, a trick against what beat them and something to say. In War too, and a new war remembers them.
- **Sound the retreat.** Leave one company to hold the rear and the war goes on, but he takes the credit.
- **New decisions:** win the battle or win the credit, and who you leave behind.

Steps: [x] writers' room and design, [x] rules, tests, bots, saves, [x] tuning by the probes (`docs/probes/r22-games.txt`, played again after the fighting changed, with one battle in 448 on Veteran taking more than four tries and one in 336 on Companion more than six), [x] screens, [x] talk, portraits and Library, [x] random clicks and an outsider, all twenty of his findings gone through and his top five fixed, [x] smoothness and the download (`docs/captures/r22/README.md`), [x] captures and a clip, [x] a second outsider, who said to let it go out, [x] merged Dec 28.

- **In the browser:** the first fetch is 15.6 MB against R21's 15.3, and the longest pictures are level with R21's or shorter. End turn answers at the press, and the enemy moves 1 to 1.5 seconds later at the Landing, the biggest battle.
- **Left open:** picking a company from the list when it stands near the edge of the screen doesn't bring the view to it. From the second outsider: tags still pile up in a knot of ten companies at normal zoom. (His other two are fixed, Dec 28: a company without orders stays with the army and starts no losing fight, and the red line about Menon comes up when he may well fall. Figures in `docs/probes/r22-untold.txt`.) War on Veteran felt gentle once three towns were held. The Tunis, the Landing and Carthage take the bot 7 turns, not 8.

## R21. War for Sicily becomes a war (done Dec 26)

- **Macedon lands.** It starts at sea with no city. Choose a shore, the king's spear goes into it, and that beach is your capital. Play another power and Macedon lands on you.
- **Every town is worth a fight.** Each gives one thing no other town has, true to the real place.
- **The enemy has a campaign:** an aim with a name, real armies that move together, and signs that tell you what he's after.
- **Field armies break** by R20's rules, group by group, with the pursuit after.
- **Wars end with terms,** offered before the last company is hunted down. You can ask too.
- **A setup screen you can take in at a glance,** and orders that stay on one row at 1366 by 768.
- **New decisions:** where to land, which towns to give up, and when to take the peace.

Measured against `docs/probes/r18-war.txt`, over at least 60 wars.

Steps: [x] writers' room and design (`docs/r21-the-war-for-sicily.md`), [x] rules, tests, bots, saves, [x] tuning by the probe (`docs/probes/r21-war.txt`), [x] screens, [x] talk and Library, [x] random clicks and two outsiders, [x] their faults fixed (standing orders, dark ground, crowded fights, a Rome that sits still, the same opening every time), [x] smoothness and the download (`docs/captures/r21/README.md`), [x] a last throw you can see, call and read about after, [x] pictures of a whole war and a clip of the landing, [x] a fourth outsider and their top faults, merge.

- **By the bots** (`docs/probes/r21-war.txt`): Macedon on Medium wins 65% of 48 on Veteran and 26% of 144 on Companion, the bottom edge of its band. A middle war on Medium sees 15 captures (it was 5). No war is won by killing the last company and none is still going at turn 40.
- **In the browser:** the first fetch is 15.3 MB against R18's 14.7. The longest pictures are level with the build before the last fixes. The enemy's turn plays longer than it did there.
- **Left open:** a middle war sees one of his schemes ruined, where two was the aim. The tightest fights are still hard to follow. The enemy's turn is long to watch. A war remembers nothing of the last one, which R22 answers.

## R20. A general across the field (done Dec 24)

He can't help looking at the one thing his plan depends on. You watch him, work out what he's up to, and wreck it. Full design: `docs/r20-the-look.md`.

- **Armies break.** One quiet bar at the top, two halves. Killing the general is a heavy blow and no longer a win.
- **The pursuit.** One turn after a break: ride them down, take the camp, or let them go.
- **The enemy general** has momentum on show, commands that cost it, and five plans, each with a look that gives it away and a hinge that breaks it.
- **One unforgettable thing in every story battle:** the feint by boat, the silent drill, wagons, lanes, climbers, catapults from the ships, wounded elephants, the king over the wall.
- **New decisions:** which part of his plan to break first, and what to do with a beaten army.
- **Also here:** battles of 8 to 12 turns, and a White Tunis that Companion can win at least once in six.

Steps: [x] army morale, the break and the pursuit in the rules, [x] the general's plans, momentum and commands in the rules, [x] the eight set pieces in the rules, [x] tuning by the probes, [x] the bar, the look, the break and the pursuit on screen, [x] models, film and sound for the set pieces, [x] talk and Library, [x] random clicks, three outsiders and their top faults, smoothness against R18, captures, merge.

- **By the bots** (`docs/probes/r20-*`): Veteran wins 112 of 134 story battles and every chapter within four tries. Companion wins 111 of 187, every chapter at least once in six. The general's death ends 10 wins in 223. The middle battle takes 8 turns.
- **In the browser:** the first fetch is 15.2 MB against R18's 14.7. The longest pictures are level with R18's at the Beach and better at the Halycus, but for later blows at the river (60 ms against 48) and the first close zoom at the Beach (36 against 30). `tools/godot/websmooth.js` measures it.
- **Left open:** Tunis on Companion beat one campaign in sixteen eight times running. The Landing's sea edge is jagged in places. The view as the king lands inside Carthage is half blocked. The light on the men hasn't been seen on a real graphics card.

## R19. The king is on the field (done Dec 23)

The premise gets teeth and the king gets off his portrait. Full brief: Reed's R19 to R22 prompt. Order: R19, R20 (generals who command, armies that break), R21 (War with campaigns, landings and terms), R22 (the Funeral Games). Finish one before the next.

- **The opening**, about 90 seconds and skippable: `docs/r19-opening.md`, picked by the writers' room. You lie in the bed. They think you're dead. You open your eyes.
- **The King's Spear** (`rules/spear.gd`): thrown 2 to 6 hexes ahead before turn 1, first company there lifts the army, an enemy who ends his turn on it takes it, one more throw once it's won. Every story and single battle.
- **Alexander fights** (`rules/king.gd`): he rides with the Companions, costs no command, and charges once a battle straight through a line of hexes. Seven for the campaign. The eighth kills him and the story goes on without him.
- **New decisions:** how far to throw, whether to send it on again, and whether this battle is worth one of the king's seven.
- **In the browser**, measured beside R18 on the same machine: the menu comes up just as fast (6 s), with 15.5 MB fetched first instead of 14.7. The beach is built behind the film in the stretches where the picture stands still.
- **Battle sounds were silent in the browser** up to and including R18. Every blow and horn was started and none of it reached the speakers, with no error to show for it. They're heard now, each from its first moment even on a slow machine, and `tools/godot/webcheck.js` listens and fails if they go quiet again.

Steps: [x] probes and R18 baseline (`docs/probes/`), [x] rules, tests, bots, saves, [x] opening, [x] the spear and the charge in 3D, [x] battle screen, [x] story, Library, voice, [x] sound, [x] the coins in camp, [x] struck down with enough left he is carried off and it costs two, [x] the king's death scene, [x] outsider's playtest and its top five, [x] captures, clip, merge. Left for R20: battles are short (median 4 to 9 turns), and the White Tunis on Companion is still far too hard (4 wins in 29).

## R18. Never stuck

Reed's War stopped at turn 3 behind an empty panel as tall as the screen, with no way on.

- **The panel.** Every choice (War's events, a company's doctrine) was measured before its words knew their width, came out 3,600 points tall and stood with its words above the screen and its buttons below. It is now placed again in every picture, never taller than the screen, and scrolls if it must.
- **A button during the enemy's turn could stop the game for good.** Pressing Danger while a company was being shot to pieces took its men away in the middle of the volley, and the turn never came back. The field now waits for the show to end.
- **A show that breaks is passed over** after twenty seconds instead of holding up the turn.
- **A choice waiting when a War was saved** is asked again when it's opened, and the War saves before it asks.
- **The prompts call the Danger button by its name.**
- **How it was found:** a tester that plays the real game with real clicks, choices and all (`tools/godot/play_by_hand.gd`). The bots answer choices themselves, so they had never seen this panel.
- **Still open:** about one desktop run in ten of that tester ends in a crash ("corrupted double-linked list") after the game has been told to close, never while it is being played. A memory checker found nothing in four runs. The browser page has no such closing step. To be settled before the Steam build.

## R17. The title, the camp and the towns (started Dec 22)

Reed asked for these three to be brought up to the standard of the battles. They were boxes of text laid over a painting and a live battlefield nobody could see.

- **The title** is the landing, the name over a long spear, and a short list. How hard, carry on or start over, and the settings are pages in the same place. The arrow keys, Enter and Escape work. Starting a new campaign says so when it would replace one.
- **The camp** is laid round the edges of the next field, where the army already stands. Pick a company, in the list or by clicking its men, and the camera goes to it. Rest one and it leaves the line. A company for hire stands with the army while you think about it.
- **The scouts' count** shows what the enemy has, coloured by how the picked company does against each kind.
- **The town panel** has a picture, levels, the price and the reason for every line, with what you can order now at the top. The camera settles on the town.
- Decision it gives the player: who to march, rest or hire against what is waiting on the next field.

## R16. No waiting, no freezing (started Dec 22)

Reed on R15: the game takes too long to start, the frame rate wanders, and at "50 fps" it can still freeze out of nowhere. An average hides a freeze, so this milestone is judged by the longest picture, not the average.

What measuring found, and what is done about each:

- **Freezes in battle** came from the graphics card's programs being compiled the first time something was drawn: a blow, a zoom, a burning hex. Everything a fight can draw is now made and drawn once behind a loading card, and the page runs on our own build of the engine (`engine/web/`), which compiles only what is used and does it in the background.
- **Hitches on a click or an enemy turn** came from the rules working out a whole answer in one picture. The rules are several times quicker, and the enemy thinks a little in each picture.
- **The slow start** was a 90 MB file to fetch and a battlefield to build before the menu could show. The menu needs 2.5 MB of game data, shows a painting of the landing, and fetches the battlefields' art while you read it. The art is kept in the browser, so it is fetched once for each new version.
- **The wandering frame rate** was partly the game changing its own picture quality mid-fight. It now aims for a full 60, waits for two bad stretches before it acts, and makes things finer only between battles.
- F3 shows the longest picture of the last five seconds beside the frame rate.

New decision for the player: none. This one is about how it feels.

## R15. Quick on a laptop (started Dec 22)

Reed played the browser build on his laptop at 5 frames a second: "extremely slow", "do not sacrifice graphics quality", and it "needs to be very fun". Timing showed the rules were never the problem. The picture was: every blade, ring of mail and grain of sand was worked out again on every frame.

- **The ground is painted once.** As a battle opens the game lays the seven ground photographs together, seen from above, and keeps the picture. Only the wet sand, the firelight and the orders are drawn fresh.
- **Soldiers seen from the height you give orders at use a lighter recipe** with the same dyes, shields and metal. Close-ups keep every stitch. Simple stand-ins throw the shadows.
- **Edges are smoothed after the picture is drawn,** which looks the same and saves the most of all.
- **The game finds its own level.** It gets lighter within seconds on a slow machine, gives the finer picture back when there's time to spare, and remembers what worked.
- **It says so when the browser isn't using the graphics chip.** F3 shows the chip's name.
- **Choosing a company is over three times quicker.**
- **Charge on.** A company that destroys the one in front of it can go through the gap and strike again.
- Decision it gives the player: spend two momentum to break a second company now, or keep the line and the momentum.
- Proof: frame times before and after on the same machine, side by side pictures, tests, a browser check.

## R14. Clear orders (started Dec 22)

Reed on the live build: "low-quality", the movement and look worse than before in many ways, and "I also like the clear hexes and obvious positions I can move to, not just a line." Filming both games doing the same march and fight showed he was right. At the zoom turns are played at, the browser drew the crudest soldiers, tiny and brown, and companies slid from hex to hex as blocks.

- **Every hex you can reach is a filled tile.** The way there is gold, and a red bead marks a hex the enemy can strike next turn. Trees shrink on hexes with an order on them.
- **Each hex tells you what it offers:** ground, cover, whether you can strike from it, whether you can be struck.
- **Men you can see.** Better models at play distance, drawn a third larger from above and life size close up, brighter dyes, darker ground.
- **Marches flow.** One rounded road, each man keeping his own place, a start and a slowing down.
- **A calmer screen.** One top row, a roll of companies down the left, a smaller corner, plates and town names that never cover each other, and the panels step aside for a fight.
- **Right click takes back** the aim, the march, then the company.
- Decision it gives the player: which of the safe or exposed hexes to stand on, seen before the march instead of after it.

## R13. The general's hand (started Dec 22)

Reed on his laptop: "I want the graphics and gameplay to be much better than they are currently. Also improve the skill trees, and anything else you can think of without any leash."

- **Four skill trees you can see.** 33 general's skills with pictures, lines between them, and a choice of one from two at the bottom of each tree. You can take your points back in camp for nothing.
- **Commands.** Eleven of the skills are now things you do. Momentum pays for them: arrows on one hex, a challenge that makes one enemy come for Menon, two companies changing places, fields set alight, a second go for a company that has already struck.
- **Drills.** Every kind of company has its own tree. One of two at levels 3, 6 and 9, and a promotion at 5. Shield walls, bows held ready, pinning shots, strike and away.
- **A battle screen for laptops.** Orders with pictures and number keys along the bottom, commands above End turn, the numbers of a blow beside the pointer, and arrows from each enemy to the man he means to strike.
- **The field and the men,** drawn again: ground, grass, trees, light, denser companies, bigger blows.
- Decision it gives the player: spend momentum now or save it for something larger, which half of each tree to give up, and whether a company should strike, lock shields or wait with bows drawn.
- Proof: tests for every command and drill, random play with all of them, both modes won by the bot, captures, a browser check.

## R12. Rome's war (started Dec 22)

Playing every power against every other turned up three faults in the War for Sicily, and Rome suffered from all of them.

- **Two roads to every capital.** On the small map Messana had one open hex beside it. A single company there shut the city away, and a war against Rome never ended. Now two roads that share no ground run to each capital.
- **The whole army turns up.** A power starts with four companies, but any that didn't fit next to its capital were left out without a word. Rome often began with one.
- **The maniples.** Rome's line companies step through each other. It costs no command, and the fresh men can strike the same turn. The enemy's Rome does it too.
- **Elephants with a proper back end,** and shadow in the creases of the hide.
- Decision it gives the player: how deep to draw up a Roman line, and when to send in the second. Against Rome, whether to break a tired company now or meet a fresh one next turn.
- Proof: 240 whole wars by the bot, tests for the roads, the armies and the maniples, captures, a browser check.

## R11. Every people its own soldiers (started Dec 22)

Libyans, Gauls, Iberians and Romans all wore the same white linen and differed by a shield. You had to click on a company to know who it was.

- **Ten new kinds of soldier:** Libyan spearmen, the Sacred Band, Iberians, Gauls, the three Roman lines, Sicel farmers, Silver Shields and the King's guard. The old ones are rebuilt with them.
- **Better cloth and metal.** Linen has seams, mail has rings, cloth hangs in folds and boots pick up dust. Shadow gathers under armour and helmets.
- **Macedon goes to purple.** Its dark red and Carthage's dark red were hard to tell apart in a crowd.
- **Horses rear and elephants keep swinging** for as long as a fight lasts.
- Decision it gives the player: who to send against whom, made by looking at the field. Spears stand out from swords, and mail from bare chests.
- Proof: a line-up of every kind of soldier, fights between them, the test suite, a browser check.

## R10. Shield to shield (started Dec 22)

Two companies that fought never touched. Each stood in its own hex and stabbed the air, and afterwards nothing on the map had moved.

- **The lines meet.** Both sides run together and fight front rank against front rank. Men trade blows, raise shields and step up when the man ahead falls. A company hit from behind is caught with its back turned.
- **Giving ground.** A hard blow drives a company back one hex. The forecast says when it will. Friends right behind it hold it up, and so do walls and a braced front.
- **The ranks close up** after losses, so a battered company looks like a small one and not a full one with holes.
- **The camera comes closer** for a fight.
- Decision it gives the player: step into the ground you've won or hold the line, and whether to stand two deep where you expect to be hit.
- Proof: tests for the rule and for the men, single battles, stories and wars by the bot, captures, a browser check.

## R9. The sea (started Dec 22)

Sicily is an island and the war for it never went near the water. Every town but Henna is on the coast, and a war always came down to one road and whoever stood on it.

- **Take ship.** A company in or beside one of your coastal towns can sail and land on another shore, a turn or two later. The shores in reach light up and you see the price before you agree.
- **The shore watches back.** Boats from an enemy town cost you men if you pass within two hexes, and more if it has a harbour. A company beside the beach means your men land shaken.
- **Two turns of food.** After that a landing party needs a town, so a raid has to take something.
- **The enemy does it too.** His commander marches men to a harbour, puts them on ships and tries a town you left open. You see the sails, the shore they're making for and the turn they land.
- **Every town can be reached on foot.** On many maps mountains shut Messana off from the island, and Rome sat behind them all war.
- Decision it gives the player: strike behind the front or hold the line, and how many men to leave at home now that the coast is open.
- Proof: tests for the voyage, storms, saves and raids, twenty whole wars by the bot with ships and without, captures, a browser check.

## R8. Any field, any army (started Dec 21, late night)

The story is seven battles long and a war takes an evening. There was nothing to play in twenty minutes, and Rome could only be met on the war map.

- **A single battle.** Pick one of five fields from the story, either end of it, any two of the four powers, the hour, the weather and the size of the armies.
- **The enemy buys first.** Your scouts count what he bought and say whether he'll wait or come at you. Then you spend the same purse, on many companies or on fewer veterans.
- **He fights like a general:** he waits on good ground, keeps a third of his army back as a second line, and sends it in on turn 3 or when a quarter of his men are gone.
- **A watch on the frame rate.** Under 40 frames a second the field is drawn a step coarser, never the text, unless the player picked a graphics level himself.
- Decision it gives the player: what to buy against an army you've seen, on ground you chose.
- Proof: the bot over every field, end and power on two difficulties, a test that presses the setup buttons and plays the battle through the real screen, captures.

## R7. The men (started Dec 21, late night)

A company that breaks today comes back whole for the next battle, one level lower. Nobody in it has a name. So nothing a player does with a company matters past the victory screen, and there's no reason to protect an old one.

- **Captains.** Every company has one, with a name, a home town, a painted face and one trait that shows in the forecast. If the company breaks he may be killed, and somebody else takes over.
- **Losses last.** Half the men lost are back by the next battle. The rest are missing until you pay for new men, who know less, or rest the company for a battle.
- **The king's wreath.** After a victory Alexander has one to give, and you say which of three captains gets it, each for what his company did that day.
- **What a captain asks.** Before most battles one of them wants something: the first blow, the enemy general, a rest, a bet with another captain. A promise kept makes his company better for good. A broken one sours it.
- **A record for each company,** and at the end of the story what became of every captain, with the dead listed.
- Decisions it gives the player: rest the veterans or fill them with raw men or march them short, who earns the wreath, and whether to bend a battle plan to keep your word.
- Proof: tests for captains, losses, wreaths and promises, the bot over the whole story on both routes, captures.

## R6. The road (started Dec 21, late night)

Between battles the story is a few lines of talk and a camp menu. You never see where the army is, how far it has come or what Carthage still holds, and nothing you do on the way matters.

- **A campaign map**, painted like the portraits: clay land on black glaze, from Panormus to Carthage. It opens after every victory. Won fields stay marked, and the army walks (or sails) to the next one while you watch.
- **Two roads to most battles.** Each has a price and changes the field you arrive on: money or time, tired men or a stronger enemy, seen or unseen. What each road does is written on it before you choose.
- Decision it gives the player: which trouble to bring to the next battle. The coast road to the Halycus fills the war chest and lets Gisgo bring up another company. The hill road by night catches him short, with tired men.
- Proof: the bot plays the whole story down each set of roads, neither set is the plainly better one, tests for every road's effect, captures.

Progress:

- The rules, the map and the march are done. Eryx has one road, because its choice is the talk that follows ("Eryx, or its gold?").
- Someone in the camp mentions the road you took when the battle opens, and the talk on the ships changes if you went by Cossyra.

## R5. Ready for battle (started Dec 21, late night)

A tour of all eight battles after the lighting fix showed that the game looks good close up and hides it: every battle opened on a high map view with the armies as specks, noon was bleached, dusk and the storm were murk, and Menon stood behind his own tents. It also showed what a battle still lacks before the first order. Four steps, each merged on its own:

1. **Look and camera.** Battles open on the enemy's general while the talk plays, then the view sweeps across the field and settles behind your line. Regraded noon, dusk and storm. Bronze that looks like bronze in any light. Zoom that goes where the pointer is, and keys for the things you do most.
2. **Drawing up the line.** Before turn 1 you place your companies yourself. Decision: who holds which ground, made after seeing the enemy's line and before he moves.
3. **Ships.** The army that lands on the Beach and at Cape Hermaeum has a fleet behind it, and if you burned the ships in Africa, you see them burn.
4. **Carthage.** The last battle should be the hardest question in the story, not the shortest. Decision: storm the hill now against everything the city can send, or take the city first and make Hasdrubal come down.

### R5 progress

- **Done:** all four steps. Triremes and transports lie on the Beach and at Cape Hermaeum. Burn them and you watch them burn. Keep them and they row out, and row in again below Carthage on turn 3 with the marines aboard.
- Carthage has three quarters: the elephant stables in the wall, the arsenal by the harbour and the temple of Tanit. Each feeds the defence until a company of yours marches in. Hasdrubal keeps to the Byrsa until he is badly hurt or has lost all three.
- Bot results at Carthage on Veteran, ten games each from a real campaign: with a strong army 10/10 either way, in 6 to 8 turns by the city and 7 to 11 by the hill (it was 5 to 7). With a battered one 5/10 by the city and 6/10 by the hill on the first try.

## R4. A game that teaches itself, and battles with choices (started Dec 21, night)

Acts I and II, War, the walls and the beasts are on main. What a new player meets now is a hard first battle with no teaching, enemy turns they have to sit through at full length, and nothing to aim for beyond the next win. And some battles end before they've asked anything of you. R4 fixes all three, in three parts built side by side:

- **The field teaches the rules** (port of the web build's field prompts). Each rule is explained once, on the field, the first time it matters: marching, command, the forecast, flanks, standing orders, special orders, woods, threat badges, ground, fatigue and relief, supplies, weather, the chronicle; and in War money, towns, new cities, skills, sieges, supply, envoys, unrest. A prompt never blocks play. Every prompt can be read again from the pause menu (Field manual).
- **Hurry.** While the enemy moves, End turn becomes Hurry: the enemy's turn plays three times faster and skips close-ups. Only the show speeds up; every roll is the same.
- **Deeds** (port of the web build's deeds): goals that carry from one game to the next (win a battle without losing a company, spare Bostar and take the sea gate, win a war as each power, and the rest), shown on the title screen and announced when earned.
- **Depth pass on the story battles.** Each battle has to ask a real question before it can be won. Known problems: the Landing can end in two turns if Menon rides straight at Naravas, and Eryx A and the Halycus end in three turns for the bot. For each chapter I name the decision it gives the player, play it with the bot and by hand-picked moves, and change the map, the enemy plan or the objective until the decision is there.
- Decisions it gives the player: at the Landing, whether to hold the beachhead or strike at Naravas before the elephants are ashore; at Eryx and the Halycus, the ones named in R3b, made to last long enough to matter; and across games, which deed to chase this time.

### R4 progress (Dec 21, late)

- **Done:** field prompts and the Field manual, Hurry, Deeds (22 goals); generals who command from behind their line and won't duel until they come on; Eryx A in waves; the Landing rebalanced for the battered-army route.
- Bot results on Veteran after the change, ten games each from a real campaign: Beach 9/10 in 4 to 8 turns, Eryx A 10/10 in 4 to 6 (was 3 to 4), Eryx B 10/10 in 8 to 10, Halycus 10/10 in 3 to 9 (was 3 to 6), Lilybaeum 10/10 in 7 to 11, Landing 10/10 in 4 to 6 (7/10 on the battered route), Tunis 10/10 in 4 to 7 (was 6/10), Carthage 10/10 in 5 to 7.

## R3b. The Beach as a place (started Dec 20, afternoon)

R3a put real men on real ground. The things they fight over are still boxes: Bostar's fort is a ring of textured blocks, the Macedonian camp three prisms, and an army that has just landed from the sea has no ships. The art direction's dawn mist and the beacons the scout talks about in the first line of the chapter aren't there.

- **Models built in Blender by script** (`tools/art/structures.py`, CC0 by construction, rebuilt any time): the Punic fort (ashlar tower with a beacon on top, rubble curtain wall, timber gate and walkway), the Macedonian beach camp (ridge tents with guy ropes, shield stacks, weapon racks, a cooking fire), beached warships and transports drawn up stern-first on the sand with ladders and cargo, more ships riding at anchor offshore, and Greek and Punic houses for later chapters.
- **Dawn that moves:** low mist lying on the sand and in the hollows that thins over the first three turns, beacon smoke rising from towers along the coast, gulls, the light warming as the sun climbs.
- **Lean:** the web build's data file must stay under GitHub's 100 MB limit, so the models share a few small baked textures.
- Decision it gives the player: none new; the Beach reads as the place in the story (land from the ships, take the fort on the rise), so the objective is visible at a glance.

## R3c. Battle scenes (started Dec 20, afternoon)

The melee close-up is a camera move. Fire Emblem's bar is a short scene for every blow that matters, with each kind of soldier fighting in his own way and a word from the men doing it.

- **A scene for the blows that matter:** kills, critical blows, generals striking or struck. A setting chooses Always, Big moments (the default) or Off. Whether a blow is big is decided from the dice the blow then uses, so the forecast still matches the dice.
- **Each kind fights its own way:** pikes come down level and the block shoves, hypaspists bash with the shield and stab, cavalry come in at the gallop and men are thrown, javelins and arrows arc in staggered volleys, the struck stagger, kneel or fall. A beat of hit-stop scaled by the damage.
- **Barks:** a short line from the company that strikes, chosen by kind and situation, in the house voice (the lines written for the web build's battle scenes come over).
- **A camera that frames the fight:** both companies in shot, never inside a tree or rock, filling a phone screen in portrait.
- Decision it gives the player: none new; it makes the stakes of each blow felt, which is what the forecast asks the player to weigh.

## The long run (from Dec 21)

Reed asked for persistent work over a long horizon: play it, review it, merge to main in steps, and make it the most fun game it can be. So the order changes. A single polished battle is not a game. The story campaign is where the fun is (choices that carry, an army that grows, generals who fight differently), so the remaining chapters come before the last coat of polish on the Beach, and the art each chapter needs is built alongside it. Each step below is merged to main and playable at spear-won.vercel.app/new/ when it lands.

1. **R3b. Act I, the Sicilian campaign.** Eryx (two ways to take the mountain), the River Halycus and the siege of Lilybaeum, with the camp between battles: your companies carry over with their levels and scars, you hire and retrain with the drachmae you win, buy supplies, and the choices you made (Bostar, the treasury, Agathocles) change who stands beside you and who comes for you. New art: real walls, gates, towers, temples and Punic houses; war elephants, chariots and the stone-thrower; night, mist and dusk light for each chapter.
2. **R3c. Act II, Africa.** The landing at Cape Hermaeum, the White Tunis and the walls of Carthage, with elephants in numbers and the storm.
3. **R3d. Heroes.** Duels between Menon and the enemy generals, portraits for every speaking character, the Library.
4. **R3e. War mode.** The sandbox for Sicily with its four powers.
5. Playtest and polish pass after each: I play every chapter through the real screen with a bot and by hand-picked moves, look at the captures, and fix what reads badly or plays flat.

## Progress on the long run (Dec 21, evening)

- Act I and Act II are both ported and on the working branch: all seven story battles, the camp, the choices that carry, and the endings. The test bot wins the whole story on Veteran down both choice paths.
- Brought forward from R3d: duels, red-figure portraits for every speaker, and the Library (58 entries, searchable). Also a pause menu in battle.
- Fixed in playtest: Diades' engines parked out of range at Lilybaeum, so the gate took 17 turns. It now falls around turn 5.
- The walls, gates, towns, temples, camps and a light for each chapter are in (dawn on the beach, noon on Eryx, dusk and river mist on the Halycus, moonlight and braziers at Lilybaeum, storm at Carthage). Mountains rise as ridges and peaks. Acts I and II go to main with them.
- A won duel now shakes the general's whole army instead of killing him.
- The elephants (African, and Indian with a tower), chariots and the stone-thrower are real models with crews, and the stone-thrower lobs its stone. War mode is in: the whole of Sicily, four powers, towns to build and raise in. A beaten army only ends a war once the enemy can't pay for another.
- Next: a depth pass on the story battles (the Landing's pacing, Eryx A and the Halycus are short), the Library's Deeds, and the web build's size (now 83 MB of a 100 MB limit).
- Noted for the depth pass: the Landing can end in two turns if Menon rides straight at Naravas.

## R3e. The War for Sicily (started Dec 21)

- **The rules, ported from the web build first.** Four powers (Macedon, Carthage, Rome, Syracuse) with their strengths and weaknesses, seats, first armies and generals. Towns with owners, income, and buildings by level: council house, agora, barracks, stables, workshop, walls, temple, and each power's own (gymnasion, harbour, mercenary market, forum, arsenal). Raising companies, wages every turn, and what an empty chest does to morale. Founding cities, sieges and supply lines, envoys to the free towns, unrest and revolts, the eight war events, the enemy commander's turn as each of the four plays it, and the three ways a war ends. Saves.
- **The island is Sicily.** The map is laid over the real coast, with Etna, the Nebrodi and the Hyblaean hills, the Catania and Gela plains, four rivers, and the towns where they stood (Lilybaeum, Panormus, Akragas, Gela, Syracuse, Messana, Katane, Henna and the rest).
- **On screen.** A War button on the title, a setup screen over a live view of the island (pick your power, your enemy, the size and the difficulty), towns drawn with their houses, walls and a flag in the owner's colours with their names over them, a treasury bar, a town panel (build, raise, the agora's supplies, envoys to a free town), the list of towns, the general's skills, events as choices between turns, and a war's end screen. The war saves itself at the start of each of your turns.
- **Decisions it gives the player.** Where to spend this turn's drachmae: walls at home, a barracks for better infantry, or an agora that pays for itself in eight turns. Whether to buy a free town with envoys or take it by storm and lose the goodwill of the others. When to found a city, and where. Whether to lay siege to a walled town or march past it.
- **Proof.** Tests for the save round trip, a bot playing each power for 40 turns, the money matched to the web build's own formulas, the enemy taking its turn every turn, and the ways a war starts and ends. Captures in `docs/captures/r3e/`.

## R3b. Act I (started Dec 21)

- **Three new battles.** The Mountain of Eryx (side with the Elymians and hold the sanctuary for eight turns against Numidian riders, or storm it with a stone-thrower against the gate), the River Halycus (pikes at the fords against Gisgo's chariots, with Agathocles and his Campanians beside you), and the Walls of Lilybaeum (two engines against a gate that takes a beating while slingers, an elephant and the Sacred Band hold the walls; if you spared Bostar, the sea gate is cracked).
- **The camp.** Between battles: your roster with each company's level, wounds and kills; pick who marches (slots grow each chapter); spend drachmae to hire new companies you've unlocked, heal, or buy supplies (field kits, wine, pitch); Menon's skills. The story interludes play here.
- **Choices that carry.** Bostar spared opens the sea gate at Lilybaeum. The Elymians as allies send javelins to the Halycus and to the walls; loot their treasury and they come for you instead. Hire Agathocles and he climbs the harbour stairs; sell him to Syracuse and you get hoplites and a fleet but lose him.
- **Art.** Fortifications and town buildings modelled in Blender in the art direction's style (dressed limestone for Greek and Elymian work, mud brick and white plaster for Punic), gates that break, a temple on Eryx and a citadel at Lilybaeum. War elephants with towers and crews, chariots with two-horse teams, the stone-thrower with its crew. Night at Lilybaeum with torches, river mist at the Halycus, noon glare at Eryx.
- **Decisions it gives the player.** At Eryx: whose side, and so hold a doorway or break one. At the Halycus: meet chariots in the water where they're slow, or on the bank where your pikes are set. At Lilybaeum: where to spend the engines (gate or towers), and when to send the Silver Shields through. Between battles: who marches, who rests, and what to spend on.

## R3a. Smooth and real (started Dec 20)

Reed played R2 and found it lagged badly, with low-quality figures and animation. Measured: about 800 draw calls and half a million triangles a frame, because every stand-in soldier was eight separate shapes. R3a fixes the frame rate and puts real soldiers on the field at the same time, since both come from the same change.

- **Soldiers drawn as crowds.** Real rigged men (Quaternius base body, CC0) wearing kit modelled in Blender: bronze helmets, linen and bronze cuirasses, round and oval shields in each army's colours, spears, pikes, swords, javelins and bows. Motion-captured animation (Quaternius Universal Animation Library, CC0): idle, march, run, thrust, slash, throw, block, hit, fall. Every soldier of a kind is drawn in one batch, with the animation played on the graphics card, so 300 men cost about what 30 shapes did.
- **Fuller companies.** Up to 16 men per infantry company in ranks, 6 riders per cavalry company. Men fall one by one as a company loses strength, and they march, fight and die in the animation that matches what the rules did.
- **Real ground, sea and sky.** Photographic sand, grass, earth and rock (Poly Haven, CC0) blended by terrain, a sky from a real photographed sky, a sea with depth, foam and sun glitter, rocks and trees from photoscans.
- **Quality settings** (Low, Medium, High) picked automatically from the machine, with a frame counter on F3. Target: 60 fps at 1080p on Medium on Reed's laptop, and smooth on the web.
- **Sound.** The web build's score, cut to seamless loops (orders on your turn, the Carthaginian theme on theirs, stings for victory and defeat), battle sounds placed where they happen (clash, shields, bows, javelins, marching feet, flank blows), and wind and surf under it all. Music and sound can be switched off on the title screen.
- **Close-ups.** When companies meet hand to hand the camera drops low beside the fight, then returns. Sparks and dust where blows land; critical blows slow the world for a moment. Zooming in tilts the camera toward the horizon.
- **Cavalry.** A horse modelled, rigged and animated by script (walk, trot, gallop, rear, hit, fall; six coats), with riders seated in the saddle: Companions with lances, Greek and Punic horse, scouts, and Numidians on bareback horses with javelins.
- **Cheap picking.** Finding the hex under the mouse no longer marches a ray in script on every mouse move.
- Decision it gives the player: none new; this milestone is about the battle reading clearly and running smoothly, so the decisions R2 already has (where to meet the landing, when to commit Menon) can be seen and felt.

## R2 as built

- `game/rules/`: the rules, synchronous and free of rendering. Every action appends events (`move`, `strike`, `die`, `say`, ...) that the view plays back in order. One seeded random generator per battle, saved with it, so a saved battle resumes exactly.
- `game/chapters/`: one script per story battle (map rows, armies, script, outcome). The Beach is done.
- `game/view/`: the battle screen. Terrain shaped from the hex heights, stand-in figures in formation per company, the tactics camera (mouse, keys, touch pinch and twist), the HUD, forecast, dialogue, the chronicle, threat display, autosave each turn, and a portrait layout for phones.
- `game/tests/`: GUT tests, run with `tools/godot/test.sh`. `tools/godot/export.sh` builds the web and Windows versions, `tools/godot/capture.sh` takes the milestone screenshots.

## R1. Art direction and the shopping list

- Pick one look and write `docs/art-direction.md`: palette, lighting mood per chapter (dawn mist on the Beach, noon glare at Eryx, storm at Lilybaeum), how stylized or realistic, camera height and angle, reference images.
- Shortlist assets that fit it and work in Godot: soldiers for each army (Macedon, Carthage, Rome, Syracuse, Elymians, Campanians), horses, elephants, chariots, Mediterranean terrain and plants, Greek and Punic buildings, walls and gates, ships, and an animation set for spear, pike, sword, bow, sling, javelin and cavalry. One page with prices, licences and links for Reed to approve. Include a cheap option and a best option.
- List what's worth commissioning (Menon, Alexander, the generals' portraits) with rough quotes.
- Nothing is bought without Reed's yes.

## R2. The rules core

- Set up `game/` as a Godot project with tests and a headless bot.
- Port the hex grid, units, terrain, combat, morale, XP, AI, turn flow and saves to GDScript from the web build (`src/10-core.js`, `src/50-rules.js`, `src/55-depth.js`, `src/56-terrain.js`).
- Port `checks/adv.js` and `checks/fuzz.js` as tests.
- Playable with placeholder models, so the rules are proven before art lands. Web export in `dist/new/`.

## R3. Vertical slice: the Beach (the quality gate)

One battle, finished to release quality: real terrain and sea, lighting and weather, both armies modelled and animated, a tactics camera that feels good, close-up combat scenes, the HUD and forecast, music and sound. Reed plays it. Nothing else gets built until he says this is the bar. When it passes, the Godot build replaces the old one at the Vercel link.

## R4. Depth

Find where battles go flat (Reed's playtest plus bot logs) and fix the battle design itself: enemy types that each force a different answer, map objectives beyond "kill the boss", terrain that changes the plan, reinforcements and timing, generals who fight in recognisable ways. Each change names the decision it adds.

## R5. The whole game

The remaining story chapters, camp, the campaign map and lasting choices, War mode with its four powers, Deeds, the Library.

## R13. Steam

GodotSteam, achievements from the Deeds, cloud saves, controller support, settings and scalability, Windows, Mac and Linux builds, the store page and trailer (Reed approves anything public), and the CC0 re-render of the Sonatina parts of the score. Phones after that.
