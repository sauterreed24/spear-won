# R20: his plan, their nerve and eight new tricks

Before: every enemy company fought for itself, nothing showed who led them, and a battle ended when the last one was dead. Woods and walls often hid the men you were giving orders to. Now one man on the other side has a plan and rides under a standard that points where he's looking. You can stand at his shoulder, say what he's up to and wreck it. An army that has seen too much runs all together, and you decide what to do about that. Each chapter also has something in it that no other chapter has.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs. The fights are ones the test player had got into by itself, picked up from its saves. The eight set pieces were staged for the camera, with companies walked into place by hand.

Most of these were taken again after men turned away from the sun were given some light of their own. The ones close to the men used to be nearly black.

**The clip to watch**

- **his-plan-breaks.mp4:** the Landing, turn 5. The gold ring runs out over the field, and the view goes to Naravas as his standard comes down in the middle of his riders. The turn is one the test player had got to by itself, filmed a frame at a time so it plays at full speed.

**A battle from first to last**

- **01-turn-one:** the Beach as it opens, with your whole line on screen.
- **02-over-his-shoulder:** what Bostar sees. The dust behind the trees is the company he's keeping out of sight.
- **03-from-above-with-the-tablet:** the same men from above, and the five plans to choose from.
- **04-his-plan-breaks:** the men he hid in the woods have been found, and his general hears of it.
- **05-the-break:** their whole army gives way at once. This one was broken for the camera.
- **06-three-cards:** ride them down, take the camp or let them go.
- **07-the-pursuit:** the one turn you get to catch them.

**The eight set pieces**

- **piece-boat:** the Beach. The last company rows in between the ships.
- **piece-silent-drill:** the sanctuary. The pikes drop without a word and the hill horsemen lose their nerve.
- **piece-wagons-warning, piece-wagons:** Eryx. The wagon stands at the gate for one turn with its road marked, then it rolls. This company locked its shields and the wagon goes over the top of it.
- **piece-lanes:** the Halycus. The line opens and the chariots drive through it.
- **piece-climbers:** Lilybaeum. Up the wall by rope, at night, with nobody looking.
- **piece-ships-stones:** the Landing. The fleet's stones come down among the riders.
- **piece-elephants:** Tunis. A wounded elephant turns round and goes through its own side.
- **piece-over-the-wall:** Carthage. The king is on the wall and about to jump in.

**In the middle of a fight**

- **fight-halycus** and **fight-lilybaeum:** turn 6 at the river, and turn 9 at the open sea gate with the garrison coming out.
- **forecast:** a blow weighed up on the river bank.
- **advice-out-of-reach:** nobody can reach the plan in time, so the advice gives the next best thing.

**Seeing the men**

- **clear-*-before-after:** the same moment with the old view on top and the new one below, on six fields. The river, the beaten men and Lilybaeum show the light on the men as well, from nearly the same spot.
- **first-view-beach-before:** how the Beach used to open. 01-turn-one is the same moment now.
- **first-views:** how the other seven chapters open.
- **two-sides-lesson, threat-sign, prisoner-name, hint-beside-lesson, lesson-gives-way-to-advice:** new words on the screen, and the old ones kept out of each other's way.
- **charge-in-view:** picking the king's line with everything he would ride through in sight.

**The other general**

- **general-doves, general-dust:** birds or dust over men he's trying to hide.
- **general-rings:** call it right and the ground where you can wreck it is ringed, with your nearest company in the picture.
- **general-command, general-sprung:** Bostar spends his own order, and Bostar gets to spring the plan you left alone.

**When armies break**

- **their-general-falls:** Hanno killed.
- **caught:** a company run down in the pursuit.
- **our-army-breaks, our-camp-taken:** it can happen to you.
- **after-battle-report:** what the pursuit was worth, written up at the end.
- **king-by-the-wall:** Carthage, with the king choosing where to jump down.

**Is it as smooth as before?**

Yes, after some work. The first R20 build wasn't: in the worst places its longest pictures were up to six times those of R18 and R19. The table has the longest single picture of each stretch in milliseconds, the middle one of three runs, with the builds taking turns. It counts the game's own work and its calls to the graphics driver at 400 by 240, as in R16, with the drawing itself left out. `tools/godot/websmooth.js` plays the battles with a real pointer and keys.

| The Beach, four turns | R18 | R19 | R20 as it was | R20 now |
|---|---|---|---|---|
| Talk and first view | 43 | 41 | 246 | 47 |
| Turn 1 opens | 28 | 37 | 148 | 29 |
| First close zoom | 30 | 29 | 31 | 36 |
| Choosing a company | 72 | 70 | 98 | 71 |
| A march | 59 | 67 | 87 | 53 |
| Weighing a blow | 33 | 35 | 31 | 35 |
| First blow | 32 | 37 | 55 | 38 |
| Later blows | 52 | 44 | 51 | 39 |
| The enemy turn | 57 | 62 | 88 | 58 |
| The throw | | 30 | 28 | 29 |
| Over his shoulder | | | 50 | 31 |
| The tablet | | | 42 | 36 |
| His plan breaks | | | 52 | 45 |
| His army breaks | | | 153 | 54 |

| The Halycus at night, three turns | R18 | R19 | R20 as it was | R20 now |
|---|---|---|---|---|
| Talk and first view | 390 | 419 | 205 | 45 |
| Turn 1 opens | 47 | 76 | 260 | 42 |
| First close zoom | 49 | 41 | 41 | 41 |
| Choosing a company | 83 | 795 | 803 | 79 |
| A march | 63 | 67 | 232 | 54 |
| Weighing a blow | 53 | 45 | 61 | 44 |
| First blow | 46 | 50 | 172 | 52 |
| Later blows | 48 | 64 | 167 | 60 |
| The enemy turn | 88 | 428 | 453 | 56 |
| The throw | | 66 | 63 | 38 |
| Over his shoulder | | | 74 | 46 |
| The tablet | | | 160 | 59 |

- The "as it was" column was taken on the same machine earlier the same day, three runs at the Beach and one at the Halycus. The two rows at the end of the Beach were taken one small change before the last build. The machine runs at two speeds, so a gap of a few milliseconds means nothing.
- The pictures over 300 ms at the Halycus are shaders being put together in the middle of the fight, and R18 and R19 have them too. Now every one is made behind the loading card there and at the Beach: none turned up in a fight in the last six runs.
- Where it's still behind: later blows at the Halycus are 60 against R18's 48, and the first close zoom at the Beach is 36 against 30. At the Beach the ordinary picture also takes a little longer in some stretches, 13 ms against 10 in the enemy turn.
- Only the Beach and the Halycus were measured. The king's jump from the wall at Carthage was not, and nothing here comes from a laptop with a real chip.

| First visit, 50 Mbit line | R18 | R19 | R20 now |
|---|---|---|---|
| Fetched before the menu shows | 14.7 MB | 15.5 MB | 15.2 MB |
| Menu on the screen | 7.7 s | 8.2 s | 8.4 s |
