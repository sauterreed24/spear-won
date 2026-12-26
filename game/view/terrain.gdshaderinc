// The battlefield ground: seven photoscanned layers (sand, straw, pasture, beaten earth, crag, stony scrub,
// leaf litter) laid where land.gdshaderinc says, each pushing through its neighbours where its own stones
// and stalks stand high. Farm plots with furrows and weedy headlands, cart tracks, wet sand at the
// waterline, and the hex grid and orders drawn straight onto the ground (hexgrid.gdshaderinc).
#include "res://view/land.gdshaderinc"
#include "res://view/hexgrid.gdshaderinc"

uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float water_y = 0.25;
uniform float near_far = 1.0;   // 0 on low quality: one texture read per layer, no far-scale blend

// the storm soaks everything; braziers and torches throw warm pools on the ground at night
uniform float wet_all = 0.0;
uniform int n_fires = 0;
uniform vec4 fire_pos[24];
uniform vec4 fire_col = vec4(1.0, 0.55, 0.22, 1.0);
uniform int bake_part = 0;      // BAKE: 0 the colour, 1 the lie of the surface and how rough it is

varying vec3 wpos;
varying vec3 wnrm;

const float SCALE[7] = float[7](3.2, 2.6, 3.0, 5.5, 7.0, 15.0, 1.7);

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

const mat2 ROT = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

// reads use explicit gradients: they sit inside branches that differ from pixel to pixel
vec4 alb_at(vec2 uv, vec2 gx, vec2 gy, int i, float far_k, float fs) {
	vec4 a = vec4(0.0);
	if (far_k < 0.999) a = textureGrad(ground_albedo, vec3(uv, float(i)), gx, gy);
	if (far_k > 0.001) {
		// far away the same layer is read again larger, rotated, so repeats vanish
		vec2 uv2 = ROT * uv * fs + vec2(0.37, 0.11);
		a = mix(a, textureGrad(ground_albedo, vec3(uv2, float(i)), ROT * gx * fs, ROT * gy * fs), far_k);
	}
	return a;
}

