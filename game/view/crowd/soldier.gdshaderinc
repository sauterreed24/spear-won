#include "res://view/crowd/skin.gdshaderinc"

// One material for a whole kit. The body surface (CUSTOM2.w = 1) takes skin from the base body's maps,
// light or dark by the soldier's seed. Armour, clothes and weapons take colour and metal per vertex
// (CUSTOM3, CUSTOM2.xy); painted parts (CUSTOM3.a) take the army's colour from the instance COLOR.
// Optional parts (CUSTOM2.z: 1 badge, 2 beard, 3 hair) show for a share of the men set below.
// Horses (tools/art/horses.py): CUSTOM2.z = 4 marks coat, always shown, whose CUSTOM3 is not a colour
// but (shade, dark points, white face marking); coat() picks the coat and its markings by the seed.
uniform sampler2D tex_light : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_dark : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_rough : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float badge = 1.0;
uniform float beards = 0.5;
uniform float hair = 1.0;
// the shield as it hangs in the rest pose (centre, right, up, outward, half sizes) and what is painted on it:
// four devices for a kit's men to draw from, and dev_own, the share of men who chose their own field colour
// (below zero: -1 polished silver, -2 bronze, -3 whitewash)
uniform float shield_bone = -1.0;
uniform vec4 glow = vec4(0.0);
uniform vec3 shield_c;
uniform vec3 shield_u;
uniform vec3 shield_v;
uniform vec3 shield_n;
uniform vec2 shield_r = vec2(0.5);
uniform vec4 dev_a = vec4(0.0);
uniform float dev_own = 0.0;
// in a crush the pikes and the standards of those nobody is pointing at come down, or there is no seeing who stands behind
uniform float lowered = 0.0;
uniform float pike_bone = -1.0;

varying flat vec3 tint;
varying flat float seed;
varying vec4 vcol;
varying vec4 vext;
varying vec3 opos;
varying vec4 shn;      // the way the shield faces, to the eye; w = 1 on the shield

uniform float fill = 0.3;      // light of their own when seen from high up; less where the picture is exposed for the dark
// what is turned to the eye takes most of it, so a man lit this way keeps his shape
// That is for play distance and comes to nothing at twelve metres, so close to, a man with the sun behind him was a black
// shape. At any distance the side of him that is turned from the sun keeps some light of its own, enough to tell a dye by.
// What the sun is on is left to the sun
uniform float shade_fill = 0.0;
uniform vec3 sunward = vec3(0.0, 1.0, 0.0);
float own_light(vec3 n, vec3 view, float far, vec3 sun, bool web) {
	float face = clamp(dot(n, view), 0.0, 1.0);
	float shaded = shade_fill * mix(0.6, 1.1, face) * (1.0 - smoothstep(0.0, 0.6, dot(n, sun)));
	if (!web) shaded *= 0.4;        // the full renderer's sky does most of this already
	return max(fill * mix(0.55, 1.2, face) * smoothstep(12.0, 34.0, far), shaded);
}
float h1(float x) { return fract(sin(x * 91.3458) * 47453.5453); }

#ifdef SHADOW_ONLY
void vertex() {
	mat4 sk = crowd_matrix(INSTANCE_ID, CUSTOM0, CUSTOM1);
	VERTEX = (sk * vec4(VERTEX, 1.0)).xyz;
}
#else
void vertex() {
	opos = VERTEX;
	vcol = CUSTOM3;
	vext = CUSTOM2;
	tint = COLOR.rgb;
	seed = COLOR.a;
	float part = CUSTOM2.z;
	bool show = true;
	if (part > 0.5 && part < 1.5) show = badge > 0.5;
	else if (part > 1.5 && part < 2.5) show = h1(seed * 3.1 + 0.7) < beards;
	else if (part > 2.5 && part < 3.5) show = h1(seed * 5.7 + 0.3) < hair;
	else if (part > 19.5) {
		// the standard (20), the officer's crest and cloak (21) or the trumpet (22): the seed's first figure says which
		show = abs(floor(part) - 20.0 - floor(seed * 10.0 + 0.01)) < 0.5;
		if (fract(part) > 0.1) {
			// cloth on the wind, held at the top
			float slack = CUSTOM2.w * 2.0;
			float w = crowd_time * 3.1 + seed * 40.0 + float(INSTANCE_ID);
			VERTEX.z += (sin(w + UV.y * 5.0 + UV.x * 2.0) * 0.09 + sin(w * 0.43) * 0.1 + 0.06) * slack;
			VERTEX.x += sin(w * 0.7 + UV.y * 4.0) * 0.04 * slack;
		}
	}
	if (lowered > 0.0) {
		if (part > 19.5 && part < 20.9) VERTEX *= vec3(1.0 - 0.4 * lowered, VERTEX.y > 0.0 ? 1.0 - 0.62 * lowered : 1.0, 1.0);
		else if (pike_bone > 0.0 && VERTEX.y > 0.0 && abs(CUSTOM0.x - pike_bone) < 0.1) VERTEX.y *= 1.0 - 0.56 * lowered;
	}
	mat4 sk = crowd_matrix(INSTANCE_ID, CUSTOM0, CUSTOM1);
	shn = vec4(0.0);
	if (shield_bone > 0.0 && abs(CUSTOM0.x - shield_bone) < 0.1 && CUSTOM1.x > 0.99 && CUSTOM2.w < 0.5) {
		vec3 q = opos - shield_c;
		if (length(q) < max(shield_r.x, shield_r.y) * 1.12) {
			shn = vec4((VIEW_MATRIX * MODEL_MATRIX * vec4((sk * vec4(shield_n, 0.0)).xyz, 0.0)).xyz, 1.0);
			vext.z = 0.0;     // one stuff from hub to rim, so no in-between number is taken for mail or linen
		}
	}
	VERTEX = (sk * vec4(VERTEX, 1.0)).xyz;
	vec3 nn = (sk * vec4(NORMAL, 0.0)).xyz;
	// a standard laid aside or a weapon hidden is shrunk to nothing, and nothing has no direction
	NORMAL = dot(nn, nn) > 1e-9 ? normalize(nn) : vec3(0.0, 1.0, 0.0);
	if (!show) VERTEX = vec3(0.0);
}

