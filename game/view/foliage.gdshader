shader_type spatial;
// Leaf cards for olive trees and scrub: cut out from a photographed leaf atlas, lit as one soft
// crown (the cards carry normals pointing out of the crown), sunlight glowing through from behind,
// and a slow sway that grows toward the outside of the crown. Thinned out by a screen-door
// dither where it would hide the fight (see_through.gdshaderinc).
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://view/see_through.gdshaderinc"

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cutoff = 0.42;
uniform float sway = 1.0;

varying vec3 tcol;
varying vec3 wpos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.23;
	float h = max(VERTEX.y, 0.0);
	float w = sin(TIME * 1.1 + ph) * 0.6 + sin(TIME * 2.3 + wp.x * 0.8 + wp.z * 0.6) * 0.4;
	VERTEX.x += w * 0.035 * h * sway;
	VERTEX.z += w * 0.025 * h * sway;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tcol = tint * (0.85 + 0.3 * fract(sin(ph * 12.9898) * 43758.5453));
}

void fragment() {
	vec4 a = texture(leaves, UV);
	if (a.a < cutoff) discard;
	if (see_through_cut(wpos, CAMERA_POSITION_WORLD, FRAGCOORD.xy, PROJECTION_MATRIX)) discard;
	ALBEDO = a.rgb * tcol;
	// leaves are waxy but the crown is a cloud of cards: a real highlight here reads as blossom
	ROUGHNESS = 0.9;
	SPECULAR = 0.08;
	BACKLIGHT = a.rgb * tcol * 0.22;
	// the crown's inside is darker
	AO = clamp(COLOR.r, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.35;
}
