class_name FoeMarker
extends Control
## His standard at the edge of the screen when the enemy general can't be seen: which way he is, and one click to go and
## look at him. It is there only while the player has the field.

const R := 25.0

var show: GeneralShow
var way := Vector2.UP            ## from the marker toward him
var _hot := false

func _init(s: GeneralShow) -> void:
	show = s
	name = "FoeMarker"
	size = Vector2(R, R) * 2.0
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	mouse_entered.connect(func() -> void: _hot = true; queue_redraw(); show.v.hud.hover_tip("[b]%s[/b]\nClick to look at him" % show.general().name if show.general() else ""))
	mouse_exited.connect(func() -> void: _hot = false; queue_redraw(); show.v.hud.hover_tip(""))

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		show.v.hud.hover_tip("")
		show.go_to_him()

## where to stand, or out of sight when he can be seen
func place() -> void:
	var v := show.v
	var g := show.general()
	var n: UnitNode = v.nodes.get(g.id) if g and not g.unseen else null
	var on := n != null and v.b.phase == "player" and not v.busy and not v.drawing and not v.royal.throwing and not v.b.over and not v.hud.auto \
		and not v.hud.dialogue_open() and not v.hud.modal and not show.tablet.visible and v.hud.modulate.a > 0.9 and not Pursuit.on(v.b) and not n.routed
	if on: on = not seen(n)
	if visible != on: visible = on
	if not on: return
	var cam := v.rig.cam
	var vs := get_viewport_rect().size
	var room := Rect2(R + 62, v.hud.under() + R + 4, vs.x - 2 * R - 84, vs.y - v.hud.under() - 2 * R - 130)
	var mid := room.get_center()
	var p := n.position + Vector3(0, 3, 0)
	var at := cam.unproject_position(p)
	if cam.is_position_behind(p): at = mid + (mid - at).normalized() * vs.length()
	var d := at - mid
	if d.length() < 1.0: d = Vector2.UP
	# out along the line toward him until the edge
	var k := minf(room.size.x * 0.5 / maxf(absf(d.x), 0.01), room.size.y * 0.5 / maxf(absf(d.y), 0.01))
	var spot := mid + d * minf(k, 1.0)
	# beside what he is saying, not on top of it
	var said: Control = v.hud._bub if is_instance_valid(v.hud._bub) else null
	if said and said.visible and said.get_global_rect().grow(14.0).has_point(spot):
		var r := said.get_global_rect()
		spot.x = r.position.x - R - 16.0 if r.position.x > room.position.x + R else r.end.x + R + 16.0
	spot = _clear(spot, room.grow_individual(14.0, 0.0, 14.0, 40.0))
	position = spot - Vector2(R, R)
	var to := (at - spot).normalized() if at.distance_to(spot) > 1.0 else d.normalized()
	if to.distance_to(way) > 0.02: way = to; queue_redraw()

var _aside := Vector2.ZERO       ## how far it stands from its own place, to be clear of the name bars and the words
## the nearest spot to its own with no name bar and no panel in it. It keeps the way it stepped aside while that will do,
## or it would hop about as the bars settle
func _clear(own: Vector2, room: Rect2) -> Vector2:
	var full: Array[Rect2] = []
	for r in show.v.plates: full.append(r.grow(R + 5.0))
	var v := show.v
	for c: Control in [show._note, v.prompts, v.hud.hint, v.hud.warn, v.hud.roll]:
		if c and c.is_visible_in_tree(): full.append(c.get_global_rect().grow(R + 9.0))
	var free := func(p: Vector2) -> bool: return room.has_point(p) and not full.any(func(r: Rect2) -> bool: return r.has_point(p))
	if free.call(own): _aside = Vector2.ZERO; return own
	if _aside != Vector2.ZERO and free.call(own + _aside): return own + _aside
	for far in range(1, 14):
		for i in 16:
			var by := Vector2.from_angle(TAU * i / 16.0) * far * 22.0
			if free.call(own + by): _aside = by; return own + by
	return own

## him and his standard, clear of the edges and of what lies along the top
func seen(n: UnitNode) -> bool:
	var v := show.v
	var cam := v.rig.cam
	var vs := get_viewport_rect().size
	var room := Rect2(20, v.hud.under() - 6, vs.x - 40, vs.y - v.hud.under() - 20)
	for up: float in [0.5, 4.0]:
		var p := n.position + Vector3(0, up, 0)
		if cam.is_position_behind(p) or not room.has_point(cam.unproject_position(p)): return false
	return true

func _draw() -> void:
	var c := Vector2(R, R)
	var red := show.cloth()
	var tip := c + way * (R + 11.0)
	var side := way.orthogonal() * 10.0
	draw_colored_polygon([tip, c + way * (R - 3.0) + side, c + way * (R - 3.0) - side], Color(UIKit.GOLD, 0.95))
	draw_circle(c, R, Color(UIKit.GLAZE, 0.94), true, -1, true)
	draw_arc(c, R - 1, 0, TAU, 40, UIKit.GOLD if not _hot else UIKit.CREAM, 2.5, true)
	# the pole and the two ribbons
	draw_line(c + Vector2(-7, 15), c + Vector2(-7, -15), Color("#d9a94e"), 2.5, true)
	draw_circle(c + Vector2(-7, -16), 3.0, Color("#f0c869"), true, -1, true)
	for y: float in [-12.0, -3.0]:
		draw_colored_polygon([c + Vector2(-6, y), c + Vector2(15, y + 2.5), c + Vector2(-6, y + 7)], red)
