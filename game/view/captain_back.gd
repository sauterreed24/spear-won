class_name CaptainBack
extends Control
## An enemy captain we let go is on the field again: his portrait with the scars we gave him, his name, and what he has
## learned since, on a band of black glaze. It goes by itself, and a click or a key sends it away sooner.

signal gone

const LASTS := 4.2
const TALL := 176.0

var c: Dictionary
var _t := 0.0
var _off := -1.0                 ## seconds since it was told to go
var _words: VBoxContainer
var _face: UIKit.Portrait

func _init(captain: Dictionary) -> void:
	c = captain
	name = "CaptainBack"
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	theme = UIKit.theme
	_face = UIKit.Portrait.new(c.face, c.name, 212)
	add_child(_face)
	_words = VBoxContainer.new()
	_words.add_theme_constant_override("separation", 2)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	var l := UIKit.title(c.name, 46)
	_words.add_child(l)
	for t: String in ["He's back."] + c.tricks.map(func(x: String) -> String: return x.trim_suffix(".") + "."):
		var w := UIKit.label(t, 21, UIKit.CREAM)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_words.add_child(w)
	_place()

func _place() -> void:
	var vs := get_viewport_rect().size
	size = vs
	var k := smoothstep(0.0, 1.0, clampf(_t / 0.45, 0.0, 1.0)) * (1.0 - smoothstep(0.0, 1.0, clampf(_off / 0.35, 0.0, 1.0)))
	var y := vs.y * 0.7
	var face := minf(212.0, vs.x * 0.34)
	var wide := minf(620.0, vs.x - face - 50.0)
	var x := maxf(12.0, (vs.x - face - wide - 26.0) * 0.5)
	_face.size = Vector2(face, face)
	_face.position = Vector2(x - (1.0 - k) * 130.0, y - face * 0.5)
	_words.custom_minimum_size.x = wide
	_words.size = Vector2(wide, 0)
	_words.position = Vector2(x + face + 26.0 + (1.0 - k) * 70.0, y - _words.get_combined_minimum_size().y * 0.5)
	modulate.a = k
	queue_redraw()

func _process(d: float) -> void:
	_t += d
	if _off >= 0.0: _off += d
	elif _t > LASTS: _off = 0.0
	_place()
	if _off > 0.35:
		set_process(false)
		gone.emit()
		queue_free()

func _exit_tree() -> void: if _off <= 0.35: gone.emit()

func _draw() -> void:
	var y := size.y * 0.7
	var tall := maxf(TALL, _words.get_combined_minimum_size().y + 44.0)
	var r := Rect2(0, y - tall * 0.5, size.x, tall)
	draw_rect(r, Color(UIKit.GLAZE, 0.9))
	for s: float in [-1.0, 1.0]:
		var at := y + s * (tall * 0.5 - 9.0)
		draw_line(Vector2(0, at - s * 13.0), Vector2(size.x, at - s * 13.0), UIKit.TERRA, 1.5)
		draw_line(Vector2(0, at + s * 9.0), Vector2(size.x, at + s * 9.0), UIKit.TERRA, 2.0)
		# the running key, as on a jar
		var u := 20.0
		for i in ceili(size.x / u):
			var x := i * u
			draw_polyline(PackedVector2Array([Vector2(x, at + 5), Vector2(x, at - 6), Vector2(x + 15, at - 6), Vector2(x + 15, at + 1), Vector2(x + 7, at + 1), Vector2(x + 7, at - 2)]), Color(UIKit.TERRA, 0.85), 1.8)
			draw_line(Vector2(x, at + 5), Vector2(x + u, at + 5), Color(UIKit.TERRA, 0.85), 1.8)

func _input(e: InputEvent) -> void:
	var go: bool = e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventScreenTouch and e.pressed
	if go and _off < 0.0 and _t > 0.25: _off = 0.0
	if go or e is InputEventMouseButton or e is InputEventScreenTouch: get_viewport().set_input_as_handled()
