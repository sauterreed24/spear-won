class_name VowCard
extends PanelContainer
## Decius under Vesuvius at a glance: the wounds he has left in him, how many of ours are beside him out of the three it takes to
## pull him down, and whom he rides at when this turn ends. PieceE keeps it.

const INK := Color("#f3ead4")
const DIM := Color(1, 1, 1, 0.24)
const RED := Color("#e0533a")
const GOLD := Color("#eabd45")
const ONE := 30.0

var b: Battle
var _pic: Control
var _line: RichTextLabel
var _bump := 0.0                 ## somebody has just come up beside him, or he's been hurt
var _was := [-1, -1]

func _init() -> void:
	name = "VowCard"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var st := UIKit.box(Color("#2a211cf2"), Color("#8a7a5c"), 2, 7, 9)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 8
	add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	add_child(vb)
	var t := UIKit.title("Decius wants to die", 17, INK)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	_pic = Control.new()
	_pic.custom_minimum_size = Vector2(266, 60)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.draw.connect(_paint)
	vb.add_child(_pic)
	_line = UIKit.rich(15)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.custom_minimum_size = Vector2(266, 0)
	vb.add_child(_line)

func sync(battle: Battle, x: Dictionary) -> void:
	b = battle
	var now := [Vow.left(b), Vow.beside(b).size()]
	if _was[0] >= 0 and now != _was: _bump = 1.4
	_was = now
	_line.text = words(b, x)
	_line.visible = b.phase == "player"
	_pic.queue_redraw()

func _process(d: float) -> void:
	if _bump > 0.0: _bump -= d; _pic.queue_redraw()

## who he rides at, and what comes of it as things stand
static func words(b: Battle, x: Dictionary) -> String:
	if x.get("t") == null: return "He can't get at anybody. He'll come as near as he can"
	var t: Unit = x.t
	var out := "End the turn and he rides at [b]%s[/b]" % t.name
	if Lanes.opened(b, t): return out + "\n[color=#8fcf6a]%s[/color]" % ("They let him through, and he pulls up behind them" if x.to else "They let him by, but there's no room behind them")
	if x.kills: return out + "\n[color=#ff8a6a]Their blow back would kill him[/color]"
	return out + "\n[color=#ffc24a]%s[/color]" % ("They strike back, and that's a wound" if b.can_counter(t, Vow.man(b), x.from) else "They can't strike back")

func _paint() -> void:
	if b == null or not Vow.riding(b): return
	var k := clampf(_bump, 0.0, 1.0)
	var w := Vow.wounds(b)
	for i in w:
		var at := Vector2(18 + i * ONE, 15)
		var on := i < Vow.left(b)
		_drop(at, RED if on else DIM)
	_pic.draw_string(UIKit.bold_font, Vector2(18 + w * ONE, 21), "%d blow%s and he's dead" % [Vow.left(b), "" if Vow.left(b) == 1 else "s"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK if Vow.left(b) > 1 else Color("#ff8a6a"))
	var by := Vow.beside(b).size()
	for i in Vow.BESIDE:
		var on := i < by
		_pic.draw_texture_rect(Icons.tex("shield", 48), Rect2(Vector2(6 + i * ONE, 33), Vector2(24, 24)), false, GOLD.lerp(Color.WHITE, k * 0.6) if on else DIM)
	_pic.draw_string(UIKit.bold_font, Vector2(18 + Vow.BESIDE * ONE, 51), "%s of 3 beside him" % ["None", "One", "Two", "Three"][mini(by, 3)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)

func _drop(at: Vector2, c: Color) -> void:
	var p := PackedVector2Array([at + Vector2(0, -11)])
	for i in 13:
		var a := lerpf(-0.5, PI + 0.5, i / 12.0)
		p.append(at + Vector2(cos(a), sin(a)) * 7.0 + Vector2(0, 3))
	_pic.draw_colored_polygon(p, c)

func _get_tooltip(_at: Vector2) -> String: return UIKit.tip(rule())
static func rule() -> String:
	return "He rides first, every turn, at whichever of your companies would hurt him most, out of those he can reach. The marshal's men are told to leave him alone, and they do.\nEvery blow that lands on him is one wound, whoever strikes it. The third kills him, and then his whole army takes heart and never runs again.\nThree companies beside him pull him off his horse alive. That's %d off his army, and it stands still for a turn. Until then none of them will run.\nAny company he's about to ride at can let him through. If you take the spear he stood on instead, the vow is broken and he's a general like any other." % Vow.TAKEN

signal tapped(text: String)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit(rule())