#endif

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float n000 = hash(i), n100 = hash(i + vec3(1,0,0)), n010 = hash(i + vec3(0,1,0)), n110 = hash(i + vec3(1,1,0));
	float n001 = hash(i + vec3(0,0,1)), n101 = hash(i + vec3(1,0,1)), n011 = hash(i + vec3(0,1,1)), n111 = hash(i + vec3(1,1,1));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y), mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

// a horse's coat by its seed: bay (the commonest), dark bay, chestnut, grey or black, with dark points
// on the lower legs, mane and tail, dapples on greys, and for some a blaze or white socks.
// p is the rest position (y up, front legs at z < 0). Keep in step with COATS in tools/art/horses.py.
vec3 coat(vec3 m, float s, vec3 p) {
	float k = floor(fract(s * 7.0 + 0.13) * 6.0);
	vec3 body = vec3(0.30, 0.13, 0.05), pts = vec3(0.035, 0.027, 0.022);
	if (k > 1.5 && k < 2.5) { body = vec3(0.11, 0.05, 0.025); pts = vec3(0.03, 0.024, 0.02); }
	else if (k > 2.5 && k < 3.5) { body = vec3(0.36, 0.155, 0.065); pts = vec3(0.3, 0.125, 0.05); }
	else if (k > 3.5 && k < 4.5) { body = vec3(0.56, 0.55, 0.52) * mix(0.9, 1.05, smoothstep(0.35, 0.65, vnoise(p * 16.0))); pts = vec3(0.22, 0.21, 0.2); }
	else if (k > 4.5) { body = vec3(0.05, 0.042, 0.038); pts = vec3(0.03, 0.026, 0.023); }
	vec3 c = mix(body, pts, m.g) * m.r;
	float leg = (p.x > 0.0 ? 1.0 : 0.0) + (p.z > 0.0 ? 2.0 : 0.0);
	float sock = step(h1(s * 3.7 + leg * 1.31), p.z > 0.0 ? 0.28 : 0.15) * smoothstep(0.015, -0.015, p.y - 0.1 - 0.16 * h1(s * 9.1 + leg));
	float blaze = step(h1(s * 2.9 + 0.5), 0.35) * m.b;
	return mix(c, vec3(0.8, 0.78, 0.74), max(sock * step(0.035, p.y), blaze));
}

// elephant skin: a net of cracks over everything, deep rings across the trunk, folds on the limbs
float hide_h(vec3 p, float ring) {
	float n1 = vnoise(p * 21.0);
	float n2 = vnoise(p * 47.0 + 3.1);
	float crack = 1.0 - smoothstep(0.0, 0.11, abs(n1 - 0.5)) * 0.55 - smoothstep(0.0, 0.09, abs(n2 - 0.5)) * 0.45;
	float rings = 0.5 + 0.5 * sin(p.y * 70.0 + vnoise(p * 5.0) * 4.0);
	rings = smoothstep(0.15, 0.9, rings);
	return mix(crack, rings * 0.7 + crack * 0.3, ring);
}

vec3 lin(vec3 c) { return pow(c, vec3(2.0)); }
vec2 turn(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }

