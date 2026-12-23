shader_type spatial;
render_mode cull_disabled;

// The king's spear in one draw: shaft, gilded point and butt, the clod it threw up and the pennant.
// UV2.x says which part a point belongs to: 0 wood, 1 gilding, 2 cord, 3 earth, 4 cloth. On the cloth UV.x runs
// from the shaft (0) to the tails (1) and UV.y down it. SpearNode sets the rest.
uniform float tall = 1.0;           // longer, thicker and with more cloth the higher the eye
uniform float thick = 1.0;
uniform float flag = 1.0;
uniform float set_at = 0.0;         // how high on the shaft the cloth is tied, in metres
uniform vec2 wind = vec2(1.0, 0.0); // the way the cloth flies, in the spear's own space
uniform float hang = 0.0;           // -1.57 streaming behind it in flight, 0 on the wind, 1.3 limp
uniform vec2 bend = vec2(0.0);      // the quiver after it lands
uniform float buried = 1.0;         // 0 in the air: no clod
uniform float torn = 0.0;
uniform float star = 0.0;
uniform vec3 dye : source_color = vec3(0.86, 0.8, 0.66);
uniform vec3 trim : source_color = vec3(0.6, 0.48, 0.3);
uniform vec3 earth : source_color = vec3(0.5, 0.4, 0.27);
uniform float fill = 0.3;
global uniform float crowd_time;
varying float fold;

void vertex() {
	fold = 0.0;
	if (UV2.x > 3.5) {
		float u = UV.x;
		float t = crowd_time;
		float limp = smoothstep(0.3, 1.2, hang);
		float w = u * (1.0 - 0.35 * limp);
		float wave = sin(t * 5.2 - u * 6.5 + UV.y * 0.9) * 0.13 + sin(t * 3.1 - u * 3.7) * 0.11;
		wave *= u * (1.0 - 0.75 * limp);
		vec2 across = vec2(-wind.y, wind.x);
		float long = 2.35 * flag;
		float a = hang + sin(t * 1.7) * 0.07 * (1.0 - limp);
		vec3 p = vec3(0.0, set_at * tall - UV.y * 0.82 * flag, 0.0);
		p.xz += wind * cos(a) * long * w;
		p.y -= (sin(a) + 0.1 * u * (1.0 - limp)) * long * w;
		p.xz += across * (wave * flag + limp * 0.12 * flag * sin(UV.y * 9.0 + u * 4.0) * u);
		VERTEX = p;
		fold = cos(t * 5.2 - u * 6.5 + UV.y * 0.9) * u * (1.0 - limp) + limp * cos(UV.y * 9.0 + u * 4.0) * 0.6;
		NORMAL = normalize(vec3(across.x, 0.0, across.y) - vec3(wind.x, 0.0, wind.y) * fold * 0.5 + vec3(0.0, 0.25, 0.0));
	} else if (UV2.x > 2.5) {
		VERTEX *= buried * mix(1.0, flag, 0.5);
	} else {
		VERTEX.xz *= thick;
		VERTEX.y *= tall;
	}
	float up = max(VERTEX.y, 0.0) / (5.4 * tall);
	VERTEX.xz += bend * up * up * tall;
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (dot(NORMAL, VIEW) < -0.1) NORMAL = -NORMAL;
	vec3 c;
	METALLIC = 0.0; ROUGHNESS = 0.85; SPECULAR = 0.3;
	float own = 1.0;
	if (UV2.x > 3.5) {
		// swallow tails; torn ones have lost more
		float cut = abs(UV.y - 0.5) * 2.0;
		float end = 1.0 - (1.0 - cut) * 0.3 - torn * (0.12 + 0.13 * sin(UV.y * 31.0) + 0.1 * sin(UV.y * 73.0));
		if (UV.x > end) discard;
		if (torn > 0.5 && length((UV - vec2(0.52, 0.38)) * vec2(2.4, 1.0)) < 0.1 + 0.03 * sin(atan(UV.y - 0.38, UV.x - 0.52) * 5.0)) discard;
		c = dye;
		float aa = fwidth(UV.y) + 0.01;
		float edge = smoothstep(0.38 - aa, 0.38 + aa, abs(UV.y - 0.5));
		vec2 q = (UV - vec2(0.27, 0.5)) * vec2(2.35 / 0.82, 1.0) * 2.7;
		float r = length(q), ray = abs(fract(atan(q.y, q.x) * 8.0 / 6.28318) - 0.5) * 2.0;
		float s = star * (1.0 - smoothstep(-0.06, 0.06, r - mix(0.28, 0.95, pow(ray, 1.4))));
		c = mix(c, trim, max(edge, s));
		c *= 1.0 + 0.32 * fold;
		c = mix(c, c * vec3(0.5, 0.42, 0.34), torn * smoothstep(0.35, 0.9, UV.x) * 0.7);
		own = 1.25;
	} else if (UV2.x > 2.5) { c = mix(earth, vec3(0.16, 0.09, 0.05), 0.75) * (0.5 + 0.5 * UV.x); ROUGHNESS = 1.0; SPECULAR = 0.0; own = 0.2; }
	else if (UV2.x > 1.5) c = vec3(0.3, 0.07, 0.05);
	else if (UV2.x > 0.5) { c = vec3(0.86, 0.56, 0.16); METALLIC = 0.6; ROUGHNESS = 0.3; }
	else c = vec3(0.36, 0.215, 0.11) * (0.85 + 0.3 * fract(sin(floor(UV.y * 40.0) * 12.99) * 437.5));
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
	// the same little light of their own that the men have from high up, so it is found in the dark too
	EMISSION = ALBEDO * own * mix(0.12, max(fill, 0.22), smoothstep(10.0, 34.0, length(VERTEX)));
}
