# Spear-Won: the asset shopping list

**Retired 20 December 2026.** Reed decided the game is made without buying anything. The plan now is `docs/free-assets.md`. This list is kept as a record of what was considered.

For Reed to approve. **Nothing has been bought.** Researched 20 December 2026; prices move and Fab and Unity sales are frequent, so check each listing on the day you buy. Everything here fits `docs/art-direction.md` (painted realism) unless it says "placeholder".

## The short version

- **Nobody sells realistic soldiers for all six armies in one style.** Greek hoplites and Roman legionaries exist. Carthaginians, Iberians, Numidians, Balearic slingers and proper Macedonians don't, anywhere. So the soldiers have to be one realistic base body plus armour and weapons made to match, part bought and part commissioned.
- Horses, elephants, ground, rock, trees, Greek buildings, ships and most animations can be bought cheaply.
- **Cheap path: about $360** for a consistent, playable look (soldiers stay semi-placeholder). **Best path: about $975** for the bought assets, **plus $15k to $35k of commissions** for the missing armies, the heroes and the portraits.

**My recommendation for your first yes (about $945):** every pick in the best column except the medieval siege pack: Character Creator 5 with the two armour bundles as the soldier base, the realistic horses, elephant, city pack, trireme, motion-capture animations and trees. That's enough to build the Beach (R3) to release quality except for the Carthaginian kit, which is the first thing worth commissioning.

## Licences: what is safe for a paid game made in Godot

| Source | Verdict |
|---|---|
| Fab, Standard License | Yes, any engine. Skip listings that only ship Unreal files. Megascans went free on Fab on 5 Nov 2026. |
| Unity Asset Store | Yes for most assets, per Unity's own support article. Not for anything under the "Unity Companion License". Needs the free Unity Editor to unpack. |
| CGTrader Royalty Free, Sketchfab Standard | Yes. Not their "Editorial" licences. |
| Mixamo | Yes, free. |
| Poly Haven, ambientCG, MakeHuman/MPFB2 | Yes, CC0. |
| itch.io (Kevin Iglesias) | Yes, he ships Godot-ready files under a commercial licence. |
| Reallusion (Character Creator) | Yes, but its character parts need the "Extended" licence for a mass-market game, and players may not build their own soldiers from them. |
| **TurboSquid** | **Avoid.** Its licence allows browser builds only from Unity, Unreal or Lumberyard, so its models can't go into our web build. |
| Synty (POLYGON) | Allowed, but it's stylized low-poly and doesn't fit the look. Fallback only. |

