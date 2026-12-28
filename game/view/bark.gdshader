shader_type spatial;
// Olive trunks and branches: the bark textures from the model, matt, with the same see-through
// fade as the leaves so a trunk never stands in front of the fight.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://view/see_through.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.95, 0.82, 0.68);

varying vec3 wpos;
varying float hide;

void vertex() {
	bool down = felled(MODEL_MATRIX);
	if (!down) VERTEX *= tree_size(MODEL_MATRIX[3].xz);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hide = down ? -1.0 : 0.0;
	if (!down && PROJECTION_MATRIX[3][3] < 0.5) {
		float g = MODEL_MATRIX[3].y;
		hide = men_behind(wpos, CAMERA_POSITION_WORLD, g) * SEE_LEAVES;
	}
}

void fragment() {
	if (hide > -0.5 && (see_through_cut(wpos, CAMERA_POSITION_WORLD, FRAGCOORD.xy, PROJECTION_MATRIX) || thinned(hide, FRAGCOORD.xy))) discard;
	vec3 b = texture(albedo_tex, UV).rgb;
	// the photograph is a cold grey: weathered trunks in the sun are warm
	b = mix(vec3(dot(b, vec3(0.3, 0.59, 0.11))), b, 0.4);
	ALBEDO = b * tint;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
