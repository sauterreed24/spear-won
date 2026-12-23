shader_type spatial;
render_mode cull_disabled;

// The enemy general's standard in one draw: pole, gilding and two long ribbons that fly the way he is looking.
// UV2.x: 0 wood, 1 gilding, 2 ribbon (UV.x along it, UV.y across, UV2.y which of the two, -1 or 1). StandardNode sets
// the rest. The ribbons are tilted against each other, so one of them always shows its face, from above too.
uniform float tall = 1.0;
uniform float thick = 1.0;
uniform float flag = 1.0;
uniform float tie = 4.2;                      // how high on the pole they are tied
uniform vec3 way = vec3(0.0, 0.0, -1.0);      // where he looks, level with the ground, in the standard's own space
uniform vec3 sky = vec3(0.0, 1.0, 0.0);       // straight up, in the same space
uniform float limp = 1.0;                     // 1 hanging down the pole, 0 pointing
uniform vec3 dye : source_color = vec3(0.7, 0.1, 0.08);
uniform vec3 trim : source_color = vec3(0.95, 0.72, 0.28);
uniform float fill = 0.3;
global uniform float crowd_time;
varying float fold;

void vertex() {
	fold = 0.0;
	if (UV2.x > 1.5) {
		float u = UV.x;
		float t = crowd_time + UV2.y * 0.7;
		vec3 side = normalize(cross(sky, way));
		float a = mix(0.05 + 0.03 * sin(t * 1.3), 1.42, smoothstep(0.0, 1.0, limp));
		float slack = 1.0 - 0.7 * limp;
		vec3 along = way * cos(a) - sky * sin(a);
		vec3 over = way * sin(a) + sky * cos(a);
		float wave = (sin(t * 4.6 - u * 7.0) * 0.12 + sin(t * 2.7 - u * 3.9) * 0.07) * u * slack;
		vec3 p = vec3(0.0, tie * tall, 0.0) + along * u * 3.0 * flag * (1.0 - 0.2 * limp);
		p += side * wave * flag * 1.4 + over * wave * flag * 0.5 * UV2.y;
		float tilt = UV2.y * mix(0.78, 0.35, limp);
		vec3 wide = side * cos(tilt) + over * sin(tilt);
		p += wide * (UV.y - 0.5) * 0.62 * flag * (1.0 - 0.72 * u);
		VERTEX = p;
		fold = cos(t * 4.6 - u * 7.0) * u * slack;
		NORMAL = normalize(cross(along, wide) + along * fold * 0.35);
	} else {
		VERTEX.xz *= thick;
		VERTEX.y *= tall;
		if (UV2.x > 0.5) {
			// the gilding keeps its shape: it grows about its own middle
			VERTEX.xz = VERTEX.xz / thick * mix(thick, flag, 0.6);
		}
	}
}

void fragment() {
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	vec3 c;
	METALLIC = 0.0; ROUGHNESS = 0.85; SPECULAR = 0.3;
	float own = 1.0;
	if (UV2.x > 1.5) {
		// the end is cut to a point: it says where, like a finger
		if (abs(UV.y - 0.5) * 2.0 > (1.0 - UV.x) * 7.0) discard;
		float aa = fwidth(UV.y) + 0.01;
		float edge = smoothstep(0.34 - aa, 0.34 + aa, abs(UV.y - 0.5));
		float bar = step(0.055, UV.x) * step(UV.x, 0.1) + step(0.87, UV.x);
		c = mix(dye, trim, max(edge, bar));
		c *= 1.0 + 0.3 * fold;
		own = 1.7;
	} else if (UV2.x > 0.5) { c = vec3(0.9, 0.62, 0.2); METALLIC = 0.55; ROUGHNESS = 0.3; own = 1.4; }
	else c = vec3(0.4, 0.25, 0.13);
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
	EMISSION = ALBEDO * own * mix(0.12, max(fill, 0.24), smoothstep(10.0, 34.0, length(VERTEX)));
#ifdef OVER
	if (UV2.x < 0.5) discard;       // the pole itself stays behind the wall
	ALPHA = 0.5;
#endif
}