Sources: [Fab licences](https://dev.epicgames.com/documentation/en-us/fab/licenses-and-pricing-in-fab), [Unity: other engines](https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines), [CGTrader licences](https://help.cgtrader.com/hc/en-us/articles/360015193418-What-is-the-difference-between-Royalty-Free-and-Editorial-licenses), [Sketchfab licences](https://sketchfab.com/licenses), [Reallusion content licence](https://www.reallusion.com/license/content.html), [TurboSquid licence](https://www.turbosquid.com/licensing), [Mixamo FAQ](https://helpx.adobe.com/ca/creative-cloud/faq/mixamo-faq.html), [Poly Haven](https://polyhaven.com/license), [Megascans free on Fab](https://digitalproduction.com/2026/11/13/quixel-megascans-free-again/).

## The list

| Need | Cheap option | Best option |
|---|---|---|
| **Soldiers** | **$105.** Codewart modular Greek, Roman and Gallic packs ($35 each, Unity Asset Store, FBX, one shared skeleton). Stylized low-poly, so **placeholder only**. Free alternative: MPFB2 realistic base bodies (CC0), with armour still to make. [Greek](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/lowpoly-greek-warfare-modular-428078), [Roman](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/lowpoly-roman-legions-modular-428052), [Gallic](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/lowpoly-gallic-warfare-modular-430178), [MPFB2](https://github.com/makehumancommunity/mpfb2) | **About $404** plus Extended licences. Character Creator 5 ($299, exports FBX, builds LODs) + Greek Hoplite Warfare Bundle ($75) + Roman Legionary Full Bundle ($30 on sale, $50 list). One realistic body and skeleton for every army. Macedonian, Punic, Iberian, Numidian and Gallic kit still to commission. [CC5](https://www.reallusion.com/character-creator/), [Hoplite bundle](https://reallusion.com/contentstore/pack/greek-hoplite-warfare-bundle), [Roman bundle](https://www.reallusion.com/ContentStore/Pack/roman-legionary-full-bundle) |
| **Horses** | **$75** ($37 in sales). Malbers Horse AnimSet Pro: horse with LODs, gallop, rear, death, and 132 rider animations. Unity Asset Store or Fab. [Unity](https://assetstore.unity.com/packages/3d/characters/animals/horse-animset-pro-riding-system-79902) | **$135.** 3DBear Horse Herd ($60 on Fab, realistic, Blender and FBX, 24k triangles so we make LODs) plus the Malbers rider clips. [3DBear](https://www.fab.com/listings/6b3bb5d4-5057-4e77-bcc9-eaf455171959) |
| **Elephants** | **$10.** Elephant, Armored Animals: 3 LODs, armoured variant. Unity Asset Store. [Link](https://marketplace.unity.com/packages/3d/characters/animals/elephant-armored-animals-64545) | **$30.** African Animal Elephant 2: 21 animations including death. Unity Asset Store. We add the tower and crew. [Link](https://assetstore.unity.com/packages/3d/characters/animals/mammals/african-animal-elephant-2-50210) |
| **Chariot** | **$0.** Kitbash: four of our horses and a chariot body we model. | **About $300 to $800** to commission a period chariot body. Nothing realistic with four horses exists for sale. |
| **Stone-thrower** | **$0.** Free Fab ballista and onager, animated, FBX and GLB; needs textures. [Link](https://www.fab.com/listings/8d2531cb-7d37-4480-90dd-406476463e66) | **$30.** Fealty II 4K siege weapons (Unity), realistic, but medieval: only the ballista is usable. A correct Greek lithobolos needs commissioning (about $300 to $800). [Link](https://marketplace.unity.com/packages/3d/props/weapons/pbr-medieval-siege-weapons-fealty-ii-4k-235277) |
| **Ground, rock, plants** | **$21.** Poly Haven and ambientCG ground and rock (free, CC0), FoliMesh realistic olive trees with LODs ($5, itch.io), date palm with LODs ($16, CGTrader). [Olives](https://folimesh.itch.io/realistic-olive-trees-16-game-ready-3d-models), [Palm](https://cgtrader.com/3d-models/plant/other/date-palm-tree-full-texture-and-particle-set-and-lods-for-games) | **$21.** The same trees plus Megascans (free, photoscanned limestone, cliffs, sand, scrub and grasses). Cypress and stone pine still to find or make. |
| **Buildings** | **$20.** Ancient Greek City Pack: temple, columns, walls, ruins, no houses. Unity. [Link](https://assetstore.unity.com/packages/3d/environments/historic/ancient-greek-city-pack-33-gameready-assets-81800) | **$139.** Mega Roman-Greek City Pack: temples, towers, houses, 2k PBR. Unity. We reskin pieces for Punic towns (whitewash, cornices, Tanit signs). [Link](https://assetstore.unity.com/packages/3d/environments/historic/mega-roman-greek-city-pack-125443) |
| **Ships** | **$39.** Low-poly Greek trireme, PBR, 9k triangles. CGTrader. [Link](https://cgtrader.com/3d-model/low-poly-greek-trireme) | **$64.** Greek trireme based on the Olympias reconstruction. Fab or Sketchfab. [Link](https://www.fab.com/listings/3be9ecf3-246c-4efc-8b8a-7eca13527d47) |
| **Animations** | **$89.** Mixamo (free) plus Kevin Iglesias melee, archer, throwing and soldier packs on itch.io (Godot-ready FBX). Hand-keyed, fine at the tactics camera. [Melee](https://kevdev.itch.io/human-melee-animations), [Archer](https://kevdev.itch.io/human-archer-animations), [Throwing](https://kevdev.itch.io/human-throwing-animations), [Soldier](https://kevdev.itch.io/human-soldier-animations) | **$151.** Kubold Spear and Halberd motion capture ($50) and Sword and Shield Pro ($65), plus Kevin's archer and throwing packs ($36). Motion capture holds up in close-ups. [Spear](https://assetstore.unity.com/packages/3d/animations/spear-and-halberd-animset-168429), [Kubold](https://www.fab.com/sellers/Kubold) |
| **Total** | **About $360** | **About $975** |

## What's worth commissioning

No one sells these, and they're what makes Spear-Won look like itself. Rough market rates from published 2026 rate guides; real quotes come when you say go.

| Commission | Rough cost | Why |
|---|---|---|
| Armour and weapon kits on the shared body: Macedonian, Punic and Libyan, Iberian, Numidian, Gallic | $500 to $1,500 per army, about $2,500 to $7,500 | The armies we fight most have nothing for sale. |
| Menon and Alexander as hero models, built on the same base | $2,500 to $6,000 each on Character Creator, $4,000 to $12,000 each from scratch | They're in every close-up and cutscene. |
| Painted dialogue portraits for about 12 characters | $250 to $600 each with commercial rights, about $3,000 to $7,200 | The web build's portraits are drawn in code. |
| Elephant tower, chariot body, Greek stone-thrower | About $1,000 to $2,500 together | Nothing period-correct is for sale. |
| Custom motion capture: sling, sarissa pike drill | About $150 per clip, about $1,500 for ten | No sling or pike-phalanx animations exist. |

## Risks

1. The realistic horses (24k triangles) and the Character Creator body (about 20k) are heavy. They need cutting down and LODs to hold 60 fps on your laptop. I'll do that.
2. Unity Asset Store packs need the free Unity Editor to unpack, and their materials must be rebuilt in Godot. Fine in the cloud, just time.
3. Prices on the Fab listings marked best are from search results; a few listings could not be opened directly. Check each page before buying.

## What I need from you

A yes or no on the recommended first purchase (about $945, or about $360 for the cheap column), and whether to get real quotes for the Carthaginian armour kit, the first commission the Beach needs.
