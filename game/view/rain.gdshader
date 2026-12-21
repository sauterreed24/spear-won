shader_type spatial;
// Rain: a few thousand streaks living in a box that follows the camera. Each streak's place in the box
// comes from its custom data; it falls and drifts with time and wraps round the box, so nothing moves
// on the CPU but the box's centre.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, world_vertex_coords;

uniform vec3 center = vec3(0.0);
uniform vec3 box = vec3(48.0, 26.0, 48.0);
uniform float speed = 17.0;
uniform vec2 wind = vec2(2.0, 1.0);
uniform vec4 tint : source_color = vec4(0.75, 0.8, 0.9, 0.25);

varying float fade;

void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	vec3 origin = center - box * 0.5;
	float sp = speed * (0.8 + 0.4 * c.w);
	vec3 p = c.xyz * box;
	p.y = mod(p.y - TIME * sp, box.y) + origin.y;
	p.xz = mod(p.xz + wind * TIME * (0.8 + 0.4 * c.w) - origin.xz, box.xz) + origin.xz;
	vec3 fall = normalize(vec3(wind.x, -sp, wind.y));
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - p);
	vec3 side = normalize(cross(fall, to_cam));
	VERTEX = p + side * VERTEX.x + (-fall) * VERTEX.y;
	float d = length(CAMERA_POSITION_WORLD - p);
	fade = smoothstep(3.0, 9.0, d) * (1.0 - smoothstep(40.0, 60.0, d));
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (1.0 - x) * smoothstep(0.0, 0.3, y) * (1.0 - smoothstep(0.7, 1.0, y)) * fade;
}
