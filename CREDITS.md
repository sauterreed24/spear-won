# Credits and third-party licences

The game code, story, dialogue, Library text and the rendered score are original to this project. All rights reserved.

## Code and fonts

| What | Licence | Notes |
|---|---|---|
| three.js r128 | MIT | Loaded from cdnjs. Keep the MIT notice in any shipped build. |
| Marcellus SC (font) | SIL Open Font License 1.1 | Loaded from Google Fonts. |
| Alegreya Sans (font) | SIL Open Font License 1.1 | Loaded from Google Fonts. |

## Spear-Won, as told by Menon (`tale/`)

All figures, borders and lettering are drawn in code. Music, voices and most effects are synthesized in the browser. The seven clash, shield and body sounds in `tale/snd/` are copies of the ones in `sfx/`. Fonts are Marcellus SC and Alegreya Sans, cut down to the letters used (OFL texts in `tale/fonts/`).

## Samples used to render `music/` and `sfx/`

| Library | Licence | Used for |
|---|---|---|
| Versilian Studios Chamber Orchestra 2, Community Edition (VSCO-2 CE) | CC0 1.0 | Strings, woodwinds, most percussion |
| Sonatina Symphonic Orchestra (SSO) | Creative Commons Sampling Plus 1.0 | Basses, choir, horns, trombones, timpani, cymbal; the `glint` (finger cymbal) and `collapse` (tam-tam) effects |

Sampling Plus 1.0 requires attribution and is a retired licence that Creative Commons no longer recommends. Until the SSO parts are re-rendered, any build must credit: "Sonatina Symphonic Orchestra by Mattias Westlund, licensed under Creative Commons Sampling Plus 1.0."

**Before a paid release (Steam or similar), re-render every SSO part from CC0 samples** so the whole soundtrack is CC0 plus original work. The render scripts are in `audio-src/` (`orch.py` and `sfx.py` pick the sample paths).