// how much of point p (the shield runs from -1 to 1 both ways) device k covers. Everything here is a shape a
// painter could lay out with a cord and a brush, taken from vases, coins and the Agora's bronze shields
float device(float k, vec2 p, float aa) {
	float r = length(p), a = atan(p.y, p.x);
	if (k < 0.5) return 0.0;                                             // plain
	if (k < 1.5) {                                                        // the sixteen-rayed star of Macedon
		float ray = abs(fract(a * 8.0 / 6.28318) - 0.5) * 2.0;
		return max(1.0 - smoothstep(-aa, aa, r - mix(0.2, 0.62, pow(ray, 1.4))), smoothstep(aa, -aa, abs(r - 0.74) - 0.035));
	}
	if (k < 2.5) return max(smoothstep(aa, -aa, r - 0.24), smoothstep(aa, -aa, abs(r - 0.6) - 0.09));   // ring and boss
	if (k < 3.5) {                                                        // the three legs of Sicily
		float s = cos(a * 3.0 + r * 5.5);
		return max(smoothstep(0.35 - aa * 3.0, 0.35 + aa * 3.0, s) * smoothstep(0.74 + aa, 0.74 - aa, r), smoothstep(aa, -aa, r - 0.17));
	}
	if (k < 4.5) return smoothstep(aa, -aa, max(r - 0.62, 0.52 - length(p - vec2(0.0, 0.24))));         // crescent
	if (k < 5.5) {                                                        // a whirl of blades
		float s = sin(a * 5.0 + r * 4.0);
		return smoothstep(-aa * 4.0, aa * 4.0, s) * smoothstep(0.82 + aa, 0.82 - aa, r);
	}
	if (k < 6.5) {                                                        // the sign of Tanit
		float tri = max(abs(p.x) * 1.0 + (p.y - 0.12) * 0.55, -p.y - 0.62);
		float bar = max(abs(p.x) - 0.42, abs(p.y - 0.16) - 0.05);
		float head = length(p - vec2(0.0, 0.42)) - 0.17;
		return smoothstep(aa, -aa, min(min(tri, bar), head));
	}
	if (k < 7.5) return smoothstep(aa, -aa, abs(abs(p.y) - 0.52) - 0.12);  // two bars
	if (k < 8.5) return smoothstep(-aa, aa, p.x * p.y);                   // quartered
	// the wings and thunderbolt of the legions
	vec2 q = abs(p);
	float wing = max(abs(q.y - 0.3 - q.x * 0.5) - 0.2 * (1.0 - q.x), q.x - 0.82);
	float bolt = max(q.x - 0.07, q.y - 0.85);
	return smoothstep(aa, -aa, min(wing, bolt));
}

