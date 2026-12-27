shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// A company's plate, all in one quad: class on a tile in the army's colour, strength in ten pips, morale under
// it, and what the company is doing on small chips above. It keeps a steady size on the screen, and gives way
// (never wider than its hex) when the camera is high. Measured in points of a 900-line screen.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec3 army : source_color;
uniform vec3 edge : source_color;       // gold for heroes, red for enemy captains, dark for the rest
uniform vec3 strong : source_color;
uniform float hp = 1.0;
uniform float hit = 0.0;                // strength just lost, shown pale for a moment
uniform float morale = -1.0;
uniform float icon = 0.0;
uniform ivec4 chips = ivec4(-1);
uniform int chip_n = 0;
uniform float fade = 1.0;
uniform vec2 shift = vec2(0.0);          // points across and up the screen, clear of the other plates
uniform float widest = 4.7;             // metres
uniform float small = 0.0;              // 1: only the tile, with a sliver of strength under it, the same size at every height
uniform float spent = 0.0;              // 1: broken men, so the army's colour goes out of it
uniform float num = 0.0;                // 1 to 12: which of several companies of one kind this is, on a tab before the tile
uniform sampler2D crest : filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform vec4 crest_dye : source_color = vec4(0.0);      // the man they follow, on the same tab: a marshal of ours or a captain of theirs. Clear for none
uniform float lit = 0.0;                // 1: the pointer is on them or on their tile, 2: the one that is chosen
varying vec2 pv;
varying float words;
varying float fat;

void vertex() {
	vec3 o = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float pt = 2.0 * max(-o.z, 0.1) / (abs(PROJECTION_MATRIX[1][1]) * 900.0);
	float s = small > 0.5 ? pt : min(pt, widest / 108.0);
	pv = VERTEX.xy;
	words = step(0.86, s / pt) * step(0.5, lit);      // in words for those he is pointing at, and a picture big enough to read for the rest
	fat = s / pt;
	POSITION = PROJECTION_MATRIX * vec4(o + vec3(pv * s + shift * pt, 0.0), 1.0);
}

float box(vec2 p, vec2 lo, vec2 hi, float r) {
	vec2 h = (hi - lo) * 0.5 - r;
	vec2 q = abs(p - (lo + hi) * 0.5) - h;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float ink(vec2 cell, vec2 size, vec2 p) {       // p from 0 to 1, y up
	if (p.x < 0.0 || p.y < 0.0 || p.x > 1.0 || p.y > 1.0) return 0.0;
	return texture(sheet, (cell + vec2(p.x, 1.0 - p.y) * size) / 512.0).a;
}
void over(inout vec4 d, vec3 c, float a) {
	float o = a + d.a * (1.0 - a);
	d.rgb = o > 0.0 ? (c * a + d.rgb * d.a * (1.0 - a)) / o : c;
	d.a = o;
}
bool bad(int id) { return id == 2 || id == 3 || id == 4 || id == 7 || id > 8; }
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }

