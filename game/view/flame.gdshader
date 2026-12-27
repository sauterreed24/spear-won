shader_type spatial;
// Fire in braziers, torches and camp hearths: one upright quad per flame that turns to face the camera,
// shaped and licked upward by scrolling noise, plus a soft glow quad round it (INSTANCE_CUSTOM.g = 1).
// Additive and unlit, so it costs no lights; the real light comes from a few OmniLights and the fire
// pools the stone and ground shaders add.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://view/see_through.gdshaderinc"
#include "res://view/sink.gdshaderinc"

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float intensity = 2.6;
uniform float glow = 0.3;

varying float ph;
varying float halo;

void vertex() {
	ph = INSTANCE_CUSTOM.r * 10.0;
	halo = INSTANCE_CUSTOM.g;
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 right = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
	if (halo > 0.5) { up = vec3(0.0, 1.0, 0.0); right = vec3(1.0, 0.0, 0.0); }
	// flames stand on their base; halos are centred on the fire
	float lift = halo > 0.5 ? 0.0 : 0.5;
	// a fire on a tower that has been cut away before a company goes with it
	float g = MODEL_MATRIX[3].y;
	float stay;
	if (sink_map.x > 0.5) {
		vec2 at = MODEL_MATRIX[3].xz;
		stay = g - textureLod(sight_tex, (at - sight_rect.xy) * sight_rect.zw, 0.0).g * sight_h > 3.5 ? 1.0 - sunk(at).r : 1.0;
	} else stay = 1.0 - men_behind(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD, g);
	sx *= stay; sy *= stay;
	vec3 v = c + right * VERTEX.x * sx + up * (VERTEX.y + lift) * sy;
	// pull toward the camera a little so the flame isn't cut by its own brazier
	v += normalize(-c) * 0.25;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	vec2 uv = UV;
	if (halo > 0.5) {
		float d = length(uv * 2.0 - 1.0);
		float k = pow(max(0.0, 1.0 - d), 2.2);
		float fl = 0.85 + 0.15 * sin(TIME * 9.0 + ph);
		ALBEDO = vec3(1.0, 0.5, 0.18) * glow * fl;
		ALPHA = k;
	} else {
		float y = 1.0 - uv.y;
		float x = uv.x * 2.0 - 1.0;
		float n = texture(noise_tex, vec2(uv.x * 0.55 + ph, y * 0.5 - TIME * 1.1)).r;
		float n2 = texture(noise_tex, vec2(uv.x * 1.3 - ph * 0.7, y * 1.1 - TIME * 2.3)).g;
		x += (n - 0.5) * 0.9 * y;
		float w = mix(0.75, 0.08, pow(y, 0.8));
		w *= mix(0.35, 1.0, smoothstep(0.0, 0.24, y));   // a flame narrows to its foot
		float body = 1.0 - smoothstep(w * 0.45, w, abs(x));
		body *= smoothstep(0.0, 0.12, y);
		body *= 1.0 - smoothstep(0.45, 0.95, y + (n2 - 0.5) * 0.55);
		float core = pow(body, 2.5) * (1.0 - smoothstep(0.1, 0.6, y));
		vec3 col = vec3(1.0, 0.28, 0.05) * body + vec3(1.0, 0.72, 0.32) * core * 1.4;
		ALBEDO = col * intensity;
		ALPHA = clamp(body, 0.0, 1.0);
	}
}
