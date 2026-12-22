shader_type spatial;
// Grass, weeds and flowers round wherever the camera looks. One patch of tufts is drawn as a MultiMesh and
// wrapped round the view like a tile, so the ground is always thick with it near the camera and the cost
// never grows with the size of the field. Each tuft asks land.gdshaderinc what grows where it stands: how
// thick, how tall, and what colour the earth is, and stands on the baked height map.
// INSTANCE_CUSTOM: x = chance (a tuft shows where the grass is thicker than this), y = size, z = kind,
// w = phase. Blade meshes carry UV.y = height up the blade, UV.x = side (-1 to 1), UV2.x = head (1 = flower).
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_disabled, skip_vertex_transform;

#include "res://view/land.gdshaderinc"

uniform sampler2D height_map : filter_linear, repeat_disable;
uniform vec4 height_rect = vec4(0.0, 0.0, 0.01, 0.01);
uniform vec2 patch_at = vec2(0.0);     // the middle of the patch, on the ground
uniform float patch_size = 34.0;
uniform float inner = 0.0;             // the far patch starts where the near one ends
uniform float tall = 1.0;
uniform float water_y = 0.25;
uniform float wind = 1.0;
uniform float wet_all = 0.0;
uniform float px_k = 0.0009;           // a pixel's width on the ground for every metre of distance

varying vec3 tip;
varying vec3 root;
varying float hgt;

void vertex() {
	vec2 base = MODEL_MATRIX[3].xz;
	vec2 rel = fract((base - patch_at) / patch_size + 0.5) - 0.5;
	vec2 p = patch_at + rel * patch_size;
	vec2 huv = (p - height_rect.xy) * height_rect.zw;
	float y = textureLod(height_map, huv, 0.0).r;
	vec3 at = vec3(p.x, y, p.y);
	float d = length(at - CAMERA_POSITION_WORLD);
	Land L = land_at(p, y, d);
	float r = length(rel) * 2.0;
	// thin out toward the patch's rim, and off the beach, the rock and the water
	float show = L.grass * (1.0 - smoothstep(0.72, 1.0, r)) * smoothstep(inner - 0.12, inner + 0.12, r + 0.001);
	show *= smoothstep(water_y + 0.25, water_y + 0.8, y) * (1.0 - clamp(L.a.x * 0.8 + L.b.x * 0.7, 0.0, 1.0));
	show *= step(abs(huv.x - 0.5), 0.49) * step(abs(huv.y - 0.5), 0.49);
	float k = smoothstep(INSTANCE_CUSTOM.x - 0.25, INSTANCE_CUSTOM.x + 0.1, show);
	float kind = INSTANCE_CUSTOM.z;
	float barley = step(0.8, L.crop) * L.farm * (1.0 - L.bound);
	float green = clamp(L.a.z / max(L.a.y + L.a.z + L.b.y, 0.05), 0.0, 1.0);

	float s = INSTANCE_CUSTOM.y * tall * k;
	float hs = s * mix(0.62, 1.0, green) * mix(1.0, 1.5, barley) * (1.0 - L.shade * 0.3);
	// stubble is cut short
	hs *= mix(1.0, 0.45, step(L.crop, 0.42) * L.farm * (1.0 - L.bound));
	vec3 v = mat3(MODEL_MATRIX) * vec3(VERTEX.x * s, VERTEX.y * hs, VERTEX.z * s);
	// a blade is never thinner than a pixel: far ones grow wider instead of flickering
	vec3 side = mat3(MODEL_MATRIX) * vec3(UV2.x, 0.0, UV2.y);
	v += side * UV.x * max(0.0, d * px_k - 0.012) * step(0.001, k);
	float ph = INSTANCE_CUSTOM.w * 6.2831;
	float gust = sin(TIME * 1.1 + p.x * 0.22 + p.y * 0.13) * 0.6 + sin(TIME * 2.7 + p.x * 0.9 + ph) * 0.25;
	float h2 = UV.y * UV.y * hs;
	v.x += gust * 0.10 * h2 * wind;
	v.z += gust * 0.05 * h2 * wind;
	VERTEX = at + v - vec3(0.0, 0.02, 0.0);
	hgt = UV.y;

	vec3 tone = land_tone(p, d) * land_tint * (1.0 - wet_all * 0.35);
	vec3 mean = land_mean(L);
	root = mean * tone * (1.0 - L.shade * 0.42) * mix(0.42, 0.7, smoothstep(22.0, 75.0, d));
	vec3 straw = vec3(0.60, 0.44, 0.19);
	vec3 sage = vec3(0.24, 0.27, 0.085);
	float rnd = fract(INSTANCE_CUSTOM.w * 7.31);
	vec3 c = mix(straw, sage, clamp(green * 1.1 + (rnd - 0.5) * 0.5, 0.0, 1.0));
	c = mix(c, vec3(0.66, 0.46, 0.16), barley * 0.8);
	c = mix(c, mean, 0.2) * tone * mix(0.65 + 0.8 * fract(rnd * 5.7), 1.0, smoothstep(22.0, 75.0, d) * 0.8);
	if (kind > 0.5 && COLOR.r > 0.5) {
		// heads: poppies and daisies in the green, thistles and yarrow in the dry
		vec3 dry = rnd < 0.5 ? vec3(0.34, 0.2, 0.42) : vec3(0.75, 0.6, 0.14);
		vec3 wetc = rnd < 0.4 ? vec3(0.62, 0.05, 0.02) : rnd < 0.75 ? vec3(0.8, 0.78, 0.68) : vec3(0.78, 0.58, 0.05);
		c = green > 0.45 ? wetc : dry;
	}
	// from high up single stalks only make noise: they melt into the ground's own colour
	tip = mix(c, mean * tone, smoothstep(40.0, 110.0, d) * 0.4);
	NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 bn = normalize(vec3(side.z, 0.25, -side.x) + vec3(0.0001));
	NORMAL = normalize(mix(NORMAL, bn, 0.3));
	// the instance's own transform is spent above: hand over world positions
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = mix(root, tip, smoothstep(0.0, 0.7, hgt));
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);   // Godot turns back faces over: turn them back
	ROUGHNESS = 1.0;
	AO = mix(0.5, 1.0, hgt);
	AO_LIGHT_AFFECT = 0.4;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	// stalks pass the light: brightest when the sun stands behind them
	float wrap = clamp((nl + 0.3) / 1.3, 0.0, 1.0);
	float through = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 4.0) * 0.9 * hgt;
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI * (wrap + through);
}
