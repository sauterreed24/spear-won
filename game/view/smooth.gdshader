shader_type canvas_item;
// Smooths the stepped edges of the drawn field, and puts back a little crispness when it was drawn small and
// stretched. One light pass over the finished picture, in place of having the graphics card draw every edge
// several times over. It finds where the light changes sharply and blends along the edge, never across it.
render_mode unshaded, blend_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float sharpen = 0.0;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 m = textureLod(screen, uv, 0.0).rgb;
	vec3 a = textureLod(screen, uv + vec2(-0.5, -0.5) * px, 0.0).rgb;
	vec3 b = textureLod(screen, uv + vec2(0.5, -0.5) * px, 0.0).rgb;
	vec3 c = textureLod(screen, uv + vec2(-0.5, 0.5) * px, 0.0).rgb;
	vec3 d = textureLod(screen, uv + vec2(0.5, 0.5) * px, 0.0).rgb;
	float lm = luma(m), la = luma(a), lb = luma(b), lc = luma(c), ld = luma(d);
	float lo = min(lm, min(min(la, lb), min(lc, ld)));
	float hi = max(lm, max(max(la, lb), max(lc, ld)));
	vec3 mean = (a + b + c + d) * 0.25;
	vec3 col = m + clamp((m - mean) * sharpen * 2.0, -0.08, 0.08);
	if (hi - lo > max(0.035, hi * 0.11)) {
		vec2 dir = vec2((lc + ld) - (la + lb), (la + lc) - (lb + ld));
		float low = max((la + lb + lc + ld) * 0.03, 0.008);
		dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + low), vec2(-8.0), vec2(8.0)) * px;
		vec3 n = 0.5 * (textureLod(screen, uv - dir * 0.1667, 0.0).rgb + textureLod(screen, uv + dir * 0.1667, 0.0).rgb);
		vec3 w = n * 0.5 + 0.25 * (textureLod(screen, uv - dir * 0.5, 0.0).rgb + textureLod(screen, uv + dir * 0.5, 0.0).rgb);
		float lw = luma(w);
		col = lw < lo || lw > hi ? n : w;
	}
	COLOR = vec4(col, 1.0);
}
