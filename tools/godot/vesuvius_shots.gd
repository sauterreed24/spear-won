extends Node
## Pictures of the battle under Vesuvius, for looking at (vesuvius_shots.sh runs it).
## OUT where they go, WANT which of them (open vow line lanes beside taken dead spear field clip), LEVEL the graphics setting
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
		if n % 60 == 0: print("waiting ", n, " phase ", b.phase, " busy ", v.busy, " drawing ", v.drawing, " modal ", v.hud.modal != null, " talk ", v.hud.dialogue_open(), " ", Time.get_ticks_msec())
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
	for one in FieldPrompts.STORY: if not one in ["vow", "beside"]: FieldPrompts.mark_seen(one)
	seed(7)
	var c := Campaign.create()
	c.data.ch = 9
	for r in c.data.roster: r.lvl = 9; r.hp += 45; r.atk += 9; r.def += 7
	if OS.has_environment("FATE"): c.data.flags[OS.get_environment("FATE")] = 1
	b = Chapters.make("vesuvius").build(c, 1.0, 7)
	b.take_events()
	v = BattleView.new()
	w.add_child(v)
	v.setup(b, c)
	print("built ", Time.get_ticks_msec())
	w.scaling_3d_scale = float(OS.get_environment("SCALE")) if OS.has_environment("SCALE") else 0.6      # the words stay sharp
	want = OS.get_environment("WANT").split(" ", false)
	if "field" in want:
		v.rig._goal_dist = 98.0
		var at := v.rig.bounds.get_center()
		v.rig._goal_target = Vector3(at.x, 1, at.y)
		v._refresh()
		await calm()
		await shot("field")
		v.rig._goal_dist = 40.0
		v.rig._goal_target = Vector3(at.x, 1, at.y)
		await calm()
		await shot("field-low")
	Engine.time_scale = 12.0        # every frame is slow to draw here, so as few of them as will do
	v.begin([])
	await until(func() -> bool: return v.drawing)
	v.spd = 8.0
	v._end_turn()
	await until(func() -> bool: return v.royal.throwing and not v.busy)
	v._end_turn()
	await until(func() -> bool: return not v.busy and b.turn_started and b.phase == "player")
	v.spd = 1.0
	if "open" in want:
		await calm()
		hush()
		v._open_view(true)
		await calm()
		await shot("open")
	if "vow" in want:
		# as it is watched, from the end of his turn
		Engine.time_scale = 1.0
		var e := {"e": "vow", "what": "said", "id": Vow.man(b).id, "at": Vow.of(b).at}
		v.vow.play(e)
		await film("vow", 3.2)
		hush()
		Engine.time_scale = 12.0
		v._saved_view = {}
	Vow.of(b).stage = "riding"
	b.turn = 2
	for n: UnitNode in v.nodes.values(): if n.lone: n.veil()
	for what: String in ["line", "lanes", "beside", "taken", "dead", "spear", "clip"]: if what in want: await call("_" + what)
	print("DONE")
	get_tree().quit()

## a picture every quarter of a second, or every frame of it with CLIP set
func film(n: String, sec: float) -> void:
	var t := 0.0
	var next := 0.0
	var k := 0
	while t < sec:
		await get_tree().process_frame
		t += get_process_delta_time()
		# (somebody would have clicked by now)
		if v.hud.dialogue_open():
			talked += get_process_delta_time()
			if talked > 1.7: talked = 0.0; v.hud._next_line()
		if OS.has_environment("CLIP"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_jpg("%s/f-%04d.jpg" % [out, frames], 0.92)
			frames += 1
		elif t >= next: next += 0.4; await shot("%s-%d" % [n, k]); k += 1
var frames := 0
var talked := 0.0
var want: PackedStringArray
func put(u: Unit, col: int, row: int) -> void:
	var c: Cell = b.scenario.at(col, row)
	if b.unit_at(c) and b.unit_at(c) != u: _away(b.unit_at(c))
	b.place_unit(u, c)
	v.nodes[u.id].position = v.field.cell_pos(c)
func _away(u: Unit) -> void:
	var c := b.free_near(b.scenario.at(2, 2))
	b.place_unit(u, c)
	v.nodes[u.id].position = v.field.cell_pos(c)
func home() -> void:
	v._refresh()
	await calm()
	hush()
func foot() -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in Battle.INF and not u.hero and not u.king and u.wing == "")
func _line() -> void:
	var f := foot()
	put(f[0], 9, 6); put(f[1], 9, 5)
	await home()
	v.rig.look_at_point(v.field.cell_pos(b.scenario.at(11, 6)), 42.0)
	await calm()
	for i in 14: await get_tree().process_frame
	hush()
	await shot("line")
	var t: Unit = v.vow.going.t
	v._on_tap(v.rig.cam.unproject_position(v.nodes[t.id].position + Vector3(0, 1.2, 0)))
	for i in 6: await get_tree().process_frame
	await shot("line-picked")
	v._clear_sel()
