// Shared by the ground and the sea: find the hex under a world point and draw the grid and the orders
// straight onto the surface. Field fills cell_tex (one texel a cell: which marks lie on it, as bits) and
// cell_info (r = this cell shows the grid).
//
// The grid is a hairline. A reach is a light wash with one bright border round the whole of it, found by
// asking each side of a hex whether the hex beyond belongs too. Targets wear an inset frame with strong
// corners, the way ahead is a ribbon from hex to hex, and it ends in a ring.

uniform sampler2D cell_tex : filter_nearest, repeat_disable;
uniform sampler2D cell_info : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(20.0, 12.0);
uniform float hex_r = 2.6;
uniform float grid_strength = 0.34;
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
	const int REACH = M_MOVE | M_ZONE | M_SEL | M_DEST | M_PATH;
	float d_move = 9.0;
	float d_bad = 9.0;
	float d_path = 9.0;
	bool in_move = (m & (M_MOVE | M_ZONE)) != 0;
	bool in_bad = (m & (M_DANGER | M_REACH)) != 0;
	bool in_path = (m & (M_PATH | M_DEST)) != 0;
	if (in_move || in_bad || in_path) {
		for (int k = 0; k < 6; k++) {
			int nm = cell_bits(ax + HEX_DIR[k]);
			float dk = hw * 0.5 - dot(local, HEX_N[k]);
			if ((nm & REACH) == 0) d_move = min(d_move, dk);
			if ((nm & (M_DANGER | M_REACH)) == 0) d_bad = min(d_bad, dk);
			if (in_path && (nm & (M_PATH | M_DEST | M_SEL)) != 0) {
				float along = clamp(dot(local, HEX_N[k]), 0.0, hw * 0.5);
				d_path = min(d_path, length(local - HEX_N[k] * along));
			}
		}
	}
	if (in_bad) {
		vec3 c = vec3(1.0, 0.16, 0.08);
		float hatch = 0.5 + 0.5 * smoothstep(-0.2, 0.2, sin((p.x + p.y) * 4.2));
		lay(res, c, 0.11 * hatch + 0.24 * exp(-d_bad * 2.6) + 0.75 * hex_line(d_bad, 0.05, px));
	}
	if (in_move) {
		lay(res, vec3(0.62, 0.86, 1.0), 0.085 + 0.34 * exp(-d_move * 2.4));
		lay(res, vec3(0.93, 0.99, 1.0), 0.95 * hex_line(d_move - 0.03, 0.05, px));
	}
	float rr = length(local);
	if (in_path) {
		vec3 gold = vec3(1.0, 0.78, 0.3);
		lay(res, vec3(0.16, 0.09, 0.02), 0.45 * (1.0 - smoothstep(0.16, 0.34, d_path)));
		lay(res, gold, 0.95 * (1.0 - smoothstep(0.13 - px, 0.13 + px, d_path)));
		if ((m & M_DEST) != 0) {
			float ring = abs(rr - 1.55);
			lay(res, gold, 0.16 * (1.0 - smoothstep(1.4, 1.6, rr)) + 0.3 * exp(-ring * 5.0));
			lay(res, vec3(1.0, 0.88, 0.5), hex_line(ring, 0.07, px));
		}
	}
	if ((m & (M_TARGET | M_INTENT)) != 0) {
		vec3 c = (m & M_TARGET) != 0 ? vec3(1.0, 0.2, 0.1) : vec3(1.0, 0.5, 0.12);
		float beat = 0.85 + 0.15 * sin(time * 3.2);
		// an inset frame, heavy at the six corners and thin along the sides
		float corner = smoothstep(hex_r * 0.72, hex_r * 0.86, rr);
		lay(res, c, 0.13 + 0.3 * exp(-abs(e - 0.2) * 3.2) * beat);
		lay(res, mix(c, vec3(1.0, 0.75, 0.6), 0.35), beat * hex_line(abs(e - 0.22), mix(0.03, 0.1, corner), px));
	}
	if ((m & M_SEL) != 0) {
		lay(res, vec3(1.0, 0.86, 0.5), 0.22 * exp(-abs(e - 0.14) * 4.0));
		lay(res, vec3(1.0, 0.94, 0.72), 0.95 * hex_line(abs(e - 0.14), 0.045, px));
	}
	if ((m & M_HOVER) != 0) lay(res, vec3(1.0), 0.06 + 0.7 * hex_line(abs(e - 0.1), 0.03, px));
	return res;
}
