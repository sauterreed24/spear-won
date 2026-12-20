shader_type spatial;
// The sea: colour by depth (turquoise over the sand, jade, then ultramarine), see-through in the
// shallows, foam where it meets the beach and in lines of surf rolling in, two layers of moving
// waves, sun glitter and the sky reflected at a glancing angle. The depth comes from the field's
// baked ground height (ctrl_b.b, stored as a square root), so it needs no depth or screen texture and runs on the web.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://view/hexgrid.gdshaderinc"

uniform sampler2D ctrl_b : filter_linear, repeat_disable;
uniform vec4 ctrl_rect = vec4(0.0, 0.0, 0.01, 0.01);
uniform float max_depth = 6.0;
uniform sampler2D wave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.30, 0.66, 0.60);
uniform vec3 mid : source_color = vec3(0.07, 0.36, 0.42);
uniform vec3 deep : source_color = vec3(0.02, 0.11, 0.22);
uniform vec3 foam_col : source_color = vec3(0.92, 0.92, 0.88);
uniform float wave_strength = 0.55;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 wave(vec2 uv) {
	return texture(wave_tex, uv).rg * 2.0 - 1.0;
}

void fragment() {
	float t = TIME;
	vec2 cuv = (wpos.xz - ctrl_rect.xy) * ctrl_rect.zw;
	float edge = min(min(cuv.x, 1.0 - cuv.x), min(cuv.y, 1.0 - cuv.y));
	float inside = smoothstep(0.0, 0.1, edge);
	float db = texture(ctrl_b, cuv).b;
	float d = mix(max_depth, db * db * max_depth, inside);
	vec4 mn = texture(macro_noise, wpos.xz * 0.02 + vec2(t * 0.004, 0.0));

	float dist = length(wpos - CAMERA_POSITION_WORLD);
	// waves: a long swell rolling toward the shore and a finer chop across it
	vec2 n1 = wave(wpos.xz * 0.045 + vec2(0.0, t * 0.022));
	vec2 n2 = wave(wpos.xz * 0.13 * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) + vec2(t * 0.03, -t * 0.012));
	float calm = mix(0.45, 1.0, smoothstep(0.0, 1.5, d));
	vec2 nxy = n1 * 0.6 + n2 * 0.5;
	if (dist < 60.0) nxy += wave(wpos.xz * 0.37 + vec2(-t * 0.05, t * 0.04)) * 0.35 * (1.0 - smoothstep(30.0, 60.0, dist));
	nxy *= wave_strength * calm;
	vec3 nw = normalize(vec3(nxy.x, 1.0, -nxy.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	vec3 col = mix(shallow, mid, smoothstep(0.15, 1.6, d));
	col = mix(col, deep, smoothstep(1.8, 5.5, d));
	col *= 0.9 + mn.r * 0.2;
	float a = mix(0.3, 0.94, smoothstep(0.0, 2.2, d));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	a = mix(a, 1.0, fres * 0.8);

	// foam: a ragged band at the waterline and lines of surf that roll in and fade
	float fn = texture(macro_noise, wpos.xz * 0.21 + nxy * 0.08 + vec2(0.0, t * 0.01)).g;
	float fn2 = mn.b;
	float shore = 1.0 - smoothstep(0.0, 0.08 + fn * 0.12, d);
	float phase = d * 3.2 - t * 0.9 + mn.g * 4.0;
	float band = smoothstep(0.86, 0.99, sin(phase) * 0.5 + 0.5) * (1.0 - smoothstep(0.15, 0.7, d)) * smoothstep(0.03, 0.12, d);
	float foam = clamp(shore * 1.1 + band * 0.8, 0.0, 1.0) * smoothstep(0.3, 0.62, fn * 0.6 + fn2 * 0.4 + shore * 0.3);
	foam *= inside;

	vec4 ov = hex_overlay(wpos.xz, smoothstep(12.0, 22.0, dist) * inside);
	vec3 base = mix(col, foam_col, foam);
	ALBEDO = mix(base, ov.rgb, ov.a * 0.7);
	EMISSION = ov.rgb * ov.a * 0.3 * step(0.2, dot(ov.rgb, vec3(1.0)));
	ALPHA = clamp(max(max(a, foam * 0.92), ov.a), 0.0, 1.0);
	ROUGHNESS = mix(0.045, 0.75, foam);
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
