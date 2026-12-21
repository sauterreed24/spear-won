shader_type spatial;
// The battlefield ground: five photoscanned layers (sand, dry grass, meadow, dirt, rock) blended by
// the terrain of each hex, by slope and by each layer's own height map, with large-scale colour
// variation so the tiling never shows. Wet sand at the waterline, furrows on farmland, and the hex
// grid and move overlays drawn straight onto the ground (see hexgrid.gdshaderinc).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://view/hexgrid.gdshaderinc"

uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
// baked over the field and a margin round it: a = sand, dry grass, meadow, dirt; b = rock, farm, depth, -
uniform sampler2D ctrl_a : filter_linear, repeat_disable;
uniform sampler2D ctrl_b : filter_linear, repeat_disable;
uniform vec4 ctrl_rect = vec4(0.0, 0.0, 0.01, 0.01);   // x0, z0, 1/width, 1/height
uniform float water_y = 0.25;
uniform vec4 field_rect = vec4(0.0, 0.0, 90.0, 45.0);   // min x, min z, max x, max z
uniform float near_far = 1.0;   // 0 on low quality: one texture read per layer, no far-scale blend

uniform vec3 tint_sand : source_color = vec3(1.0);
uniform vec3 tint_dry : source_color = vec3(1.0);
uniform vec3 tint_meadow : source_color = vec3(1.0);
uniform vec3 tint_dirt : source_color = vec3(1.0);
uniform vec3 tint_rock : source_color = vec3(1.0);
uniform vec3 tint_farm : source_color = vec3(1.0, 0.92, 0.6);
uniform vec3 grade_far : source_color = vec3(0.86, 0.84, 0.78);
// the storm soaks everything; braziers and torches throw warm pools on the ground at night
uniform float wet_all = 0.0;
uniform int n_fires = 0;
uniform vec4 fire_pos[24];
uniform vec4 fire_col = vec4(1.0, 0.55, 0.22, 1.0);

varying vec3 wpos;
varying vec3 wnrm;

const float SCALE[5] = float[5](3.2, 3.6, 3.4, 3.0, 7.0);

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

const mat2 ROT = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

// reads use explicit gradients: they sit inside branches that differ from pixel to pixel
vec4 alb_at(vec2 uv, vec2 gx, vec2 gy, int i, float far_k) {
	vec4 a = vec4(0.0);
	if (far_k < 0.999) a = textureGrad(ground_albedo, vec3(uv, float(i)), gx, gy);
	if (far_k > 0.001) {
		// far away the same layer is read again at a quarter of the frequency, rotated, so repeats vanish
		vec2 uv2 = ROT * uv * 0.27 + vec2(0.37, 0.11);
		a = mix(a, textureGrad(ground_albedo, vec3(uv2, float(i)), ROT * gx * 0.27, ROT * gy * 0.27), far_k);
	}
	return a;
}

vec4 nrm_at(vec2 uv, vec2 gx, vec2 gy, int i, float far_k) {
	vec4 n = vec4(0.5, 0.5, 0.8, 1.0);
	if (far_k < 0.999) n = textureGrad(ground_normal, vec3(uv, float(i)), gx, gy);
	if (far_k > 0.001) {
		vec2 uv2 = ROT * uv * 0.27 + vec2(0.37, 0.11);
		vec4 n2 = textureGrad(ground_normal, vec3(uv2, float(i)), ROT * gx * 0.27, ROT * gy * 0.27);
		// the far read is rotated: turn its xy back so light still comes from the right side
		vec2 xy = n2.xy * 2.0 - 1.0;
		xy = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * xy;
		n2.xy = xy * 0.5 + 0.5;
		n = mix(n, n2, far_k);
	}
	return n;
}

