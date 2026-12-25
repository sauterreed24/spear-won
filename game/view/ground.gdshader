shader_type spatial;
// The battlefield ground as it is drawn in play. Laying seven photographed layers together at every point of the
// screen on every frame was most of what a small graphics card had to do, and the answer never changed. So
// Field paints the whole field once as the battle opens (terrain_bake.gdshader), about three centimetres to a
// texel, and this reads the picture back: two reads instead of up to thirty. What moves is still worked out
// here: the wet line on the sand, rain, firelight, and the hex grid with its orders.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://view/hexgrid.gdshaderinc"

uniform sampler2D baked_col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baked_nrm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 baked_rect = vec4(0.0, 0.0, 0.01, 0.01);   // x0, z0, 1/width, 1/height
uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray ground_normal : filter_linear_mipmap, repeat_enable;
uniform vec4 field_rect = vec4(0.0, 0.0, 90.0, 45.0);
uniform float water_y = 0.25;
uniform float wet_all = 0.0;
uniform sampler2D fire_map : filter_linear, repeat_disable;   // how much firelight reaches each spot
uniform vec4 fire_col = vec4(1.0, 0.55, 0.22, 0.0);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 N = normalize(wnrm);
	float px = sqrt(max(dot(dFdx(wpos.xz), dFdx(wpos.xz)), dot(dFdy(wpos.xz), dFdy(wpos.xz))) + 1e-8) * 0.8;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	vec2 uv = (wpos.xz - baked_rect.xy) * baked_rect.zw;
	vec3 col = texture(baked_col, uv).rgb;
	vec3 nr = texture(baked_nrm, uv).xyz;
	vec2 nxy = nr.xy * 2.0 - 1.0;
	float rough = nr.z;
	// close up the picture runs out of detail: grit and pebbles from the photographs themselves take over
	float close = 1.0 - smoothstep(20.0, 40.0, dist);
	if (close > 0.0) {
		vec2 duv = wpos.xz * 0.37;
		vec2 gx = dFdx(wpos.xz) * 0.37, gy = dFdy(wpos.xz) * 0.37;
		vec3 g = textureGrad(ground_albedo, vec3(duv, 5.0), gx, gy).rgb;
		vec2 dn = textureGrad(ground_normal, vec3(duv, 5.0), gx, gy).xy * 2.0 - 1.0;
		float lum = dot(g, vec3(0.3, 0.59, 0.11)) / 0.21;
		col *= mix(1.0, clamp(lum, 0.45, 1.7), close * 0.6);
		nxy += dn * close * 0.7;
	}

	// wet sand at the waterline, with a slow swash
	float swash = sin(TIME * 0.55 + wpos.x * 0.07 + sin(wpos.x * 0.21 + wpos.z * 0.17) * 1.6) * 0.07;
	float wet = 1.0 - smoothstep(-0.02, 0.2, wpos.y - water_y + swash);
	col *= mix(vec3(1.0), vec3(0.46, 0.485, 0.51), wet);
	rough = mix(rough, 0.24, wet);
	col *= mix(1.0, 0.6, wet_all);
	rough = mix(rough, 0.46, wet_all * 0.7);

	vec3 T = normalize(vec3(1.0, 0.0, 0.0) - N * N.x);
	vec3 B = cross(N, T);
	nxy *= 1.25;
	vec3 n = normalize(T * nxy.x + B * nxy.y + N * max(sqrt(max(1.0 - dot(nxy, nxy), 0.0)), 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.08) * 0.8;
	vec2 e2 = min(wpos.xz - field_rect.xy, field_rect.zw - wpos.xz);
	vec4 ov = vec4(0.0);
	if (min(e2.x, e2.y) > -0.5) {
		ov = hex_overlay(wpos.xz, smoothstep(12.0, 22.0, dist), px, TIME);
		ov.a *= smoothstep(-0.1, 0.02, wpos.y - water_y) * on_floor(wpos);
	}
	ALBEDO = mix(col, ov.rgb * 0.25, ov.a);
	EMISSION = ov.rgb * ov.a * mark_gain;
	if (fire_col.a > 0.0) {
		float f = texture(fire_map, uv).r * 2.0 * (0.85 + 0.1 * sin(TIME * 9.0 + wpos.x * 0.3) + 0.05 * sin(TIME * 13.0 + wpos.z * 0.4));
		EMISSION += col * fire_col.rgb * f * fire_col.a;
	}
	float fs = smoothstep(25.0, 90.0, dist);
	ROUGHNESS = mix(clamp(rough, 0.25, 1.0), 1.0, fs);
	SPECULAR = mix(0.35, 0.04, fs);
}
