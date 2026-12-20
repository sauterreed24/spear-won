# R3a captures: smooth and real

Software rendering (the Compatibility renderer, the same one the web build uses), 1600x900, Medium quality. Software rendering is slow, so the frame times measured here are not what a real graphics card does; draw calls and triangles are the numbers that carry over.

## Before and after

**Before (R2, `docs/captures/r2/`):** every soldier was eight coloured shapes, about 800 draw calls a frame; men slid across the ground without moving their legs; flat-coloured ground, a plain blue sea, code-built trees; no sound at all.

**After:**
- Real soldiers: rigged, textured men in bronze and linen, in the colours of their army, drawn as crowds on the graphics card. 16 men to an infantry company, 6 riders to a cavalry company. They march, run, thrust, throw, block, flinch and fall with motion-captured animation, and the dead stay on the field.
- Cavalry: a horse modelled, rigged and animated by script (walk, trot, gallop, rear, fall), six coats, riders seated in the saddle who rise and fall with the gait. Numidians ride bareback and throw from the saddle.
- The battlefield: photographed sand, grass, earth and rock blended across hexes; a sea with depth, foam and surf; olive groves, scrub and rocks; a real dawn sky.
- Hand-to-hand fights are shown close: the camera drops low beside the clash, trees in the way thin out, sparks and dust fly, and it pulls back when the blows are done.
- Sound: the web build's score as seamless loops (your orders, the enemy's turn, victory, defeat), clashes, shields, bows and javelins placed where they happen, marching feet, wind and surf.
- Graphics settings Low, Medium and High on the title screen; F3 shows the frame rate.

## Measured (battle view, Medium)

| | Draw calls | Triangles | Picking the hex under the mouse |
|---|---|---|---|
| R2 | 804 | 502k | 0.6 ms |
| R3a | 151 | 512k (about 300 real men plus the whole environment) | 0.03 ms |

## Files

- `battle.png`, `select.png`, `forecast.png`, `threats.png`, `dialogue.png`: the usual Beach shots with real soldiers.
- `clash-close.png`: the melee close-up, low from the side, trees thinned out in front.
- `cavalry.png`, `cavalry_gallop.png`, `cavalry_throw.png`: Numidian riders in battle, at rest, galloping and throwing.
- `riders-idle.png`, `riders-rear.png`, `riders-lineup-strike.png`: Companions, Greek horse, scouts and Numidians up close.
- `env-*.png` and `README-env.md`: the environment work (shot before the soldiers were merged in).
- `horse-*.png` and `horse-notes.md`: the horse in Blender renders and in the engine.
