class_name Lids
extends CanvasLayer
## Two eyelids over whatever is on the screen: the player is looking out of the king's eyes. Used by the opening
## and by his death after the eighth charge.

var openness := 1.0: set = _set_open       ## 1 wide open, 0 shut
var level := 0.5                           ## where the slit lies, 0 top to 1 bottom
var _r := ColorRect.new()

func _init() -> void:
	layer = 90
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\nuniform float open = 1.0;\nuniform float level = 0.5;\nvoid fragment() {\n\tfloat x = UV.x * 2.0 - 1.0;\n\tfloat bow = 1.0 - x * x * 0.55;\n\tfloat h = open * 0.95 * bow;\n\tfloat d = abs(UV.y - level) - h * (0.5 + abs(level - 0.5));\n\tfloat e = fwidth(UV.y) * 2.0;\n\tCOLOR = vec4(0.055, 0.04, 0.035, open >= 0.995 ? 0.0 : smoothstep(-e, e, d));\n}"
	_r.material = m
	_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_r)

func _set_open(v: float) -> void:
	openness = v
	(_r.material as ShaderMaterial).set_shader_parameter("open", v)
	(_r.material as ShaderMaterial).set_shader_parameter("level", level)

func to(v: float, secs: float) -> void:
	var t := create_tween()
	t.tween_property(self, "openness", v, secs).set_trans(Tween.TRANS_SINE)
	await t.finished
