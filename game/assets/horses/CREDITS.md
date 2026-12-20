# Horses: sources and licences

No outside assets. The horse is modelled, rigged and animated for Spear-Won by `tools/art/horses.py`
(Blender run as a Python module): the body from a distance field laid out on a horse's landmarks,
weighted with Blender's bone heat, and every clip (idle, walk, trot, gallop, rear, hit, die) made by
procedure with leg IK on planted hooves.

Rebuild everything here with:

    python tools/art/horses.py game/assets/horses

Add `--preview <dir>` to also render Cycles stills and a strip of frames for each clip.
