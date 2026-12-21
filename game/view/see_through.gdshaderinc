// Screen-door fade for trees, so they never hide the fight. A fragment is thinned out (by a fixed
// 4x4 dither, which needs no blending and works on the web renderer) when it is close to the
// camera, or inside a cylinder around the line from the camera to the point it looks at
// (focus_pt, set every frame by the camera; its default, far below the world, means "not set").
// Shadow passes are left alone: the shadow stays whole.

global uniform vec3 focus_pt;

const float SEE_NEAR = 6.0;     // fade anything this close to the lens
const float SEE_RADIUS = 7.0;   // and anything this near the camera-to-focus line

float see_through_amount_r(vec3 wp, vec3 cam, float radius, float strength) {
	float dc = length(wp - cam);
	float near = 1.0 - smoothstep(SEE_NEAR - 2.5, SEE_NEAR, dc);
	vec3 seg = focus_pt - cam;
	float l2 = dot(seg, seg);
	float cyl = 0.0;
	if (l2 > 1.0 && focus_pt.y > -1000.0) {
		float t = dot(wp - cam, seg) / l2;
		vec3 q = cam + seg * clamp(t, 0.0, 1.0);
		float r = length(wp - q);
		// only in front of the focus, never the trees behind the fight
		float along = step(0.0, t) * (1.0 - smoothstep(0.88, 1.02, t));
		cyl = (1.0 - smoothstep(radius - 2.5, radius, r)) * along * strength;
	}
	return max(near, cyl);
}

float see_through_amount(vec3 wp, vec3 cam) { return see_through_amount_r(wp, cam, SEE_RADIUS, 0.92); }

// true if this fragment should be dropped; buildings pass a narrower, lighter cut than trees
bool see_through_cut_r(vec3 wp, vec3 cam, vec2 frag, mat4 proj, float radius, float strength) {
	if (proj[3][3] > 0.5) return false;   // orthographic: a shadow map, keep it whole
	float a = see_through_amount_r(wp, cam, radius, strength);
	if (a <= 0.0) return false;
	ivec2 p = ivec2(frag) % 4;
	int i = p.x + p.y * 4;
	// 4x4 Bayer thresholds
	const float B[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return a > (B[i] + 0.5) / 16.0;
}

bool see_through_cut(vec3 wp, vec3 cam, vec2 frag, mat4 proj) {
	return see_through_cut_r(wp, cam, frag, proj, SEE_RADIUS, 0.92);
}
