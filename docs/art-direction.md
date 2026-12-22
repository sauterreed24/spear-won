# Spear-Won: art direction

Written for R1, December 2026. This is the one look for the whole game. Every asset we make or take from a free library has to fit it. If something doesn't, we change the asset, not this page.

## The look in one line

**Painted realism: real proportions, real materials, real light, graded warm like the Alexander Mosaic.** Total War's scale and weather on the battlefield, Fire Emblem's framing in the close-ups, and the colours of Macedonian tomb paintings rather than modern grey-brown "gritty".

What that means in practice:

- **Realistic, not stylized.** Human proportions, PBR materials, photoscanned ground and rock. No outlines, no cel shading, no chunky low-poly, no oversized heads or weapons.
- **The stylization is in the light and the grade,** not in the models. Warm highlights, cool shadows, slightly lifted saturation in cloth and paint, and a soft painterly haze over distance.
- **Readable first.** A player must tell friend from foe and spearman from archer at a glance from the tactics camera. Faction colour lives on shields, cloaks and banners, and every company stands on a faint coloured ring.
- **Period-true.** Kit, buildings and ships follow the evidence for the Western Mediterranean around 322 BC. Where the story is alternate history (Indian elephants in Sicily, Carthage's elephants a generation early) the look still uses real period kit.

## Why this look

- The quality bar is Total War for the field and Fire Emblem for the fights. Both need believable people and horses up close, which a low-poly style can't give.
- The ancient world was colourful. Painted temples, purple and saffron cloaks, white linen armour and gilded helmets are documented on the Alexander Sarcophagus and Macedonian tomb paintings. Using that palette sets us apart from every brown "Rome" game.
- Realistic assets exist for parts of the need (horses, elephants, ground, rock, Greek buildings). The rest (Punic, Iberian and Numidian kit) has to be made to match a realistic base, which is easier than matching a one-off stylized look.

## Palette

**The land: sun-bleached Sicily and Africa.**

| Element | Colours |
|---|---|
| Dry grass, stubble, wheat | Straw gold to ochre (#cdb46a, #d5b453) |
| Meadow, scrub, maquis | Sage and olive greens (#a3b45c, #7d8d48), never saturated lawn green |
| Limestone, ashlar, dust | Warm cream (#cdbf9f), with pale grey in shadow |
| Beach sand | Pale gold (#e8d5a5) |
| Roof tiles, terracotta | Burnt orange (#b75a35) |
| Shallow sea | Turquoise to jade |
| Deep sea | Ultramarine, near black at night |

**The armies.** Faction colour sits on cloth and shields. Metal stays metal.

| Faction | Signature | Notes |
|---|---|---|
| Macedon | Royal purple and crimson, saffron cloaks, white linen | Gilded officers' helmets, bronze aspis with the 16-ray star |
| Carthage | Crimson and white | Sacred Band: white shields with the sign of Tanit, gilt helmets |
| Syracuse | Teal and white | Pegasus shields, Corinthian helmets with black crests |
| Rome | Red-orange | Montefortino helmets, oval scuta, wolf-skin velites |
| Elymians | Olive | Long hair, white headbands, dove on the shield |
| Campanians | Orange | Feathered Attic helmets, triple-disc cuirasses |
| Numidians | Gold | Bareback riders, small hide shields, no bridles |

These match the old web build's faction colours, so players who knew it read the same armies.

**The interface** keeps the web build's glazed-pottery palette: dark glaze (#1b1411), terracotta (#d47b3f), cream (#f6ead0) and gold (#eabd45). Marcellus SC for titles and Alegreya Sans for text, both under the SIL Open Font License, so they can ship inside the game.

## Light and mood per chapter

Each battle gets one time of day and one weather, set by its story. The sun's angle is chosen so the long shadows fall across the main line of advance, which helps players read the ground.

| Chapter | Time and weather | Mood | Light |
|---|---|---|---|
| I. The Beach at Lilybaeum | Summer dawn, clear, low mist on the sand | Cold sea, hot hope | Low sun from the sea side, peach key (about 3500 K), blue-grey shadows, mist that burns off over the first turns, god rays through the dunes |
| II. The Mountain of Eryx | Summer midday | Glare, height, thin air | High white sun (about 6000 K), short hard shadows, strong haze below the summit, clouds below the cliffs |
| III. The River Halycus | Autumn dusk, river mist | Uneasy, half-seen | Orange sun behind the far bank, thick mist pooled in the river bed, torches lit at the camp |
| IV. The Walls of Lilybaeum | Autumn night, torches, fires | Siege, fear | Moonlight blue fill, warm torch and fire pools on the walls, burning fields painting the smoke orange |
| V. The Landing at Cape Hermaeum | Spring dawn, sea mist | A new continent | Pearl-grey dawn, ships fading in and out of the mist, cool palette with gold breaking through |
| VI. The White Tunis | Spring midday | Space and danger | Bright, slightly hazy African light, salt flats that glare, heat shimmer over the plain |
| VII. The Walls of Carthage | Summer dusk, storm off the sea | The end of something | Bruised purple sky, low copper sun under the storm, lightning flashes, wet stone that reflects the fires |

War mode uses the same set of lights, changing with its weather every three turns.

## Camera

- **Tactics camera:** about 40 degrees down at the distance most turns are played, steepening to 53 with the whole map in view and falling to 20 beside the men, a 36 degree field of view. It orbits, pans and zooms, and never clips into hills. At full zoom out the whole Beach map fits on a laptop screen.
- **Close-up combat scenes:** a 35 mm lens look, the camera at shoulder height 4 to 8 metres off, cutting between the two companies, with depth of field and a slight slow motion on the killing blow. This is where the hero models and animation quality matter most.
- **Scale:** true scale. A hex is about 4.5 metres across (the web build's grid), a man is 1.8 metres, a horse 1.6 metres at the shoulder, an elephant 2.5 metres. A company shows 2 to 6 figures per hex as in the web build, standing in formation, with its banner bearer or officer in front.

## Readability rules

- Every company stands on a faint ring in its faction colour, with a small class icon (spear, pike, sword, bow, sling, javelin, horse, elephant) in the unit badge.
- Shields face the camera's side as often as the pose allows, because shields carry the faction.
- Enemy generals carry a banner and a distinct helmet crest you can spot from full zoom out.
- The hex grid is a soft decal on the ground, not lines floating over it, and it fades out in close-ups.
- Effects (dust, blood, sparks) are restrained and period-plausible. No glowing magic. Fire, smoke, dust, spray and the occasional flash of a critical blow.

## Technical rules for assets

- **Formats:** glTF (.glb) preferred, FBX fine. Nothing that only ships as Unreal .uasset.
- **Materials:** metallic-roughness PBR. Roughness mostly high (sun-dried cloth, matt bronze, dusty leather). No glossy plastic.
- **Skeleton:** one humanoid skeleton for every soldier, retargeted through Godot's humanoid profile, so every animation plays on every army.
- **Triangle budgets** (to hold 60 fps at 1080p on Intel integrated graphics, medium settings):

| Asset | LOD0 | LOD1 | LOD2 |
|---|---|---|---|
| Rank-and-file soldier | 8,000 | 3,000 | 1,000 |
| Horse | 10,000 | 4,000 | 1,500 |
| Elephant with crew | 15,000 | 6,000 | 2,000 |
| Hero or general (close-ups) | 30,000 | 10,000 | 3,000 |
| Tree | 8,000 | 2,500 | imposter |

- **Textures:** troops share 1k or 2k atlases per army. Heroes get 2k. Ground uses tiling 2k photoscanned materials blended per terrain type.
- **Web build:** the web export uses Godot's Compatibility renderer with smaller textures and the lowest LODs. The Steam build is the real one.
- **Licences:** only assets that allow a paid game made in Godot, including its web build. Nothing is bought; see `docs/free-assets.md`.

## How we judge an asset before using it

1. Does it look real at shoulder height in a close-up?
2. Does it sit next to the other armies without looking like a different game? Check the colour of the metal, the cloth texture scale and the roughness.
3. Is it right for the period and the people?
4. Does it fit the triangle and texture budget, or can we make LODs that do?
5. Is the licence clear for a paid Godot game?

If any answer is no, it doesn't go in.

## Reference

Period art and places:
- Alexander Mosaic, Pompeii: https://en.wikipedia.org/wiki/Alexander_Mosaic (the colour grade and the chaos of a cavalry fight)
- Alexander Sarcophagus, Istanbul: https://en.wikipedia.org/wiki/Alexander_Sarcophagus (painted Macedonian kit: purple, crimson, saffron)
- Vergina, the royal tombs of Macedon: https://en.wikipedia.org/wiki/Vergina
- Kerkouane, a Punic town: https://en.wikipedia.org/wiki/Kerkouane (whitewashed Punic houses)
- Motya and its lagoon: https://en.wikipedia.org/wiki/Motya
- Lilybaeum: https://en.wikipedia.org/wiki/Lilybaeum
- Segesta and Selinunte, Doric temples in Sicily: https://en.wikipedia.org/wiki/Segesta and https://en.wikipedia.org/wiki/Selinunte
- Erice (Eryx): https://en.wikipedia.org/wiki/Erice
- Olympias, the reconstructed trireme: https://en.wikipedia.org/wiki/Olympias_(trireme)

Games (for the camera and the feel, not to copy):
- Total War: Rome II and Pharaoh battles: scale, weather, a battlefield that looks lived in.
- Expeditions: Rome: realistic turn-based tactics in the ancient world at roughly our camera height.
- Fire Emblem: Three Houses and Engage: how a close-up combat scene cuts, holds and lands a critical.
