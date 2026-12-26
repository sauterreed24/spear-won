shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The edge a company stands inside: a thin painted line in the army's colour with a dark keyline under it, and
// a soft wash fading inward. The front is marked so a glance tells which way they face. UV.y runs 0 inside to
// 1 outside, UV.x is 1 on the front edge.
uniform vec3 army : source_color;
uniform float chosen = 0.0;
uniform float beckon = 0.0;             // their tile at the side of the screen is being pointed at
uniform float fade = 1.0;
uniform float wash_k = 0.32;            // how much of the colour lies on the ground inside the line
uniform vec4 glow = vec4(0.0);
global uniform float crowd_time;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// a hand's breadth toward the eye, so ripples in the ground don't break the line
	VERTEX += normalize(-VERTEX) * 0.22;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float aa = max(fwidth(UV.y), 0.004);
	float front = smoothstep(0.5, 1.0, UV.x);
	float wide = mix(0.19, 0.25, front) + 0.05 * chosen;
	float mid = 0.74;
	float line = smoothstep(wide + aa, wide - aa * 0.5, abs(UV.y - mid));
	float key = smoothstep(wide + 0.09 + aa, wide + 0.02, abs(UV.y - mid));
	float wash = smoothstep(0.0, mid, UV.y) * step(UV.y, mid) * (wash_k + 0.2 * chosen + 0.4 * glow.a);
	vec3 c = mix(army, vec3(1.0, 0.86, 0.5), chosen * (0.55 + 0.25 * sin(crowd_time * 4.0)));
	c = mix(c, glow.rgb, glow.a);
	c = mix(c, vec3(1.0), beckon * 0.75);
	wash = max(wash, beckon * 0.45 * step(UV.y, mid));
	line = max(line, beckon * smoothstep(wide + 0.1 + aa, wide + 0.05, abs(UV.y - mid)));
	float a = max(wash, key * 0.62);
	ALBEDO = mix(mix(c, vec3(0.02, 0.012, 0.01), key * step(wash, key * 0.5)), c, line);
	ALPHA = clamp(max(a, line * 0.95), 0.0, 1.0) * fade;
}
