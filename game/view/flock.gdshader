shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Pigeons put up out of a wood by men who shouldn't be in it. They burst out, wheel over the trees and drop back in,
// and a few seconds later something puts them up again. Each bird is one instance: INSTANCE_CUSTOM is its phase, how
// wide it flies, how high, and its pace. The wings are the two far corners of the mesh (UV.x -1 and 1, 0 on the body).
uniform float at = 0.0;          // seconds since they first went up
uniform vec3 tone : source_color = vec3(0.9, 0.88, 0.84);      // rock doves, pale enough to show against the leaves
uniform float big = 1.0;
varying float lit;

void vertex() {
	vec4 b = INSTANCE_CUSTOM;
	float t = max(at - b.x * 0.55, 0.0);
	float c = mod(t, 8.5);
	float up = smoothstep(0.0, 1.5, c) * (1.0 - smoothstep(6.2, 7.6, c));
	float out_ = smoothstep(0.0, 1.0, c) * (1.0 - smoothstep(6.0, 7.6, c));
	float turn = b.x * 6.2831 + c * (0.75 + 0.35 * b.w) * (b.x > 0.85 ? -1.0 : 1.0);
	float r = out_ * (2.0 + 4.6 * b.y) * (0.85 + 0.15 * sin(c * 1.7 + b.w * 9.0));
	vec3 p = vec3(cos(turn) * r, up * (5.6 + 4.2 * b.z) + 0.6 * sin(c * 2.1 + b.w * 20.0) * up, sin(turn) * r);
	vec3 fwd = normalize(vec3(-sin(turn), 0.55 * (1.0 - smoothstep(0.0, 1.5, c)) - 0.5 * smoothstep(6.0, 7.0, c), cos(turn)));
	vec3 side = normalize(cross(fwd, vec3(0.0, 1.0, 0.0)));
	vec3 over = cross(side, fwd);
	float beat = sin(at * (17.0 + 5.0 * b.w) + b.x * 40.0) * mix(0.85, 0.5, smoothstep(1.0, 2.5, c));
	float s = big * step(0.02, up);
	VERTEX = p + (side * VERTEX.x + fwd * VERTEX.z + over * abs(UV.x) * beat * 0.55) * s;
	lit = 0.75 + 0.5 * abs(UV.x) * beat;
}

void fragment() { ALBEDO = mix(tone, vec3(0.2, 0.2, 0.24), smoothstep(0.62, 0.95, abs(UV.x))) * lit; }
