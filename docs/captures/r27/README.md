# R27: The Dead King rides

Before: War for Sicily had landings, plans and terms, and nothing in it as big as the king's charge in the story. Two armies met and the screen said nothing. A duel between generals was two lines in the chronicle. Now each power has one great stroke, once in a war, and everybody can see it coming a turn ahead.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs.

**The clip to watch**

- **the-king-rides.mp4:** you've sent for Alexander, he's come up the road, and he goes through them. Filmed a frame at a time so it plays at full speed, and with no sound, because the machine has none.

**In pictures**

- **01:** two armies meet, and the battle gets a name.
- **02:** what sending for the king costs and what it does, before you do it.
- **03:** he comes up through the men.
- **04:** his ride.
- **05:** Carthage brings up elephants, and they go over whoever is in the way.
- **06:** a consul covers his head and gives himself to the dead.
- **07:** Syracuse's stones land where they were aimed a turn ago.
- **08:** a duel in the open, with both armies watching.

**What the tester found, and what was done about it**

- A duel is the best thing you can do in a war, and it was over in a blink with a panel on top of it. The two generals walk out to open ground now, the camera finds the side nobody is standing on, and the loser's side loses 5 will.
- On 2x speed every close fight was skipped. A fight with a general in it, or one that ends a company, is seen close at any speed.
- Choosing another company for a blow you'd already planned flew the camera off and lost the target. It keeps the target and frames both.
- Companies told to stay with the army stopped for good beside a free town's militia. They walk past.
- Rome's consul sat at home all war. He marches with his legions from turn 12, 10 or 7, by level.

The last look before the merge found one more. When elephants charged, the film of it stopped with an error and the blow landed with nothing to see. Every one of the great rides is played to its end in a test now.

**The download**

The first visit fetches 16.01 MB before the menu shows, against 15.92 for R26, and the menu is up after about eight seconds on a 50 Mbit line.

**Smoothness**

Played by `tools/godot/websmooth.js` in the browser beside R26, taking turns on one machine without a graphics chip: a new War at 1366 by 768, four turns, four runs of each. The figures are the longest picture in milliseconds, halfway between the middle two runs, with R26 second.

- **Choosing a company:** 65 against 59.
- **A march:** 37 against 38.
- **A blow:** 33 against 28.
- **The enemy's turn:** 41 against 38. One run of R27 had a single picture of 136, nearly all of it spent waiting for the software that stands in for a graphics chip. It didn't come back in the other three. R26 had one of 63.
- **The landing:** 57 against 50.

So R27 comes out up to 7 milliseconds slower at its worst moments in most of these. The same build differs from itself by as much or more from one run to the next, and nothing new was found that works on every picture, so it may be chance. It isn't proved to be.

The enemy's great strokes were timed as well, two runs each, by carrying on two saved wars in both versions. The longest picture of the enemy's turns where Alexander rides at you was 56 to 58, against 49 to 58 in R26, which has no ride. Where Syracuse drops its stones there is one picture of 64 to 70, and R26's longest in the same war was 42 to 46.
