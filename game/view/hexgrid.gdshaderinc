// Shared by the ground and the sea: find the hex under a world point and draw the grid and the orders
// straight onto the surface. Field fills cell_tex (one texel a cell: which marks lie on it, as bits) and
// cell_info (r = this cell shows the grid).
//
// The grid is a fine line. Every hex a company can reach is its own filled tile with its own bright rim, so
// the places to go can be counted at a glance; one an enemy can strike next turn has a red bead in it. Targets wear an inset frame with strong
// corners, the way ahead is a ribbon from hex to hex, and it ends in a ring.

uniform sampler2D cell_tex : filter_nearest, repeat_disable;
uniform sampler2D cell_info : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(20.0, 12.0);
uniform float hex_r = 2.6;
uniform float grid_strength = 0.5;
uniform float lie_flat = 0.0;      // 1 in War: an order lies on the floor of its hex and does not climb the cliff behind it
uniform float mark_gain = 0.6;      // how bright a mark must shine to read as itself under this light

const int M_MOVE = 1;
const int M_ZONE = 2;
const int M_REACH = 4;
const int M_DANGER = 8;
const int M_TARGET = 16;
const int M_PATH = 32;
const int M_DEST = 64;
const int M_SEL = 128;
const int M_HOVER = 256;
const int M_INTENT = 512;
const int M_HELD = 1024;     // round a spear of ours: only the outer edge of all of them together is drawn
const int M_THROW = 2048;    // where the spear can be thrown: one patch with a soft edge, only faintly divided
const int M_RISK = 4096;     // an enemy could be at that hex next turn
const int M_RUN = 8192;      // a blow can be struck from here that can't be from the rest: the king's charge, his plan's weak side

const ivec2 HEX_DIR[6] = ivec2[6](ivec2(1, 0), ivec2(0, 1), ivec2(-1, 1), ivec2(-1, 0), ivec2(0, -1), ivec2(1, -1));
const vec2 HEX_N[6] = vec2[6](vec2(1.0, 0.0), vec2(0.5, 0.8660254), vec2(-0.5, 0.8660254), vec2(-1.0, 0.0), vec2(-0.5, -0.8660254), vec2(0.5, -0.8660254));

// local: offset from the hex centre; returns the cell's axial (q, r), which may lie outside the map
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
	local = p - vec2(hw * (rc.x + rc.z * 0.5), 1.5 * hex_r * rc.z);
	return ivec2(int(rc.x), int(rc.z));
}

ivec2 hex_offset(ivec2 ax) { return ivec2(ax.x + (ax.y - (ax.y & 1)) / 2, ax.y); }

// distance from a point inside a pointy-top hex to its nearest edge
float hex_edge(vec2 local) {
	float hw = 1.7320508 * hex_r;
	float dh = max(abs(local.x), max(abs(local.x * 0.5 + local.y * 0.8660254), abs(-local.x * 0.5 + local.y * 0.8660254)));
	return hw * 0.5 - dh;
}

bool cell_ok(ivec2 cr) {
	return cr.x >= 0 && cr.y >= 0 && float(cr.x) < map_size.x && float(cr.y) < map_size.y;
}

int cell_bits(ivec2 ax) {
	ivec2 cr = hex_offset(ax);
	if (!cell_ok(cr)) return 0;
	vec4 t = texelFetch(cell_tex, cr, 0);
	return int(t.r * 255.0 + 0.5) + int(t.g * 255.0 + 0.5) * 256;
}

void lay(inout vec4 res, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	float o = a + res.a * (1.0 - a);
	res.rgb = (c * a + res.rgb * res.a * (1.0 - a)) / max(o, 1e-4);
	res.a = o;
}

// a line of half-width w (metres) at distance d, never thinner on screen than a pixel or so
float hex_line(float d, float w, float px) {
	float ww = max(w, px * 0.6);
	return (1.0 - smoothstep(ww - px * 0.5, ww + px * 0.7, d)) * min(1.0, 0.35 + w / max(px * 0.6, 1e-4));
}

