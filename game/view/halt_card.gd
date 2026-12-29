class_name HaltCard
extends PanelContainer
## Outside Rome at a glance: what the ford and the gate are worth so far, what the army comes away with if it stops now, and the
## button that stops it. PieceF keeps it.

const INK := Color("#f3ead4")
const DIM := Color(1, 1, 1, 0.24)
const RED := Color("#e0533a")
const GOLD := Color("#eabd45")
const WIDE := 272.0
const ROW := 27.0

signal halt
signal tapped(text: String)

var b: Battle
var go: Button
var _pic: Control
var _line: RichTextLabel
var _was := []
var _bump := [0.0, 0.0]         ## one of the two has just changed
var _ready_ := false             ## he can be told to stop, and the button has said so

func _init() -> void:
	name = "HaltCard"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var st := UIKit.box(Color("#2a211cf2"), Color("#8a7a5c"), 2, 7, 9)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 8
	add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	add_child(vb)
	var t := UIKit.title("Rome won't break", 17, INK)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	_pic = Control.new()
	_pic.custom_minimum_size = Vector2(WIDE, ROW * 2.0)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.draw.connect(_paint)
	vb.add_child(_pic)
	_line = UIKit.rich(15)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.custom_minimum_size = Vector2(WIDE, 0)
	vb.add_child(_line)
	go = UIKit.button("Call them off", func() -> void: halt.emit(), 18)
	go.name = "CallOff"
	go.focus_mode = Control.FOCUS_NONE
	vb.add_child(go)

func sync(battle: Battle) -> void:
	b = battle
	var now := [Halt.held(b, "ford"), Halt.held(b, "gate")]
	if _was.size(): for i in 2: if now[i] != _was[i]: _bump[i] = 1.6
	_was = now
	var no := Halt.why_not(b)
	go.disabled = no != ""
	go.tooltip_text = UIKit.tip(RomeTalk.call_words(b))
	_line.text = words(b)
	if no == "" and not _ready_:
		_ready_ = true
		var tw := go.create_tween().set_loops(3)
		tw.tween_property(go, "modulate", Color(1.5, 1.4, 1.1), 0.35)
		tw.tween_property(go, "modulate", Color.WHITE, 0.5)
	_pic.queue_redraw()

func _process(d: float) -> void:
	for i in 2: if _bump[i] > 0.0: _bump[i] -= d; _pic.queue_redraw()

## what stopping now is worth, or what has to happen first
static func words(b: Battle) -> String:
	if Halt.points(b) < Halt.LEAST and b.turn >= Halt.FROM:
		return "They're worth [b]%d[/b] between them. At %d you can call the army off" % [Halt.points(b), Halt.LEAST]
	if Halt.points(b) < Halt.LEAST: return "Hold them until they're worth %d between them, and you can call the army off from turn %d" % [Halt.LEAST, Halt.FROM]
	if b.turn < Halt.FROM: return "From turn %d you can call the army off" % Halt.FROM
	var out := "Stop now with [b]%s[/b]" % RomeTalk.got_words(Halt.held(b, "ford"), Halt.held(b, "gate"))
	if Halt.marshal(b) == "deaf": out += "\n[color=#ff9a72]%s is too near the wall to hear you[/color]" % Rivals.NAMES[Rivals.of(b).who]
	return out

func _paint() -> void:
	if b == null or not Halt.on(b): return
	for i in 2:
		var k: String = Halt.PLACES[i]
		var y := ROW * (i + 0.5)
		var who := Halt.stands(b, k)
		var hot := clampf(_bump[i], 0.0, 1.0)
		_pic.draw_string(UIKit.bold_font, Vector2(2, y + 6), RomeTalk.SHORT[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
		for j in Halt.MOST: pip(_pic, Vector2(98 + j * 22, y), 8.0 + 3.0 * hot * float(j == Halt.held(b, k) - 1), GOLD.lerp(Color.WHITE, hot * 0.6) if j < Halt.held(b, k) else DIM)
		_pic.draw_string(UIKit.bold_font, Vector2(168, y + 6), {"A": "Ours", "B": "Theirs", "": "Nobody there"}[who], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, {"A": Color("#c3a6ff"), "B": Color("#ff8a6a"), "": Color(INK, 0.6)}[who])

static func pip(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)

func _get_tooltip(_at: Vector2) -> String: return UIKit.tip(rule())
static func rule() -> String:
	return "Kill as many as you like and Rome sends out more, so there's no breaking this army.\nThe ford and the ground outside the gate each go up by one when the enemy's turn ends with a company of yours standing there, as far as %d. If one of theirs is standing there it goes back to nothing.\nFrom turn %d on your own army loses %d morale every turn it stays, and more for every company of boys it kills. If it breaks you've lost.\nThe battle is won when you call the army off." % [Halt.MOST, Halt.FROM + 1, Halt.TOLL]

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit(rule())

# ------------------------------------------------------------------ the same thing over the ground itself

## a small plate over each of the two places, the same size on the screen from any height
class Pins extends Control:
	const PLATE := Vector2(122, 44)
	var v: BattleView
	var boxes: Array[Rect2] = []
	func _init(view: BattleView) -> void:
		v = view
		name = "HaltPins"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
	func _process(_d: float) -> void: if visible: queue_redraw()
	func _draw() -> void:
		var cam := v.rig.cam
		boxes.clear()
		if cam == null: return
		var under := v._under_panels()
		for k: String in Halt.PLACES:
			var c := Halt.cell(v.b, k)
			var at := v.field.cell_pos(c) + Vector3(0, 5.4 if v.b.unit_at(c) else 2.0, 0)
			if cam.is_position_behind(at): continue
			var r := Rect2(cam.unproject_position(at) - Vector2(PLATE.x * 0.5, PLATE.y + 22.0), PLATE)
			if not Rect2(Vector2.ZERO, size).intersects(r) or under.any(func(u: Rect2) -> bool: return u.intersects(r)): continue
			boxes.append(r)
			var who := Halt.stands(v.b, k)
			var rim: Color = {"A": Color("#a884f0"), "B": Color("#e0533a"), "": Color("#8a7a5c")}[who]
			draw_style_box(_box(rim), r)
			draw_colored_polygon(PackedVector2Array([Vector2(r.get_center().x - 7, r.end.y), Vector2(r.get_center().x + 7, r.end.y), Vector2(r.get_center().x, r.end.y + 9)]), rim)
			var n: String = RomeTalk.SHORT[k]
			var w := UIKit.bold_font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(UIKit.bold_font, Vector2(r.get_center().x - w * 0.5, r.position.y + 18), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, HaltCard.INK)
			for j in Halt.MOST: HaltCard.pip(self, Vector2(r.get_center().x + (j - (Halt.MOST - 1) * 0.5) * 20.0, r.position.y + 31), 7.0, HaltCard.GOLD if j < Halt.held(v.b, k) else HaltCard.DIM)
	var _b := {}
	func _box(rim: Color) -> StyleBoxFlat:
		if not _b.has(rim): _b[rim] = UIKit.box(Color(UIKit.GLAZE, 0.86), rim, 2, 7, 4)
		return _b[rim]
