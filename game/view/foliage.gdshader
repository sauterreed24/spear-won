shader_type spatial;
// Leaf cards for trees, bushes and undergrowth, cut from one painted sheet. Every crown is a few billows:
// a dark solid core (vertex green) with cards laid over it whose normals run out of the billow, so the sun
// models the whole crown as soft rounded masses rather than a cloud of flat cards. Light glows through the
// leaves from behind, the inside and underside darken, and the crown sways a little. Thinned out by a
// screen-door dither where it would hide the fight (see_through.gdshaderinc).
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled;

#include "res://view/see_through.gdshaderinc"

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 sun_tint : source_color = vec3(1.0);   // young leaves on the outside of the crown
uniform float cutoff = 0.45;
uniform float sway = 1.0;
uniform float wet = 0.0;

varying vec3 tcol;
varying vec3 wpos;
varying float hide;    // how much it stands in front of somebody (men_behind); worked out per corner, the cards are small

void vertex() {
	bool down = felled(MODEL_MATRIX);
	if (!down) VERTEX *= tree_size(MODEL_MATRIX[3].xz);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.23;
	float h = max(VERTEX.y, 0.0);
	float w = sin(TIME * 1.1 + ph) * 0.6 + sin(TIME * 2.3 + wp.x * 0.8 + wp.z * 0.6) * 0.4;
	VERTEX.x += w * 0.022 * h * sway;
	VERTEX.z += w * 0.016 * h * sway;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hide = down ? -1.0 : 0.0;
	if (!down && PROJECTION_MATRIX[3][3] < 0.5) {
		float g = MODEL_MATRIX[3].y;
		hide = men_behind(wpos, CAMERA_POSITION_WORLD, g) * SEE_LEAVES;
	}
	float r = fract(sin(ph * 12.9898) * 43758.5453);
	float r2 = fract(r * 17.3);
	tcol = tint * (0.8 + 0.42 * r) * mix(vec3(1.1, 1.0, 0.82), vec3(0.88, 1.0, 1.06), r2);
	tcol *= mix(vec3(0.82, 0.86, 0.9), sun_tint, smoothstep(0.45, 1.0, COLOR.r));
	tcol *= 1.0 - wet * 0.35;
}

void fragment() {
	vec4 a = texture(leaves, UV);
	if (COLOR.g < 0.5) {
		// smaller mips average the leaves away: win their cover back, so far crowns stay full and calm
		vec2 dx = dFdx(UV) * 1024.0;
		vec2 dy = dFdy(UV) * 1024.0;
		float mip = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy)) + 1e-6));
		if (a.a * (1.0 - mip * 0.02) < cutoff) discard;
	}
	if (hide > -0.5 && (see_through_cut(wpos, CAMERA_POSITION_WORLD, FRAGCOORD.xy, PROJECTION_MATRIX) || thinned(hide, FRAGCOORD.xy))) discard;
	ALBEDO = a.rgb * tcol * (COLOR.g < 0.5 ? 1.0 : 0.6);
	// both faces of a card belong to the same lit billow
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(NORMAL);
	ROUGHNESS = 0.95;
	AO = clamp(COLOR.r, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.55;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float wrap = clamp((nl + 0.25) / 1.25, 0.0, 1.0);
	// crowns are full of holes: their own shadow never goes quite black
	float att = mix(0.12, 1.0, ATTENUATION);
	if (!LIGHT_IS_DIRECTIONAL) att = ATTENUATION;
	float through = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 5.0) * 0.55;
	DIFFUSE_LIGHT += att * LIGHT_COLOR / PI * (wrap + through * vec3(1.0, 1.05, 0.55));
}
