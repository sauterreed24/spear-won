# R3e captures: the War for Sicily

Taken with `godot --path game --rendering-driver opengl3 --resolution 1600x900 -- --capture docs/captures/r3e war` under software rendering (Mesa llvmpipe, Compatibility renderer), so light and shadow are a little flatter than the Forward+ build. Seed 4242, Macedon against Carthage, medium island.

- `war-setup.png`: the setup screen from the title. Pick the power you play, the power you fight, the size of the island and the difficulty. Each power's card lists what it does well in green and badly in red. The island behind it is the live map the war will be fought on.
- `war-map.png`: turn 1 of the war. Sicily from the real coastline, with Etna in the north-east, the rivers, the roads between towns, and every town drawn with its houses, a ring of walls where it has them, a flag in the owner's colours and its name. The treasury bar under the top bar shows the chest, what it gains each turn after wages, and how many towns each side holds.
- `war-town.png`: Heraclea's town panel, Build tab. Every building the town can take, by column, with its price and what it does, or why it can't be built yet.
- `war-raise.png`: the Raise tab. The companies the town's buildings allow, with price and strength, and what the locked ones need.
- `war-towns.png`: the list of every town on the island a few turns in, by owner, with what each pays and the goodwill bought in the free towns.
- `war-battle.png`: a fight in the war. A company of the line lines up a strike on Carthaginian troops, with the forecast. Battles in War use the same rules, forecast and animation as the story.

Before: War mode existed only in the web build, on a random island with no geography. After: it plays in the Godot build on a map of Sicily, from the title screen.
