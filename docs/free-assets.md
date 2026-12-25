# Free assets: how the game gets its art for nothing

Reed's rule, 20 December 2026: no purchases. The game is built with free tools and free assets only, beyond his Claude subscription. This page replaces `docs/shopping-list.md` and the buying checklist, which are kept only as a record of what was considered.

Every source here allows use in a paid game made in Godot, including its web build. CC0 means public domain: no credit required, though we credit them anyway.

## The tool: Blender, run in the cloud

Blender is free (GPL; what you make with it belongs to you). It installs on the cloud machine from PyPI as the `bpy` module (version 5.3.1 tested) and runs headless from scripts. That makes it the art studio: bodies, armour, weapons, horses, ships and buildings are modelled, rigged, textured and animated there, exported as `.glb`, and loaded by Godot. Every model is built by a script kept in `tools/art/`, so any asset can be rebuilt or restyled by changing the script and running it again.

## Sources

| Need | Source | Licence | Reachable from the cloud |
|---|---|---|---|
| Human bodies: men of any build and age, with rig and skin textures | [MakeHuman / MPFB2](https://github.com/makehumancommunity/mpfb2) base mesh, shape targets, rigs, skins | CC0 (assets); the add-on code is GPL but its output isn't covered | Yes (GitHub) |
| Ground, rock, sand, cloth, metal, wood, plaster materials | [Poly Haven](https://polyhaven.com/license) textures | CC0 | Yes |
| Skies and lighting | Poly Haven HDRIs | CC0 | Yes |
| Rocks, logs, some plants and props | Poly Haven models | CC0 | Yes |
| More materials (bronze, linen, leather, terracotta) | [ambientCG](https://ambientcg.com) | CC0 | Yes |
| Animations: walk, run, attack, hit, die, idle | [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html), parts 1 and 2, free Standard tier only (the Pro tier is paid and not used) | CC0 | Site yes; the files download through itch.io, which still needs allowing when R3 reaches animation |
| Animals as a starting point (horse) | [Quaternius Ultimate Animated Animals](https://quaternius.com/packs/ultimateanimatedanimals.html) | CC0 | Same as above |
| Interface icons | [game-icons.net](https://game-icons.net), 126 of them in `game/data/icons.json` | CC BY 3.0. Free for paid games, but the artists have to be credited (title screen, Credits) | Yes (npm) |
| Fonts | Marcellus SC, Alegreya Sans | SIL Open Font License | Already in the game |
| Music and sound | The web build's own music and sound, and effects made from those and from nothing by the scripts in `tools/audio` | Already cleared for the web build, or ours | Already in the repo |

Optional, still free, but needs Reed's own account and a shared folder: Megascans on Fab (free since November 2026, Fab Standard licence). Not needed to start.

## What gets made by hand in Blender

- **Soldiers.** MakeHuman bodies, varied in build and face, wearing armour modelled to period references: linothorax, bronze muscle cuirass, Boeotian and Phrygian helmets, aspis and pelte shields, sarissa, xiphos, kopis, javelins. Carthaginian and Sicilian kit the same way. One rig, so every animation works on everyone.
- **Horses and elephants.** Modelled and rigged in Blender, starting from the Quaternius horse where it helps, and reshaped toward the art direction's true proportions.
- **Ships, walls, temples, houses, camps.** Greek architecture is regular geometry; scripts build it well, and Poly Haven materials make it read as stone and plaster.
- **Olives, date palms, scrub.** Built with Blender's free geometry tools and leaf textures.

## The honest trade

The paid packs had years of an artist's work in them. Making our own costs time instead of money, and the first soldiers will look plainer than a bought hoplite. Where that shows most is in close-up combat scenes, so those get framed for distance and motion first, and close-up detail improves milestone by milestone. At the battle camera's height, well-lit hand-made figures with good materials hold up.

## Later costs Reed should know about now

Releasing on Steam needs Valve's one-time $100 Steam Direct fee per game. That is Reed's call when we reach R6; nothing before then needs money.
