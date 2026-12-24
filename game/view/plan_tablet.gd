class_name PlanTablet
extends PanelContainer
## The wax tablet: five small drawings, scratched with a stylus, of what the enemy general might be up to. Pick the one
## you think he has in mind. It lies at the right of the screen, where the forecast lies, so the field can still be read.
## His companies are cut in red clay, ours in cream.

signal picked(k: String)
signal closed

const WAX := "#33211a"
const WAX2 := "#3d291f"
const CUT := "#e9d3a2"       ## where the stylus went through to the wood
const HIS := "#e07b4c"
const OURS := "#efe2c6"
const DIM := "#a98a62"
const PIC := Vector2(170, 110)

static var _cache := {}

var touch := false
var _read := ""
var _grid: GridContainer
var _tell: Label
var _stakes: RichTextLabel
var _guard: PressGuard       ## a click still on its way from the look over his shoulder is no guess
var _tw: Tween

static func release() -> void: _cache.clear()

func _init() -> void:
	name = "PlanTablet"
	# the wooden leaf round the wax
	var st := UIKit.box(Color("#5b3a22"), Color("#24150c"), 2, 7, 11)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 10
	add_theme_stylebox_override("panel", st)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UIKit.box(Color(WAX), Color("#1b100a"), 2, 4, 9))
	add_child(inner)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	inner.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := UIKit.title("What is he up to?", 20, Color(CUT))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := UIKit.button("Not yet", func() -> void: close(), 14)
	x.tooltip_text = "Put the tablet away. Click him again when you've made up your mind"
	head.add_child(x)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 7)
	_grid.add_theme_constant_override("v_separation", 7)
	vb.add_child(_grid)
	_tell = UIKit.label("", 15, UIKit.CREAM)
	_tell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tell.custom_minimum_size = Vector2(PIC.x, PIC.y)
	_tell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stakes = UIKit.rich(15)
	_stakes.text = stakes()
	_stakes.custom_minimum_size = Vector2(PIC.x * 2 + 7, 0)
	vb.add_child(_stakes)
	_guard = PressGuard.new()
	add_child(_guard)

## what a guess is worth, in the fewest words
static func stakes() -> String:
	return "[color=#8fcf6a]Right:[/color] +1 momentum, and breaking the plan costs his army %d, not %d. If he springs it we lose %d, not %d.\n[color=#ff9a72]Wrong:[/color] he gets 1 momentum." % [Plan.PRICE_READ, Plan.PRICE, Plan.SHOCK_READ, Plan.SHOCK]

## `tried`: the ones he has already used up today, which he won't try again
func open(tried: Array = []) -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		if c != _tell: c.queue_free()
	for x: Dictionary in Plan.choices(): _grid.add_child(_leaf(x, x.k in tried))
	_grid.add_child(_tell)
	_say("")
	_read = ""
	visible = true
	size = Vector2.ZERO
	_guard.begin()
	modulate.a = 0.0
	if _tw: _tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 1.0, PressGuard.UP)

func close() -> void:
	if not visible: return
	visible = false
	closed.emit()

func _say(t: String) -> void: _tell.text = t if t != "" else "You get one guess for each plan. %s a drawing to see what gives it away." % ("Tap" if touch else "Point at")

func _leaf(x: Dictionary, tried: bool) -> Button:
	var bt := Button.new()
	bt.focus_mode = Control.FOCUS_NONE
	bt.custom_minimum_size = PIC + Vector2(0, 22)
	for s: String in ["normal", "hover", "pressed", "disabled"]:
		bt.add_theme_stylebox_override(s, UIKit.box(Color(WAX2) if s != "hover" else Color("#553726"), Color(UIKit.GOLD, 0.9) if s in ["hover", "pressed"] else Color("#1f130c"), 2 if s in ["hover", "pressed"] else 1, 4, 0))
	bt.disabled = tried
	var p := TextureRect.new()
	p.texture = drawing(x.k)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.position = Vector2(0, 2); p.size = PIC
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.35 if tried else 1.0
	bt.add_child(p)
	var l := UIKit.label(x.n, 15, UIKit.MUTED if tried else Color(CUT), UIKit.bold_font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, PIC.y - 1); l.size = Vector2(PIC.x, 20)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.add_child(l)
	bt.mouse_entered.connect(func() -> void: _say("He has tried that one today." if tried else x.d))
	bt.mouse_exited.connect(func() -> void: _say(""))
	# a finger can't point without pressing, so its first press only reads the drawing out
	bt.pressed.connect(func() -> void:
		if not _guard.meant(): return
		if touch and _read != x.k: _read = x.k; _say(x.d + " Tap again to say so."); return
		picked.emit(x.k))
	bt.set_meta("k", x.k)
	return bt

# ------------------------------------------------------------------ the drawings

static func drawing(k: String) -> Texture2D:
	if _cache.has(k): return _cache[k]
	var img := Image.new()
	img.load_svg_from_string(svg(k), 2.4)
	img.generate_mipmaps()
	_cache[k] = ImageTexture.create_from_image(img)
	return _cache[k]

