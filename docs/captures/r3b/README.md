# R3b captures: elephants, chariots and the stone-thrower

Software rendering (the Compatibility renderer, the same one the web build uses), 1600x900, Medium quality, on the Beach field. Shot with `game/tools/beast_battle.tscn` (the real battle view) and `game/tools/beast_lineup.gd` (the clip sheets, on a plain ground).

## Before and after

**Before (R3a):** elephants, chariots and engines were stand-ins built from boxes and cylinders in code: a grey capsule with a tube for a trunk and a box for a tower, a box cart with disc wheels pulled by two capsule horses, a frame with a tilted plank. They slid from hex to hex with a bob and sank into the ground when they lost strength.

**After:**
- Elephants: two kinds, modelled, rigged and animated. Carthage's African forest elephants carry a mahout on the neck and a javelin man on a saddle cloth; Macedon's Indian elephants are bigger, with small ears, a crenellated tower holding a javelin man and a pikeman, and a mahout. Wrinkled, mottled hide with a ringed trunk; ears that flap; tusks. They idle, walk, charge, gore and sweep with the trunk, rear and trumpet (the African ones), flinch, and go down on their side throwing their crew.
- Chariots: a Punic car of wicker and painted panels on spoked, iron-tyred wheels, a curved pole and yoke, two horses from the cavalry's own stable, a driver with the reins and a javelin man with a shield. Wheels turn with the ground covered; the team gallops, rears into the attack and falls with the car when it overturns.
- The stone-thrower: a two-armed torsion engine on a wheeled bed with sinew springs, bronze-capped arms, a slider and claw, a windlass, and a crew of four in felt caps. It stands drawn and loaded; when it shoots the arms snap forward, the frame kicks, the crew wind the slider back and load the next stone. A real stone flies high from the trough and lands in a cloud of earth.

## Files

- `beasts-field.png`: the battle camera over all three kinds.
- `beasts-elephant.png`, `beasts-elephant-african.png`: Indian and African elephants up close.
- `beasts-chariot.png`: a company of chariots.
- `beasts-engine.png`: the stone-thrower and its crew.
- `beasts-elephant-rear.png`: African elephants rearing as they attack.
- `beasts-elephant-attack.png`: Indian elephants lowering their heads to gore while the tower men throw.
- `beasts-chariot-charge.png`: chariots at the gallop.
- `beasts-engine-release.png`, `beasts-stone.png`, `beasts-stone-lands.png`: a shot from release to landing; the dust rolls through the chariot teams as one car goes over.
- `beasts-clips-elephants.png`: African rear, attack, fall; Indian walk, attack, fall.
- `beasts-clips-machines.png`: chariot rolling, attacking, overturned; engine at rest, releasing, winding back.

## Triangles

| | Near | Far |
|---|---|---|
| African elephant | 6,281 | 1,250 |
| Indian elephant (with tower) | 6,803 | 1,424 |
| Chariot (without horses and crew) | 1,598 | 640 |
| Stone-thrower (without crew) | 1,440 | 680 |
| Crewman | 3,300 to 4,000 | 800 to 1,250 |
