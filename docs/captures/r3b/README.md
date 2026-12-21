# R3b captures: the places

Software rendering (the Compatibility renderer, the same one the web build uses), 1600x900, High quality
unless noted. Made with `game/tools/arch_shot.gd` on test maps built from the chapter maps
(`game/tools/arch_scene.gd`).

- `env-lilybaeum-night.png`: the land wall of Lilybaeum by moonlight, two gatehouses, the citadel behind,
  braziers on the towers, lamplight in the arrow slits.
- `env-gate-broken.png`: the main gate after it breaks: one leaf down in the passage, the other hanging,
  splintered timber in the arch. `env-gate-damaged.png` (Medium) is the same gate at half strength, one leaf split.
- `env-eryx-noon.png`: Eryx at noon. The sanctuary of the Lady stands on a levelled shelf between two
  rocky peaks, the Elymian wall and gatehouse below it.
- `env-halycus-mist.png`: the Halycus at dusk with mist on the river.
- `env-camp.png`: the Macedonian camp on the beach: leather tents, a stockade on the back edges, stacked
  pikes and shields, the hearth and the standard.
- `env-carthage-storm.png`: a stand-in for the walls of Carthage in the storm: rain, wet stone and ground,
  torches and lit windows. `env-carthage-storm-low.png` looks low across the field into the setting sun,
  which now stands in the sky where the light comes from.

**Before (R3a):** forts, camps and houses were boxes and prisms built in code; walls were one block per
hex; there was one dawn light and one midday light; mountains were flat-topped mesas.

**After:** every building is a modelled piece (Blender by script, photo textures from Poly Haven): curtain
walls joined across hexes with towers at the ends and bends, gatehouses whose doors split, sag and fall
as the gate loses strength, Punic and Greek houses, a fort, a camp, small temples, ruins, the Eryx
sanctuary and the citadel of Lilybaeum. Each chapter has its own light (dawn, noon glare, dusk and river
mist, moonlight and fire, storm with rain and lightning). Mountains rise as rocky massifs with a shelf
for the town or temple on top.

## Measured (wall-heavy Carthage test map, battle view, units hidden)

| Quality | Draw calls (whole frame) | Triangles (whole frame, all passes) | Architecture triangles |
|---|---|---|---|
| Low | 83 | 368k | 74k |
| Medium | 122 | 638k | 78k |
| High | 177 | 955k | 78k |

The architecture is 24 meshes on that map (one draw each, plus shadow passes), whatever the number of
houses and wall sections.