## a company: a small block of men cut into the wax, its front edge doubled. `way` is where it faces, in degrees (90 is
## down the tablet). Men nobody can see are only dotted in
static func _men(x: float, y: float, col: String, way := 90.0, w := 21.0, h := 11.0, unseen := false) -> String:
	var s := '<g transform="translate(%.1f %.1f) rotate(%.1f)">' % [x, y, way - 90.0]
	s += '<path d="M %.1f %.1f L %.1f %.1f L %.1f %.1f L %.1f %.1f Z" fill="%s" fill-opacity="%s" stroke="%s" stroke-width="1.7" stroke-linejoin="round"%s/>' % [
		-w / 2 - 0.4, -h / 2 + 0.5, w / 2 + 0.6, -h / 2 - 0.3, w / 2 - 0.3, h / 2 + 0.4, -w / 2 + 0.2, h / 2 - 0.2, col, "0.1" if unseen else "0.62", col, ' stroke-dasharray="2.6 2.4"' if unseen else ""]
	if not unseen: s += '<path d="M %.1f %.1f L %.1f %.1f" stroke="%s" stroke-width="2.4" stroke-linecap="round"/>' % [-w / 2 - 1.0, h / 2 + 2.4, w / 2 + 1.2, h / 2 + 2.0, col]
	return s + '</g>'

## a stroke of the stylus with a head on it; the last two points give the way it goes
static func _go(d: String, tip: Vector2, from: Vector2, col := CUT, dash := false) -> String:
	var v := (tip - from).normalized()
	var a := tip - v.rotated(0.5) * 8.5; var z := tip - v.rotated(-0.5) * 8.5
	return '<path d="%s" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round"%s/><path d="M %.1f %.1f L %.1f %.1f L %.1f %.1f" fill="none" stroke="%s" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>' % [
		d, col, ' stroke-dasharray="4.5 3.6"' if dash else "", a.x, a.y, tip.x, tip.y, z.x, z.y, col]

static func _tree(x: float, y: float, s := 1.0) -> String:
	return '<g transform="translate(%.1f %.1f) scale(%.2f)" fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round"><path d="M 0 13 L 0.5 3"/><path d="M -8 5 C -13 1 -9 -5 -6 -6 C -6 -13 5 -13 6 -7 C 12 -6 12 3 7 5 C 3 7 -4 7 -8 5 Z"/><path d="M -3 -3 L 1 -5 M 2 1 L 5 -1"/></g>' % [x, y, s, DIM]

static func svg(k: String) -> String:
	var s := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 158 102" width="158" height="102">'
	# the wax is never quite smooth
	for l: String in ["M 6 18 C 40 15 70 21 118 16", "M 30 88 C 70 92 110 86 150 90", "M 100 52 C 120 50 138 54 152 51", "M 4 60 C 20 62 34 58 46 61"]:
		s += '<path d="%s" fill="none" stroke="#4a3226" stroke-width="1.2"/>' % l
	match k:
		"envelop":
			for x: float in [55.0, 79.0, 103.0]: s += _men(x, 22, HIS)
			for x: float in [55.0, 79.0, 103.0]: s += _men(x, 74, OURS, -90)
			s += _men(28, 28, HIS, 120, 17) + _men(130, 28, HIS, 60, 17)
			s += _go("M 20 40 C 10 62 14 82 34 82", Vector2(37, 81), Vector2(24, 82)) + _go("M 138 40 C 148 62 144 82 124 82", Vector2(121, 81), Vector2(134, 82))
		"retreat":
			s += _men(36, 34, HIS, 45) + _men(122, 34, HIS, 135)
			s += _men(66, 17, HIS, 90, 17, 9) + _men(92, 17, HIS, 90, 17, 9)
			s += _go("M 66 56 C 64 46 65 38 66 30", Vector2(66, 29), Vector2(65, 40), HIS, true) + _go("M 92 56 C 94 46 93 38 92 30", Vector2(92, 29), Vector2(93, 40), HIS, true)
			for x: float in [55.0, 79.0, 103.0]: s += _men(x, 86, OURS, -90)
			s += _go("M 79 76 C 80 66 78 58 79 47", Vector2(79, 45), Vector2(79, 58), OURS)
		"refuse":
			s += _men(30, 26, HIS, 90, 22) + _men(30, 43, HIS, 90, 22) + _men(56, 27, HIS, 90, 22) + _men(56, 44, HIS, 90, 22)
			s += _men(84, 29, HIS) + _men(109, 21, HIS) + _men(134, 13, HIS)
			for x: float in [43.0, 69.0, 95.0, 121.0]: s += _men(x, 88, OURS, -90)
			s += _go("M 30 53 C 31 62 30 66 31 73", Vector2(31, 75), Vector2(30, 64)) + _go("M 56 54 C 55 62 56 66 56 73", Vector2(56, 75), Vector2(56, 64))
		"reserve":
			s += '<path d="M 50 30 C 58 12 74 8 82 10 C 94 11 104 18 110 31" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round"/>' % DIM
			s += '<path d="M 60 24 L 64 30 M 71 17 L 74 25 M 83 15 L 85 24 M 95 19 L 95 28" stroke="%s" stroke-width="1.4" stroke-linecap="round"/>' % DIM
			s += _men(69, 9, HIS, 90, 18, 9, true) + _men(92, 9, HIS, 90, 18, 9, true)
			for x: float in [18.0, 42.0, 118.0, 142.0]: s += _men(x, 44, HIS)
			for x: float in [55.0, 79.0, 103.0]: s += _men(x, 88, OURS, -90)
			s += _go("M 80 34 C 82 46 78 60 80 72", Vector2(80, 75), Vector2(79, 62))
		"hammer":
			for p: Vector2 in [Vector2(16, 46), Vector2(36, 40), Vector2(12, 68), Vector2(33, 78)]: s += _tree(p.x, p.y)
			s += _men(24, 59, HIS, 10, 18, 9, true)
			for x: float in [88.0, 113.0, 138.0]: s += _men(x, 20, HIS)
			for x: float in [82.0, 107.0, 132.0]: s += _men(x, 70, OURS, -90)
			s += _go("M 42 60 C 50 60 58 64 64 68", Vector2(66, 69), Vector2(56, 63))
	return s + '</svg>'
