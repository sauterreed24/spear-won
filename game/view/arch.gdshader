shader_type spatial;
// Every building on the field: walls, towers, gates, houses, temples, tents. One material for all of
// them. Each face carries its texture layer in UV.x (layers in tools/art/env/build_arch_textures.py; 9 is
// a plain colour from the vertex colour) and a tint in COLOR. Textures are laid in the piece's own axes
// at true scale (world position turned into the piece's frame), so courses stay level, tiles run down a
// roof, and a wall stretched along its run joins the next module without a seam.
// Grime rises from the foot of every wall; in the storm everything darkens and shines wet; at night the
// braziers and torches light the stone round them (warm pools from a short list of fire points); tall
// pieces between the camera and the fight thin out like the trees. A wall, a tower, a gate or a house that stands between
// the player and a fight goes down whole to its foot (sink.gdshaderinc), so the men and their hexes can be seen. A big
// landmark, and a house in War, opens over the men behind it instead.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://view/see_through.gdshaderinc"
#include "res://view/sink.gdshaderinc"

uniform sampler2DArray arch_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray arch_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform bool use_custom = true;      // MultiMesh custom data: rgb tint, a = sway phase, -1 for a length of curtain wall
uniform float stub = 1.0;            // what is left of it standing when it has gone down
uniform float passage = 0.0;         // a gatehouse: half the width of the way through it
uniform float see_through = 1.0;     // 0 for low pieces that never hide anyone
uniform float gone = 0.0;            // 1 while we look over a general's shoulder: walls in the way go altogether
uniform float film = 0.0;            // 1 while a film is on: the way to what it looks at is kept clear, and nothing else
uniform float town = 0.0;            // 1 in War: a house over a company loses its top and keeps its walls
uniform float wet = 0.0;             // storm: darker, glossier
uniform float sway = 0.0;            // wind on cloth (banners, awnings)
uniform float windows = 0.0;        // dusk and night: lamplight in some of the windows and slits
uniform float charred = 0.0;         // timber burning black (the fleet at Cape Hermaeum)
uniform int n_ash = 0;               // towns that were burned in a war: where (x, z), how far round, and how black
uniform vec4 ash[12];
varying flat float ashen;
uniform int debug_view = 0;         // art checks: 1 vertex colour, 2 texture, 3 instance tint, 4 layer, 5 normal
uniform vec3 grime_col : source_color = vec3(0.42, 0.36, 0.3);
// fire points (xyz, radius) and their light (rgb, strength), up to 24, set by the field at night
uniform int n_fires = 0;
uniform vec4 fire_pos[24];
uniform vec4 fire_col = vec4(1.0, 0.55, 0.22, 1.0);

// metres per texture repeat for each layer
const float SCALE[8] = float[8](2.6, 3.2, 2.2, 2.4, 3.4, 1.6, 1.8, 1.4);
// the photo textures are graded toward one palette: weathered Sicilian limestone, not orange or pink
const float SAT[8] = float[8](0.5, 0.62, 0.3, 0.42, 0.5, 0.8, 0.85, 0.72);
const float BRI[8] = float[8](1.0, 0.98, 1.18, 1.02, 1.04, 1.0, 1.0, 1.0);

varying vec3 wpos;
varying vec3 tpos;     // world position in the piece's frame
varying vec3 tnrm;     // normal in the piece's frame
varying flat float layer;
varying float local_y;
varying vec3 itint;
varying float iphase;
varying flat float foot;     // where the piece stands
varying flat float opens;    // 1 where men behind it are seen through a hole in it
varying vec3 up_was;         // x along it, how high the point was before the piece went down, and how far it has gone
// the piece's axes in the world; MODEL_MATRIX in fragment() leaves out the MultiMesh instance, so
// they come from vertex()
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

const float STUB = 0.9;      // how much of a wall is left standing in front of a company
const float WALLS = 2.3;     // in War a house in front of a company keeps this much and is cut clean above it: seen from over it, a town is still a town

