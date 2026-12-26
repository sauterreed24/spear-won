# R21: the War for Sicily

Before: a War opened on a map with a paragraph of advice, nobody told you what the enemy was up to, and it ended when one side ran out. Now Alexander comes in by sea and you choose the beach. The enemy buys for one big move at a time and you can find out what it is and spoil it. Armies that meet in the open can break, and you choose how to chase them. When a side has lost the will to go on, somebody comes to your table and the two of you divide the map.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs. The numbered war pictures come from wars the test player fought from the first turn, most of them to the signing.

**The clip to watch**

- **the-landing.mp4:** you point at a beach, the king's ship runs in, he throws his spear into the sand and the army comes ashore round it. Filmed a frame at a time so it plays at full speed.

**One war, Macedon against Rome, played through by the test player**

- **war-1 and war-2:** choosing the shore, and the first morning on it.
- **war-3:** his next big move drawn on the ground, with the towns it's aimed at ringed.
- **war-4 and war-5:** two armies met with the bar that counts their nerve, and a storm over both of them.
- **war-6:** a beaten army runs, and you choose what to do about it.
- **war-7 and war-8:** Rome is nearly finished and sends every man it has for Menon. The mark is over him and the red road is theirs. Three turns later they've reached him.
- **war-9 and war-10:** the table they were beaten to, and the last page.

**Closer up**

- **last-throw-his-word** and **last-throw-his-page:** he says what he's coming for a turn ahead, and his page says what it's worth to both of you.
- **landing-1 to landing-4:** the same landing in stills.
- **leontini-, four-weathers, messana-roads and seven-orders:** men and towns up close and far off, the weathers, the ground outside Messana with a road along each coast, and the orders on one row.
- **war-setup-:** the page you start a war from, with the old one beside it for comparison.
- **war-buy-the-gates, war-standing-orders, naming-tablet, supper and gift-pictures:** a price put on a town's gates, the arrows for what each company will do if you leave it alone, naming your city, an officer you caught, and the small pictures of what each town gives.
- **light-before-after** and **marches-and-towns-before-after:** the light at dusk, and where a company can go, each before on the left.

**Is it as smooth as before?**

Yes. The tables have the longest single picture of each stretch in milliseconds, the middle one of three runs, with the builds taking turns. All three carried on the same war, one saved by R20's code on turn 7, so they began with the same towns and companies. It counts the game's own work and its calls to the graphics driver, with the drawing itself left out. `tools/godot/websmooth.js` plays it with a real pointer.

| A war carried on, two turns | R18 | Halfway through R21 | R21 now |
|---|---|---|---|
| Turn opens | 14 | 23 | 20 |
| First close zoom | 18 | 19 | 23 |
| Panning over the fight | 14 | 15 | 15 |
| A town's page | 26 | 34 | 26 |
| Choosing a company | 45 | 40 | 40 |
| A march | 26 | 18 | 18 |
| Weighing a blow | 12 | 14 | 20 |
| First blow | 22 | 21 | 22 |
| Later blows | 30 | 23 | 21 |
| The enemy turn | 26 | 24 | 33 |

| The Beach, four turns | R18 | Halfway through R21 | R21 now |
|---|---|---|---|
| Talk and first view | 25 | 27 | 28 |
| Turn 1 opens | 13 | 18 | 17 |
| First close zoom | 13 | 16 | 14 |
| Choosing a company | 36 | 29 | 26 |
| A march | 25 | 33 | 21 |
| Weighing a blow | 13 | 16 | 22 |
| First blow | 23 | 21 | 17 |
| Later blows | 21 | 20 | 21 |
| The enemy turn | 26 | 31 | 33 |
| The throw | | 17 | 19 |
| Over his shoulder | | 17 | 18 |
| The tablet | | 17 | 14 |

- **Where it's behind.** Weighing a blow takes 7 to 9 more than R18's, and the enemy's turn 7 more. An ordinary picture takes about a millisecond longer in a war. The machine runs at two speeds, so a gap of a few milliseconds means nothing.
- **The war stood on turn 8 at the end where the others were on turn 9.** Rome's army broke under the men's own blows as the turn ended, which gives you a free turn to chase it.
- **The landing** has nothing to be compared with. Its longest picture was 36 and 44 in two runs.
- **Where it's behind.** The first close zoom in a war is 25 against R18's 14, the turn opens in 26 against 11, and later blows at the Beach are 32 against 20. An ordinary picture takes about a millisecond longer than R18's. The machine runs at two speeds, so a gap of a few milliseconds means nothing.
- **The first download** is 15.32 MB, against 15.22 for R20 and 14.65 for R18.
- **The story** plays as it did. 12 whole stories by the bot on R20's rules and on these, with the same dice, were the same in all 102 battles. That was run before the last throw and the free towns were added, which are War's alone.

`messana-roads.jpg`: the ground outside Messana on Small and Medium, with a way out along each coast and hills where the mountains stood.
