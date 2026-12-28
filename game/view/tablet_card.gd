class_name TabletCard
extends PanelContainer
## Papirius' tablet at Luceria, as our scouts read it for us: four small drawings, one for each way we do harm, with how much
## each has hurt him over two turns cut under it. The one he is ready for has a shield on it, the one he would turn to if the
## turn ended now has an arrow, and the one he has just turned away from is open. While a blow is being weighed up it shows
## which of the four that is, and what he would be ready for after it. PieceD keeps it.

const ONE := Vector2(62, 60)
const HIS := Color("#e07b4c")
const CUT := Color("#e9d3a2")
const OPEN := Color("#8fcf6a")
const TURNS := Color("#ffd76a")
const SIGN := {"side": "flank", "shot": "bow", "charge": "hoof", "front": "phalanx"}

var b: Battle
var weighed := ""                ## the kind of blow being weighed up, or ""
var _next := ""                  ## what he'd turn to, with that blow in it
var _pic: Control
var _line: RichTextLabel
var _wait: RichTextLabel         ## where the reserve would go, in the colour of the line on the ground
var _bump := 0.0                 ## he has just turned round

func _init() -> void:
	name = "TabletCard"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var st := UIKit.box(Color("#5b3a22"), Color("#24150c"), 2, 7, 7)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 8
	add_theme_stylebox_override("panel", st)
	var wax := PanelContainer.new()
	wax.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wax.add_theme_stylebox_override("panel", UIKit.box(Color(PlanTablet.WAX), Color("#1b100a"), 2, 4, 7))
	add_child(wax)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	wax.add_child(vb)
	var t := UIKit.title("What Papirius is ready for", 16, CUT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	_pic = Control.new()
	_pic.custom_minimum_size = Vector2(ONE.x * 4 + 12, ONE.y)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.draw.connect(_paint)
	vb.add_child(_pic)
	_line = UIKit.rich(15)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.custom_minimum_size = Vector2(ONE.x * 4 + 12, 0)
	vb.add_child(_line)
	_wait = UIKit.rich(15)
	_wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wait.custom_minimum_size = Vector2(ONE.x * 4 + 12, 0)
	vb.add_child(_wait)

func sync(battle: Battle) -> void:
	b = battle
	_next = Tablet.next(b)
	_line.text = words()
	_wait.text = waits()
	_wait.visible = _wait.text != ""
	_pic.queue_redraw()

## he has changed: the new one shows bright for a moment
func turned() -> void: _bump = 1.6; sync(b)

func _process(d: float) -> void:
	if _bump > 0.0: _bump -= d; _pic.queue_redraw()

## a blow of ours is being weighed up, or none is (a null)
func weigh(a: Unit, d: Unit, f: Dictionary) -> void:
	var was := [weighed, _next]
	weighed = ""
	_next = Tablet.next(b)
	if a and a.side == "A" and d and d.side == "B" and not d.routed and f.has("a"):
		weighed = Tablet.kind(a, bool(f.ranged), int(f.a.flank))
		_next = Tablet.after(b, weighed, mini(roundi(f.a.dmg), ceili(d.hp)))
	if was == [weighed, _next]: return
	_line.text = words()
	_pic.queue_redraw()

const TO := {"side": "blows from the side", "shot": "shooting", "charge": "horse", "front": "blows from in front"}
func words() -> String:
	var ready := Tablet.ready(b)
	var bare := Tablet.bare(b)
	if not b.turn_started: return "He's ready for %s, and blunts them" % TO[ready]
	var out := "[color=#8fcf6a]Open to %s this turn[/color]\n" % TO[bare] if bare != "" else ""
	if _next != ready: out += "[color=#ffd76a]%s he gets ready for %s[/color]" % ["After this blow" if weighed != "" and Tablet.next(b) != _next else "End the turn now and", TO[_next]]
	else: out += "End the turn now and he stays as he is"
	return out

## the reserve goes once. Which end it would go to if the turn ended now, and whether it would
func waits() -> String:
	if int(Tablet.of(b).sent) != 0 or Tablet._men(b, "reserve").is_empty(): return ""
	return "[color=%s]%s your %s[/color]" % [PieceD.INK, "His reserve goes now, to" if b.turn_started and Tablet.goes(b) else "His reserve is watching", "left" if Tablet.end(b) < 0 else "right"]

func _paint() -> void:
	if b == null: return
	var ready := Tablet.ready(b)
	var bare := Tablet.bare(b)
	var most := 1.0
	for k: String in Tablet.KINDS: most = maxf(most, Tablet.harm(b, k))
	most = maxf(most, 120.0)
	for i in 4:
		var k: String = Tablet.KINDS[i]
		var r := Rect2(Vector2(i * (ONE.x + 4), 0), ONE)
		var on := k == ready
		var turns := k == _next and _next != ready
		var hot := clampf(_bump, 0.0, 1.0) if on else 0.0
		_pic.draw_rect(r, (HIS.darkened(0.45) if on else Color("#24160f")).lerp(TURNS, hot * 0.6))
		var ink := CUT if on else OPEN if k == bare else Color(CUT, 0.72)
		_pic.draw_texture_rect(Icons.tex(SIGN[k], 60), Rect2(r.position + Vector2(5, 4), Vector2(28, 28)), false, ink)
		_pic.draw_string(UIKit.bold_font, r.position + Vector2(5, 46), str(LuceriaTalk.WAYS[k].short).capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
		# what it has cost him over two turns
		_pic.draw_rect(Rect2(r.position + Vector2(5, ONE.y - 9), Vector2(ONE.x - 10, 4)), Color(0, 0, 0, 0.5))
		_pic.draw_rect(Rect2(r.position + Vector2(5, ONE.y - 9), Vector2((ONE.x - 10) * minf(1.0, Tablet.harm(b, k) / most), 4)), HIS)
		var corner := Rect2(r.position + Vector2(ONE.x - 27, 6), Vector2(22, 22))
		if on: _pic.draw_texture_rect(Icons.tex("shield", 48), corner, false, CUT)
		elif turns:
			var c := corner.get_center()
			_pic.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -3), c + Vector2(0, -3), c + Vector2(0, -8), c + Vector2(9, 0), c + Vector2(0, 8), c + Vector2(0, 3), c + Vector2(-8, 3)]), TURNS)
		var edge := Color.WHITE if k == weighed else HIS if on else TURNS if turns else OPEN if k == bare else Color("#1b100a")
		_pic.draw_rect(r.grow(-1.0), edge, false, 2.0 if k == weighed or on or turns or k == bare else 1.0)

func _get_tooltip(at: Vector2) -> String: return UIKit.tip(about(at))
func about(at: Vector2) -> String:
	if b == null: return ""
	var p := _pic.get_global_transform().affine_inverse() * (get_global_transform() * at)
	var i := floori(p.x / (ONE.x + 4))
	if p.y >= 0 and p.y <= ONE.y and i >= 0 and i < 4:
		var k: String = Tablet.KINDS[i]
		var x: Dictionary = LuceriaTalk.WAYS[k]
		return "%s. %s.\nIt has done him %d harm this turn and last.\n%s" % [x.n, x.d, Tablet.harm(b, k), x.how if k == Tablet.ready(b) else "If he gets ready for it: " + x.how]
	return rule()

static func rule() -> String:
	return "A blow he is ready for does half the harm, and they strike back harder. Breaking a company in any other way costs his army %d more.\nWhen your turn ends he looks at what hurt him most over your last two turns and gets ready for that. For one turn after he changes, what he was ready for before does half as much again." % Tablet.PRICE

## a finger can't hover: a tap puts the same words up
signal tapped(text: String)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit(about(e.position))
