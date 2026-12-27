class_name PlanTablet
extends PanelContainer
## The wax tablet: five small drawings, scratched with a stylus, of what the enemy general might be up to. Pick the one
## you think he has in mind. It lies in one low strip along the foot of the screen, so that his whole line can be looked at
## while the drawings are, and the view can still be moved.
## His companies are cut in red clay, ours in cream. In War there are four, one for each of his schemes, with what he would
## have lying in the square for it in the corner.

signal picked(k: String)
signal closed

const WAX := "#33211a"
const WAX2 := "#3d291f"
const CUT := "#e9d3a2"       ## where the stylus went through to the wood
const HIS := "#e07b4c"
const OURS := "#efe2c6"
const DIM := "#a98a62"
const PIC := Vector2(134, 87)
const WORDS := 330.0        ## how wide the words beside the drawings are

static var _cache := {}

var touch := false
var _read := ""
var _grid: GridContainer
var _both: BoxContainer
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
	_both = BoxContainer.new()
	_both.add_theme_constant_override("separation", 12)
	inner.add_child(_both)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_both.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := UIKit.title("What is he up to?", 20, Color(CUT))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var x := UIKit.button("Not yet", func() -> void: close(), 14)
	x.tooltip_text = "Put the tablet away. Click him again when you've made up your mind"
	head.add_child(x)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 7)
	_grid.add_theme_constant_override("v_separation", 7)
	_both.add_child(_grid)
	_tell = UIKit.label("", 15, UIKit.CREAM)
	_tell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tell.custom_minimum_size = Vector2(WORDS, 46)
	vb.add_child(_tell)
	_stakes = UIKit.rich(15)
	_stakes.text = stakes()
	_stakes.custom_minimum_size = Vector2(WORDS, 0)
	_stakes.tooltip_text = UIKit.tip("If he springs it on us, an army that has read the plan loses %d, not %d." % [Plan.SHOCK_READ, Plan.SHOCK])
	_stakes.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_child(_stakes)
	_guard = PressGuard.new()
	add_child(_guard)

## what a guess is worth, in the fewest words
static func stakes() -> String:
	return "[color=#8fcf6a]Right:[/color] +1 momentum, and breaking it costs him %d, not %d.\n[color=#ff9a72]Wrong:[/color] he gets 1 momentum." % [Plan.PRICE_READ, Plan.PRICE]

## what naming his scheme is worth in War. `out`: he has marched already
static func war_stakes(out: bool) -> String:
	return "[color=#8fcf6a]Right:[/color] his road and the towns he wants are marked, and ruining it costs him three times as much.\n[color=#ff9a72]Wrong:[/color] %s." % ("he gets a turn longer to do it" if out else "he marches a turn sooner")

var _war := false

## how it folds into this much width: the words beside the drawings, or over them on a narrow screen
func fold(wide: float) -> void:
	var n := _grid.get_child_count()
	var row := n * PIC.x + (n - 1) * 7.0
	_both.vertical = wide < WORDS + row + 60.0
	_grid.columns = maxi(1, n if wide >= row + 44.0 else mini(3, floori((wide - 37.0) / (PIC.x + 7.0))))

## the four schemes
func open_war(out: bool) -> void:
	_war = true
	_fill(Scheme.choices(), [])
	_stakes.text = war_stakes(out)
	_stakes.tooltip_text = ""
	_show()

## `tried`: the ones he has already used up today, which he won't try again
func open(tried: Array = []) -> void:
	_fill(Plan.choices(), tried)
	_show()

func _fill(list: Array, tried: Array) -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for x: Dictionary in list: _grid.add_child(_leaf(x, x.k in tried))

func _show() -> void:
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

func _say(t: String) -> void: _tell.text = t if t != "" else "You get one guess for each %s. %s a drawing to see what gives it away." % ["scheme" if _war else "plan", "Tap" if touch else "Point at"]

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

