# R25: Decius Mus under Vesuvius

Before: the story stopped after Luceria. Now the other consul gives himself to the gods of the dead and rides at you alone, trying to be killed. If anybody on your side obliges him, his army never runs again. So your men have to open their ranks, let him through and pull him off his horse.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs.

**The clip to watch**

- **pulled-off-his-horse.mp4:** he rides at a company, they step apart, and he goes through and out the other side. Then a third company comes up beside him and that's the end of his vow. Filmed a frame at a time so it plays at full speed, and with no sound, because the machine has none.

**The battle**

- **01:** he has said the words over the spear and put his cloak over his head.
- **02:** the white line shows who he'll ride at if you end the turn now. It moves as you move.
- **03:** they let him by. Nobody is hurt, and he pulls up behind them.
- **04:** two companies beside him. The yellow hexes are where a third could stand.
- **05:** taken alive.
- **06:** led back to your camp. His army has nobody to tell it what to do and stands still for a turn.
- **07:** the other way it can go. Three blows and he's dead, and they won't run now.

**What the tester found, and what was done about it**

- Companies left on standing orders killed Decius by themselves. They leave him alone now, and keep off his road.
- He could be let through and caught in the same breath. He pulls up where there are fewest of your men now, so catching him takes a turn of its own.
- The white line was wrong once, when companies on standing orders moved in between. It knows where they're going now, and a test plays six battles to see that it's true every time.
- After he was caught he sat on his horse in the middle of your army until the end. He's led off to the camp.
- The last page read like a win after a defeat. It doesn't now.

**The download**

The first visit fetches 15.86 MB before the menu shows, against 15.81 for R24, and the menu is up after seven or eight seconds on a 50 Mbit line.

**Smoothness**

Played by `tools/godot/websmooth.js` in the browser beside R24, taking turns on one machine without a graphics chip. The figures are the longest picture in milliseconds, the middle one of the runs.

- **The Beach, four turns, three runs, on a small page:** level. Choosing a company is 29 against 28, a march 17 against 19 and a blow 26 in both. The enemy's turn is 31 against 23, with one run of 40. R24 had one like that, so it's still being watched.
- **War, four turns, two runs at 1366 by 768:** level or better. The landing is 44 against 46, choosing a company 51 against 50, a blow 20 against 27 and the enemy's turn 30 against 28.
- **Vesuvius, three turns, one run at a time on a small page:** the first look found two pictures of 114 and 118, while weighing a blow and when the white line was first drawn. The thinking behind the line has a picture of its own now and the line is made ready behind the loading card. After that, 58 for weighing a blow, 41 for a march, 41 for a blow and 46 in the enemy's turn, about what Luceria takes.
