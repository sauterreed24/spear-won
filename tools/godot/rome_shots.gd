extends Node
## Pictures of the battle outside Rome and the ending after it, for looking at (rome_shots.sh runs it).
## OUT where they go, WANT which of them (field open hold lit ask out boys called pillars dead ending tent tent-dead clip), LEVEL the graphics setting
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
		if v and v.hud.dialogue_open(): v.hud._next_line()
		await get_tree().process_frame

func _go() -> void:
	await get_tree().process_frame
	var w := get_tree().root
	var s := Vector2(w.size)
	var k := maxf(s.y / 900.0, 0.72)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(roundi(s.x / k), roundi(s.y / k))
	UIKit.init()
	Quality.level = int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 1
	FieldPrompts.enabled = OS.get_environment("TEACH") != ""
	FieldPrompts.path = "user://shots-prompts.json"
	FieldPrompts.forget()
	for one in FieldPrompts.STORY: if not one in ["places", "halt"]: FieldPrompts.mark_seen(one)
	seed(7)
	var c := Campaign.create()
	c.data.ch = 10
	for r in c.data.roster: r.lvl = 9; r.hp += 45; r.atk += 9; r.def += 7
	if OS.has_environment("FATE"): c.data.flags[OS.get_environment("FATE")] = 1
	want = OS.get_environment("WANT").split(" ", false)
	for what: String in ENDS: if what in want: await _pillars(Campaign.from_json(c.to_json()), what)      # an army of its own: the battle comes after
	if not Array(want).any(func(x: String) -> bool: return not x in ENDS): print("DONE"); get_tree().quit(); return
	b = Chapters.make("rome").build(c, 1.0, 7)
	b.take_events()
	v = BattleView.new()
	w.add_child(v)
	v.setup(b, c)
	print("built ", Time.get_ticks_msec())
	w.scaling_3d_scale = float(OS.get_environment("SCALE")) if OS.has_environment("SCALE") else 0.6      # the words stay sharp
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
	for what: String in ["hold", "lit", "ask", "out", "boys", "called", "clip"]: if what in want: await call("_" + what)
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
		if v and v.hud.dialogue_open():
			talked += get_process_delta_time()
			if talked > 1.7: talked = 0.0; v.hud._next_line()
		if OS.has_environment("CLIP"):
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_jpg("%s/f-%04d.jpg" % [out, frames], 0.92)
			frames += 1
		elif t >= next: next += 0.4; await shot("%s-%d" % [n, k]); k += 1
var frames := 0
var talked := 0.0
const ENDS := ["pillars", "dead", "ending", "tent", "tent-dead"]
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
func _hold() -> void:
	var f := foot()
	put(f[0], 9, 1); put(f[1], 16, 4); put(f[2], 15, 4)
	Halt.of(b).ford.n = 2; Halt.of(b).gate.n = 1
	b.turn = 4
	await home()
	v.rig.look_at_point(v.field.cell_pos(b.scenario.at(13, 4)), 60.0)
	await calm()
	for i in 8: await get_tree().process_frame
	hush()
	await shot("hold")
func _ready_to() -> void:
	var f := foot()
	put(f[0], 9, 1); put(f[1], 16, 4)
	Halt.of(b).ford.n = 3; Halt.of(b).gate.n = 2
	b.turn = 7
	var his: Array = b.side_units("A").filter(func(u: Unit) -> bool: return u.wing != "" and Rivals.his(b, u))
	if his.size(): put(his[0], 15, 7)
	await home()
	v.rig.look_at_point(v.field.cell_pos(b.scenario.at(14, 5)), 48.0)
	await calm()
	hush()
func _lit() -> void: await _ready_to(); await shot("lit")
func _ask() -> void:
	await _ready_to()
	v.halt.call_off()
	for i in 8: await get_tree().process_frame
	await shot("ask")
	v.hud.choice_made.emit(1)
	await get_tree().process_frame
func _levy() -> void:
	b.turn = 3
	for u in b.side_units("B").slice(3): b.remove_unit(u); v.nodes[u.id].queue_free(); v.nodes.erase(u.id)
	Halt.levy(b)
func _out() -> void:
	_levy()
	v.play(b.take_events())
	await film("out", 2.0)
	hush()
