shader_type spatial;
render_mode cull_disabled;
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

varying vec3 tint;
varying float seed;
varying vec4 vcol;
varying vec4 vext;
varying vec3 opos;

float h1(float x) { return fract(sin(x * 91.3458) * 47453.5453); }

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
	crowd_skin(VERTEX, NORMAL, INSTANCE_ID, CUSTOM0, CUSTOM1);
	if (!show) VERTEX = vec3(0.0);
}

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

void fragment() {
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
		c *= 1.0 + (h1(seed * 13.0) - 0.5) * 0.12;
		c *= mix(0.88, 1.02, hgt);
		// broad mottling where dust and mud have dried unevenly
		c *= mix(0.9, 1.08, vnoise(opos * 1.7 + seed * 9.0));
		ALBEDO = c;
		// bump: perturb the normal by the slope of the wrinkle height across the screen
		float dist = length(VERTEX);
		float k = 0.006 * (1.0 - smoothstep(12.0, 45.0, dist));
		vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
		float dhx = dFdx(hgt); float dhy = dFdy(hgt);
		vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
		NORMAL = normalize(abs(det) * NORMAL - grad * k);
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
		c *= 1.0 + (h1(seed * 13.0) - 0.5) * 0.08;
		ALBEDO = c;
		METALLIC = 0.0;
		ROUGHNESS = 0.82 + 0.1 * grain;
		SPECULAR = 0.3;
	} else if (vext.w > 0.5) {
		vec3 a = mix(texture(tex_light, UV).rgb, texture(tex_dark, UV).rgb, smoothstep(0.35, 0.95, seed) * 0.85);
		// vertex colour holds how much open sky each point sees; dust and dirt gather toward the feet
		a *= mix(0.55, 1.0, vcol.r);
		a = mix(a, vec3(0.42, 0.33, 0.22), smoothstep(0.5, 0.0, opos.y) * 0.35 * (0.5 + 0.5 * h1(seed * 4.7)));
		ALBEDO = a * vec3(1.02, 0.96, 0.9);
		NORMAL_MAP = texture(tex_normal, UV).rgb;
		ROUGHNESS = texture(tex_rough, UV).r;
		SPECULAR = 0.35;
	} else {
		vec3 base = vcol.rgb;
		if (vext.z > 3.5 && vext.z < 4.5) base = coat(vcol.rgb, seed, opos);
		// dyed cloth: the army's colour, a little muted like real dye, shaded by the base value
		vec3 t = mix(vec3(dot(tint, vec3(0.3, 0.59, 0.11))), tint, 0.82);
		vec3 c = mix(base, t * (base.r / 0.85), vcol.a);
		float g = vnoise(opos * 40.0) * 0.5 + vnoise(opos * 110.0) * 0.5;
		float metal = vext.x;
		c *= mix(0.9, 1.05, g);
		// a slight variation of hue between men so a company isn't cloned
		c *= 1.0 + (h1(seed * 13.0) - 0.5) * 0.1 * (1.0 - metal);
		// what the thing is made of (tools/art/humans.py): 7 quilted linen, 8 mail, 9 wool, 10 beaten bronze, 11 checked wool.
		// Each pattern fades before it gets too fine for the screen
		float around = atan(opos.x, opos.z);
		float px = length(fwidth(opos));
		float bump = 0.0;
		if (vext.z > 6.5 && vext.z < 7.5) {
			float near = 1.0 - smoothstep(0.004, 0.02, px);
			float seam = smoothstep(0.38, 0.5, abs(fract(opos.y * 24.0) - 0.5));
			float weave = vnoise(opos * vec3(320.0, 90.0, 320.0));
			c *= 1.0 - near * (0.2 * seam + 0.1 * weave);
			c = mix(c, c * vec3(0.86, 0.76, 0.6), smoothstep(0.5, 0.85, vnoise(opos * 9.0 + seed * 31.0)) * 0.35);
			bump = -seam * near * 0.0015;
		} else if (vext.z > 7.5 && vext.z < 8.5) {
			float near = 1.0 - smoothstep(0.004, 0.014, px);
			vec2 q = vec2(around * 26.0, opos.y * 130.0);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			float ring = abs(length(fract(q) - 0.5) - 0.33);
			float wire = 1.0 - smoothstep(0.05, 0.16, ring);
			c *= mix(0.72, mix(0.35, 1.35, wire), near);
			bump = wire * near * 0.0012;
		} else if (vext.z > 8.5 && vext.z < 9.5 || vext.z > 10.5) {
			// cloth hangs in folds below the belt and creases above it
			float low = smoothstep(1.05, 0.75, opos.y);
			float fold = sin(around * 17.0 + vnoise(opos * 5.0 + seed * 7.0) * 5.0) * 0.5 + 0.5;
			float crease = vnoise(opos * vec3(16.0, 26.0, 16.0) + seed * 11.0);
			float f = mix(crease, fold, low);
			if (vext.z > 10.5) {
				// Celtic checks: bars both ways, dark over light, and each man's own pair of colours
				vec2 k = vec2(atan(abs(opos.x) - 0.1, opos.z) * 1.6, opos.y * 9.0);
				float bars = step(0.5, fract(k.x)) + step(0.5, fract(k.y));
				float thin = max(step(0.9, fract(k.x + 0.22)), step(0.9, fract(k.y + 0.22)));
				vec3 dye = h1(seed * 8.3) < 0.4 ? vec3(0.2, 0.3, 0.2) : h1(seed * 8.3) < 0.7 ? vec3(0.42, 0.29, 0.14) : t * 0.8;
				c = mix(dye * 0.75, dye * 1.2, bars * 0.5) * (base.r / 0.85);
				c = mix(c, vec3(0.55, 0.46, 0.27) * (base.r / 0.85), thin * 0.5);
				f = crease;
			}
			c *= mix(0.72, 1.12, f);
			bump = f * 0.006;
		} else if (vext.z > 9.5 && vext.z < 10.5) {
			float dent = vnoise(opos * 34.0 + seed * 5.0);
			c *= mix(0.98, 1.3, dent);
			// brown tarnish in the hollows
			c = mix(c, c * vec3(0.68, 0.62, 0.55), smoothstep(0.5, 0.95, vnoise(opos * 12.0 + seed * 3.0)) * 0.4);
			bump = dent * 0.0022;
		}
		if (bump != 0.0 && px < 0.03) {
			vec3 bx = dFdx(VERTEX); vec3 by = dFdy(VERTEX);
			vec3 g1 = cross(by, NORMAL); vec3 g2 = cross(NORMAL, bx);
			float dt = dot(bx, g1);
			NORMAL = normalize(abs(dt) * NORMAL - sign(dt) * (dFdx(bump) * g1 + dFdy(bump) * g2));
		}
		c = mix(c, vec3(0.4, 0.31, 0.2), smoothstep(0.55, 0.0, opos.y) * 0.4 * (1.0 - metal));
		ALBEDO = c;
		// polished bronze mirrors whatever is round it, and seen from above that is mostly dark ground:
		// full metal turned shields black at noon and by night. Part metal keeps its own colour in any light.
		METALLIC = metal * 0.55;
		ROUGHNESS = clamp(vext.y + (g - 0.5) * 0.2, 0.1, 1.0);
		SPECULAR = 0.4;
	}
}
