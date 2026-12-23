shader_type spatial;
render_mode cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;

// the head of the standard and its ribbons, seen faintly through the walls in front of them (StandardNode.see_through)
#define OVER
#include "res://view/standard.gdshaderinc"
