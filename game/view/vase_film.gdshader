shader_type canvas_item;
// the opening's picture as fired clay: the king's fever bends it, the glaze has grain and hair cracks, and at the end
// it gives way to the real beach from the spear's point outward

uniform float fever = 0.0;          // 0 still, 1 the worst of it
uniform float now = 0.0;
uniform float wipe = -1.0;          // how far the paint has gone from `from`, in screen heights
uniform vec2 from = vec2(0.5);
uniform float aspect = 1.78;
uniform float dull = 0.0;           // the light going out of the room

float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	vec2 uv = UV;
	if (fever > 0.001) {
		uv.x += (sin(p.y * 15.0 + now * 1.7) + sin(p.y * 31.0 - now * 2.3) * 0.5) * 0.0036 * fever;
		uv.y += (sin(p.x * 11.0 - now * 1.3) + sin(p.x * 23.0 + now * 1.9) * 0.5) * 0.0032 * fever;
	}
	vec3 c = texture(TEXTURE, uv).rgb;
	float blot = n(p * 4.0) * 0.6 + n(p * 11.0) * 0.4;
	c *= 0.90 + n(p * 330.0) * 0.08 + blot * 0.09;
	float crack = abs(n(p * 5.0 + n(p * 17.0) * 0.6) - 0.5);
	c *= mix(0.80, 1.0, smoothstep(0.0, 0.0035, crack));
	float shine = smoothstep(0.9, 0.0, distance(p, vec2(0.42, 0.12)));
	c += vec3(1.0, 0.86, 0.68) * shine * shine * 0.035;
	c *= 1.0 - 0.30 * smoothstep(0.5, 1.05, distance(UV, vec2(0.5)) * 1.3);
	c *= 1.0 - dull;
	float a = 1.0;
	if (wipe > -0.5) {
		vec2 f = vec2(from.x * aspect, from.y);
		float d = distance(p, f) + (n(p * 7.0) - 0.5) * 0.16 + (n(p * 40.0) - 0.5) * 0.045;
		a = smoothstep(wipe - 0.012, wipe + 0.012, d);
		// the edge of the paint lifts, and is bare clay for a moment
		c = mix(c, vec3(0.82, 0.46, 0.23), (1.0 - smoothstep(0.0, 0.07, d - wipe)) * 0.75);
	}
	COLOR = vec4(c, a);
}
