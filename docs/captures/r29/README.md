# R29: The king's table

Before: only the enemy had grand plans in the War for Sicily. You had a map full of towns and nobody to disagree with. Now, on some evenings, your own people sit down at a table with the island on it, and each of them lays his plan out across it in pebbles. You can have one.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs.

**The clip to watch**

- **the-table.mp4:** the sun goes down, the fires are lit, and four marshals lay out four different wars. The pointer goes to each man in turn and only his road stays on the map. Then Perdiccas gets his way. Filmed a frame at a time at twelve pictures a second, so it's less smooth than the game, and with no sound, because the machine has none.

**In pictures**

- **01:** Craterus, Perdiccas, Seleucus and Ptolemy, and what each of them wants.
- **02:** pointing at Craterus.
- **03:** the plan you took, in one line at the top.
- **04:** Perdiccas was turned down twice, so he has gone after Hamilcar by himself, with your horsemen.
- **05:** another power has other people. Agathocles, Heracleides and Antandros at Syracuse.
- **06:** one more company lost and this army breaks, with Menon in it.
- **07:** they have him. What he'd cost, and the other way to get him back.

**What the tester found, and what was done about it**

- They lost one battle and Menon was gone for the rest of the war, with 2 command a turn and nothing to do about it. A red line warns of it now, End turn asks, and a captured general can be won back by breaking an army of theirs or paid for.
- They put a company beside Perdiccas and nothing happened until the next turn, when he'd already ridden off. He falls in the moment you do it, his hex is ringed in gold, and the hexes beside him say so. He no longer takes a company that's nearly finished.
- The plan's line said how many turns were left and nothing else, and a fight's bar covered it. It says how near his army is to breaking, nothing is drawn over it, and the man himself speaks up when there's a turn left after this one.
- Alexander's card said he had no charges left when he had one.
- The first table wasn't a real choice, because one plan was two free towns next door for the biggest reward. Those pay half and give you fewer days.
- Talk no longer covers the table, a company that joins you is announced where it stands, the log opens on the latest news, prices under small buttons aren't cut off, and the field manual has a page on the table and one on losing your general.

**The download**

The first visit fetches 16.11 MB before the menu shows, against 16.06 for R28, and the menu is up after about eight seconds on a 50 Mbit line.

**Smoothness**

Played by `tools/godot/websmooth.js` in the browser beside R28, taking turns on one machine without a graphics chip: a new War at 1366 by 768, four turns with the table laid on the fourth, three runs of each. The figures are the longest picture in milliseconds in the middle one of the three runs, with R28 second.

- **Choosing a company:** 54 against 61.
- **A march:** 38 against 40.
- **A blow:** 31 against 33.
- **The enemy's turn, and the table after it:** 46 against 40. One run of the three had a picture of 83 here, in a stretch when the machine was slow for both builds.

The first time it was timed there was a hitch of 63 as the table was laid, because the fires and the pebbles were met there for the first time. They're drawn once behind the loading card now.
