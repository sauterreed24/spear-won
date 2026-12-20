# Horses (R3a)

Before: the game had no horse. Cavalry stood in as men on foot.

After: one horse, modelled, rigged and animated by `tools/art/horses.py` (Blender run from a script, nothing bought or downloaded). About 1.42 m at the withers, the build of a Thessalian or Persian cavalry horse. Two kits: `horse` (Greek cavalry, saddle cloth in the army colour, bronze-fitted bridle and reins) and `horse_bare` (Numidian, neck rope only), each with a lighter far copy. Six coats chosen per horse by the shader: bay, dark bay, chestnut, grey, black, with random socks and blazes.

Clips at 24 fps, all in place: idle (4 s, ear flicks, tail swish, a paw), walk, trot, gallop, rear (the attack), hit, die (falls on its side and stays down).

- `horse-side.png`, `horse-head.png`, `horse-coats.png`: Cycles stills.
- `horse-walk.png`, `horse-trot.png`, `horse-gallop.png`, `horse-rear.png`, `horse-die.png`, `horse-idle.png`: eight frames of each clip.
- `horse-ingame-*.png`: the crowd renderer in Godot (Compatibility renderer, software GL), from `game/tools/horse_lineup.gd`.
