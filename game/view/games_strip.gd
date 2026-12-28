class_name GamesStrip
extends PanelContainer
## The Funeral Games as they stand, over the open middle of the camp: five faces, the wreaths each has had, and the half bones
## that lie between you and them. Point at a face for the words. At Carthage the wing is yours to give, and a click gives it.

signal wing_given(id: String)

const FACE := 66
var camp: Campaign
var faces: Array[Face] = []
var _line: Label
var _more: Label
var _over := ""
var gives := false              ## the wing is yours to give tonight

static func due(c: Campaign) -> bool: return Rivals.in_games(c) and int(c.data.ch) > 0

func _init(c: Campaign) -> void:
	camp = c
	gives = str(c.chapter_meta().id) == "byrsa"

func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.86), Color(UIKit.TERRA, 0.4), 1, 10, 10))
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vb)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hb)
	var list := Rivals.standing(camp)
	for x: Dictionary in list:
		var f := Face.new(self, x)
		hb.add_child(f)
		faces.append(f)
	_line = UIKit.label("", 17, UIKit.CREAM)
	_more = UIKit.label("", 15, UIKit.MUTED)
	for l: Label in [_line, _more]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.custom_minimum_size.x = 420
		vb.add_child(l)
	_rest()

static func wreath_words(n: int) -> String: return "No wreaths yet" if n == 0 else "One wreath" if n == 1 else "%s wreaths" % Company._num(n).capitalize()

func show_words(id: String) -> void:
	_over = id
	var x: Dictionary = {}
	for f in faces: if f.x.id == id: x = f.x
	if x.is_empty(): _rest(); return
	var me := id == "menon"
	_line.text = "%s. %s" % ["You" if me else Rivals.NAMES[id], wreath_words(x.n)] + (". " + str(x.why) if x.why != "" else "") + ". " + ("" if me else Rivals.bone_words(id, x.bone) + "." + (" " + x.broke + "." if x.broke != "" else ""))
	var opis := GamesTalk.opis_card(camp) if id == "seleucus" else ""
	_more.text = "Every man here wants to hear his own name." if me else opis if opis != "" else GamesTalk.ABOUT[id]
	if gives and not me: _more.text = Rivals.HABIT[id] + ". " + _minds(id)
	_more.visible = _more.text != ""

func _minds(id: String) -> String:
	var who := Rivals.passed_over(camp, id)
	return "" if who == "" else "You'll owe %s one for passing him over." % Rivals.NAMES[who] if int(camp.data.rivals[who].bone) >= 0 else "%s won't like it." % Rivals.NAMES[who]

func _rest() -> void:
	_over = ""
	var w := Rivals.wing_of(camp)
	if gives:
		_line.text = "Who has the wing at Carthage? You've given it to %s." % Rivals.NAMES[w]
		_more.text = Rivals.HABIT[w] + ". " + _minds(w)
	else:
		_line.text = "%s has the wing in the next battle." % Rivals.NAMES[w] if w != "" else ""
		_more.text = "%s wears the wreath, so his friends take one of your places." % Rivals.NAMES[camp.data.wears] if Rivals.takes(camp) else ""
	_line.visible = _line.text != ""
	_more.visible = _more.text != ""

func give(id: String) -> void:
	if not gives or id == "menon" or id == Rivals.wing_of(camp): return
	if Rivals.choose_wing(camp, id):
		Audio.sfx("order")
		wing_given.emit(id)

## one of them
class Face extends Control:
	var strip: GamesStrip
	var x := {}
	func _init(s: GamesStrip, standing: Dictionary) -> void:
		strip = s; x = standing
		custom_minimum_size = Vector2(FACE + 18, FACE + 44)
		mouse_filter = Control.MOUSE_FILTER_STOP
		if s.gives and x.id != "menon": mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void: strip.show_words(x.id); queue_redraw())
		mouse_exited.connect(func() -> void:
			if strip._over == x.id: strip._rest()
			queue_redraw())
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if strip.gives: strip.give(x.id)
			else: strip.show_words(x.id)
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 4 + FACE * 0.5)
		var wing: bool = strip.gives and Rivals.wing_of(strip.camp) == x.id
		if wing or strip._over == x.id: draw_circle(c, FACE * 0.5 + 3.5, Color(UIKit.GOLD, 1.0 if wing else 0.5), true, -1.0, true)
		draw_texture_rect(Portraits.texture(x.id, FACE * 2), Rect2(c - Vector2.ONE * FACE * 0.5, Vector2.ONE * FACE), false)
		# the one who wears it has it on him, and what he has had is counted underneath
		if x.wears: draw_texture_rect(Portraits.wreath(), Rect2(c + Vector2(FACE * 0.18, -FACE * 0.56), Vector2(30, 30)), false)
		var called: String = strip.camp.data.name if x.id == "menon" else Rivals.NAMES[x.id]
		draw_string(UIKit.bold_font, Vector2(0, FACE + 20), called, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, UIKit.CREAM if x.wears or strip._over == x.id else Color(UIKit.CREAM, 0.8))
		var y := FACE + 34.0
		var t := str(x.n)
		var f := UIKit.bold_font
		var col := UIKit.GOLD if x.n > 0 else UIKit.MUTED
		draw_texture_rect(Portraits.wreath(), Rect2(c.x - 20, y - 9, 18, 18), false, Color.WHITE if x.n > 0 else Color(1, 1, 1, 0.35))
		draw_string(f, Vector2(c.x + 3, y + 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)
		if int(x.bone) != 0: GamesStrip.bone(self, c + Vector2(-FACE * 0.42 if x.bone < 0 else FACE * 0.42, FACE * 0.32), 30.0, x.bone)

## half a knucklebone, broken down the middle. The pale half is one you hold, the red half is one he holds
static func bone(ci: CanvasItem, at: Vector2, px: float, owes: int) -> void:
	var s := 1.0 if owes > 0 else -1.0
	var k := px / 24.0
	var p := PackedVector2Array()
	for v: Vector2 in [Vector2(-1, -9), Vector2(4, -11), Vector2(9, -9), Vector2(11, -5), Vector2(8, -1), Vector2(8, 2), Vector2(11, 6), Vector2(8, 10), Vector2(3, 10), Vector2(-1, 9), Vector2(-3, 5), Vector2(1, 2), Vector2(-2, -2), Vector2(1, -5)]:
		p.append(at + Vector2((v.x - 4) * s, v.y) * k)
	var ring := p.duplicate()
	ring.append(p[0])
	ci.draw_polyline(ring, UIKit.GLAZE, 6.0 * k, true)
	ci.draw_colored_polygon(p, UIKit.CREAM if owes > 0 else Color("#e07a62"))
	ci.draw_arc(at + Vector2(3 * s, 0) * k, 2.6 * k, 0, TAU, 12, Color(UIKit.GLAZE, 0.75), 1.4 * k, true)