void fragment() {
	float aa = max(length(dFdx(pv)), length(dFdy(pv))) * 0.75;
	vec4 d = vec4(0.0);
	vec3 glaze = lin(vec3(0.105, 0.075, 0.062));
	vec3 cream = lin(vec3(0.965, 0.918, 0.816));
	float low = morale >= 0.0 ? 0.0 : 3.0;
	vec2 px = small > 0.5 ? pv - vec2(41.0, 0.0) : pv;      // the tile over the middle of them
	float tab = crest_dye.a > 0.5 ? 23.0 : num > 0.5 ? 17.0 : 0.0;
	if (lit > 0.5) {
		// a white line round the whole of it, so the chosen one is found at a glance
		float all = small > 0.5 ? box(px, vec2(-55.0 - tab, -9.5), vec2(-27.0, 25.0), 4.0) : box(px, vec2(-55.0 - tab, -3.0), vec2(53.0, 25.0), 4.0);
		over(d, glaze, 0.8 * smoothstep(aa, -aa, all - 4.0));
		over(d, vec3(1.0), smoothstep(aa, -aa, all - 2.6) * (lit > 1.5 ? 1.0 : 0.75));
	}
	if (crest_dye.a > 0.5) {
		float t = box(px, vec2(-78.0, -2.0), vec2(-50.0, 24.0), 4.0);
		over(d, glaze, smoothstep(aa, -aa, t));
		over(d, crest_dye.rgb * (0.75 + 0.35 * smoothstep(-2.0, 24.0, px.y)), smoothstep(aa, -aa, t + 1.6));
		vec2 q = (px - vec2(-76.4, -0.2)) / vec2(22.4, 22.4);
		float in_it = step(0.0, min(q.x, q.y)) * step(max(q.x, q.y), 1.0);
		over(d, glaze, 0.6 * in_it * texture(crest, vec2(q.x, 1.0 - q.y) + vec2(-0.04, -0.05)).a);
		over(d, cream, in_it * texture(crest, vec2(q.x, 1.0 - q.y)).a);
	}
	else if (num > 0.5) {
		over(d, glaze, 0.95 * smoothstep(aa, -aa, box(px, vec2(-72.0, -2.0), vec2(-50.0, 24.0), 4.0)));
		float n = num - 1.0;
		vec2 cell = n < 7.5 ? vec2(n * 64.0, 448.0) : vec2((n - 4.0) * 64.0, 192.0);
		over(d, lin(vec3(1.0, 0.9, 0.62)), ink(cell, vec2(64.0), (px - vec2(-71.0, 2.0)) / vec2(16.0, 18.0)));
	}
	vec3 dye = mix(army, vec3(dot(army, vec3(0.3, 0.55, 0.15))) * 0.55, spent * 0.85);
	if (small < 0.5) {
	// the bar's bed, then the tile over its end
	float bed = box(px, vec2(-34.0, 1.5 + low), vec2(52.0, 20.5), 3.0);
	over(d, glaze, 0.35 * smoothstep(3.0, -1.0, bed));
	over(d, glaze, 0.92 * smoothstep(aa, -aa, bed));
	float x = (px.x + 26.0) / 74.0;
	float pip = fract(x * 10.0);
	float in_bar = smoothstep(aa, -aa, box(px, vec2(-26.0, 9.0), vec2(48.0, 17.5), 1.0));
	float gap = smoothstep(0.0, max(aa * 0.14, 0.02), min(pip, 1.0 - pip) - 0.045);
	gap = mix(1.0, gap, fat);
	over(d, lin(vec3(0.3, 0.23, 0.19)), in_bar * 0.55);
	over(d, lin(vec3(0.98, 0.86, 0.66)), in_bar * step(x, hp + hit) * gap);
	over(d, strong * (0.82 + 0.3 * smoothstep(9.0, 17.0, px.y)), in_bar * step(x, hp) * gap);
	if (morale >= 0.0) {
		float mb = smoothstep(aa, -aa, box(px, vec2(-26.0, 4.0), vec2(48.0, 7.0), 0.8));
		over(d, lin(vec3(0.3, 0.23, 0.19)), mb * 0.55);
		over(d, morale < 0.35 ? lin(vec3(0.93, 0.42, 0.2)) : lin(vec3(0.92, 0.74, 0.3)), mb * step(x, morale));
	}
	}
	else {
		float bed2 = box(px, vec2(-55.0, -9.5), vec2(-27.0, 25.0), 4.0);
		over(d, glaze, 0.4 * smoothstep(4.0, -1.0, bed2));
		over(d, glaze, 0.95 * smoothstep(aa, -aa, bed2));
		float y = smoothstep(aa, -aa, box(px, vec2(-53.0, -8.0), vec2(-29.0, -3.5), 0.8));
		float at = (px.x + 53.0) / 24.0;
		over(d, lin(vec3(0.98, 0.86, 0.66)), y * step(at, hp + hit));
		over(d, strong, y * step(at, hp));
	}
	float tile = box(px, vec2(-54.0, -2.0), vec2(-28.0, 24.0), 4.0);
	over(d, edge, smoothstep(aa, -aa, tile));
	over(d, dye * (0.8 + 0.35 * smoothstep(-2.0, 24.0, px.y)), smoothstep(aa, -aa, tile + 2.0));
	vec2 ip = (px - vec2(-52.0, 0.0)) / 22.0;
	float ic = ink(vec2(mod(icon, 8.0), floor(icon / 8.0)) * 64.0, vec2(64.0), ip);
	over(d, glaze, 0.6 * ink(vec2(mod(icon, 8.0), floor(icon / 8.0)) * 64.0, vec2(64.0), ip + vec2(-0.03, 0.045)));
	if (icon > 11.5) {
		// the star on the lid of the royal chest at Aegae, for the king
		vec2 q = (px - vec2(-41.0, 11.0)) / 10.5;
		float r = length(q), t = abs(fract(atan(q.y, q.x) * 16.0 / 6.28318) - 0.5) * 2.0;
		float far = mod(floor(atan(q.y, q.x) * 16.0 / 6.28318), 2.0) < 0.5 ? 1.0 : 0.78;
		ic = max(smoothstep(0.08, -0.04, r - mix(0.34, far, 1.0 - t)), 0.0) * smoothstep(0.02, 0.07, abs(r - 0.3));
	}
	over(d, cream, ic);
	if (small < 0.5 && chip_n > 0 && px.y > 25.0) {
		float w = words > 0.5 ? 58.0 : 28.0;
		float tall = words > 0.5 ? 20.0 : 24.0;
		float left = -0.5 * w * float(chip_n) - 1.0;
		float at = (px.x - left) / w;
		int k = int(floor(at));
		if (k >= 0 && k < chip_n) {
			int id = chips[k];
			vec2 q = vec2(fract(at) * w, px.y - 27.0);
			float b = box(q, vec2(1.0, 0.0), vec2(w - 1.0, tall), 4.0);
			// good news on dark glaze, bad news on red
			vec3 ground = bad(id) ? lin(vec3(0.5, 0.13, 0.09)) : glaze;
			over(d, id == 8 ? lin(vec3(0.5, 0.42, 0.33)) : lin(vec3(0.83, 0.62, 0.3)), smoothstep(aa, -aa, b));
			over(d, ground, smoothstep(aa, -aa, b + 1.3));
			float f = float(id);
			over(d, cream, ink(vec2(mod(f, 8.0), 2.0 + floor(f / 8.0)) * 64.0, vec2(64.0), words > 0.5 ? (q - vec2(3.0, 2.0)) / 16.0 : (q - vec2(3.0, 1.0)) / 22.0));
			if (words > 0.5) over(d, cream, ink(vec2(mod(f, 4.0) * 128.0, 256.0 + floor(f / 4.0) * 64.0), vec2(128.0, 64.0), (q - vec2(19.0, 0.5)) / vec2(37.0, 18.5)));
		}
	}
	if (small > 0.5 && chip_n > 0) {
		// beside the sign, the worst of what they are doing
		int id = chips.x;
		vec2 q = px - vec2(-26.0, -2.0);
		float b = box(q, vec2(0.0), vec2(26.0), 4.0);
		over(d, id == 8 ? lin(vec3(0.5, 0.42, 0.33)) : lin(vec3(0.83, 0.62, 0.3)), smoothstep(aa, -aa, b));
		over(d, bad(id) ? lin(vec3(0.5, 0.13, 0.09)) : glaze, smoothstep(aa, -aa, b + 1.3));
		float f = float(id);
		over(d, cream, ink(vec2(mod(f, 8.0), 2.0 + floor(f / 8.0)) * 64.0, vec2(64.0), (q - vec2(2.0)) / 22.0));
	}
	ALBEDO = d.rgb;
	ALPHA = d.a * fade;
}
