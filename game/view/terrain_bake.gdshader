shader_type spatial;
// the ground, seen straight down and unlit, for Field to keep as a picture (see ground.gdshader)
render_mode unshaded, cull_disabled, fog_disabled;
#define BAKE
#include "res://view/terrain.gdshaderinc"
