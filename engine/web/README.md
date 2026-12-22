# The engine in the browser

`template.zip` is Godot 4.7.1 built for the web with `spear-won.patch` applied and the modules the game never uses left out. `build.sh` makes it again from source. The Windows build runs on stock Godot.

What the patch changes, all of it in the Compatibility renderer:

- A material's shader is compiled only in the forms it is drawn with. Stock Godot compiles four forms of every one up front.
- Scene shaders compile in the background (`KHR_parallel_shader_compile`). Until one is ready the thing it draws is left out of the picture, and the game doesn't stand still. `RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW` says how many are still under way, which is what the loading card waits for.
- `RenderingServer.texture_set_path(texture, "@paint_of:<rid>")` copies a viewport's picture into a texture on the graphics card. The painted ground uses it, where fetching the picture back would freeze the game.

Godot is under the MIT licence; its notice is in the engine and on the game's credits page.
