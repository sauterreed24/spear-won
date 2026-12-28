extends Node
## Pictures of Luceria on the battle screen, for looking at (luceria_shots.sh runs it).
## OUT where they go, WANT which of them (open weigh kneel roof side reserve owes clip), LEVEL the graphics setting
var out := OS.get_environment("OUT")
var v: BattleView
var b: Battle
func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n, " ", Time.get_ticks_msec(), "   draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func calm() -> void:
	v.rig.snap()
	for i in 2: await get_tree().process_frame
func hush() -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0
func until(f: Callable) -> void:
	var n := 0
	while not f.call():
		n += 1
		if n % 40 == 0: print("waiting ", n, " phase ", b.phase, " busy ", v.busy, " drawing ", v.drawing, " modal ", v.hud.modal != null, " talk ", v.hud.dialogue_open(), " ", Time.get_ticks_msec())
		if v.hud.dialogue_open(): v.hud._next_line()
		await get_tree().process_frame

func _go() -> void:
	await get_tree().process_frame
	var w := get_tree().root
	var s := Vector2(w.size)
	var k := maxf(s.y / 900.0, 0.72)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(roundi(s.x / k), roundi(s.y / k))
	Quality.level = int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 1
	FieldPrompts.enabled = OS.get_environment("TEACH") != ""
	FieldPrompts.path = "user://shots-prompts.json"
	FieldPrompts.forget()
	for one in FieldPrompts.STORY: if not one in ["tablet", "fresh"]: FieldPrompts.mark_seen(one)
	var c := Campaign.create()
	c.data.ch = 8
	c.data.flags[OS.get_environment("FATE") if OS.has_environment("FATE") else "forksFreed"] = 1
	c.data.flags.caudine = {"sat": range(6).map(func(k: int) -> Dictionary: return {"n": "%s of the First" % ["Hastati", "Principes", "Triarii"][k % 3], "t": ["hastati", "principes", "triarii"][k % 3], "lvl": 9}), "out": []}
	b = Chapters.make("luceria").build(c, 1.0, 7)
	b.take_events()
	v = BattleView.new()
	w.add_child(v)
	v.setup(b, c)
	print("built ", Time.get_ticks_msec())
	w.scaling_3d_scale = float(OS.get_environment("SCALE")) if OS.has_environment("SCALE") else 0.6      # the words stay sharp
	if OS.get_environment("WANT") == "field":
		v.rig._goal_dist = 98.0
		var at := v.rig.bounds.get_center()
		v.rig._goal_target = Vector3(at.x, 1, at.y)
		v._refresh()
		for yaw: float in ([0.0, PI] if not OS.has_environment("YAW") else [float(OS.get_environment("YAW"))]):
			v.rig._goal_yaw = yaw
			await calm()
			await shot("field-%d" % roundi(rad_to_deg(yaw)))
		get_tree().quit()
		return
	want = OS.get_environment("WANT").split(" ", false)
	Engine.time_scale = 12.0        # every frame is slow to draw here, so as few of them as will do
	v.begin([])
	await until(func() -> bool: return v.drawing)
	await calm()
	hush()
	if "draw" in want: await shot("draw")
	v.spd = 8.0
	v._end_turn()
	await until(func() -> bool: return v.royal.throwing and not v.busy)
	v._end_turn()
	await until(func() -> bool: return not v.busy and b.turn_started and b.phase == "player")
	v.spd = 1.0
	await calm()
	for i in 3: await get_tree().process_frame
	hush()
	for what: String in ["open", "weigh", "kneel", "roof", "side", "reserve", "turn", "won", "owes", "clip"]: if what in want: await call("_" + what)
	print("DONE")
	get_tree().quit()

var want: PackedStringArray
func home() -> void:
	v._refresh()
	await calm()
	hush()
func _open() -> void:
	await home()
	v._open_view(true)
	await calm()
	await shot("open")