## what lies in front of the town for each scheme, scratched about the middle of the drawing, some sixty wide
static func goods(k: String, col := CUT) -> String:
	var line := 'fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"' % col
	var full := 'fill="%s" fill-opacity="0.35" stroke="%s" stroke-width="2.6" stroke-linejoin="round"' % [col, col]
	match k:
		"cut":
			return '<path %s d="M -20 -3 C -16 -8 8 -8 14 -6 L 23 -17 L 23 -25 L 27 -19 L 36 -11 L 33 -6 L 25 -8 C 22 0 20 4 15 5 L 16 20 M 10 5 L 9 20 M -13 4 L -15 20 M -8 5 L -8 20 M -20 -3 C -20 3 -15 5 -8 5 C 0 6 8 6 15 5 M -20 -3 L -25 9"/>' % line + \
				'<path %s d="M -12 -14 C -12 -20 8 -20 9 -14 L 8 1 C 6 5 -10 5 -11 1 Z"/><path %s d="M -4 -18 L -4 3 M 3 -18 L 3 3"/>' % [full, line]
		"throw":
			# spears, a whole army's worth, and all pointing the same way
			return '<path %s stroke-width="3" d="M -26 24 L -14 -12 M -9 24 L -5 -18 M 9 24 L 5 -18 M 26 24 L 14 -12"/><path %s d="M -14 -12 L -18 -11 L -10 -25 L -9 -9 Z M -5 -18 L -9.5 -18 L -3 -32 L -0.5 -17 Z M 5 -18 L 9.5 -18 L 3 -32 L 0.5 -17 Z M 14 -12 L 18 -11 L 10 -25 L 9 -9 Z"/>' % [line.replace(' stroke-width="2.6"', ''), full]
		"starve":
			return '<path %s d="M -28 -10 L 16 -10 L 13 5 L -25 5 Z M -16 -10 L -15 5 M -5 -10 L -5 5 M 6 -10 L 5 5 M 14 3 L 37 12"/><circle cx="-6" cy="10" r="11" fill="none" stroke="%s" stroke-width="3"/><path %s d="M -6 -1 L -6 21 M -17 10 L 5 10"/>' % [line, col, line]
		"coast":
			return '<path %s d="M -29 -4 C -26 9 -16 13 0 13 C 16 13 25 8 30 -8 L 35 -17 L 30 -8 L -29 -4 C -35 -10 -32 -18 -26 -17"/><path %s d="M -16 -4 L -14 11 M -4 -5 L -4 13 M 9 -6 L 8 12 M -20 13 L -25 23 M 17 12 L 22 23 M -34 23 L 34 23"/>' % [full, line]
		"bleed":
			return '<path %s d="M -34 22 L -34 -14 L -29 -14 L -29 -19 L -24 -19 L -24 -14 L -19 -14 L -19 22 Z M 34 22 L 34 -14 L 29 -14 L 29 -19 L 24 -19 L 24 -14 L 19 -14 L 19 22 Z"/><path %s d="M -19 -6 C -10 -16 10 -16 19 -6 M -19 -4 L -11 2 L -11 26 L -19 22 M 19 -4 L 11 2 L 11 26 L 19 22"/>' % [full, line]
	return '<path %s d="M -34 20 C -31 0 -22 -6 -12 -5 C -6 -20 12 -20 17 -6 C 27 -6 32 4 34 20 Z"/><path %s d="M -12 -5 C -14 4 -14 12 -13 20 M 17 -6 C 15 4 16 12 18 20 M 2 -17 C 0 -4 0 8 2 20 M -30 8 C -12 13 12 13 31 8"/>' % [full, line]

## the same in a dark round with a red edge, to hang beside the name of the town
static func badge(k: String) -> Texture2D:
	if _cache.has("badge_" + k): return _cache["badge_" + k]
	var img := Image.new()
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96" width="96" height="96"><circle cx="48" cy="48" r="44" fill="#1c1310" fill-opacity="0.92" stroke="#ff5a3c" stroke-width="5"/><g transform="translate(47.5 47) scale(0.92)">%s</g></svg>' % goods(k, "#ffe2b0"), 1.5)
	img.generate_mipmaps()
	_cache["badge_" + k] = ImageTexture.create_from_image(img)
	return _cache["badge_" + k]

