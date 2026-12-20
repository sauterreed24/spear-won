# R2 captures: the rules core with stand-in figures

Taken from the Godot build with software rendering (the Compatibility renderer, same as the web build), 1600x900, and from the web build in a phone-sized browser (390x844).

- `title.png`: the title over a live view of the Beach.
- `battle.png`: turn 1. Menon's five companies by the camp on the beach, Bostar's garrison round the fort.
- `select.png`: a company selected, with where it can march.
- `forecast.png`: the strike forecast. Agrianians against Libyan spearmen: damage range, what's left, no counter-blow at range.
- `threats.png`: every hex an enemy can reach and strike next turn.
- `dialogue.png`: the opening conversation.
- `phone-title.png`, `phone-battle.png`: the web build on a phone. The field runs up the screen and the camera starts on Menon's army.

**Before:** the web build (three.js), still at spear-won.vercel.app.
**After:** the same Chapter I rules, ported and tested, playing in Godot with a 3D field, terrain shaped from the hex heights, a sea, trees, the fort and the camp, companies as small figures in formation, and the full HUD. The figures, ground and light are stand-ins; R3 replaces them with real models and materials.
