shader_type spatial;
// Placeholder sea for R2: turquoise shallows, gentle moving ripples, a sheen toward the sun.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform vec4 shallow : source_color = vec4(0.36, 0.72, 0.70, 0.62);
uniform vec4 deep : source_color = vec4(0.10, 0.32, 0.45, 0.92);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ripple(vec2 p, float t) {
	return sin(p.x * 0.9 + t * 1.1) * 0.5 + sin(p.y * 1.3 - t * 0.8 + p.x * 0.4) * 0.5 + sin((p.x + p.y) * 2.7 + t * 1.7) * 0.25;
}

void fragment() {
	float t = TIME;
	vec2 p = wpos.xz;
	float r = ripple(p, t);
	float e = 0.2;
	float dx = ripple(p + vec2(e, 0.0), t) - r;
	float dz = ripple(p + vec2(0.0, e), t) - r;
	vec3 n = normalize(vec3(-dx * 0.25, 1.0, -dz * 0.25));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float far = clamp((wpos.z - 30.0) / 40.0, 0.0, 1.0);
	vec4 c = mix(shallow, deep, far);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