## a blow being weighed up against his line
func _weigh() -> void:
	var a: Unit = null
	for u in b.side_units("A"): if u.cls in ["heavy", "pike"] and not u.hero and u.wing == "": a = u
	var d: Unit = null
	for u in b.side_units("B"): if u.cls == "heavy" and u.boss == "": d = u; break
	var c := b.free_near(b.hex_of(d))
	b.place_unit(a, c)
	a.acted = false
	v.nodes[a.id].position = v.field.cell_pos(c)
	v._refresh()
	for u: Unit in [a, d]:
		v.rig.look_at_point(v.nodes[d.id].position)
		await calm()
		v._on_tap(v.rig.cam.unproject_position(v.nodes[u.id].position + Vector3(0, 1.2, 0)))
		for i in 3: await get_tree().process_frame
	for i in 6: await get_tree().process_frame
	await calm()
	await shot("weigh")
	v._clear_sel()
	v.hud.hide_forecast()
func ready_for(k: String) -> void:
	var t := Tablet.of(b)
	if t.ready != k: t.was = t.ready; t.ready = k; t.since = b.turn; t.moved = b.turn - 1; t.n += 1
	for x: String in Tablet.KINDS: t.last[x] = 40; t.now[x] = 30
	t.now[k] = 190
	for u in b.side_units("B"):
		if Tablet.role(b, u) == "spear": u.braced = k == "charge"
func near(role: String, far := 16.0) -> void:
	var at := Vector3.ZERO
	var men := Tablet._men(b, role)
	for u in men: at += v.nodes[u.id].position / men.size()
	v.rig.look_at_point(at, far)
	await calm()
	for i in 14: await get_tree().process_frame
	hush()
func _kneel() -> void:
	ready_for("charge")
	await home()
	v.rig._goal_yaw += PI
	await near("spear", 20.0)
	await shot("kneel")
	v.rig._goal_yaw -= PI
func _roof() -> void:
	ready_for("shot")
	await home()
	await near("", 24.0)
	await shot("roof")
func _side() -> void:
	ready_for("side")
	await home()
	v.view_lines(true)
	await calm()
	await shot("side")
func _reserve() -> void:
	await near("reserve", 30.0)
	await shot("reserve")
func _owes() -> void:
	if not b.scenario.state.has("owes"): return
	var u := b.unit_by_id(int(b.scenario.state.owes[0]))
	v.rig.look_at_point(v.nodes[u.id].position, 22.0)
	await calm()
	await shot("owes")
## how one of our turns opens, with Menon in the grass and the fight somewhere else
func _turn() -> void:
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and u.cls == "heavy" and not Tablet.idle(b, u))
	var ours := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.wing == "")
	for i in mini(4, foes.size()): b.place_unit(ours[i], b.free_near(b.hex_of(foes[i])))
	b.take_events()
	v._sync()
	await home()
	v.rig.look_at_point(v.nodes[b.hero_of("A").id].position, 34.0)
	await calm()
	await shot("turn-before")
	v._turn_view(v.nodes[b.hero_of("A").id].position)
	await calm()
	await shot("turn")
## where the talk after a win is held
func _won() -> void:
	v.after_view()
	await calm()
	await shot("won")
## the trumpet, and his line putting its shields up over its heads
func _clip() -> void:
	ready_for("front")
	await home()
	v.rig._goal_yaw += PI * 0.9
	await near("", 21.0)
	Engine.time_scale = 1.0
	v._refresh()
	await film_(20)
	var t := Tablet.of(b)
	t.was = "front"; t.ready = "shot"; t.since = b.turn; t.moved = b.turn
	v.busy = true
	v.play([{"e": "tablet"}])
	await film_(3)
	while v._playing: await film_(1)
	v.busy = false
	await film_(int(OS.get_environment("LONG")) if OS.has_environment("LONG") else 40)
var _frame := 0
func film_(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("%s/f-%04d.jpg" % [out, _frame], 0.92)
		_frame += 1
