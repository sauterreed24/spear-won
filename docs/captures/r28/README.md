# R28: The fall of a city

Before: taking a town in the War for Sicily was a banner. You stood outside it for a few turns, the name changed colour, and that was all that happened to the people inside. Now you can go over the walls with ladders, and then you say what becomes of the place. You can see which towns were burned from the other end of the island.

Filmed at 1366x768 by software on a machine with no graphics chip, so these show how it looks and not how fast it runs.

**The clip to watch**

- **over-the-walls.mp4:** Macedon goes over the walls of Himera, puts its standard on top, and burns the place. Filmed a frame at a time at twelve pictures a second, so it's less smooth than the game, and with no sound, because the machine has none.

**In pictures**

- **01:** the men outside are broken. Wait for the town to give up, or go over the walls today and pay for it.
- **02:** the ladders.
- **03:** the standard on the wall.
- **04:** what happens to Akragas is up to you, and each answer says what it does to your name.
- **05:** Henna burns.
- **06:** the smoke, from off shore.
- **07:** Akragas given back, with its own men in its own street.
- **08:** and its page, when you click on it. It's your friend for the rest of the war.

**What the tester found, and what was done about it**

- They never found the ladders. The panel that opens when you break the men outside a town offers them now, with what they cost, and so do the siege banner, the town's page and the page on walls.
- Giving a town back was the best answer every time, because one embassy the next morning made it yours again. You gave your word, so your envoys have nothing to ask for there.
- A town they'd given back had a red bar over it, like an enemy, and clicking on it did nothing. It has a green one, and a click on the men in any free town opens its page.
- Their name got worse and nobody told them. Each card says what it does to your name, and you're told when the word for you changes.
- A company was no use the day after a sack and the card didn't say why. It says they're drunk.
- Some purchases asked twice and some didn't, and they bought three companies wanting two. Nothing asks now, and a company raised this turn can be sent home for its price.
- Two turns opened on empty sea. A turn opens where your men are.

**The download**

The first visit fetches 16.06 MB before the menu shows, against 16.01 for R27, and the menu is up after about eight seconds on a 50 Mbit line.

**Smoothness**

Played by `tools/godot/websmooth.js` in the browser beside R27, taking turns on one machine without a graphics chip: a new War at 1366 by 768, four turns, two runs of each. The figures are the longest picture in milliseconds in the better of the two runs, with R27 second.

- **Choosing a company:** 59 against 62.
- **A march:** 39 against 32.
- **A blow:** 33 against 30. The other run of R28 had one picture of 84 here, and the other run of R27 had 43.
- **The enemy's turn:** 45 against 44.

The first time it was timed, R28's ordinary picture took one to five milliseconds longer all the way through, because every building asked in every picture whether it had burned. They ask once for the whole island now, and the ordinary picture comes out within a millisecond of R27's.

The ladders and the burning weren't timed in the browser.
