shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

// Every puff, spark, chip and flame of a battle in one draw. Nothing is moved from the script after it is
// thrown: each quad's transform carries its launch (velocity; start, life, size; fall, drag, picture + turn)
// and this works out where it is by now. A quad waiting for its moment, or spent, is folded to nothing.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun = vec3(1.0);
global uniform float crowd_time;
varying vec4 col;
varying float add;

void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 lf = MODEL_MATRIX[1].xyz;
	vec3 ph = MODEL_MATRIX[2].xyz;
	float t = crowd_time - lf.x;
	float k = t / max(lf.y, 0.01);
	float cell = floor(ph.z), turn = fract(ph.z) * 6.28318;
	float go = ph.y > 0.01 ? (1.0 - exp(-ph.y * max(t, 0.0))) / ph.y : t;
	vec3 at = MODEL_MATRIX[3].xyz + vel * go + vec3(0.0, 0.5 * ph.x * t * t, 0.0);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float size = lf.z;
	vec2 c = VERTEX.xy;
	float a = 1.0;
	bool streak = cell > 4.5 && cell < 5.5;
	if (streak) {
		vec3 now = (VIEW_MATRIX * vec4(vel * exp(-ph.y * t) + vec3(0.0, ph.x * t, 0.0), 0.0)).xyz;
		vec2 d = normalize(now.xy + vec2(0.0001));
		c = vec2(d.y, -d.x) * c.x * 0.9 + d * c.y * clamp(length(now.xy) * 0.35, 0.8, 2.6);
		a = 1.0 - k * k;
	} else {
		bool puff = cell < 3.5;
		float r = turn + (puff ? t * 0.35 * (turn > 3.14 ? 1.0 : -1.0) : cell > 6.5 ? t * 9.0 : 0.0);
		c = vec2(c.x * cos(r) - c.y * sin(r), c.x * sin(r) + c.y * cos(r));
		if (cell > 5.5 && cell < 6.5) c = VERTEX.xy * vec2(turn > 3.14 ? 1.0 : -1.0, 1.0);
		if (puff) size *= mix(0.45, 1.5, 1.0 - (1.0 - k) * (1.0 - k));
		a = puff ? smoothstep(0.0, 0.12, k) * pow(1.0 - clamp(k, 0.0, 1.0), 1.3) : cell > 6.5 ? 1.0 - smoothstep(0.8, 1.0, k) : smoothstep(0.0, 0.1, k) * (1.0 - k);
	}
	if (k < 0.0 || k > 1.0) size = 0.0;
	// bring it toward the eye by its own size, so the ground under a puff doesn't cut a hard line through it
	v += normalize(-v) * min(size * 0.45, 1.2);
	VERTEX = v + vec3(c * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	UV = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + vec2(UV.x, UV.y) * 0.98 + 0.01) / vec2(4.0, 2.0);
	add = cell > 3.5 && cell < 6.5 ? 1.0 : 0.0;
	col = vec4(COLOR.rgb * (add > 0.5 ? vec3(1.0) : sun), COLOR.a * a);
}

void fragment() {
	vec4 s = texture(sheet, UV);
	float a = s.a * col.a;
	// sparks and flame burn past white where there is bloom to catch it
	ALBEDO = col.rgb * s.r * (1.0 + add * 0.9);
	ALPHA = a;
}
