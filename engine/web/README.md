# The engine in the browser

`template.zip` is Godot 4.7.1 built for the web with `spear-won.patch` applied and the modules the game never uses left out. `build.sh` makes it again from source. The Windows build runs on stock Godot.

It is built without Godot's deprecated calls (`deprecated=no`). A script that uses one works everywhere else and doesn't load in the browser, and everything that depends on it goes with it. `game/tests/test_smooth.gd` looks for the ones we know, and `tools/godot/webcheck.js` finds the rest.

What the patch changes, all of it in the Compatibility renderer:

- A material's shader is compiled only in the forms it is drawn with. Stock Godot compiles four forms of every one up front.
- Scene shaders compile in the background (`KHR_parallel_shader_compile`). Until one is ready the thing it draws is left out of the picture, and the game doesn't stand still. `RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW` says how many are still under way, which is what the loading card waits for.
- `RenderingServer.texture_set_path(texture, "@paint_of:<rid>")` copies a viewport's picture into a texture on the graphics card. The painted ground uses it, where fetching the picture back would freeze the game. The viewport must have a transparent background, which makes it eight bits a colour like the copy.
- The buffer that water looks through is checked when it is made, not in every picture. The check made the browser wait for all the drawing so far.
- The game draws straight to the page. Stock Godot draws to a second full-size buffer and copies it over.

One more change is made to the exported `index.js` by `tools/godot/webpack.py`: a sound with a place on the field waits until the engine knows how loud it is, where stock Godot starts it silent and turns it up a picture later.

Godot is under the MIT licence, which the game's credits page names.