void vertex() {
	layer = floor(UV.x);
	vec3 bx = MODEL_MATRIX[0].xyz;
	vec3 by = MODEL_MATRIX[1].xyz;
	vec3 bz = MODEL_MATRIX[2].xyz;
	mat3 R = mat3(normalize(bx), normalize(by), normalize(bz));
	ax = R[0]; ay = R[1]; az = R[2];
	// cloth sways: flag in UV.y (stored flipped), more toward the free (lower) end
	if (UV.y < 0.5 && sway > 0.0) {   // glTF flips v: the flag 1 arrives as 0
		float ph = use_custom ? INSTANCE_CUSTOM.a * 6.28 : 0.0;
		float k = clamp(-VERTEX.y / 1.7, 0.0, 1.0);
		VERTEX.z += sin(TIME * 2.3 + ph + VERTEX.x * 1.7 - VERTEX.y * 2.0) * 0.12 * k * sway;
		VERTEX.x += sin(TIME * 1.7 + ph) * 0.05 * k * sway;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	foot = MODEL_MATRIX[3].y;
	ashen = charred;
	for (int i = 0; i < n_ash; i++) if (distance(MODEL_MATRIX[3].xz, ash[i].xy) < ash[i].z) ashen = max(ashen, ash[i].w);
	opens = town;
	up_was = vec3(VERTEX.x, wpos.y - foot, 0.0);
	if (sink_map.x > 0.5 && see_through > 0.0) {
		vec2 at = MODEL_MATRIX[3].xz;
		vec2 how = sunk(at);
		opens = step(0.4, how.g);
		// a length of wall slopes down to the part that has gone. Everything else goes all of a piece
		float s = use_custom && INSTANCE_CUSTOM.a < -0.5 ? sunk(wpos.xz).r : how.r;
		if (s > 0.0 && opens < 0.5) {
			up_was.z = s;
			float on = foot - textureLod(sight_tex, (at - sight_rect.xy) * sight_rect.zw, 0.0).g * sight_h;
			float dy = 0.0;
			if (on > 3.0) {
				// what stands on a tower goes with it
				VERTEX *= 1.0 - s;
				dy = -on * s;
			} else {
				// the courses keep a hair's breadth between them, so the top one is the one that is seen
				float cap = mix(11.0, stub, s);
				if (up_was.y > cap) dy = cap + (up_was.y - cap) * 0.012 - up_was.y;
			}
			VERTEX += transpose(R) * vec3(0.0, dy, 0.0) / vec3(length(bx), length(by), length(bz));
			wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		}
	}
	tpos = transpose(R) * wpos;
	tnrm = normalize(transpose(R) * normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
	local_y = VERTEX.y;
	itint = use_custom ? INSTANCE_CUSTOM.rgb : vec3(1.0);
	iphase = use_custom ? max(INSTANCE_CUSTOM.a, 0.0) : 0.37;
}

vec3 unpack_n(vec4 t) {
	vec2 xy = t.xy * 2.0 - 1.0;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}


void fragment() {
	// over the way through a gate that has gone down there is nothing left to hold a lintel
	if (passage > 0.0 && up_was.z > 0.0 && abs(up_was.x) < passage && up_was.y > 11.0 + (stub - 11.0) * up_was.z) discard;
	// only close to the lens, unless there is a film or we are looking over a general's shoulder: past that men_behind
	// sees to it
	if (see_through > 0.0 && (gone > 0.0 || film > 0.0 || length(wpos - CAMERA_POSITION_WORLD) < SEE_NEAR) && local_y > mix(2.4, 0.4, gone) && see_through_cut_r(wpos, CAMERA_POSITION_WORLD, FRAGCOORD.xy, PROJECTION_MATRIX, 5.0, mix(0.8, 1.3, gone) * see_through)) discard;
	float raw = 0.0;      // stone laid bare round the hole
	if (opens > 0.5 && see_through > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		float g = foot;
		float open = men_behind(wpos, CAMERA_POSITION_WORLD, g);
		if (town > 0.5) {
			if (wpos.y > foot + WALLS && thinned(smoothstep(0.3, 0.5, open), FRAGCOORD.xy)) discard;
		} else if (wpos.y > g + STUB) {
			// a much narrower band of dither than the leaves have: stone ends at an edge
			if (thinned(smoothstep(0.3, 0.52, open), FRAGCOORD.xy)) discard;
			raw = smoothstep(0.06, 0.3, open);
		}
	}
	vec3 N = normalize(tnrm);
	vec3 col;
	vec3 n_obj = N;
	float rough = 0.85;
	float ao = 1.0;
	int li = int(layer + 0.5);
	if (li >= 8) {
		col = COLOR.rgb;
		rough = 0.8;
	} else {
		float s = 1.0 / SCALE[li];
		vec3 w = pow(abs(N), vec3(6.0));
		w /= (w.x + w.y + w.z);
		vec4 a = vec4(0.0);
		vec4 nx = vec4(0.5, 0.5, 0.8, 1.0);
		vec3 nn = vec3(0.0);
		// three planar reads (skipped where they don't count); v runs down so stone courses stand upright
		if (w.x > 0.02) {
			vec2 uv = vec2(tpos.z * sign(N.x), -tpos.y) * s;
			vec4 t = texture(arch_normal, vec3(uv, layer));
			a += texture(arch_albedo, vec3(uv, layer)) * w.x;
			vec3 tn = unpack_n(t);
			nn += vec3(tn.z * sign(N.x), tn.y, tn.x * sign(N.x)) * w.x;
			rough += (t.z - 0.85) * w.x; ao += (t.w - 1.0) * w.x;
		}
		if (w.z > 0.02) {
			vec2 uv = vec2(-tpos.x * sign(N.z), -tpos.y) * s;
			vec4 t = texture(arch_normal, vec3(uv, layer));
			a += texture(arch_albedo, vec3(uv, layer)) * w.z;
			vec3 tn = unpack_n(t);
			nn += vec3(-tn.x * sign(N.z), tn.y, tn.z * sign(N.z)) * w.z;
			rough += (t.z - 0.85) * w.z; ao += (t.w - 1.0) * w.z;
		}
		if (w.y > 0.02) {
			vec2 uv = tpos.xz * s;
			vec4 t = texture(arch_normal, vec3(uv, layer));
			a += texture(arch_albedo, vec3(uv, layer)) * w.y;
			vec3 tn = unpack_n(t);
			nn += vec3(tn.x, tn.z * sign(N.y), -tn.y) * w.y;
			rough += (t.z - 0.85) * w.y; ao += (t.w - 1.0) * w.y;
		}
		float lum = dot(a.rgb, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(lum), a.rgb, SAT[li]) * BRI[li] * COLOR.rgb;
		// lean the face normal toward the texture's, gently: these are large flat faces
		n_obj = normalize(mix(N, normalize(nn), 0.75));
	}
	col *= itint;
	// large, soft blotches of weathering so a long wall never repeats
	vec4 mn = texture(macro_noise, wpos.xz * 0.021 + wpos.y * 0.013);
	col *= 0.9 + mn.r * 0.2;
	// grime and rising damp at the foot, dust kicked up against the base
	float g = 1.0 - smoothstep(0.0, 1.8 + mn.g, local_y);
	col = mix(col, col * grime_col * 1.6, g * 0.55);
	// water runs down from ledges: faint streaks on vertical faces
	float streak = smoothstep(0.55, 0.9, texture(macro_noise, vec2(tpos.x * 0.6 + tpos.z * 0.6, tpos.y * 0.05)).b) * (1.0 - abs(N.y));
	col *= 1.0 - streak * 0.12;
	// the storm: wet stone is darker and catches the light
	col *= mix(1.0, 0.62 + 0.25 * N.y, wet);
	rough = mix(clamp(rough, 0.35, 1.0), 0.22 + 0.2 * (1.0 - N.y), wet);
	// fire light from nearby braziers and torches, fading with distance and facing
	vec3 wn = normalize(mat3(normalize(ax), normalize(ay), normalize(az)) * n_obj);
	vec3 fire = vec3(0.0);
	for (int i = 0; i < n_fires; i++) {
		vec3 d = fire_pos[i].xyz - wpos;
		float r = fire_pos[i].w;
		float l = length(d);
		float k = 1.0 - smoothstep(0.0, r, l);
		k *= k;
		float face = clamp(dot(wn, d / max(l, 1e-3)) * 0.7 + 0.3, 0.0, 1.0);
		fire += k * face * (0.85 + 0.15 * sin(TIME * 9.0 + float(i) * 2.1));
	}
	// lamplight behind some windows: the openings are the near-black flat colour
	vec3 lamp = vec3(0.0);
	if (windows > 0.0 && li >= 8 && max(COLOR.r, max(COLOR.g, COLOR.b)) < 0.045) {
		float h = fract(sin(dot(floor(tpos * 0.9), vec3(12.9898, 78.233, 37.719)) + iphase * 91.7) * 43758.5453);
		float on = step(0.58, h) * windows;
		lamp = vec3(1.0, 0.52, 0.18) * on * (1.6 + 0.25 * sin(TIME * 3.1 + h * 40.0));
	}
	// what every building is asked first is the same for all of them, so an island with nothing burned pays nothing for this
	if (charred > 0.0 || n_ash > 0) {
		if (ashen > 0.0) {
			float burn = smoothstep(mn.r * 0.8, mn.r * 0.8 + 0.25, ashen * 1.1);
			float ember = smoothstep(0.62, 0.8, texture(macro_noise, tpos.xz * 0.35 + tpos.y * 0.2).g) * burn;
			col = mix(col, vec3(0.022, 0.019, 0.017), burn * 0.94);
			lamp += vec3(1.0, 0.24, 0.04) * ember * (charred > 0.0 ? 1.0 : 0.35) * (0.5 + 0.3 * sin(TIME * 5.0 + tpos.x * 3.0));
		}
	}
	ALBEDO = col * (1.0 - 0.55 * raw);
	if (debug_view == 1) ALBEDO = COLOR.rgb;
	if (debug_view == 2) { vec3 tx = vec3(0.0); if (li < 8) tx = texture(arch_albedo, vec3(tpos.xy * 0.3, layer)).rgb; ALBEDO = tx; }
	if (debug_view == 3) ALBEDO = itint;
	if (debug_view == 4) ALBEDO = vec3(layer / 9.0, fract(UV.y), 0.0);
	if (debug_view == 5) { ALBEDO = wn * 0.5 + 0.5; EMISSION = ALBEDO; }
	EMISSION = col * fire_col.rgb * fire * fire_col.a + lamp;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = rough;
	SPECULAR = mix(0.3, 0.5, wet);
	AO = clamp(ao, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
}
