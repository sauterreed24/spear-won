shader_type spatial;
// The sea: colour by depth (turquoise over the sand, jade, then ultramarine), see-through in the
// shallows, foam where it meets the beach and in lines of surf rolling in, two layers of moving
// waves, sun glitter and the sky reflected at a glancing angle. The depth comes from the field's
// baked ground height (ctrl_b.b, stored as a square root), so it needs no depth or screen texture and runs on the web.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

#include "res://view/hexgrid.gdshaderinc"

uniform sampler2D ctrl_b : filter_linear, repeat_disable;
uniform vec4 ctrl_rect = vec4(0.0, 0.0, 0.01, 0.01);
uniform float max_depth = 6.0;
uniform sampler2D wave_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.26, 0.68, 0.62);
uniform vec3 mid : source_color = vec3(0.05, 0.42, 0.48);
uniform vec3 deep : source_color = vec3(0.03, 0.17, 0.32);
uniform vec3 foam_col : source_color = vec3(0.92, 0.92, 0.88);
uniform float wave_strength = 0.55;
uniform bool isle = false;      // War's sea, seen all at once from far out: nothing in it may repeat, and it has no straight edges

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
	vec4 big = vec4(0.5);
	vec2 mp = wpos.xz * 0.02;
	if (isle) {
		// one slow read, turned across the first, pushes the pattern about by more than its own width
		big = texture(macro_noise, mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83)) * wpos.xz * 0.0047 + 0.31);
		mp = mat2(vec2(0.95, -0.31), vec2(0.31, 0.95)) * wpos.xz * 0.013 + (big.rg - 0.5) * 2.6;
	}
	vec4 mn = texture(macro_noise, mp + vec2(t * 0.004, 0.0));
	vec4 mf = texture(macro_noise, wpos.xz * 0.11 - vec2(t * 0.006, t * 0.003));
	float db = texture(ctrl_b, cuv + (mf.rg - 0.5) * 1.4 * ctrl_rect.zw).b;
	float d = mix(max_depth, db * db * max_depth, inside);
	if (isle) {
		// the shelf round the island falls away in its own time, not along the edge of the map
		vec2 q = cuv * 2.0 - 1.0;
		float far = smoothstep(0.4, 0.86, sqrt(dot(q * q, q * q)) + (big.b - 0.45) * 0.4);
		d = mix(d, max_depth, far * smoothstep(0.7, 1.7, d));
	}

	vec2 pgx = dFdx(wpos.xz);
	vec2 pgy = dFdy(wpos.xz);
	float px = sqrt(max(dot(pgx, pgx), dot(pgy, pgy)) + 1e-8) * 0.8;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	// waves: a long swell rolling toward the shore, a chop across it and ripples close by. Far off they
	// flatten into a sheen, broken by lanes of calmer water
	vec2 n1 = wave(wpos.xz * 0.031 + vec2(0.0, t * 0.017));
	vec2 n2 = wave(wpos.xz * 0.093 * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) + vec2(t * 0.026, -t * 0.012));
	vec2 n3 = wave(wpos.xz * 0.31 * mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) + vec2(-t * 0.05, t * 0.04));
	float calm = mix(0.35, 1.0, smoothstep(0.0, 1.5, d));
	vec2 nxy = n1 * 0.7 + n2 * 0.55 + n3 * 0.4 * (1.0 - smoothstep(40.0, 110.0, dist));
	nxy *= wave_strength * calm * mix(1.0, 0.45, smoothstep(60.0, 300.0, dist)) * (0.65 + mn.g * 0.7);
	vec3 nw = normalize(vec3(nxy.x, 1.0, -nxy.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// clear over the sand, jade where the floor drops, then the deep blue; weed darkens the shallows
	vec3 col = mix(shallow, mid, smoothstep(0.1, 1.5, d));
	col = mix(col, deep, smoothstep(1.4, 5.0, d));
	float weed = smoothstep(0.52, 0.66, mf.b * 0.6 + mn.a * 0.4) * smoothstep(0.25, 0.9, d) * (1.0 - smoothstep(2.0, 4.5, d));
	if (isle) weed = smoothstep(0.5, 0.72, mn.a * 0.75 + mf.b * 0.25) * smoothstep(0.3, 1.0, d) * (1.0 - smoothstep(1.8, 4.2, d)) * smoothstep(0.35, 0.6, big.a) * 0.8;
	col = mix(col, vec3(0.012, 0.085, 0.085), weed * 0.6);
	// the sun shines through the top of each wave
	float crest = clamp(n2.x * 0.7 + n1.y * 0.9, 0.0, 1.0);
	col += mid * crest * 0.55 * calm;
	// deep water hides its floor altogether, so Field leaves the floor out there
	float a = mix(mix(0.15, 0.97, smoothstep(0.0, 1.3, d)), 1.0, smoothstep(1.3, 1.9, d));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	a = mix(a, 1.0, fres * 0.8);

	// foam: lace at the waterline, breathing in and out, and two or three lines of surf rolling in
	// all of it lies in shallow water or on the crests far out, so the rest of the sea doesn't pay for it
	float foam = 0.0;
	bool near_shore = d < 1.2 && inside > 0.0;
	bool far_out = crest > 0.45 && d > 2.5 && mn.r > 0.5 && dist < 260.0;
	if (near_shore || far_out) {
		vec2 lp = wpos.xz * 0.47 + nxy * 0.1;
		float lace = textureGrad(macro_noise, lp, pgx * 0.47, pgy * 0.47).r * 0.55 + textureGrad(macro_noise, wpos.xz * 0.23 + vec2(t * 0.01, 0.0), pgx * 0.23, pgy * 0.23).g * 0.6;
		if (near_shore) {
			float breath = 0.10 + 0.05 * sin(t * 0.55 + wpos.x * 0.07 + mn.g * 4.0);
			float shore = 1.0 - smoothstep(breath * 0.3, breath + 0.12, d);
			// on a wide flat shelf the depth alone would turn the whole bay white: keep foam near the actual waterline
			float s0 = textureLod(ctrl_b, cuv, 0.0).b;
			vec2 gs = vec2(textureLod(ctrl_b, cuv + vec2(ctrl_rect.z, 0.0), 0.0).b, textureLod(ctrl_b, cuv + vec2(0.0, ctrl_rect.w), 0.0).b)
				- vec2(textureLod(ctrl_b, cuv - vec2(ctrl_rect.z, 0.0), 0.0).b, textureLod(ctrl_b, cuv - vec2(0.0, ctrl_rect.w), 0.0).b);
			float off_shore = s0 / max(length(gs) * 0.5, 0.004);
			shore *= 1.0 - smoothstep(1.0, 3.2, off_shore);
			float phase = d * 7.0 + t * 0.8 + mn.g * 7.0 + mf.g * 2.0;
			float roll = pow(sin(phase) * 0.5 + 0.5, 7.0) * (1.0 - smoothstep(0.2, 1.15, d)) * smoothstep(0.05, 0.2, d) * smoothstep(0.35, 0.6, mn.b) * (1.0 - smoothstep(4.0, 10.0, off_shore));
			foam = clamp(shore * 1.4 + roll * 1.25, 0.0, 1.5) * smoothstep(0.42, 0.72, lace + shore * 0.32);
			foam = clamp(foam, 0.0, 1.0) * inside;
		} else {
			// a few whitecaps out at sea
			float caps = smoothstep(0.74, 0.9, crest * 0.7 + lace * 0.4) * smoothstep(2.5, 5.0, d) * smoothstep(0.5, 0.7, mn.r) * (1.0 - smoothstep(120.0, 260.0, dist));
			foam = caps * 0.5;
		}
	}

	vec4 ov = hex_overlay(wpos.xz, smoothstep(12.0, 22.0, dist) * inside, px, TIME);
	ALBEDO = mix(mix(col, foam_col, foam), ov.rgb * 0.25, ov.a);
	EMISSION = ov.rgb * ov.a * mark_gain;
	ALPHA = clamp(max(max(a, foam * 0.94), ov.a), 0.0, 1.0);
	// rougher far away: the glitter spreads into a broad path instead of single sparks
	ROUGHNESS = mix(mix(0.06, 0.2, smoothstep(30.0, 200.0, dist)), 0.8, foam);
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