## a town cut in the wax: a square of wall with a tower on it. `ring`: he wants this one
static func _town(x: float, y: float, col: String, ring := false) -> String:
	return '<g transform="translate(%.1f %.1f)"><path d="M -8 7 L -8 -4 L -3 -4 L -3 -9 L 3 -9 L 3 -4 L 8 -4 L 8 7 Z" fill="%s" fill-opacity="0.55" stroke="%s" stroke-width="1.7" stroke-linejoin="round"/>%s</g>' % [x, y, col, col,
		'<circle r="14.5" cy="-0.5" fill="none" stroke="%s" stroke-width="2.2"/>' % HIS if ring else ""]

static func _small(k: String) -> String: return '<g transform="translate(29 25) scale(0.62)">%s</g>' % goods(k)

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
		"cut":
			# the island, and the road through the middle of it broken in two places
			s += '<path d="M 50 34 C 78 24 118 26 149 14 C 152 40 146 70 138 92 C 104 86 74 72 50 60 Z" fill="none" stroke="%s" stroke-width="1.8" stroke-linejoin="round"/>' % DIM
			s += _small(k) + _town(62, 47, OURS) + _town(89, 43, HIS, true) + _town(121, 54, HIS, true) + _town(134, 80, OURS)
			s += _go("M 32 48 C 40 78 66 82 84 65", Vector2(86, 63), Vector2(76, 71), HIS)
		"starve":
			# his men on both the towns that feed ours
			s += _small(k) + _town(118, 50, OURS) + _town(80, 30, HIS, true) + _town(82, 76, HIS, true)
			for x: Array in [[97, 35, 106, 42], [98, 70, 107, 62]]: s += '<path d="M %d %d L %d %d" stroke="%s" stroke-width="2" stroke-dasharray="3 3.4" stroke-linecap="round"/>' % (x + [DIM])
			for x: float in [134.0, 141.0, 148.0]: s += '<path d="M %.0f 60 L %.0f 47 M %.0f 51 l 3 -4 M %.0f 51 l -3 -4" stroke="%s" stroke-width="1.5" stroke-linecap="round"/>' % [x, x, x, x, DIM]
			s += _go("M 34 44 C 40 62 50 72 60 75", Vector2(64, 76), Vector2(53, 72), HIS)
		"coast":
			s += '<path d="M 8 76 C 34 58 52 70 74 58 C 96 46 118 58 150 34" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round"/>' % DIM
			for p: Vector2 in [Vector2(40, 88), Vector2(96, 78), Vector2(130, 74), Vector2(70, 92)]: s += '<path d="M %.0f %.0f q 4 -4 8 0 q 4 4 8 0" fill="none" stroke="%s" stroke-width="1.4" stroke-linecap="round"/>' % [p.x, p.y, DIM]
			s += _small(k) + _town(80, 40, HIS, true) + _town(128, 28, HIS, true)
			s += _go("M 20 82 C 42 70 58 82 74 68", Vector2(77, 65), Vector2(66, 75), HIS)
		"bleed":
			# the open gate, ours going in, and his lying in wait on both sides of it
			s += '<g transform="translate(82 40) scale(0.85)">%s</g>' % goods(k)
			for x: float in [30.0, 134.0]: s += _men(x, 34, HIS, 0 if x < 80 else 180, 18, 9, true) + _men(x, 56, HIS, 0 if x < 80 else 180, 18, 9, true)
			s += _men(82, 90, OURS, -90)
			s += _go("M 82 80 C 83 70 81 62 82 52", Vector2(82, 49), Vector2(82, 62), OURS)
	return s + '</svg>'
