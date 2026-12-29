class_name UIKit
## Shared look for the interface: the web build's glazed-pottery palette, Marcellus SC for titles,
## Alegreya Sans for text. Everything is built in code so it stays diffable.

const RUN_ON := 600              ## ms: a click this soon after the last is still that click going on, and not an answer to what has just come up
const GLAZE := Color("#1b1411")
const GLAZE2 := Color("#2a1f19")
const TERRA := Color("#d47b3f")
const CREAM := Color("#f6ead0")
const GOLD := Color("#eabd45")
const RED := Color("#e0475a")
const GREEN := Color("#8fcf6a")
const MUTED := Color("#bfae92")

const CHARS := {
	"menon": {"n": "", "crest": "#9a74ff"},
	"alexander": {"n": "Alexander", "crest": "#eabd45"},
	"ptolemy": {"n": "Ptolemy", "crest": "#9a74ff"},
	"perdiccas": {"n": "Perdiccas", "crest": "#c0506e"},
	"craterus": {"n": "Craterus", "crest": "#b98a4e"},
	"seleucus": {"n": "Seleucus", "crest": "#7fae9a"},
	"himilco": {"n": "Himilco", "crest": "#c08a3a"},
	"adherbal": {"n": "Adherbal", "crest": "#45c0e0"},
	"maharbal": {"n": "Maharbal", "crest": "#c0506e"},
	"carthalo": {"n": "Carthalo", "crest": "#a6c450"},
	"envoy": {"n": "Punic envoy", "crest": "#e0475a"},
	"captain": {"n": "Captain", "crest": "#9a74ff"},
	"bostar": {"n": "Bostar", "crest": "#e0475a"},
	"scout": {"n": "Scout", "crest": "#9a74ff"},
	"agathocles": {"n": "Agathocles", "crest": "#45c0e0"},
	"akestes": {"n": "Akestes of Eryx", "crest": "#a6c450"},
	"ailymas": {"n": "Ailymas", "crest": "#e0475a"},
	"hamilcar": {"n": "Hamilcar", "crest": "#eabd45"},
	"gisgo": {"n": "Gisgo", "crest": "#e0475a"},
	"entellos": {"n": "Entellos", "crest": "#a6c450"},
	"syr": {"n": "Syracusan envoy", "crest": "#45c0e0"},
	"sosistratus": {"n": "Sosistratus", "crest": "#45c0e0"},
	"postumius": {"n": "Spurius Postumius", "crest": "#f2643f"},
	"veturius": {"n": "Titus Veturius", "crest": "#c06a5a"},
	"pontius": {"n": "Gavius Pontius", "crest": "#7fae6a"},
	"herennius": {"n": "Herennius Pontius", "crest": "#7fae6a"},
	"papirius": {"n": "Papirius Cursor", "crest": "#efe2c6"},
	"fabius": {"n": "Quintus Fabius", "crest": "#8fc4ff"},
	"decius": {"n": "Decius Mus", "crest": "#f4efe4"},
	"publilius": {"n": "Publilius Philo", "crest": "#c9675a"},
	"pontiff": {"n": "The pontiff", "crest": "#d9cdb4"},
	"hanno": {"n": "Hanno", "crest": "#e0475a"},
	"bomilcar": {"n": "Bomilcar", "crest": "#c08a3a"},
	"naravas": {"n": "Naravas", "crest": "#e8b858"},
	"hasdrubal": {"n": "Hasdrubal", "crest": "#eabd45"},
}

static var title_font: Font
static var body_font: Font
static var bold_font: Font
static var heavy_font: Font
static var theme: Theme

static func init() -> void:
	if theme: return
	title_font = load("res://assets/fonts/MarcellusSC-Regular.ttf")
	body_font = load("res://assets/fonts/AlegreyaSans-Regular.ttf")
	bold_font = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	heavy_font = load("res://assets/fonts/AlegreyaSans-ExtraBold.ttf")
	theme = Theme.new()
	theme.default_font = body_font
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("default_color", "RichTextLabel", CREAM)
	theme.set_font("bold_font", "RichTextLabel", bold_font)
	theme.set_font("normal_font", "RichTextLabel", body_font)
	# no italic cut ships with the game, so italics are the regular face leaned over
	var it := FontVariation.new()
	it.base_font = body_font
	it.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	theme.set_font("italics_font", "RichTextLabel", it)
	theme.set_font("font", "Button", bold_font)
	theme.set_font_size("font_size", "Button", 18)
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", Color(CREAM, 0.35))
	theme.set_stylebox("normal", "Button", box(GLAZE2, TERRA, 1, 8, 10))
	theme.set_stylebox("hover", "Button", box(Color("#3a2a20"), GOLD, 1, 8, 10))
	theme.set_stylebox("pressed", "Button", box(Color("#4a3426"), GOLD, 2, 8, 10))
	theme.set_stylebox("disabled", "Button", box(Color(GLAZE2, 0.6), Color(TERRA, 0.3), 1, 8, 10))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "PanelContainer", box(Color(GLAZE, 0.9), Color(TERRA, 0.7), 1, 10, 12))
	theme.set_stylebox("panel", "Panel", box(Color(GLAZE, 0.9), Color(TERRA, 0.7), 1, 10, 12))

	theme.set_stylebox("panel", "TooltipPanel", box(Color("#130d0a", 0.97), Color(GOLD, 0.6), 1, 8, 11))
	theme.set_font("font", "TooltipLabel", body_font)
	theme.set_font_size("font_size", "TooltipLabel", 16)
	theme.set_color("font_color", "TooltipLabel", CREAM)
	var rule := StyleBoxLine.new()
	rule.color = Color(TERRA, 0.45)
	theme.set_stylebox("separator", "HSeparator", rule)
	var grab := box(Color(TERRA, 0.55), Color.TRANSPARENT, 0, 4, 0)
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]: theme.set_stylebox(st, "VScrollBar", grab)
	theme.set_constant("scrollbar_h_separation", "ScrollContainer", 8)
	theme.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 4, 3))

