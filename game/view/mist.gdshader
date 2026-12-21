shader_type spatial;
// River mist: horizontal sheets stacked a little apart over the low ground. Each sheet's vertex alpha
// says how far it lies over water and above the ground (so it fades into the banks instead of cutting
// them), and drifting noise breaks it into banks and wisps. Thinned close to the camera so a close-up
// is never lost in it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.8, 0.78, 0.76, 1.0);
uniform float density = 0.34;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float L = UV.x;
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * 0.018 + vec2(TIME * 0.006, TIME * 0.002) + L * 0.37).r;
	float n2 = texture(noise_tex, p * 0.05 - vec2(TIME * 0.011, -TIME * 0.004) + L * 0.71).g;
	float k = smoothstep(0.38, 0.85, n * 0.7 + n2 * 0.5);
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float near = smoothstep(6.0, 18.0, dist);
	ALBEDO = tint.rgb;
	ALPHA = COLOR.a * k * density * near * (1.0 - L * 0.22);
}
