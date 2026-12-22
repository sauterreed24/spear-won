# Soldiers: sources and licences

- Body, skin maps and skeleton: Universal Base Characters (Standard) by Quaternius, CC0 1.0. https://quaternius.com/packs/universalbasecharacters.html
- Animation: Universal Animation Library 1 and 2 (Standard) by Quaternius, CC0 1.0. https://quaternius.com/packs/universalanimationlibrary.html
- Armour, clothes, shields and weapons: modelled for Spear-Won by `tools/art/humans.py`, which also bakes the animation table.
- The furthest level of detail (`*_dot.bin`, here and for horses and crews): boiled down from the meshes above by `tools/art/crowd_lod.py`.
- Standards, officers' crests and trumpets: built in the game by `view/crowd/regalia.gd`. Shield devices are painted by `view/crowd/soldier.gdshader`.
- `plate.png` (class and state icons, words in Alegreya Sans, OFL) and `fx.png` (dust, sparks, flame): drawn by `tools/art/plate.py`.

Rebuild everything here with:

    python tools/art/humans.py <quaternius-download-dir> game/assets/units