void fragment() {
	vec3 N = normalize(wnrm);
	vec2 cuv = (wpos.xz - ctrl_rect.xy) * ctrl_rect.zw;
	vec4 ca = texture(ctrl_a, cuv);
	vec4 cb = texture(ctrl_b, cuv);
	float edge = min(min(cuv.x, 1.0 - cuv.x), min(cuv.y, 1.0 - cuv.y));
	float inside = smoothstep(0.0, 0.12, edge);

	vec4 mn = texture(macro_noise, wpos.xz * 0.0045);
	vec4 mn2 = texture(macro_noise, wpos.xz * 0.031 + vec2(0.3, 0.7));

	// beyond the baked area: rolling dry grass and meadow, more meadow in the hollows
	vec4 pa = vec4(0.0, 0.4 + (mn.r - 0.5) * 1.3, 0.5 - (mn.r - 0.5) * 1.3, 0.15 * mn.g);
	pa = max(pa, vec4(0.0));
	float w[5];
	w[0] = mix(pa.x, ca.r, inside);
	w[1] = mix(pa.y, ca.g, inside);
	w[2] = mix(pa.z, ca.b, inside);
	w[3] = mix(pa.w, ca.a, inside);
	w[4] = cb.r * inside;
	float farm = cb.g * inside;

	// break the soft hex-shaped borders up with noise so the layers meet in ragged drifts
	w[1] *= 0.55 + mn2.r * 0.9;
	w[2] *= 0.55 + mn2.g * 0.9;
	w[3] *= 0.45 + mn2.b * 1.1;
	// worn dirt patches show through the grass here and there
	float wear = smoothstep(0.62, 0.8, mn2.a) * (w[1] + w[2]) * 0.6;
	w[3] += wear;

	vec2 od2 = max(vec2(0.0), max(field_rect.xy - wpos.xz, wpos.xz - field_rect.zw));
	float outf = smoothstep(3.0, 16.0, length(od2));

	// steep ground turns to rock (less of it on the grazing land beyond the field)
	float slope = 1.0 - N.y;
	float rs = smoothstep(0.24, 0.42, slope + (mn.b - 0.5) * 0.12) * (1.0 - outf * 0.7);
	w[4] = max(w[4], rs);
	for (int i = 0; i < 4; i++) w[i] *= (1.0 - rs * 0.85);

	float dist = length(wpos - CAMERA_POSITION_WORLD);
	// close up: the textures at full detail; from the tactics camera: one read at a quarter of the
	// frequency, which hides the repeats; between the two, a short blend
	float far_k = mix(1.0, smoothstep(24.0, 36.0, dist), near_far);

	// height-based blend: each layer pushes through the others where its own height map is high
	vec4 al[5];
	vec4 nr[5];
	float hb[5];
	float hmax = -10.0;
	bool cliff = abs(N.x) + abs(N.z) > 0.55;
	vec2 cp = abs(N.x) > abs(N.z) ? wpos.zy : wpos.xy;
	vec2 pgx = dFdx(wpos.xz);
	vec2 pgy = dFdy(wpos.xz);
	vec2 cgx = dFdx(cp);
	vec2 cgy = dFdy(cp);
	float wsum = w[0] + w[1] + w[2] + w[3] + w[4];
	float wmin = 0.06 * wsum;
	for (int i = 0; i < 5; i++) {
		hb[i] = -10.0;
		if (w[i] > wmin) {
			float s = 1.0 / SCALE[i];
			vec2 uv = wpos.xz * s;
			vec2 gx = pgx * s;
			vec2 gy = pgy * s;
			if (i == 4 && cliff) {
				// cliffs: read the rock across the face, not straight down, so it doesn't smear
				uv = cp * s; gx = cgx * s; gy = cgy * s;
			}
			al[i] = alb_at(uv, gx, gy, i, far_k);
			nr[i] = nrm_at(uv, gx, gy, i, far_k);
			hb[i] = w[i] * 1.6 + al[i].a;
			hmax = max(hmax, hb[i]);
		}
	}
	vec3 col = vec3(0.0);
	vec2 nxy = vec2(0.0);
	float rough = 0.0;
	float ao = 0.0;
	float tw = 0.0;
	vec3 tints[5] = vec3[5](tint_sand, tint_dry, tint_meadow, tint_dirt, tint_rock);
	for (int i = 0; i < 5; i++) {
		if (hb[i] > -9.0) {
			float k = max(hb[i] - (hmax - 0.35), 0.0);
			k *= k;
			vec3 ac = al[i].rgb;
			// mountain rock is grey limestone, not the photo's warm sandstone
			if (i == 4) ac = mix(vec3(dot(ac, vec3(0.3, 0.59, 0.11))), ac, 0.4);
			col += ac * tints[i] * k;
			nxy += (nr[i].xy * 2.0 - 1.0) * k;
			rough += nr[i].z * k;
			ao += nr[i].w * k;
			tw += k;
		}
	}
	tw = max(tw, 1e-4);
	col /= tw; nxy /= tw; rough /= tw; ao /= tw;

	// farmland: stubble rows running across the field
	if (farm > 0.01) {
		float row = sin(wpos.z * 6.9813 + mn2.r * 3.0) * 0.5 + 0.5;
		vec3 fc = col * tint_farm * (0.88 + row * 0.22);
		col = mix(col, fc, farm);
		nxy.y += (row - 0.5) * 0.35 * farm;
	}

	// large, soft changes in colour and brightness across the field
	float mv = (mn.g - 0.5) * 0.22 + (mn2.b - 0.5) * 0.12;
	col *= 1.0 + mv;
	col = mix(col, col * vec3(1.05, 0.98, 0.9), mn.a * 0.5);
	// beyond the field the hills are patched with dark maquis
	float maquis = smoothstep(0.5, 0.58, mn2.r * 0.55 + mn.a * 0.45) * outf;
	col = mix(col, vec3(0.13, 0.15, 0.08) * (0.8 + mn2.g * 0.5), maquis * 0.8);
	col = mix(col, col * grade_far, smoothstep(40.0, 160.0, dist));

	// wet sand at the waterline, with a slow swash
	float swash = sin(TIME * 0.55 + wpos.x * 0.07 + mn2.g * 4.0) * 0.07;
	float wet = 1.0 - smoothstep(-0.02, 0.16, wpos.y - water_y + swash);
	col *= mix(1.0, 0.6, wet);
	col = mix(col, col * vec3(0.92, 0.97, 1.02), wet);
	rough = mix(rough, 0.28, wet);
	// rain-soaked ground: darker, with a sheen in the hollows
	col *= mix(1.0, 0.6, wet_all);
	rough = mix(rough, mix(0.62, 0.32, smoothstep(0.55, 0.8, mn2.g)), wet_all * 0.7);
	vec3 fire = vec3(0.0);
	for (int i = 0; i < n_fires; i++) {
		vec3 d = fire_pos[i].xyz - wpos;
		float k = 1.0 - smoothstep(0.0, fire_pos[i].w, length(d));
		fire += vec3(k * k * (0.85 + 0.15 * sin(TIME * 9.0 + float(i) * 2.1)));
	}

	// detail normal in world space: texture x runs along +x, texture up along -z
	vec3 T = normalize(vec3(1.0, 0.0, 0.0) - N * N.x);
	vec3 B = cross(N, T);
	float nz = sqrt(max(1.0 - dot(nxy, nxy), 0.0));
	vec3 n = normalize(T * nxy.x + B * nxy.y + N * max(nz, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// hex grid and overlays
	float gfade = smoothstep(12.0, 22.0, dist) * inside;
	vec4 ov = hex_overlay(wpos.xz, gfade);
	ALBEDO = mix(col, ov.rgb, ov.a * 0.8);
	EMISSION = ov.rgb * ov.a * 0.3 * step(0.2, dot(ov.rgb, vec3(1.0))) + col * fire_col.rgb * fire * fire_col.a;
	// far ground seen at a grazing angle should not pick up a sheen of sky
	float fs = smoothstep(25.0, 90.0, dist);
	ROUGHNESS = mix(clamp(rough, 0.25, 1.0), 1.0, fs);
	SPECULAR = mix(0.35, 0.04, fs);
	AO = mix(1.0, ao, 0.8);
	AO_LIGHT_AFFECT = 0.15;
}
