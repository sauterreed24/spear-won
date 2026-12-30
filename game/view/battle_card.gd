class_name BattleCard
extends Control
## Two armies have met in War, and the fight has a name (Battles). The view goes to the place, the picture narrows, and for a couple of seconds the
## name of it stands across the middle with who is there on either side. A click or a key puts it away.

const HOLDS := 2.3
const BAR := 0.11

var _k := 0.0
var _go := false
var _under: Array = []        ## what stands aside for it

static func play(v: BattleView, e: Dictionary) -> void:
	if KingCharge.quick(v) or not e.has("n"): return
	var w := v.b.scenario as War
	var at := v.field.cell_pos(v.b.map.cells[int(e.i)])
	if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
	v.rig.look_at_point(at, clampf(v.rig._goal_dist, 26.0, 34.0))
	var x := BattleCard.new()
	x._write(w, e)
	v.hud.get_parent().add_child(x)
	x._under = [v.hud, v.war_ui]
	Audio.sfx("horn")
	Audio.sfx("drill_shout", Vector3.INF, -8.0)
	await x._run(maxf(v.spd, 0.1))
	for c: Control in x._under: if is_instance_valid(c): c.modulate.a = 1.0
	x.queue_free()

func _write(w: War, e: Dictionary) -> void:
	name = "BattleCard"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	var b := w.battle
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var line := func(t: String, size_: int, c: Color, title := false, on: Control = box) -> void:
		var l := UIKit.title(t, size_, c) if title else UIKit.label(t, size_, c, UIKit.bold_font)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.9))
		on.add_child(l)
	var sky: String = {"rain": ", in the rain", "storm": ", in a storm", "mist": ", in the mist"}.get(b.weather, "")
	line.call("Turn %d%s" % [b.turn, sky], 20, UIKit.CREAM)
	line.call(str(e.n), 54, UIKit.GOLD, true)
	var two := HBoxContainer.new()
	two.alignment = BoxContainer.ALIGNMENT_CENTER
	two.add_theme_constant_override("separation", 16)
	box.add_child(two)
	line.call(_side(w, "A", e.A), 22, Color(DB.fac(w.fac_of("A")).css).lightened(0.45), false, two)
	line.call("against", 20, UIKit.CREAM, false, two)
	line.call(_side(w, "B", e.B), 22, Color(DB.fac(w.fac_of("B")).css).lightened(0.45), false, two)

## "Menon and 6 companies", or the power when he isn't there
static func _side(w: War, side: String, ids: Array) -> String:
	var n := 0
	var who: String = War.FAC[w.fac_of(side)].n
	for id: Variant in ids:
		var u := w.battle.unit_by_id(int(id))
		if u == null: continue
		if Fields.counts(u): n += 1
		elif u.hero or u.boss != "": who = u.name
	return "%s, %d companies" % [who, n]

func _run(pace: float) -> void:
	var t := 0.0
	while is_inside_tree() and t < HOLDS and not _go:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.1) * pace
		_k = smoothstep(0.0, 0.35, t)
		modulate.a = _k * (1.0 - smoothstep(HOLDS - 0.35, HOLDS, t))
		for c: Control in _under: if is_instance_valid(c): c.modulate.a = 1.0 - modulate.a
		queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed: _go = true; accept_event()
func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and _k > 0.5: _go = true; get_viewport().set_input_as_handled()

func _draw() -> void:
	var h := size.y * BAR * _k
	draw_rect(Rect2(0, 0, size.x, h), Color(0.02, 0.015, 0.012))
	draw_rect(Rect2(0, size.y - h, size.x, h), Color(0.02, 0.015, 0.012))
	# a dark band behind the words, thinning to nothing at either end
	var mid := size.y * 0.5
	var tall := 92.0
	var c := Color(0.05, 0.03, 0.02, 0.72)
	var none := Color(c, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, mid - tall), Vector2(size.x * 0.5, mid - tall), Vector2(size.x * 0.5, mid + tall), Vector2(0, mid + tall)]), PackedColorArray([none, c, c, none]))
	draw_polygon(PackedVector2Array([Vector2(size.x * 0.5, mid - tall), Vector2(size.x, mid - tall), Vector2(size.x, mid + tall), Vector2(size.x * 0.5, mid + tall)]), PackedColorArray([c, none, none, c]))
	for y: float in [mid - tall, mid + tall]:
		draw_polyline_colors(PackedVector2Array([Vector2(size.x * 0.2, y), Vector2(size.x * 0.5, y), Vector2(size.x * 0.8, y)]), PackedColorArray([Color(UIKit.GOLD, 0), UIKit.GOLD, Color(UIKit.GOLD, 0)]), 1.5)