#ifdef SHADOW_ONLY
// nothing to paint: only the shape matters
#elif defined(FAR)
// Men seen from the height orders are given from: a pixel covers three or four centimetres of them, so
// weave, rings of mail, scratches and grain are all finer than the screen. This keeps what does show (dye,
// metal, skin, shield devices, dust, light) and stands their averages in for the rest.
void fragment() {
	float sd = round(seed * 2048.0) / 2048.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (dot(NORMAL, VIEW) < -0.2) NORMAL = -NORMAL;
	vec3 c;
	METALLIC = 0.0;
	SPECULAR = 0.35;
	if (vext.z > 4.5 && vext.z < 5.5) {
		c = mix(vcol.rgb, vec3(0.62, 0.47, 0.42), 0.12 * vcol.a);
		c *= (1.0 + (h1(sd * 13.0) - 0.5) * 0.12) * 0.93;
		ROUGHNESS = 0.82;
	} else if (vext.z > 5.5 && vext.z < 6.5) {
		vec3 t = mix(vec3(dot(tint, vec3(0.3, 0.59, 0.11))), tint, 0.82);
		c = mix(vcol.rgb, t * (vcol.r / 0.85), vcol.a) * mix(0.92, 0.98, vcol.a);
		c *= 1.0 + (h1(sd * 13.0) - 0.5) * 0.08;
		ROUGHNESS = 0.87;
	} else if (vext.w > 0.5) {
		vec3 a = mix(texture(tex_light, UV).rgb, texture(tex_dark, UV).rgb, smoothstep(0.35, 0.95, sd) * 0.85);
		a *= mix(0.55, 1.0, vcol.r);
		a = mix(a, vec3(0.42, 0.33, 0.22), smoothstep(0.5, 0.0, opos.y) * 0.35 * (0.5 + 0.5 * h1(sd * 4.7)));
		c = a * vec3(1.02, 0.96, 0.9);
		ROUGHNESS = 0.6;
	} else {
		bool horse = vext.z > 3.5 && vext.z < 4.5;
		float metal = vext.x;
		float man = h1(sd * 13.0), man2 = h1(sd * 29.0 + 0.4);
		vec3 t = lin(tint) * 1.9 * mix(0.72, 1.3, man);
		t = mix(t, vec3(0.36, 0.26, 0.15), smoothstep(0.55, 1.0, man2) * 0.55);
		vec3 base = horse ? coat(vcol.rgb, sd, opos) : metal > 0.3 ? pow(vcol.rgb, vec3(1.55)) : lin(vcol.rgb) * 0.95;
		float shade = vcol.r / 0.85;
		c = mix(base, t * shade * shade, vcol.a);
		if (vext.z > 6.5 && vext.z < 7.5 && vcol.a < 0.5) {
			float pick = h1(sd * 17.0 + 0.2);
			vec3 cl = pick < 0.22 ? vec3(0.62, 0.57, 0.46) : pick < 0.5 ? vec3(0.42, 0.33, 0.2) : pick < 0.66 ? vec3(0.3, 0.26, 0.2) : pick < 0.86 ? mix(t * 1.1, vec3(0.4, 0.3, 0.18), 0.2) : vec3(0.23, 0.12, 0.06);
			c = cl * pow(vcol.r / 0.86, 2.0);
		}
		c *= 0.98;
		if (shn.w > 0.5) {
			vec3 q = opos - shield_c;
			vec2 p = vec2(dot(q, shield_u), -dot(q, shield_v)) / shield_r;
			float r = length(p);
			float aa = clamp(length(fwidth(p)) * 0.7, 0.01, 0.5);
			metal = 0.0;
			if (dot(shn.xyz, VIEW) > 0.0) {
				float d = h1(sd * 23.0 + 0.6) * 4.0;
				float k = d < 1.0 ? dev_a.x : d < 2.0 ? dev_a.y : d < 3.0 ? dev_a.z : dev_a.w;
				float own = h1(sd * 37.0 + 0.9);
				vec3 field = lin(tint) * mix(0.9, 1.5, man);
				vec3 paint = own > 0.45 ? vec3(0.62, 0.52, 0.34) : vec3(0.6, 0.36, 0.09);
				if (dev_own < -2.5) { field = vec3(0.66, 0.6, 0.48); paint = k > 5.5 && k < 6.5 ? mix(lin(tint), vec3(0.6, 0.36, 0.08), step(0.6, own)) : lin(tint); }
				else if (dev_own < -1.5) { field = vec3(0.5, 0.29, 0.1); metal = 0.7; paint = vec3(0.7, 0.45, 0.14); }
				else if (dev_own < -0.5) { field = vec3(0.56, 0.56, 0.55); metal = 0.7; paint = vec3(0.6, 0.38, 0.12); }
				else if (own < dev_own) {
					float w = own / max(dev_own, 0.01);
					field = w < 0.25 ? vec3(0.55, 0.48, 0.35) : w < 0.5 ? vec3(0.07, 0.06, 0.05) : w < 0.72 ? vec3(0.42, 0.24, 0.08) : vec3(0.27, 0.05, 0.03);
					paint = w < 0.25 ? lin(tint) : vec3(0.6, 0.5, 0.33);
				}
				c = mix(field, paint, device(k, p, aa));
				float rim = smoothstep(0.9 - aa, 0.9 + aa, r);
				c = mix(c, vec3(0.42, 0.24, 0.08), rim) * 0.97;
				metal = max(metal, rim * 0.7);
			} else c = mix(vec3(0.075, 0.043, 0.024), lin(tint) * 0.5, 0.45) * 0.93;
		} else if (vext.z > 20.1 && vext.z < 20.4) {
			vec2 p = UV * 2.0 - 1.0;
			float aa = clamp(length(fwidth(p)) * 0.7, 0.01, 0.4);
			float edge = max(abs(p.x), abs(p.y));
			c = lin(tint) * 1.46;
			c = mix(c, vec3(0.62, 0.4, 0.1), max(device(dev_a.x, p * 1.15, aa), smoothstep(aa, -aa, abs(edge - 0.88) - 0.05)));
			c *= 0.8 + 0.4 * sin(crowd_time * 3.1 + sd * 40.0 + UV.y * 5.0 + UV.x * 2.0) * vext.w + 0.1;
		} else {
			float mz = vext.z < 19.5 ? vext.z : vext.z > 20.9 && vext.z < 21.9 && !(fract(vext.z) > 0.1 && fract(vext.z) < 0.4) ? 9.0 : 0.0;
			if (mz > 7.5 && mz < 8.5) c *= 0.72;
			else if (mz > 8.5 && mz < 9.5) c *= 0.92;
			else if (mz > 9.5 && mz < 10.5) c *= 1.14;
			else if (mz > 10.5) {
				vec2 k = vec2(atan(abs(opos.x) - 0.1, opos.z) * 1.6, opos.y * 9.0);
				float bars = step(0.5, fract(k.x)) + step(0.5, fract(k.y));
				vec3 dye = h1(sd * 8.3) < 0.4 ? vec3(0.06, 0.12, 0.06) : h1(sd * 8.3) < 0.7 ? vec3(0.22, 0.11, 0.04) : t * 0.9;
				c = mix(mix(dye * 0.7, dye * 1.25, bars * 0.5), vec3(0.34, 0.24, 0.1), 0.1) * shade * 0.92;
			}
		}
		c = mix(c, vec3(0.27, 0.19, 0.105), smoothstep(0.6, 0.0, opos.y) * (0.25 + 0.4 * man2) * (1.0 - metal * 0.6) * step(shn.w, 0.5));
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		if (metal > 0.3) c *= mix(0.42, 1.55, smoothstep(-0.45, 0.95, up));
		if (!OUTPUT_IS_SRGB) c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.12) * 0.66;
		METALLIC = metal * 0.62;
		ROUGHNESS = clamp(metal > 0.3 ? min(vext.y, 0.42) : max(vext.y, 0.7), 0.16, 1.0);
		SPECULAR = 0.4;
	}
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
	// the king's plumes let the light through: white feathers in their own shade took the colour of the sky
	if (vext.z > 20.98 && vext.z < 21.02 && vext.y > 0.93) { ALBEDO *= vec3(1.0, 0.88, 0.66); EMISSION = vec3(1.0, 0.7, 0.34) * fill * 0.7; }
	EMISSION += ALBEDO * own_light(NORMAL, VIEW, length(VERTEX), normalize((VIEW_MATRIX * vec4(sunward, 0.0)).xyz), OUTPUT_IS_SRGB) + glow.rgb * glow.a * (0.12 + 0.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
}
#else
void fragment() {
	// every man's choices hang on his seed through a hash that blows up the smallest error, and what is handed
	// from corner to corner of a triangle is never quite exact: back to the step it was stored at
	float sd = round(seed * 2048.0) / 2048.0;
	// The baked meshes don't share one winding (bodies one way, shields and helmets the other), and with
	// culling off Godot flips the normal of every face it sees from behind. Undo that so each surface
	// keeps the normal it was modelled with; otherwise a man is lit from the wrong side and a body
	// lying in the sun goes black.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	// ...except on thin sheets (the inside of a shield, a cloak's lining): there the modelled normal points
	// well away from the eye, and the side we see should take the light that falls on it.
	if (dot(NORMAL, VIEW) < -0.2) NORMAL = -NORMAL;
	if (vext.z > 4.5 && vext.z < 5.5) {
		float hgt = hide_h(opos, vext.x);
		vec3 c = vcol.rgb;
		// pink freckles where the hide has lost its colour (Asian elephants)
		float fr = smoothstep(0.55, 0.75, vnoise(opos * 26.0)) * vcol.a;
		c = mix(c, vec3(0.62, 0.47, 0.42), fr);
		c *= 1.0 + (h1(sd * 13.0) - 0.5) * 0.12;
		c *= mix(0.88, 1.02, hgt);
		// broad mottling where dust and mud have dried unevenly
		c *= mix(0.9, 1.08, vnoise(opos * 1.7 + sd * 9.0));
		ALBEDO = c;
		// bump: perturb the normal by the slope of the wrinkle height across the screen
		float dist = length(VERTEX);
		float k = 0.006 * (1.0 - smoothstep(12.0, 45.0, dist));
		vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
		float dhx = dFdx(hgt); float dhy = dFdy(hgt);
		vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
		vec3 bent = abs(det) * NORMAL - grad * k;
		if (dot(bent, bent) > 1e-20) NORMAL = normalize(bent);
		METALLIC = 0.0;
		ROUGHNESS = 0.88 - 0.1 * hgt;
		SPECULAR = 0.3;
	} else if (vext.z > 5.5 && vext.z < 6.5) {
		vec3 axm = vec3(step(abs(vext.x - 0.1), 0.03), step(abs(vext.x - 0.2), 0.03), step(abs(vext.x - 0.3), 0.03));
		vec3 sc = mix(vec3(34.0), vec3(1.6), axm);
		float g1 = vnoise(opos * sc);
		float g2 = vnoise(opos * sc * 3.3 + 1.7);
		float grain = g1 * 0.6 + g2 * 0.4;
		float knots = smoothstep(0.78, 0.9, vnoise(opos * 6.0 + 4.0));
		vec3 t = mix(vec3(dot(tint, vec3(0.3, 0.59, 0.11))), tint, 0.82);
		vec3 base = vcol.rgb;
		vec3 c = mix(base, t * (base.r / 0.85), vcol.a);
		float paint = vcol.a;
		c *= mix(mix(0.74, 1.12, grain), mix(0.92, 1.04, grain), paint);
		c *= 1.0 - 0.25 * knots * (1.0 - paint);
		c *= 1.0 + (h1(sd * 13.0) - 0.5) * 0.08;
		ALBEDO = c;
		METALLIC = 0.0;
		ROUGHNESS = 0.82 + 0.1 * grain;
		SPECULAR = 0.3;
	} else if (vext.w > 0.5) {
		vec3 a = mix(texture(tex_light, UV).rgb, texture(tex_dark, UV).rgb, smoothstep(0.35, 0.95, sd) * 0.85);
		// vertex colour holds how much open sky each point sees; dust and dirt gather toward the feet
		a *= mix(0.55, 1.0, vcol.r);
		a = mix(a, vec3(0.42, 0.33, 0.22), smoothstep(0.5, 0.0, opos.y) * 0.35 * (0.5 + 0.5 * h1(sd * 4.7)));
		ALBEDO = a * vec3(1.02, 0.96, 0.9);
		// the meshes carry no tangents, so the muscle is laid on from how the picture runs across the screen
		vec3 px1 = dFdx(VERTEX), px2 = dFdy(VERTEX);
		vec2 u1 = dFdx(UV), u2 = dFdy(UV);
		if (length(px1) + length(px2) < 0.02) {
			vec3 nm = texture(tex_normal, UV).rgb * 2.0 - 1.0;
			vec3 p1 = cross(NORMAL, px1), p2 = cross(px2, NORMAL);
			vec3 tg = p2 * u1.x + p1 * u2.x, bt = p2 * u1.y + p1 * u2.y;
			float big = max(dot(tg, tg), dot(bt, bt));
			if (big > 1e-16) {
				float iv = inversesqrt(big);
				vec3 bent = tg * iv * nm.x - bt * iv * nm.y + NORMAL * max(nm.z, 0.2);
				if (dot(bent, bent) > 1e-4) NORMAL = normalize(bent);
			}
		}
		ROUGHNESS = texture(tex_rough, UV).r;
		SPECULAR = 0.35;
	} else {
		vec3 base = vcol.rgb;
		bool horse = vext.z > 3.5 && vext.z < 4.5;
		if (horse) base = coat(vcol.rgb, sd, opos);
		float metal = vext.x;
		float px = length(fwidth(opos));
		float fine = 1.0 - smoothstep(0.004, 0.03, px);
		// colours are picked as a painter sees them; light needs them as they reflect
		vec3 dyed = lin(tint) * 1.9;
		// no two vats of dye come out alike, and no two summers fade them alike
		float man = h1(sd * 13.0), man2 = h1(sd * 29.0 + 0.4);
		dyed *= mix(0.72, 1.3, man);
		dyed = mix(dyed, vec3(0.36, 0.26, 0.15), smoothstep(0.55, 1.0, man2) * 0.55);
		vec3 t = dyed;
		if (!horse) base = metal > 0.3 ? pow(base, vec3(1.55)) : lin(base) * 0.95;
		float shade = vcol.r / 0.85;
		vec3 c = mix(base, t * shade * shade, vcol.a);
		float g = mix(0.5, vnoise(opos * 40.0) * 0.5 + vnoise(opos * 110.0) * 0.5, fine);
		if (vext.z > 6.5 && vext.z < 7.5 && vcol.a < 0.5) {
			// linen corslets: some bleached, most the colour of old rope, some dyed, some faced with leather
			float pick = h1(sd * 17.0 + 0.2);
			vec3 cl = pick < 0.22 ? vec3(0.62, 0.57, 0.46) : pick < 0.5 ? vec3(0.42, 0.33, 0.2) : pick < 0.66 ? vec3(0.3, 0.26, 0.2) : pick < 0.86 ? mix(t * 1.1, vec3(0.4, 0.3, 0.18), 0.2) : vec3(0.23, 0.12, 0.06);
			c = cl * pow(vcol.r / 0.86, 2.0);
		}
		c *= mix(0.88, 1.08, g);
		float rough_k = 0.0;
		if (shn.w > 0.5) {
			vec3 q = opos - shield_c;
			vec2 p = vec2(dot(q, shield_u), -dot(q, shield_v)) / shield_r;
			float r = length(p);
			float aa = clamp(length(fwidth(p)) * 0.7, 0.01, 0.5);
			metal = 0.0;
			if (dot(shn.xyz, VIEW) > 0.0) {
				vec4 four = dev_a;
				float d = h1(sd * 23.0 + 0.6) * 4.0;
				float k = d < 1.0 ? four.x : d < 2.0 ? four.y : d < 3.0 ? four.z : four.w;
				float own = h1(sd * 37.0 + 0.9);
				vec3 field = lin(tint) * mix(0.9, 1.5, man);
				vec3 paint = own > 0.45 ? vec3(0.62, 0.52, 0.34) : vec3(0.6, 0.36, 0.09);
				if (dev_own < -2.5) { field = vec3(0.66, 0.6, 0.48); paint = k > 5.5 && k < 6.5 ? mix(lin(tint), vec3(0.6, 0.36, 0.08), step(0.6, own)) : lin(tint); }
				else if (dev_own < -1.5) { field = vec3(0.5, 0.29, 0.1); metal = 0.7; paint = vec3(0.7, 0.45, 0.14); }
				else if (dev_own < -0.5) { field = vec3(0.56, 0.56, 0.55); metal = 0.7; paint = vec3(0.6, 0.38, 0.12); }
				else if (own < dev_own) {
					float w = own / max(dev_own, 0.01);
					field = w < 0.25 ? vec3(0.55, 0.48, 0.35) : w < 0.5 ? vec3(0.07, 0.06, 0.05) : w < 0.72 ? vec3(0.42, 0.24, 0.08) : vec3(0.27, 0.05, 0.03);
					paint = w < 0.25 ? lin(tint) : vec3(0.6, 0.5, 0.33);
				}
				float on = device(k, p, aa);
				c = mix(field, paint, on);
				if (dev_own < 0.0 && dev_own > -2.5) metal = 0.7;
				// a bronze or hide edge, knocks and scratches, mud thrown up along the bottom
				float rim = smoothstep(0.9 - aa, 0.9 + aa, r);
				c = mix(c, vec3(0.42, 0.24, 0.08), rim);
				metal = max(metal, rim * 0.7);
				float wear = smoothstep(0.7, 0.85, vnoise(opos * 15.0 + sd * 51.0)) * fine;
				c = mix(c, vec3(0.2, 0.13, 0.08), wear * 0.4);
				c *= mix(0.72, 1.06, smoothstep(0.0, 0.7, vnoise(opos * 7.0 + sd * 19.0)));
			} else {
				// the back: dark hide lined in the army's colour, a bronze arm band across it
				c = mix(vec3(0.075, 0.043, 0.024), lin(tint) * 0.5, 0.45) * mix(0.75, 1.1, g);
				float band = smoothstep(0.1 + aa, 0.1 - aa, abs(p.x)) * step(r, 0.88);
				c = mix(c, vec3(0.36, 0.2, 0.07), band * 0.8);
				c = mix(c, vec3(0.3, 0.17, 0.06), smoothstep(0.9 - aa, 0.9 + aa, r));
			}
		} else if (vext.z > 20.1 && vext.z < 20.4) {
			// a standard's cloth: the army's colour, a border, and its sign in gold
			vec2 p = UV * 2.0 - 1.0;
			float aa = clamp(length(fwidth(p)) * 0.7, 0.01, 0.4);
			float edge = max(abs(p.x), abs(p.y));
			c = lin(tint) * 1.5 * mix(0.85, 1.1, g);
			c = mix(c, vec3(0.62, 0.4, 0.1), max(device(dev_a.x, p * 1.15, aa), smoothstep(aa, -aa, abs(edge - 0.88) - 0.05)));
			c *= 0.8 + 0.4 * sin(crowd_time * 3.1 + sd * 40.0 + UV.y * 5.0 + UV.x * 2.0) * vext.w + 0.1;
		}
		float mz = vext.z < 19.5 ? vext.z : fract(vext.z) > 0.1 && fract(vext.z) < 0.4 ? 0.0 : vext.z > 20.9 && vext.z < 21.9 ? 9.0 : 0.0;
		// what the thing is made of (tools/art/humans.py): 7 quilted linen, 8 mail, 9 wool, 10 beaten bronze, 11 checked wool.
		// Each pattern fades before it gets too fine for the screen
		float around = atan(opos.x, opos.z);
		float bump = 0.0;
		if (mz > 6.5 && mz < 7.5) {
			float near = 1.0 - smoothstep(0.004, 0.02, px);
			float seam = smoothstep(0.38, 0.5, abs(fract(opos.y * 24.0) - 0.5));
			float weave = vnoise(opos * vec3(320.0, 90.0, 320.0));
			c *= 1.0 - near * (0.13 * seam + 0.05 * weave);
			c = mix(c, c * vec3(0.86, 0.76, 0.6), smoothstep(0.5, 0.85, vnoise(opos * 9.0 + sd * 31.0)) * 0.35);
			bump = -seam * near * 0.0015;
		} else if (mz > 7.5 && mz < 8.5) {
			float near = 1.0 - smoothstep(0.004, 0.014, px);
			vec2 q = vec2(around * 26.0, opos.y * 130.0);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			float ring = abs(length(fract(q) - 0.5) - 0.33);
			float wire = 1.0 - smoothstep(0.05, 0.16, ring);
			c *= mix(0.72, mix(0.35, 1.35, wire), near);
			bump = wire * near * 0.0012;
		} else if (mz > 8.5 && mz < 9.5 || mz > 10.5) {
			// cloth hangs in folds below the belt and creases above it
			float low = smoothstep(1.05, 0.75, opos.y);
			float fold = sin(around * 17.0 + vnoise(opos * 5.0 + sd * 7.0) * 5.0) * 0.5 + 0.5;
			float crease = vnoise(opos * vec3(16.0, 26.0, 16.0) + sd * 11.0);
			float f = mix(crease, fold, low);
			if (mz > 10.5) {
				// Celtic checks: bars both ways, dark over light, and each man's own pair of colours
				vec2 k = vec2(atan(abs(opos.x) - 0.1, opos.z) * 1.6, opos.y * 9.0);
				float bars = step(0.5, fract(k.x)) + step(0.5, fract(k.y));
				float thin = max(step(0.9, fract(k.x + 0.22)), step(0.9, fract(k.y + 0.22)));
				vec3 dye = h1(sd * 8.3) < 0.4 ? vec3(0.06, 0.12, 0.06) : h1(sd * 8.3) < 0.7 ? vec3(0.22, 0.11, 0.04) : t * 0.9;
				c = mix(dye * 0.7, dye * 1.25, bars * 0.5) * shade;
				c = mix(c, vec3(0.34, 0.24, 0.1) * shade, thin * 0.5);
				f = crease;
			}
			c *= mix(0.72, 1.12, f);
			bump = f * 0.006;
		} else if (mz > 9.5 && mz < 10.5) {
			float dent = vnoise(opos * 34.0 + sd * 5.0);
			c *= mix(0.98, 1.3, dent);
			// brown tarnish in the hollows
			c = mix(c, c * vec3(0.68, 0.62, 0.55), smoothstep(0.5, 0.95, vnoise(opos * 12.0 + sd * 3.0)) * 0.4);
			bump = dent * 0.0022;
		}
		if (bump != 0.0 && px < 0.03) {
			vec3 bx = dFdx(VERTEX); vec3 by = dFdy(VERTEX);
			vec3 g1 = cross(by, NORMAL); vec3 g2 = cross(NORMAL, bx);
			float dt = dot(bx, g1);
			vec3 bent = abs(dt) * NORMAL - sign(dt) * (dFdx(bump) * g1 + dFdy(bump) * g2);
			if (dot(bent, bent) > 1e-20) NORMAL = normalize(bent);
		}
		// the road's dust on hems, greaves and hooves
		c = mix(c, vec3(0.27, 0.19, 0.105), smoothstep(0.6, 0.0, opos.y) * (0.25 + 0.4 * man2) * (1.0 - metal * 0.6) * step(shn.w, 0.5));
		// Bronze shows what is round it: sky on what faces up, dark ground on what faces down. Reflections alone
		// turned shields black at noon and by night, so part of that is painted in and part left to the light.
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		if (metal > 0.3) c *= mix(0.42, 1.55, smoothstep(-0.45, 0.95, up));
		// the full renderer's sky fills shadows the web one leaves dark; the same dye needs to be a shade deeper there
		if (!OUTPUT_IS_SRGB) c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.12) * 0.66;
		ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
		METALLIC = metal * 0.62;
		ROUGHNESS = clamp((metal > 0.3 ? min(vext.y, 0.42) : max(vext.y, 0.7)) + (g - 0.5) * 0.22, 0.16, 1.0);
		SPECULAR = 0.4;
	}
	// seen from the height orders are given from, men in their own shade still have to show their colours
	// the king's plumes let the light through: white feathers in their own shade took the colour of the sky
	if (vext.z > 20.98 && vext.z < 21.02 && vext.y > 0.93) { ALBEDO *= vec3(1.0, 0.88, 0.66); EMISSION = vec3(1.0, 0.7, 0.34) * fill * 0.7; }
	EMISSION += ALBEDO * own_light(NORMAL, VIEW, length(VERTEX), normalize((VIEW_MATRIX * vec4(sunward, 0.0)).xyz), OUTPUT_IS_SRGB) + glow.rgb * glow.a * (0.12 + 0.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
}
#endif