vec4 nrm_at(vec2 uv, vec2 gx, vec2 gy, int i, float far_k, float fs) {
	vec4 n = vec4(0.5, 0.5, 0.8, 1.0);
	if (far_k < 0.999) n = textureGrad(ground_normal, vec3(uv, float(i)), gx, gy);
	if (far_k > 0.001) {
		vec2 uv2 = ROT * uv * fs + vec2(0.37, 0.11);
		vec4 n2 = textureGrad(ground_normal, vec3(uv2, float(i)), ROT * gx * fs, ROT * gy * fs);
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
	vec2 pgx = dFdx(wpos.xz);
	vec2 pgy = dFdy(wpos.xz);
	float px = sqrt(max(dot(pgx, pgx), dot(pgy, pgy)) + 1e-8) * 0.8;
#ifdef BAKE
	float dist = 48.0;            // painted as it looks from the height orders are given from
	px = 0.03;
#else
	float dist = length(wpos - CAMERA_POSITION_WORLD);
#endif
	Land L = land_at(wpos.xz, wpos.y, dist);

	float w[7];
	w[0] = L.a.x; w[1] = L.a.y; w[2] = L.a.z; w[3] = L.a.w;
	w[4] = L.b.x; w[5] = L.b.y; w[6] = L.b.z;

	// steep ground sheds its soil: scrub first, then bare rock
	float slope = 1.0 - N.y;
	vec4 sn = textureLod(macro_noise, wpos.xz * 0.06, max(0.0, log2(dist * 0.017)));
	float rs = smoothstep(0.2, 0.36, slope + (sn.b - 0.5) * 0.16);
	float ss = smoothstep(0.06, 0.18, slope + (sn.r - 0.5) * 0.12) * (1.0 - rs);
	for (int i = 0; i < 7; i++) w[i] *= (1.0 - rs * 0.92) * (1.0 - ss * 0.55);
	w[4] += rs;
	w[5] += ss * 0.7;

	// close up: the textures at full detail; from the tactics camera: one larger read, which hides the
	// repeats; between the two, a short blend
	float far_k = mix(1.0, smoothstep(26.0, 44.0, dist), near_far);

	// height-based blend: each layer pushes through the others where its own height map is high
	vec4 al[7];
	vec4 nr[7];
	float hb[7];
	float hmax = -10.0;
	bool cliff = abs(N.x) + abs(N.z) > 0.55;
	vec2 cp = abs(N.x) > abs(N.z) ? wpos.zy : wpos.xy;
	vec2 cgx = dFdx(cp);
	vec2 cgy = dFdy(cp);
	float wsum = 0.0;
	for (int i = 0; i < 7; i++) wsum += w[i];
	for (int i = 0; i < 7; i++) {
		hb[i] = -10.0;
		w[i] /= max(wsum, 1e-3);
		if (w[i] > 0.08) {
			float s = 1.0 / SCALE[i];
			vec2 uv = wpos.xz * s;
			vec2 gx = pgx * s;
			vec2 gy = pgy * s;
			if (i == 4 && cliff) {
				// cliffs: read the rock across the face, not straight down, so it doesn't smear
				uv = cp * s; gx = cgx * s; gy = cgy * s;
			}
			float fs = i == 5 ? 0.61 : i == 4 ? 0.36 : 0.27;
			al[i] = alb_at(uv, gx, gy, i, far_k, fs);
			nr[i] = nrm_at(uv, gx, gy, i, far_k, fs);
			hb[i] = w[i] * 1.7 + al[i].a * 0.8;
			hmax = max(hmax, hb[i]);
		}
	}
	vec3 col = vec3(0.0);
	vec2 nxy = vec2(0.0);
	float rough = 0.0;
	float ao = 0.0;
	float tw = 0.0;
	for (int i = 0; i < 7; i++) {
		if (hb[i] > -9.0) {
			float k = max(hb[i] - (hmax - 0.45), 0.0);
			k *= k;
			vec3 ac = al[i].rgb;
			// mountain rock is grey limestone, stained where the rain runs
			if (i == 4) ac = mix(vec3(dot(ac, vec3(0.3, 0.59, 0.11))), ac, 0.8) * vec3(1.06, 0.98, 0.86) * (0.62 + sn.g * 0.6);
			// what grows takes the season's cast; from afar the photographs' stalks blur away, so lift them back
			if (i == 1 || i == 2 || i == 5) ac *= land_tint;
			ac = mix(ac, LAYER_COL[i] * pow(max(dot(ac, vec3(0.3, 0.59, 0.11)) / max(dot(LAYER_COL[i], vec3(0.3, 0.59, 0.11)), 1e-3), 0.02), 1.5), far_k * 0.35);
			col += ac * k;
			nxy += (nr[i].xy * 2.0 - 1.0) * k * (i == 5 ? 1.5 : 1.0);
			rough += nr[i].z * k;
			ao += nr[i].w * k;
			tw += k;
		}
	}
	tw = max(tw, 1e-4);
	col /= tw; nxy /= tw; rough /= tw; ao /= tw;

	// furrows and drills along each plot
	if (L.farm > 0.01) {
		float fade = 1.0 - smoothstep(0.12, 0.35, px);
		float row = sin(L.row + sn.r * 2.0) * 0.5 + 0.5;
		float k = L.farm * (1.0 - L.bound) * fade * (L.crop > 0.62 && L.crop < 0.8 ? 0.15 : 1.0);
		col *= mix(1.0, 0.72 + row * 0.5, k);
		col *= land_crop(L);
		nxy.y += (row - 0.5) * 0.7 * k;
	}
	col *= land_tone(wpos.xz, dist);
	// thick grass hides the pale earth between its roots
	col *= mix(vec3(1.0), vec3(0.74, 0.76, 0.66), L.grass * (1.0 - L.farm * 0.5));
	// shade and litter under trees and bushes sit them in the ground
	col *= 1.0 - L.shade * 0.42;
	// dark maquis on the hills beyond the field
	float maquis = smoothstep(0.5, 0.6, sn.a * 0.45 + sn.r * 0.55) * (1.0 - L.inside) * (1.0 - L.farm) * smoothstep(2.0, 7.0, wpos.y);
	col = mix(col, vec3(0.055, 0.068, 0.03) * (0.7 + sn.g * 0.8), maquis * 0.85 * (1.0 - rs));

#ifdef BAKE
	// everything above stands still, so Field paints it once; what moves is added by ground.gdshader
	vec3 kept = col * mix(1.0, ao, 0.18);
	if (bake_part == 1) {
		kept = vec3(clamp(nxy * 0.5 + 0.5, 0.0, 1.0), clamp(rough, 0.0, 1.0));
		// the full renderer writes colours the way screens want them: undo that, so the numbers come out as they went in
		if (!OUTPUT_IS_SRGB) kept = mix(pow((kept + 0.055) / 1.055, vec3(2.4)), kept / 12.92, vec3(lessThan(kept, vec3(0.04045))));
	}
	ALBEDO = clamp(kept, 0.0, 1.0);
#else
	// wet sand at the waterline, with a slow swash
	float swash = sin(TIME * 0.55 + wpos.x * 0.07 + sn.g * 4.0) * 0.07;
	float wet = 1.0 - smoothstep(-0.02, 0.2, wpos.y - water_y + swash);
	col *= mix(1.0, 0.5, wet);
	col = mix(col, col * vec3(0.92, 0.97, 1.02), wet);
	rough = mix(rough, 0.24, wet);
	// rain-soaked ground: darker, with a sheen in the hollows
	col *= mix(1.0, 0.6, wet_all);
	rough = mix(rough, mix(0.62, 0.3, smoothstep(0.55, 0.8, sn.g)), wet_all * 0.7);
	vec3 fire = vec3(0.0);
	for (int i = 0; i < n_fires; i++) {
		vec3 d = fire_pos[i].xyz - wpos;
		float k = 1.0 - smoothstep(0.0, fire_pos[i].w, length(d));
		fire += vec3(k * k * (0.85 + 0.15 * sin(TIME * 9.0 + float(i) * 2.1)));
	}

	// detail normal in world space: texture x runs along +x, texture up along -z
	vec3 T = normalize(vec3(1.0, 0.0, 0.0) - N * N.x);
	vec3 B = cross(N, T);
	nxy *= 1.25;
	float nz = sqrt(max(1.0 - dot(nxy, nxy), 0.0));
	vec3 n = normalize(T * nxy.x + B * nxy.y + N * max(nz, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// a shade under the photographs: bleached ground drowns the men standing on it
	col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.08) * 0.8;
	// hex grid and orders: mostly light of their own, so they read the same at noon and by night
	float gfade = smoothstep(12.0, 22.0, dist) * L.inside;
	vec4 ov = hex_overlay(wpos.xz, gfade, px, TIME);
	// under water the sea carries the orders, so they aren't drawn twice
	ov.a *= smoothstep(-0.1, 0.02, wpos.y - water_y) * on_floor(wpos);
	ALBEDO = mix(col, ov.rgb * 0.25, ov.a);
	EMISSION = ov.rgb * ov.a * mark_gain + col * fire_col.rgb * fire * fire_col.a;
	// far ground seen at a grazing angle should not pick up a sheen of sky
	float fs = smoothstep(25.0, 90.0, dist);
	ROUGHNESS = mix(clamp(rough, 0.25, 1.0), 1.0, fs);
	SPECULAR = mix(0.35, 0.04, fs);
	AO = mix(1.0, ao, 0.9);
	AO_LIGHT_AFFECT = 0.25;
#endif
}
