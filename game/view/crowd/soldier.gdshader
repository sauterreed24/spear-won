shader_type spatial;
render_mode cull_disabled;
#include "res://view/crowd/skin.gdshaderinc"

// One material for a whole kit. The body surface (CUSTOM2.w = 1) takes skin from the base body's maps,
// light or dark by the soldier's seed. Armour, clothes and weapons take colour and metal per vertex
// (CUSTOM3, CUSTOM2.xy); painted parts (CUSTOM3.a) take the army's colour from the instance COLOR.
// Optional parts (CUSTOM2.z: 1 badge, 2 beard, 3 hair) show for a share of the men set below.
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
	else if (part > 2.5) show = h1(seed * 5.7 + 0.3) < hair;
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

void fragment() {
	if (vext.w > 0.5) {
		vec3 a = mix(texture(tex_light, UV).rgb, texture(tex_dark, UV).rgb, smoothstep(0.35, 0.95, seed) * 0.85);
		ALBEDO = a * vec3(1.02, 0.96, 0.9);
		NORMAL_MAP = texture(tex_normal, UV).rgb;
		ROUGHNESS = texture(tex_rough, UV).r;
		SPECULAR = 0.35;
	} else {
		vec3 base = vcol.rgb;
		// dyed cloth: the army's colour, a little muted like real dye, shaded by the base value
		vec3 t = mix(vec3(dot(tint, vec3(0.3, 0.59, 0.11))), tint, 0.82);
		vec3 c = mix(base, t * (base.r / 0.85), vcol.a);
		float g = vnoise(opos * 40.0) * 0.5 + vnoise(opos * 110.0) * 0.5;
		float metal = vext.x;
		c *= mix(0.9, 1.05, g);
		// a slight variation of hue between men so a company isn't cloned
		c *= 1.0 + (h1(seed * 13.0) - 0.5) * 0.1 * (1.0 - metal);
		ALBEDO = c;
		METALLIC = metal;
		ROUGHNESS = clamp(vext.y + (g - 0.5) * 0.2, 0.1, 1.0);
		SPECULAR = 0.4;
	}
}