func _boys() -> void:
	var c: Cell = b.free_near(b.scenario.at(12, 5))
	var o := b.mk_unit("militia", "B", c.q, c.r, {"fac": "rom", "name": Halt.BOYS, "lvl": 5, "facing": 3})
	Halt.stand_fast(b)
	v.play(b.take_events())
	for i in 6: await get_tree().process_frame
	await home()
	v.rig.look_at_point(v.nodes[o.id].position, 14.0)
	await calm()
	await shot("boys")
func _called() -> void:
	await _ready_to()
	Engine.time_scale = 1.0
	Halt.call_off(b)
	v.play(b.take_events())
	await film("called", 5.0)
func _clip() -> void:
	await _ready_to()
	Engine.time_scale = 1.0
	await film("wait", 1.6)
	Halt.call_off(b)
	v.play(b.take_events())
	await film("called", 7.0)

# ------------------------------------------------------------------ the end of the story

func _pillars(c: Campaign, what: String) -> void:
	c.data.ch = Campaign.CHAPTERS.size()
	for i in 4: c.data.rivals.craterus.wreaths.append({"ch": i, "why": ""})
	c.data.flags = {"romeFord": 3, "romeGate": 2, "carthSpared": 1, "haltBoys": 1}
	if what == "dead": King.of(c).alive = false
	var over := CanvasLayer.new()
	add_child(over)
	if what.begins_with("tent"):
		c.data.ch = 10
		var gone := what == "tent-dead"
		if gone: King.of(c).alive = false; c.data.flags.kingDead = 1
		var bt: Battle = Chapters.make("rome").build(c, 1.0, 7)
		bt.turn = 8; bt.phase = "player"; bt.turn_started = true
		Halt.of(bt).ford.n = 3; Halt.of(bt).gate.n = 2
		Halt.call_off(bt)
		var o: Dictionary = bt.scenario.outro()
		var tent := TentScene.new(c, o, o.lines, 10, gone)
		over.add_child(tent)
		tent.play()
		tent.answer()
		await tent.painted()
		while tent._st < 3.0: await get_tree().process_frame
		await shot(what + "-fence")
		tent._go = true
		await get_tree().process_frame
		while tent._up < 1.0: await get_tree().process_frame
		await shot(what + "-bill")
		while tent._now == 0: tent._go = true; await get_tree().process_frame
		while tent._up < 1.5: await get_tree().process_frame
		await shot(what + "-table")
		while tent._cards.is_empty(): tent._go = true; await get_tree().process_frame
		for i in 8: await get_tree().process_frame
		await shot(what + "-ask")
		tent.press(1, true)
		tent.go_on(Story.heard(RomeTalk.after(1, {"kingDead": 1} if gone else {}), {"kingDead": 1} if gone else {}))
		while tent._up < 1.2: await get_tree().process_frame
		await shot(what + "-after")
		over.queue_free()
		return
	if what == "ending":
		var m: Node = load("res://view/main.tscn").instantiate()
		add_child(m)
		await get_tree().process_frame
		m.camp = c
		m._so_far()
		var pf: PillarsScene = null
		while pf == null: await get_tree().process_frame; for x in m.find_children("*", "PillarsScene", true, false): pf = x
		while pf._cards.is_empty(): pf._go = true; await get_tree().process_frame
		pf.press(1, true)
		var till := Time.get_ticks_msec() + 9000
		while Time.get_ticks_msec() < till: await get_tree().process_frame
		await shot("ending")
		# on past the men to the title, which has its field drawn again
		var pressed := 0
		while pf != null and is_instance_valid(pf) and pressed < 40:
			for x: Button in m.find_children("*", "Button", true, false):
				if x.is_visible_in_tree() and not x.disabled and x.text in ["The men", "Back to the title"]: x.pressed.emit(); break
			pressed += 1
			for i in 10: await get_tree().process_frame
		for i in 30: await get_tree().process_frame
		await shot("ending-title")
		over.queue_free(); m.queue_free()
		get_viewport().disable_3d = false          # the battle's pictures may come after this one
		return
	var film_ := PillarsScene.new(c)
	over.add_child(film_)
	film_.play()
	var got := []
	var ask := func() -> void: got.append(await film_.ask())
	ask.call()
	Engine.time_scale = 1.0
	await film(what, 3.0)
	Engine.time_scale = 6.0
	while not film_._row.visible: await get_tree().process_frame
	Engine.time_scale = 1.0
	for i in 8: await get_tree().process_frame
	await shot(what + "-ask")
	if what == "pillars":
		film_.press(1, true)
		film_.shout(film_.picked, [])
		await film("shout", 5.0)
	over.queue_free()
	King.of(c).alive = true
