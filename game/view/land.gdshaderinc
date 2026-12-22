// What grows where: shared by the ground and the grass, so every blade takes the colour of the earth it
// stands in. Field bakes three small maps over the field and a margin round it (1 m a texel); beyond them
// the country is made up here from noise: ploughland and pasture on the low ground, scrub and rock above.
//   ctrl_a  sand, dry grass, pasture, beaten earth
//   ctrl_b  rock, farmland, sea depth (square root), distance to the nearest road (0 to 4 m)
//   ctrl_c  stony scrub, leaf litter, how thick the grass stands, shade under trees and bushes

uniform sampler2D ctrl_a : filter_linear, repeat_disable;
uniform sampler2D ctrl_b : filter_linear, repeat_disable;
uniform sampler2D ctrl_c : filter_linear, repeat_disable;
uniform vec4 ctrl_rect = vec4(0.0, 0.0, 0.01, 0.01);   // x0, z0, 1/width, 1/height
uniform vec4 field_rect = vec4(0.0, 0.0, 90.0, 45.0);   // min x, min z, max x, max z
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 land_tint : source_color = vec3(1.0);      // the season's cast over everything that grows

// the average colour of each ground layer (linear), as graded by tools/art/env/build_ground.py
const vec3 LAYER_COL[7] = vec3[7](
	vec3(0.666, 0.536, 0.311), vec3(0.524, 0.389, 0.164), vec3(0.205, 0.227, 0.070),
	vec3(0.511, 0.420, 0.267), vec3(0.410, 0.359, 0.280), vec3(0.243, 0.220, 0.096), vec3(0.106, 0.076, 0.033));

struct Land {
	vec4 a;         // sand, dry, pasture, earth
	vec3 b;         // rock, scrub, litter
	float grass;    // 0 bare to 1 thick
	float shade;
	float depth;    // square-root sea depth
	float farm;
	float row;      // the furrows: which way across the rows this point lies, in radians
	float crop;     // the parcel's own random number
	float bound;    // near a field boundary
	float inside;   // 1 over the baked maps, 0 beyond them
};

float land_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// d: distance from the camera, for picking a mip level that works in the vertex stage as well
vec4 land_noise(vec2 p, float freq, float d) {
	return textureLod(macro_noise, p * freq, max(0.0, log2(max(d * 0.0011 * freq * 256.0, 1e-3))));
}

// the plots: long fields laid side by side at the lie of the land, each its own crop
void land_parcel(vec2 p, vec2 wob, out float crop, out float bound, out float row) {
	vec2 q = mat2(vec2(0.955, 0.296), vec2(-0.296, 0.955)) * p + wob;
	float ry = floor(q.y / 10.5);
	q.x += land_hash(vec2(ry, 3.0)) * 17.0;
	vec2 id = vec2(floor(q.x / 17.0), ry);
	crop = land_hash(id + 0.5);
	vec2 f = vec2(fract(q.x / 17.0) * 17.0, fract(q.y / 10.5) * 10.5);
	bound = min(min(f.x, 17.0 - f.x), min(f.y, 10.5 - f.y));
	row = (land_hash(id + 7.0) < 0.5 ? q.x : q.y) * 7.4;
}

