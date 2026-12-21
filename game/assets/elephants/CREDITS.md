# Elephants: sources and licences

No outside assets. Both elephants (the African forest kind for Carthage, the Indian kind for Macedon)
are modelled, rigged and animated for Spear-Won by `tools/art/elephants.py` (Blender run as a Python
module): the body from a distance field laid on an elephant's landmarks, weighted with Blender's bone
heat, the ears, tusks, saddle cloth and tower built as separate parts, and every clip (idle, walk,
charge, attack, rear, hit, die) made by procedure with leg IK on planted feet. It reuses helpers from
`tools/art/horses.py`.

Rebuild with:

    python tools/art/elephants.py game/assets/elephants          # both kinds
    python tools/art/elephants.py game/assets/elephants --only=african
