# R16: no waiting, no freezing

- `menu.jpg`: the menu, over a painting of the landing.
- `loading-card.jpg`: what stands in front of a battle while it is made ready.
- `beach-in-the-browser.jpg`: the first battle in Chrome.
- `new-engine-above-stock-below.jpg`: the same scene on our engine build and on stock Godot. They're meant to look the same.

Measured in Chrome on a cloud machine with no graphics chip, on a 50 Mbit line. None of it has been measured on a laptop with a real chip.

| | Before | After |
|---|---|---|
| Menu on the screen, first visit | 40 s, 85 MB fetched | 5.4 s, 12 MB fetched |
| Menu on the screen, coming back | 20 s | 1.6 s |
| Shaders compiled during a fight | 21 | 0 |
| Longest picture: first close zoom | 921 ms | 8 ms |
| Longest picture: first blow | 616 ms | 26 ms |
| Longest picture: enemy turn | 245 ms | 22 ms |

The longest pictures count the game's own work and its calls to the graphics driver, at 400 by 240.
