// Screen-door fade for trees, so they never hide the fight. A fragment is thinned out (by a fixed
// 4x4 dither, which needs no blending and works on the web renderer) when it is close to the
// camera, or inside a cylinder around the line from the camera to the point it looks at
// (focus_pt, set every frame by the camera; its default, far below the world, means "not set").
// Shadow passes are left alone: the shadow stays whole.
// From the height orders are given at, whatever stands between the eye and a company (or a hex with an order on it)
// opens up as well, and only there: see men_behind.

global uniform vec3 focus_pt;
uniform sampler2D cell_tex : filter_nearest, repeat_disable;   // the orders on the hexes (hexgrid.gdshaderinc)
uniform vec2 cell_map = vec2(0.0);                             // columns and rows; 0 = no orders to look for


const float SEE_NEAR = 6.0;     // fade anything this close to the lens
const float SEE_LEAVES = 0.9;   // of a crown in front of a company this much goes: enough is left to say a tree stands there
const float SEE_RADIUS = 7.0;   // and anything this near the camera-to-focus line

float see_through_amount_r(vec3 wp, vec3 cam, float radius, float strength) {
	float dc = length(wp - cam);
	float near = 1.0 - smoothstep(SEE_NEAR - 2.5, SEE_NEAR, dc);
	if (focus_pt.y < -20000.0 && radius < SEE_RADIUS) near = 0.0;      // a film down among the walls (PieceFilm): stone stays stone
	vec3 seg = focus_pt - cam;
	float l2 = dot(seg, seg);
	float cyl = 0.0;
	if (l2 > 1.0 && focus_pt.y > -1000.0) {
		float t = dot(wp - cam, seg) / l2;
		vec3 q = cam + seg * clamp(t, 0.0, 1.0);
		float r = length(wp - q);
		// only in front of the focus, never the trees behind the fight
		float along = step(0.0, t) * (1.0 - smoothstep(0.88, 1.02, t));
		cyl = (1.0 - smoothstep(radius - 1.2, radius, r)) * along * strength;
	}
	return max(near, cyl);
}

float see_through_amount(vec3 wp, vec3 cam) { return see_through_amount_r(wp, cam, SEE_RADIUS, 1.0); }

// the fixed 4x4 pattern (Bayer thresholds): true if this pixel goes when `a` of them should
bool thinned(float a, vec2 frag) {
	if (a <= 0.0) return false;
	ivec2 p = ivec2(frag) % 4;
	const float B[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return a > (B[p.x + p.y * 4] + 0.5) / 16.0;
}

// true if this fragment should be dropped; buildings pass a narrower, lighter cut than trees
bool see_through_cut_r(vec3 wp, vec3 cam, vec2 frag, mat4 proj, float radius, float strength) {
	if (proj[3][3] > 0.5) return false;   // orthographic: a shadow map, keep it whole
	float a = see_through_amount_r(wp, cam, radius, strength);
	if (a <= 0.0) return false;
	return thinned(a, frag);
}

bool see_through_cut(vec3 wp, vec3 cam, vec2 frag, mat4 proj) {
	return see_through_cut_r(wp, cam, frag, proj, SEE_RADIUS, 1.0);
}

// Which ground has somebody on it, or an order laid on it (Field._see_men): r = how clear the view of it should be,
// b = what r was a moment ago, g = the height of the ground as a share of sight_h. One texel a metre.
uniform sampler2D sight_tex : filter_linear, repeat_disable;
uniform vec4 sight_rect = vec4(0.0);     // x, z of its corner and 1 / its size; nothing there = nobody to look for
uniform float sight_h = 40.0;
uniform float sight_k = 1.0;             // how far the change from b to r has come

// How much a point hides men from this eye, 0 to 1: the line of sight is followed on through it to breast height over
// the ground behind, and the map says who stands there. `g` is a first guess at the height of that ground, and comes
// back as the true one. Down among the men, and in a film, nothing opens: a wall is a wall there.
float men_behind(vec3 wp, vec3 cam, inout float g) {
	if (sight_rect.z <= 0.0 || focus_pt.y < -20000.0) return 0.0;
	vec3 d = wp - cam;
	if (d.y > -0.12 * length(d)) return 0.0;
	vec2 run = d.xz / -d.y;
	vec3 s;
	// the ground beyond may lie higher or lower than here: each look at it brings the guess nearer
	for (int i = 0; i < 3; i++) {
		vec2 p = wp.xz + run * max(wp.y - g - 1.0, 0.0);
		s = textureLod(sight_tex, (p - sight_rect.xy) * sight_rect.zw, 0.0).rgb;
		g = i == 0 ? s.g * sight_h : mix(g, s.g * sight_h, 0.6);
	}
	return mix(s.b, s.r, sight_k) * smoothstep(4.5, 9.0, cam.y - g);
}

// 1 for a tree whose foot is on a hex with an order laid on it, else 0: those are drawn small, so the hex shows
float over_order(vec2 foot) {
	if (cell_map.x < 0.5) return 0.0;
	const float R = 2.6;
	float hw = 1.7320508 * R;
	float r = foot.y / (1.5 * R);
	float q = foot.x / hw - r * 0.5;
	vec3 c = vec3(q, -q - r, r);
	vec3 rc = round(c);
	vec3 d = abs(rc - c);
	if (d.x > d.y && d.x > d.z) rc.x = -rc.y - rc.z;
	else if (d.y <= d.z) rc.z = -rc.x - rc.y;
	int row = int(rc.z);
	int col = int(rc.x) + (row - (row & 1)) / 2;
	if (row < 0 || col < 0 || float(col) >= cell_map.x || float(row) >= cell_map.y) return 0.0;
	vec4 t = texelFetch(cell_tex, ivec2(col, row), 0);
	return t.r + t.g > 0.001 ? 1.0 : 0.0;
}

// a tree that has been brought down lies on the ground, so it hides nobody and none of this is for it
bool felled(mat4 at) { return at[1].y < 0.6 * length(at[1].xyz); }

// How small a tree is drawn: where an order lies on its hex, and in the middle of a fight (Field._fights).
float tree_size(vec2 foot) {
	float k = over_order(foot);
	if (sight_rect.z > 0.0) {
		vec2 uv = (foot - sight_rect.xy) * sight_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			int a = int(texelFetch(sight_tex, ivec2(uv * vec2(textureSize(sight_tex, 0))), 0).a * 255.0 + 0.5);
			k = max(k, mix(a >= 240 ? 1.0 : 0.0, (a & 15) == 15 ? 1.0 : 0.0, sight_k));
		}
	}
	return 1.0 - 0.56 * k;
}
