class_name Lids
extends CanvasLayer
## Two eyelids over whatever is on the screen: the player is looking out of the king's eyes. Used by the opening
## and by his death after the eighth charge. They are curved like lids, darker than the glaze, with a few short lashes.

var openness := 1.0: set = _set_open       ## 1 wide open, 0 shut
var level := 0.5: set = _set_level         ## where the slit lies, 0 top to 1 bottom
var _r := ColorRect.new()
var _m := ShaderMaterial.new()

const CODE := "shader_type canvas_item;
uniform float open = 1.0;
uniform float level = 0.5;
uniform float aspect = 1.78;
float lash(vec2 p, float up) {
	// eleven short hairs along a lid, leaning outward, longer toward the outer corner
	float best = 1.0;
	float w = fwidth(p.x);
	for (int i = 0; i < 11; i++) {
		float k = (float(i) + 0.5) / 11.0 * 2.0 - 1.0;
		float x0 = k * 0.88 + sin(float(i) * 7.3) * 0.018;
		float len = (0.052 + 0.03 * abs(k) + 0.012 * sin(float(i) * 4.1)) * (up > 0.0 ? 1.0 : 0.62) * clamp(open * 2.6, 0.12, 1.0);
		float t = p.y / len;
		if (t < -0.2 || t > 1.0) continue;
		float x = x0 + k * (0.035 * t + 0.03 * t * t);
		float half_w = 0.0042 * (1.0 - t) + 0.0004;
		best = min(best, smoothstep(half_w - w, half_w + w, abs(p.x - x)));
	}
	return 1.0 - best;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float wide = smoothstep(0.80, 1.0, open);
	float bow = 1.0 - x * x * mix(0.62, 0.0, wide);
	float up = open * level * 1.12 * bow;
	float dn = open * (1.0 - level) * 1.12 * bow;
	// nearly shut, the slit has the same height wherever it lies
	float slit = open * 0.5 * bow;
	float near = smoothstep(0.35, 0.1, open);
	up = mix(up, slit, near); dn = mix(dn, slit, near);
	float top = UV.y - (level - up);
	float bot = (level + dn) - UV.y;
	float e = fwidth(UV.y);
	float a = max(1.0 - smoothstep(-e, e, top), 1.0 - smoothstep(-e, e, bot));
	float hairs = clamp(open * 14.0, 0.0, 1.0) * (1.0 - wide);
	a = max(a, max(lash(vec2(x, top), 1.0), lash(vec2(x, bot), -1.0) * 0.9) * hairs);
	// the thin light of the clay along the edge of each lid
	float rim = max(smoothstep(e * 3.5, e * 1.0, abs(top + e * 2.5)), smoothstep(e * 3.5, e * 1.0, abs(bot + e * 2.5))) * hairs;
	COLOR = vec4(mix(vec3(0.055, 0.04, 0.035), vec3(0.34, 0.17, 0.08), rim * 0.75), open >= 0.9995 ? 0.0 : a);
}"

func _init() -> void:
	layer = 90
	_m.shader = Shader.new()
	_m.shader.code = CODE
	_r.material = _m
	_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_r)
	_r.visible = false

func _set_open(v: float) -> void:
	if v == openness: return
	openness = v
	_r.visible = v < 0.9995       # wide open they cost nothing
	_m.set_shader_parameter("open", v)

func _set_level(v: float) -> void:
	level = v
	_m.set_shader_parameter("level", v)

func to(v: float, secs: float) -> void:
	var t := create_tween()
	t.tween_property(self, "openness", v, secs).set_trans(Tween.TRANS_SINE)
	await t.finished