Land land_at(vec2 p, float y, float d) {
	Land L;
	vec2 cuv = (p - ctrl_rect.xy) * ctrl_rect.zw;
	vec4 ca = textureLod(ctrl_a, cuv, 0.0);
	vec4 cb = textureLod(ctrl_b, cuv, 0.0);
	vec4 cc = textureLod(ctrl_c, cuv, 0.0);
	float edge = min(min(cuv.x, 1.0 - cuv.x), min(cuv.y, 1.0 - cuv.y));
	L.inside = smoothstep(0.0, 0.12, edge);
	vec4 n0 = land_noise(p, 0.0045, d);
	vec4 n1 = land_noise(p + vec2(9.0, 23.0), 0.031, d);
	vec4 n2 = land_noise(p, 0.17, d);

	// beyond the baked maps: farmland on the flats, dry pasture on the slopes, scrub and rock on the heights
	float high = smoothstep(7.0, 22.0, y + (n1.r - 0.5) * 14.0);
	float green = smoothstep(0.42, 0.62, n0.r * 0.6 + n1.g * 0.4);
	vec4 oa = vec4(0.0, 0.75 - green * 0.55, 0.12 + green * 0.7, 0.06) * (1.0 - high * 0.8);
	vec3 ob = vec3(high * smoothstep(0.45, 0.7, n1.b) * 0.9, high * 0.9 + 0.12, 0.0);
	float ofarm = smoothstep(0.44, 0.5, n0.a * 0.65 + n0.b * 0.35) * (1.0 - smoothstep(4.0, 11.0, y));
	L.a = mix(oa, ca, L.inside);
	L.b = mix(ob, vec3(cb.r, cc.r, cc.g), L.inside);
	L.farm = mix(ofarm, smoothstep(0.34, 0.62, cb.g + (n2.r - 0.5) * 0.3), L.inside);
	L.grass = mix(0.7, cc.b, L.inside);
	L.shade = cc.a * L.inside;
	L.depth = mix(1.0, cb.b, L.inside);

	// the borders between kinds of ground meet in ragged drifts, never along a hex
	vec4 r = vec4(n2.r, n2.g, n2.b, n2.a) - 0.5;
	L.a.y *= 1.0 + (n1.r - 0.5) * 1.1 + r.x * 0.9;
	L.a.z *= 1.0 + (n1.g - 0.5) * 1.9 + r.y * 1.1;
	L.b.y *= 1.0 + (n1.b - 0.5) * 1.6 + r.z * 1.2;
	L.a.w *= 1.0 + r.w * 1.4;
	// stony outcrops of scrub wherever the soil is thin
	float thin = smoothstep(0.6, 0.76, n1.a * 0.7 + n2.b * 0.3) * (L.a.y + L.a.z);
	L.b.y += thin * 0.7;

	// the plots
	L.crop = 0.0; L.bound = 0.0; L.row = 0.0;
	if (L.farm > 0.01) {
		float bd;
		land_parcel(p, (n1.rg - 0.5) * 2.4, L.crop, bd, L.row);
		L.bound = (1.0 - smoothstep(0.35, 1.0, bd + (n2.g - 0.5) * 0.9)) * L.farm;
		vec4 fa = L.crop < 0.42 ? vec4(0.0, 1.0, 0.0, 0.04)        // stubble
			: L.crop < 0.62 ? vec4(0.0, 0.12, 0.0, 0.85)           // ploughed
			: L.crop < 0.8 ? vec4(0.0, 0.3, 0.8, 0.0)              // fallow
			: vec4(0.0, 0.8, 0.3, 0.0);                            // standing barley
		L.a = mix(L.a, fa, L.farm);
		L.b *= 1.0 - L.farm;
		L.grass = mix(L.grass, L.crop < 0.42 ? 0.35 : L.crop < 0.62 ? 0.06 : 0.95, L.farm);
		// headlands left to weeds and stones
		L.a.z += L.bound * 0.9; L.b.y += L.bound * 1.1;
		L.grass = mix(L.grass, 1.0, L.bound);
	}

	// roads: beaten pale by feet and carts, two ruts with weeds between, dying away at the edges
	float rd = cb.a * 4.0 + (n2.r - 0.5) * 0.9 + (n2.b - 0.5) * 0.5;
	float road = (1.0 - smoothstep(0.55, 1.35, rd)) * L.inside;
	float mid = (1.0 - smoothstep(0.05, 0.4, cb.a * 4.0 + (n2.a - 0.5) * 0.5)) * 0.6;
	L.a = mix(L.a, vec4(0.0, mid * 0.7, mid * 0.3, 1.0), road);
	L.b *= 1.0 - road;
	L.grass *= 1.0 - road * (1.0 - mid * 0.6);

	L.b.z += L.shade * 0.9;
	L.a = max(L.a, vec4(0.0));
	L.b = max(L.b, vec3(0.0));
	L.grass *= smoothstep(0.2, 0.55, n1.g * 0.35 + n2.r * 0.65 + L.grass * 0.3 - 0.12);
	return L;
}

// slow changes of colour across the country, over grass and ground alike
vec3 land_tone(vec2 p, float d) {
	vec4 n0 = land_noise(p, 0.0045, d);
	vec4 n1 = land_noise(p + vec2(9.0, 23.0), 0.031, d);
	vec3 t = mix(vec3(1.12, 1.0, 0.84), vec3(0.86, 0.96, 0.92), smoothstep(0.3, 0.7, n0.g * 0.5 + n1.b * 0.5));
	return t * (0.62 + n1.r * 0.36) * (0.86 + n0.b * 0.22);
}

// the colour a crop lends its plot
vec3 land_crop(Land L) {
	vec3 c = L.crop < 0.42 ? vec3(1.12, 1.0, 0.78) : L.crop < 0.62 ? vec3(0.52, 0.41, 0.33) : L.crop < 0.8 ? vec3(1.0) : vec3(1.2, 1.02, 0.6);
	return mix(vec3(1.0), c, L.farm * (1.0 - L.bound));
}

// the ground's average colour here, for the grass
vec3 land_mean(Land L) {
	vec3 c = LAYER_COL[0] * L.a.x + LAYER_COL[1] * L.a.y + LAYER_COL[2] * L.a.z + LAYER_COL[3] * L.a.w
		+ LAYER_COL[4] * L.b.x + LAYER_COL[5] * L.b.y + LAYER_COL[6] * L.b.z;
	return c / max(dot(L.a, vec4(1.0)) + dot(L.b, vec3(1.0)), 1e-3) * land_crop(L);
}