func _lanes() -> void:
	put(Vow.man(b), 11, 6)
	for u in b.side_units("B"): if u != Vow.man(b) and b.hex_of(u).col < 12: _away(u)
	put(foot()[0], 8, 6)
	await home()
	v.rig.look_at_point(v.field.cell_pos(b.scenario.at(10, 6)), 34.0)
	await calm()
	await shot("before-lanes")
	Engine.time_scale = 1.0
	var t: Unit = Vow.next(b, true).t
	print("rides at ", t.name)
	print(Lanes.why_not(b, t), " ", Lanes.open(b, t))
	Vow.mark(b)
	b.phase = "enemy"
	b.take_events()
	Vow.ride(b)
	var evs := b.take_events()
	v.play(evs)
	await film("lanes", 7.0)
	b.phase = "player"
	await home()
	Engine.time_scale = 12.0
func _beside() -> void:
	var he := Vow.man(b)
	put(he, 8, 6)
	var f := foot()
	var near := b.map.neighbors(b.hex_of(he))
	for i in 2: put(f[i], near[i * 2].col, near[i * 2].row)
	await home()
	v.rig.look_at_point(v.nodes[he.id].position, 24.0)
	await calm()
	for i in 14: await get_tree().process_frame
	hush()
	await shot("beside")
	v._on_tap(v.rig.cam.unproject_position(v.nodes[f[2].id].position + Vector3(0, 1.2, 0)))
	for i in 6: await get_tree().process_frame
	await shot("beside-third")
	v._clear_sel()
func _taken() -> void:
	Engine.time_scale = 1.0
	var he := Vow.man(b)
	put(he, 8, 6)
	var f := foot()
	var near := b.map.neighbors(b.hex_of(he))
	for i in 3: put(f[i], near[i * 2].col, near[i * 2].row)
	await home()
	Vow.caught(b, f[2])
	v.play(b.take_events())
	await film("taken", 6.0)
	Engine.time_scale = 12.0
func _dead() -> void:
	Engine.time_scale = 1.0
	var he := Vow.man(b)
	put(he, 8, 6)
	he.hp = he.maxhp / 3.0
	var f := foot()
	put(f[0], 7, 6)
	f[0].acted = false
	await home()
	b.attack(f[0], he)
	v.play(b.take_events())
	await film("dead", 7.0)
	Engine.time_scale = 12.0
func _spear() -> void:
	await home()
	v.rig.look_at_point(v.vow.spear.position, 14.0)
	await calm()
	for i in 8: await get_tree().process_frame
	await shot("spear")
## one of ours lets him by, and three of them catch him on the far side
func _clip() -> void:
	await _lanes()
	v._saved_view = {}
	Engine.time_scale = 12.0
	var he := Vow.man(b)
	var f := foot()
	var near := b.map.neighbors(b.hex_of(he)).filter(func(c: Cell) -> bool: return not c.edge and c.cost() < 99 and b.unit_at(c) == null)
	put(f[1], near[0].col, near[0].row)
	Lanes.of(b).open = []
	b.phase = "player"
	b.turn = 3
	await home()
	v.rig.look_at_point(v.nodes[he.id].position, 24.0)
	await calm()
	Engine.time_scale = 1.0
	await film("wait", 1.0)
	# the third comes up
	var last: Unit = f[2]
	var side: Cell = null
	for c: Cell in near.slice(1): if b.unit_at(c) == null: side = c
	var from: Cell = null
	for c: Cell in b.map.within(side, 3): if HexMap.dist(c, side) == 3 and b.unit_at(c) == null and not c.edge and c.cost() < 99 and HexMap.dist(c, b.hex_of(he)) > 3: from = c
	put(last, from.col, from.row)
	last.acted = false
	b.take_events()
	b.move_unit(last, side)
	print("caught ", Vow.ended(b))
	v.play(b.take_events())
	await film("catch", 7.0)
