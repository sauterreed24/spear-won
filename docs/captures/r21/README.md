# R21: the War for Sicily

Before: a War opened on a map with a paragraph of advice, nobody told you what the enemy was up to, and it ended when one side ran out. Now Alexander comes in by sea and you choose the beach. The enemy buys for one big move at a time and you can find out what it is and spoil it. Armies that meet in the open can break, and you choose how to chase them. When a side has lost the will to go on, somebody comes to your table and the two of you divide the map.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs. The numbered war pictures come from wars the test player fought from the first turn, most of them to the signing.

- **war-1 to war-2:** the king off the shore, and the city he founds where you told him to land.
- **war-3 to war-5:** two armies met with the bar that counts their nerve, his next move drawn on the ground, and the choice when a beaten army runs.
- **war-6 to war-9:** a herald, both kinds of table, and the last page of a war that was won.
- **war-buy-the-gates and war-peace-table:** a price put on a town's gates, and the pebbles on the table.
- **war-standing-orders:** the pointer on End turn, with arrows for what each company will do if you leave it alone. These are the companies that were told to go at them.
- **landing-, stores-, naming-, gift- and peace- pictures:** the same things closer up, each staged for the camera.
- **light-before-after:** dusk over the mountains, dusk over the island, and the sea from far out, each before on the left and after on the right. At dusk 41 pixels in 100 of the island were as good as black. Now it's fewer than 1.
- **marches-and-towns-before-after:** where a company can go, at the foot of a mountain, and a town with a company in it.

**Is it as smooth as before?**

Yes, after one repair. The table has the longest single picture of each stretch in milliseconds, the middle one of three runs, with the builds taking turns, as in R20's. All four builds carried on the same war, one saved by R20's code on turn 7, so they began with the same towns and companies. It counts the game's own work and its calls to the graphics driver, with the drawing itself left out. `tools/godot/websmooth.js` plays it with a real pointer.

| A war carried on, one turn | R18 | R20 | R21 as it was | R21 now |
|---|---|---|---|---|
| Turn opens | 11 | 21 | 23 | 26 |
| First close zoom | 14 | 15 | 21 | 25 |
| Panning over the fight | 14 | 15 | 23 | 15 |
| A town's page | 30 | 31 | 37 | 34 |
| Choosing a company | 38 | 42 | 73 | 39 |
| A march | 19 | 17 | 24 | 22 |
| Weighing a blow | 14 | 13 | 15 | 16 |
| First blow | 22 | 22 | 20 | 23 |
| Later blows | 30 | 22 | 24 | 21 |
| The enemy turn | 24 | 23 | 34 | 24 |

| The Beach, four turns | R18 | R20 | R21 now |
|---|---|---|---|
| Talk and first view | 22 | 29 | 28 |
| Turn 1 opens | 9 | 16 | 14 |
| First close zoom | 14 | 13 | 13 |
| Choosing a company | 45 | 32 | 24 |
| A march | 22 | 25 | 24 |
| Weighing a blow | 14 | 15 | 15 |
| First blow | 21 | 16 | 22 |
| Later blows | 20 | 17 | 32 |
| The enemy turn | 31 | 31 | 29 |
| The throw | | 14 | 14 |
| Over his shoulder | | 17 | 16 |
| The tablet | | 15 | 14 |

- **What was wrong.** Choosing a company in a war made the game work out in one picture what every company would do without orders, and made the paint for the arrows afresh each time. Now it asks them one at a time over a few pictures, after the hexes and the card, and keeps the paint. The answers are the same.
- **The landing** has nothing to be compared with. Its longest picture was 36 and 44 in two runs.
- **Where it's behind.** The first close zoom in a war is 25 against R18's 14, the turn opens in 26 against 11, and later blows at the Beach are 32 against 20. An ordinary picture takes about a millisecond longer than R18's. The machine runs at two speeds, so a gap of a few milliseconds means nothing.
- **The first download** is 15.25 MB, against 15.22 for R20 and 14.65 for R18.
- **The story** plays as it did. 12 whole stories by the bot on R20's rules and on these, with the same dice, are the same in all 102 battles.

`messana-roads.jpg`: the ground outside Messana on Small and Medium, with a way out along each coast and hills where the mountains stood.
