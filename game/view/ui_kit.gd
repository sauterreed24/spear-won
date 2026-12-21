class_name UIKit
## Shared look for the interface: the web build's glazed-pottery palette, Marcellus SC for titles,
## Alegreya Sans for text. Everything is built in code so it stays diffable.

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
	"bostar": {"n": "Bostar", "crest": "#e0475a"},
	"scout": {"n": "Scout", "crest": "#9a74ff"},
	"agathocles": {"n": "Agathocles", "crest": "#45c0e0"},
	"akestes": {"n": "Akestes of Eryx", "crest": "#a6c450"},
	"ailymas": {"n": "Ailymas", "crest": "#e0475a"},
	"hamilcar": {"n": "Hamilcar", "crest": "#eabd45"},
	"gisgo": {"n": "Gisgo", "crest": "#e0475a"},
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
	return CHARS.get(c, {"n": c.capitalize()}).n

## a placeholder portrait: a dark medallion with the speaker's crest colour and initial (R3 brings painted portraits)
class Portrait extends Control:
	var who := "scout"
	var initial := "?"
	func _init(c := "scout", n := "?", px := 72) -> void:
		who = c; initial = n.substr(0, 1).to_upper()
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := size.x / 2
		var c := Vector2(r, r)
		var crest := Color(UIKit.CHARS.get(who, {"crest": "#9a74ff"}).crest)
		draw_circle(c, r, UIKit.GLAZE)
		draw_circle(c, r * 0.9, crest.darkened(0.55))
		draw_arc(c, r * 0.93, 0, TAU, 48, UIKit.TERRA, 2.0, true)
		# a helmet crest arc and the initial
		draw_arc(c + Vector2(0, r * 0.05), r * 0.62, PI * 1.1, PI * 1.9, 24, crest, r * 0.14, true)
		var f := UIKit.title_font
		var fs := int(r * 0.9)
		var ts := f.get_string_size(initial, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(f, c + Vector2(-ts.x / 2, ts.y * 0.32 + r * 0.12), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIKit.CREAM)
