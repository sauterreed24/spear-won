// Shared by the ground and the sea: find the hex under a world point, draw the soft grid and the
// move/target/path overlays straight onto the surface. Field fills cell_tex (one texel per cell:
// overlay colour and strength) and cell_info (r = this cell shows the grid).

uniform sampler2D cell_tex : filter_nearest, repeat_disable;
uniform sampler2D cell_info : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(20.0, 12.0);
uniform float hex_r = 2.6;
uniform float grid_strength = 0.3;

// local: offset from the hex centre; returns the cell's (col, row), which may lie outside the map
ivec2 hex_locate(vec2 p, out vec2 local) {
	float hw = 1.7320508 * hex_r;
	float r = p.y / (1.5 * hex_r);
	float q = p.x / hw - r * 0.5;
	vec3 c = vec3(q, -q - r, r);
	vec3 rc = round(c);
	vec3 d = abs(rc - c);
	if (d.x > d.y && d.x > d.z) {
		rc.x = -rc.y - rc.z;
	} else if (d.y > d.z) {
		rc.y = -rc.x - rc.z;
	} else {
		rc.z = -rc.x - rc.y;
	}
	vec2 ctr = vec2(hw * (rc.x + rc.z * 0.5), 1.5 * hex_r * rc.z);
	local = p - ctr;
	int rq = int(rc.x);
	int rr = int(rc.z);
	return ivec2(rq + (rr - (rr & 1)) / 2, rr);
}

// distance from a point inside a pointy-top hex to its nearest edge
float hex_edge(vec2 local) {
	float hw = 1.7320508 * hex_r;
	float dh = max(abs(local.x), max(abs(local.x * 0.5 + local.y * 0.8660254), abs(-local.x * 0.5 + local.y * 0.8660254)));
	return hw * 0.5 - dh;
}

bool cell_ok(ivec2 cr) {
	return cr.x >= 0 && cr.y >= 0 && float(cr.x) < map_size.x && float(cr.y) < map_size.y;
}

// rgb = colour to lay over the surface, a = how much. grid_fade: 0 hides the grid (close-ups).
vec4 hex_overlay(vec2 p, float grid_fade) {
	vec2 local;
	ivec2 cr = hex_locate(p, local);
	if (!cell_ok(cr)) return vec4(0.0);
	float e = hex_edge(local);
	float fw = max(fwidth(e), 1e-4);
	vec4 res = vec4(0.0);
	float g = texelFetch(cell_info, cr, 0).r;
	if (g > 0.5) {
		float w = 0.035 + fw * 0.6;
		float line = 1.0 - smoothstep(w, w + fw * 1.5, e);
		res = vec4(0.09, 0.06, 0.03, line * grid_strength * grid_fade);
	}
	vec4 ov = texelFetch(cell_tex, cr, 0);
	if (ov.a > 0.003) {
		// a tinted fill with a gap at the border so neighbours read apart, and a brighter rim
		float inside = smoothstep(0.10, 0.10 + fw * 1.5 + 0.03, e);
		float rim = inside * (1.0 - smoothstep(0.24, 0.62, e));
		float a = ov.a * (0.78 * inside + 0.9 * rim);
		a = clamp(a, 0.0, 0.95);
		res.rgb = mix(res.rgb, ov.rgb, a / max(a + res.a * (1.0 - a), 1e-4));
		res.a = a + res.a * (1.0 - a);
	}
	return res;
}
