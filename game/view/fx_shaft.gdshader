shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;

// Every arrow, javelin and slingstone in one draw. The transform carries the flight: the way from bow to mark;
// start, time in the air, height of the arc; length, thickness, how long it stays where it struck.
uniform vec3 sun = vec3(1.0);
global uniform float crowd_time;
varying vec3 tone;

void vertex() {
	vec3 way = MODEL_MATRIX[0].xyz;
	vec3 fl = MODEL_MATRIX[1].xyz;
	vec3 sh = MODEL_MATRIX[2].xyz;
	float t = crowd_time - fl.x;
	float k = clamp(t / max(fl.y, 0.01), 0.0, 1.0);
	vec3 at = MODEL_MATRIX[3].xyz + way * k + vec3(0.0, sin(k * 3.14159) * fl.z, 0.0);
	vec3 dir = normalize(way + vec3(0.0, cos(k * 3.14159) * 3.14159 * fl.z, 0.0));
	vec3 side = normalize(cross(dir, abs(dir.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(side, dir);
	float depth = max(0.1, -(VIEW_MATRIX * vec4(at, 1.0)).z);
	// never thinner than the screen can draw, a little longer while it is in the air
	float thick = max(sh.y, depth * 1.1 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (k < 1.0 ? 1.5 : 1.0));
	float len = sh.x * (k < 1.0 ? 1.25 : 1.0);
	// a stuck shaft quivers for a moment
	float q = k >= 1.0 ? exp(-(t - fl.y) * 7.0) * sin((t - fl.y) * 60.0) * 0.12 : 0.0;
	vec3 p = at + dir * (VERTEX.z - (k < 1.0 ? 0.5 : 0.9)) * len + (side * VERTEX.x + up * (VERTEX.y + q * (1.0 - VERTEX.z) * len / thick)) * thick;
	if (t < 0.0 || t > fl.y + sh.z) p = at;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	tone = mix(COLOR.rgb, vec3(0.75, 0.72, 0.66), UV.x) * (0.75 + 0.25 * UV.y) * sun;
}

void fragment() { ALBEDO = tone; }
