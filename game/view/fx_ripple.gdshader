shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// a ring that runs out over the ground from a word of command, thin and soon gone
uniform vec4 tone : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform float t = 0.0;
uniform float inward = 0.0;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += normalize(-VERTEX) * 0.25;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float r = UV.x;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float s = t * 1.35 - float(i) * 0.17;
		float at = inward > 0.5 ? 1.0 - 0.65 * s : 0.35 + 0.65 * s;
		float w = mix(0.026, 0.045, clamp(s, 0.0, 1.0));
		float d = (r - at) / w;
		float on = step(0.0, s) * step(s, 1.0) * pow(1.0 - clamp(s, 0.0, 1.0), 0.6);
		// a bright edge with a soft wake behind it
		a += on * (exp(-d * d) + 0.35 * step(r, at) * exp(d * 0.35)) * (1.0 - 0.28 * float(i));
	}
	// broken up like light on dust, not a drawn circle
	a *= 0.8 + 0.2 * sin(UV.y * 75.0 + r * 21.0) * sin(UV.y * 31.0 - r * 9.0);
	ALBEDO = tone.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * tone.a * smoothstep(1.0, 0.9, r);
}
