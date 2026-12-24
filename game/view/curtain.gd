class_name Curtain
extends CanvasLayer
## What stands in front of a battlefield while it is made ready. A field opens in small steps with pictures drawn in
## between, so the bar moves and the browser never thinks the game has hung. Everything the fight will need is made
## and drawn once behind it, which is why nothing has to be fetched or compiled in the middle of a charge.

const LINES := [
	"Hold the high ground and make him come up to you.",
	"A pike company is a wall in front and a paper screen behind. Mind which way it faces.",
	"Tired men hit softly. Give a company a turn out of the fight and it will come back.",
	"Horse that rides three hexes over open ground strikes with a charge.",
	"Woods hide foot soldiers until the enemy is beside them.",
	"Companies near Menon cost one command. Far ones cost two.",
	"A company with friends behind it cannot be driven back.",
	"Right-click, or press Escape, to put an order away.",
	"Hover over an enemy to see what the fight would cost you before you order it.",
	"Rain swells the rivers. Fords that were easy on a clear day cost more to cross.",
]
static var _next := randi()

var bar: ColorRect
var _track: ColorRect
var _note: Label
var _all: Control
var _k := 0.0
var _shown := 0.0

static func raise(host: Node, heading := "", at_once := false) -> Curtain:
	var c := Curtain.new()
	c.layer = 50
	c.process_mode = Node.PROCESS_MODE_ALWAYS      # paused while it was going up, it hung there in front of the menu for good
	host.add_child(c)
	c._make(heading)
	if at_once: c._all.modulate.a = 1.0
	else:
		c._all.modulate.a = 0.0
		c.create_tween().tween_property(c._all, "modulate:a", 1.0, 0.18)
	return c

## the title picture. In a browser the page has it up before the engine is there and hands it over (tools/godot/webpack.py)
const TITLE := "res://assets/title/beach.webp"
static var from_page := "/title.webp"
static var _handed: Texture2D
static func _title() -> Texture2D:
	if ResourceLoader.exists(TITLE): return load(TITLE)
	if _handed == null: _handed = _read(from_page)
	return _handed

static func _read(path: String) -> Texture2D:
	var img := Image.new()
	if not FileAccess.file_exists(path) or img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK: return null
	return ImageTexture.create_from_image(img)

static func picture() -> TextureRect:
	var t := TextureRect.new()
	t.texture = _title()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _make(heading: String) -> void:
	_all = Control.new()
	_all.theme = UIKit.theme
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_all)
	_all.add_child(picture())
	var shade := ColorRect.new()
	shade.color = Color(0.07, 0.045, 0.03, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.add_child(mid)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	mid.add_child(vb)
	var wide := minf(560.0, get_viewport().get_visible_rect().size.x - 60.0)
	if heading != "":
		var t := UIKit.title(heading, 40)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = wide
		vb.add_child(t)
	_track = ColorRect.new()
	_track.color = Color(UIKit.CREAM, 0.16)
	_track.custom_minimum_size = Vector2(wide, 5)
	vb.add_child(_track)
	bar = ColorRect.new()
	bar.color = UIKit.GOLD
	bar.size = Vector2(0, 5)
	_track.add_child(bar)
	_next += 1
	_note = UIKit.label(LINES[_next % LINES.size()], 17, UIKit.CREAM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(wide, 52)
	vb.add_child(_note)

func say(words: String) -> void: _note.text = words

## how far along it is, 0 to 1. It never runs backwards
func to(k: float) -> void: _k = maxf(_k, clampf(k, 0.0, 1.0))

func _process(d: float) -> void:
	_shown = lerpf(_shown, _k, 1.0 - exp(-minf(d, 0.1) * 12.0))
	bar.size = Vector2(_track.size.x * _shown, _track.size.y)

func lift() -> void:
	to(1.0)
	_all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x: Control in _all.find_children("*", "Control", true, false): x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_all, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)
