# R4 captures: the field teaches, Hurry, deeds

Taken with `godot --path game --rendering-driver opengl3 --resolution 1600x900 -- --capture docs/captures/r4 teach` under software rendering (Mesa llvmpipe, Compatibility renderer), on the Beach with seed 7. `title-720.png` is the `title` capture at `--resolution 1280x720`.

- `prompt-marching.png`: the first company selected on turn 1. A small panel under the top bar explains marching in terms of what is on screen (blue hexes, red hexes, Undo march, Strike). It stays until Got it or the end of the turn and never blocks the field.
- `prompt-special.png`: Got it brings up the next prompt that was waiting, here special orders, which hypaspists have.
- `prompt-forecast.png`: the first forecast opened. The prompt on the left reads the panel on the right. This strike is from the flank, so the Flanks prompt waits behind it.
- `hurry.png`: the enemy's turn (standing orders first). End turn has become Hurry.
- `hurrying.png`: Hurry pressed. The rest of this enemy turn, and every later one in the battle, plays three times faster with no close-ups until it is pressed again.
- `pause.png`: the pause menu with the new Field manual entry.
- `field-manual.png`: every prompt on one page, battle first (War first in a war), with a button to see them all again on the field.
- `victory-deeds.png`: the Beach won by its target turn with every company home. The end screen lists the three deeds just done and suggests the next one.
- `title.png` and `title-720.png`: the title with Deeds beside the Library. Graphics and sound share a row, so the whole menu fits a 720-pixel window with both Continue buttons showing.
- `deeds.png`: the Deeds page from the title. 22 deeds, the story's and the war's, done ones lit in gold.

Before: a new player met the Beach with no teaching at all, sat through every enemy turn at full length, and had nothing to aim for across games. After: each rule is explained once on the field when it first matters, the enemy's turn can be hurried, and deeds carry over from one game to the next.

## Lighting fix for soldiers and horses

- `lighting-lineup.png`: dead and standing men and horses under a high sun, before (top) and after (bottom). The crowd meshes mix their windings, and the engine flipped the normal of every face it saw from behind, so most of each man and horse was lit from the wrong side.
- `lighting-before-after.png`: the opening of Eryx at noon, before (left) and after (right). Companies that read as black blobs now show their cloth, skin and bronze.
- `fallen.png`: a company of Numidian riders cut down where they stood (the `fallen` capture). Horses lie in their own coats, bay, chestnut and black, and riders lie beside them.
- `eryxA-t3-lit.png`: turn 3 of a bot game of Eryx A with the fix. The dead on the slope read as bodies, not as black shadows.

Before: every army looked dark and muddy, and the dead turned into flat black silhouettes that looked like a rendering fault. After: the sun lights men and horses from the side it shines on.
