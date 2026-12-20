shader_type spatial;
// Dry grass and stubble tufts: blades bend in a slow breeze, dark at the root and sun-bleached at the
// tip. Drawn as one MultiMesh; INSTANCE_CUSTOM.rgb is each tuft's colour, .a a random phase.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_disabled;

uniform float fade_start = 70.0;
uniform float fade_end = 110.0;
uniform vec3 root_col : source_color = vec3(0.30, 0.28, 0.16);

varying vec3 tuft_col;
varying float hgt;

void vertex() {
	hgt = UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = INSTANCE_CUSTOM.a * 6.2831;
	float sway = sin(TIME * 1.3 + wp.x * 0.35 + wp.z * 0.2 + ph) * 0.5 + sin(TIME * 2.9 + wp.x * 1.1 + ph) * 0.18;
	VERTEX.x += sway * 0.07 * hgt * hgt;
	VERTEX.z += sway * 0.04 * hgt * hgt;
	// far away the tufts sink into the ground rather than pop out
	float d = length(wp - CAMERA_POSITION_WORLD);
	VERTEX.y *= 1.0 - smoothstep(fade_start, fade_end, d);
	tuft_col = INSTANCE_CUSTOM.rgb;
	// blades catch the light like the ground beneath them
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
}

void fragment() {
	ALBEDO = mix(root_col, tuft_col, smoothstep(0.0, 0.8, hgt));
	ROUGHNESS = 0.9;
	BACKLIGHT = tuft_col * 0.25;
	AO = mix(0.55, 1.0, hgt);
	AO_LIGHT_AFFECT = 0.3;
}