// how much of an order shows on this ground: all of it, or in War only what lies near the height its hex is stood on at
// (cell_info.g, as a share of FLOOR_M), so that no hex at the foot of a cliff is drawn up the face of it as a spike
const float FLOOR_M = 40.0;
float on_floor(vec3 p) {
	if (lie_flat < 0.5) return 1.0;
	vec2 local;
	ivec2 cr = hex_offset(hex_locate(p.xz, local));
	if (!cell_ok(cr)) return 1.0;
	return 1.0 - smoothstep(0.9, 1.7, p.y - texelFetch(cell_info, cr, 0).g * FLOOR_M);
}

// rgb = colour to lay over the surface, a = how much. grid_fade: 0 hides the grid (close-ups).
// px: the size of a screen pixel on the ground here, in metres
vec4 hex_overlay(vec2 p, float grid_fade, float px, float time) {
	vec2 local;
	ivec2 ax = hex_locate(p, local);
	ivec2 cr = hex_offset(ax);
	if (!cell_ok(cr)) return vec4(0.0);
	float e = hex_edge(local);
	vec4 res = vec4(0.0);
	int m = cell_bits(ax);
	if (texelFetch(cell_info, cr, 0).r > 0.5) {
		float line = hex_line(e, 0.016, px);
		if ((m & (M_MOVE | M_ZONE)) != 0) lay(res, vec3(0.85, 0.95, 1.0), line * 0.26);
		else lay(res, vec3(0.05, 0.035, 0.02), line * grid_strength * grid_fade);
	}
	if (m == 0) return res;

	// which sides look out of the reach, out of the danger, and where the path goes on
	float hw = 1.7320508 * hex_r;
	float d_bad = 9.0;
	float d_path = 9.0;
	bool in_move = (m & (M_MOVE | M_ZONE)) != 0;
	bool in_bad = (m & (M_DANGER | M_REACH)) != 0;
	bool in_path = (m & (M_PATH | M_DEST)) != 0;
	if (in_move || in_bad || in_path) {
		for (int k = 0; k < 6; k++) {
			int nm = cell_bits(ax + HEX_DIR[k]);
			float dk = hw * 0.5 - dot(local, HEX_N[k]);
			if ((nm & (M_DANGER | M_REACH)) == 0) d_bad = min(d_bad, dk);
			if (in_path && (nm & (M_PATH | M_DEST | M_SEL)) != 0) {
				float along = clamp(dot(local, HEX_N[k]), 0.0, hw * 0.5);
				d_path = min(d_path, length(local - HEX_N[k] * along));
			}
		}
	}
	if ((m & M_HELD) != 0) {
		float d_held = 9.0;
		for (int k = 0; k < 6; k++) {
			if ((cell_bits(ax + HEX_DIR[k]) & M_HELD) == 0) d_held = min(d_held, hw * 0.5 - dot(local, HEX_N[k]));
		}
		lay(res, vec3(0.93, 0.74, 0.3), 0.16 * exp(-d_held * 3.0) + 0.6 * hex_line(d_held, 0.035, px));
	}
	if ((m & M_THROW) != 0) {
		float d_out = 9.0;
		for (int k = 0; k < 6; k++) {
			if ((cell_bits(ax + HEX_DIR[k]) & M_THROW) == 0) d_out = min(d_out, hw * 0.5 - dot(local, HEX_N[k]));
		}
		// darkened a little first, so the pale lines and the beads read on bright sand as well as on grass
		lay(res, vec3(0.03, 0.07, 0.14), 0.13);
		lay(res, vec3(0.3, 0.62, 1.0), 0.10 + 0.22 * exp(-d_out * 1.5));
		lay(res, vec3(0.8, 0.92, 1.0), 0.24 * hex_line(e, 0.018, px));
		lay(res, vec3(0.62, 0.84, 1.0), 0.8 * hex_line(d_out, 0.05, px));
		if ((m & M_RISK) != 0 && (m & (M_PATH | M_DEST)) == 0) {
			float bead = length(local);
			lay(res, vec3(0.12, 0.02, 0.02), 0.75 * (1.0 - smoothstep(0.36 - px, 0.36 + px, bead)));
			lay(res, vec3(1.0, 0.27, 0.17), 1.0 - smoothstep(0.24 - px, 0.24 + px, bead));
		}
	}
	if (in_bad) {
		vec3 c = vec3(1.0, 0.16, 0.08);
		float hatch = 0.5 + 0.5 * smoothstep(-0.2, 0.2, sin((p.x + p.y) * 4.2));
		lay(res, c, 0.11 * hatch + 0.24 * exp(-d_bad * 2.6) + 0.75 * hex_line(d_bad, 0.05, px));
	}
	if (in_move) {
		// a tile set a little inside its hex, so there is a clear seam between one and the next
		float in_tile = smoothstep(0.1 - px * 0.5, 0.1 + px * 0.5, e);
		lay(res, vec3(0.1, 0.42, 0.85), in_tile * (0.34 + 0.2 * exp(-(e - 0.1) * 2.6)));
		lay(res, vec3(0.72, 0.92, 1.0), 0.85 * hex_line(abs(e - 0.14), 0.035, px));
		if ((m & M_ZONE) != 0 && (m & (M_PATH | M_DEST)) == 0) {
			float bead = length(local);
			lay(res, vec3(0.12, 0.02, 0.02), 0.7 * (1.0 - smoothstep(0.27 - px, 0.27 + px, bead)));
			lay(res, vec3(1.0, 0.3, 0.2), 1.0 - smoothstep(0.17 - px, 0.17 + px, bead));
		}
	}
	if ((m & M_RUN) != 0) {
		// a gold frame well inside the hex, so it reads on the blue of a march and on bare ground alike
		lay(res, vec3(0.16, 0.09, 0.02), 0.4 * hex_line(abs(e - 0.5), 0.15, px));
		lay(res, vec3(1.0, 0.76, 0.26), 0.95 * hex_line(abs(e - 0.5), 0.07, px));
	}
	float rr = length(local);
	if (in_path) {
		vec3 gold = vec3(1.0, 0.66, 0.12);
		lay(res, vec3(0.16, 0.09, 0.02), 0.6 * (1.0 - smoothstep(0.26, 0.42, d_path)));
		lay(res, gold, 0.95 * (1.0 - smoothstep(0.2 - px, 0.2 + px, d_path)));
		if ((m & M_DEST) != 0) {
			float ring = abs(rr - 1.55);
			lay(res, gold, 0.42 * smoothstep(0.1, 0.1 + px, e) + 0.2 * exp(-ring * 5.0));
			lay(res, vec3(1.0, 0.92, 0.62), hex_line(abs(e - 0.17), 0.09, px));
		}
	}
	if ((m & (M_TARGET | M_INTENT)) != 0) {
		vec3 c = (m & M_TARGET) != 0 ? vec3(1.0, 0.2, 0.1) : vec3(1.0, 0.5, 0.12);
		float beat = 0.85 + 0.15 * sin(time * 3.2);
		// an inset frame, heavy at the six corners and thin along the sides
		float corner = smoothstep(hex_r * 0.72, hex_r * 0.86, rr);
		lay(res, c, 0.34 + 0.3 * exp(-abs(e - 0.2) * 3.2) * beat);
		lay(res, mix(c, vec3(1.0, 0.75, 0.6), 0.35), beat * hex_line(abs(e - 0.22), mix(0.06, 0.13, corner), px));
	}
	if ((m & M_SEL) != 0) {
		lay(res, vec3(1.0, 0.72, 0.2), 0.4 * smoothstep(0.1, 0.1 + px, e) + 0.2 * exp(-abs(e - 0.14) * 4.0));
		lay(res, vec3(1.0, 0.93, 0.7), 0.95 * hex_line(abs(e - 0.17), 0.09, px));
	}
	if ((m & M_HOVER) != 0) lay(res, vec3(1.0), 0.06 + 0.7 * hex_line(abs(e - 0.1), 0.03, px));
	return res;
}
