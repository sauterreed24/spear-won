shader_type canvas_item;
// fired clay and glaze under the painted map: grain, a few hair cracks and a soft shine from the upper left

float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = UV / TEXTURE_PIXEL_SIZE / 1000.0;
	float grain = n(p * 420.0) * 0.6 + n(p * 150.0) * 0.4;
	float blot = n(p * 5.0) * 0.6 + n(p * 13.0) * 0.4;
	float lum = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	c.rgb *= 0.88 + grain * 0.10 + blot * 0.13;
	float crack = abs(n(p * 6.0 + n(p * 21.0) * 0.6) - 0.5);
	c.rgb *= mix(0.72, 1.0, smoothstep(0.0, 0.004, crack));
	float shine = smoothstep(0.9, 0.0, distance(UV, vec2(0.24, 0.16)));
	c.rgb += vec3(1.0, 0.86, 0.68) * shine * shine * mix(0.075, 0.03, smoothstep(0.05, 0.4, lum));
	c.rgb *= 1.0 - 0.34 * smoothstep(0.45, 0.95, distance(UV, vec2(0.5)));
	COLOR = c;
}