## tooltips don't wrap by themselves: break them into short lines
static func tip(text: String, n := 46) -> String:
	var out := PackedStringArray()
	for par in text.split("\n"):
		var line := ""
		for w in par.split(" "):
			if line.length() + w.length() + 1 > n and line != "": out.append(line); line = w
			else: line = w if line == "" else line + " " + w
		out.append(line)
	return "\n".join(out)

static func box(bg: Color, border: Color, bw := 1, radius := 8, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

static func label(text: String, size := 18, col := CREAM, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font: l.add_theme_font_override("font", font)
	return l

static func title(text: String, size := 28, col := GOLD) -> Label:
	return label(text, size, col, title_font)

static func button(text: String, cb: Callable, size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): Audio.sfx("click", Vector3.INF, -6.0))
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b

static func rich(size := 17) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func char_name(c: String, hero_name: String) -> String:
	if c == "menon": return hero_name
	c = c.get_slice("|", 0)      # (a face with a scar on it is still the same man: Portraits.scarred)
	return CHARS.get(c, {"n": c.capitalize()}).n

## a speaker's portrait medallion
class Portrait extends Control:
	var who := "scout"
	var initial := "?"
	func _init(c := "scout", n := "?", px := 72) -> void:
		who = c; initial = n.substr(0, 1).to_upper()
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER       # round, however tall the words beside him
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _draw() -> void:
		# red-figure portraits (view/portraits.gd), drawn at twice the size for sharp edges on hi-dpi screens
		var px := 128 if size.x <= 64 else 256
		draw_texture_rect(Portraits.texture(who, px), Rect2(Vector2.ZERO, size), false)

## a whole row you can press, with anything in it
class PickRow extends PanelContainer:
	signal pressed
	var on := false          ## the one that is picked
	var live := true         ## can be pressed
	var hbox: HBoxContainer
	var _hot := false
	func _init(is_on := false, is_live := true) -> void:
		on = is_on; live = is_live
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if live: mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hbox)
		mouse_entered.connect(func() -> void: _hot = true; _dress())
		mouse_exited.connect(func() -> void: _hot = false; _dress())
		_dress()
	func _dress() -> void:
		var bg := Color("#4a3018") if on else Color("#3a2a20") if _hot and live else Color(GLAZE2, 0.9 if live else 0.45)
		add_theme_stylebox_override("panel", UIKit.box(bg, GOLD if on or (_hot and live) else Color(TERRA, 0.35 if live else 0.15), 1, 7, 8))
	func _gui_input(e: InputEvent) -> void:
		if live and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
			accept_event()
			Audio.sfx("click", Vector3.INF, -6.0)
			pressed.emit()

## levels as diamonds, like momentum in battle
class Pips extends Control:
	var have := 0
	var most := 3
	func _init(n: int, m: int) -> void:
		have = n; most = m
		custom_minimum_size = Vector2(m * 14, 14)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in most:
			var c := Vector2(7 + i * 14, size.y * 0.5)
			var p := PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)])
			if i < have: draw_colored_polygon(p, GOLD)
			p.append(p[0])
			draw_polyline(p, GOLD if i < have else Color(MUTED, 0.5), 1.0, true)

## a number with a bar, so two companies can be compared at a glance
static func stat(box: Container, name: String, value: String, k: float, col := TERRA) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	box.add_child(hb)
	var l := label(name, 16, MUTED)
	l.custom_minimum_size.x = 74
	hb.add_child(l)
	hb.add_child(meter(k, col, 8))
	var v := label(value, 16, CREAM, bold_font)
	v.custom_minimum_size.x = 34
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(v)

static func meter(k: float, col: Color, tall := 6) -> Control:
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.45), Color.TRANSPARENT, 0, tall / 2, 0))
	bg.custom_minimum_size = Vector2(20, tall)
	bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := Panel.new()
	fg.add_theme_stylebox_override("panel", box(col, Color.TRANSPARENT, 0, tall / 2, 0))
	fg.anchor_right = clampf(k, 0.0, 1.0)
	fg.anchor_bottom = 1.0
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(fg)
	return bg

## an icon on a dark tile
static func tile(icon: String, px := 42, col := CREAM) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color("#130d0a"), Color(col, 0.4), 1, 6, int(px * 0.16)))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Icons.rect(icon, int(px * 0.68), col))
	return p

## a price: a coin and a number, red when the chest can't meet it
static func price(text: String, ok := true) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := GOLD if ok else Color("#e58a72")
	hb.add_child(Icons.rect("coins", 17, c))
	hb.add_child(label(text, 17, c, bold_font))
	return hb

## the one button a page is for
static func main_button(text: String, cb: Callable, px := 20) -> Button:
	var b := button(text, cb, px)
	b.add_theme_stylebox_override("normal", box(Color("#6b3a18"), GOLD, 2, 9, 10))
	b.add_theme_stylebox_override("hover", box(Color("#8a4c20"), GOLD, 2, 9, 10))
	b.add_theme_stylebox_override("pressed", box(Color("#50290f"), GOLD, 2, 9, 10))
	return b
