extends Node
## Pictures of the Caudine Forks on the battle screen, for looking at (forks_shots.sh runs it).
## OUT where they go, WANT which of them (open swing lying trees down out end night tops clip), LEVEL the graphics setting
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
	while not f.call():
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
	for one in FieldPrompts.STORY: if not one in ["ways", "eyes", "axe"]: FieldPrompts.mark_seen(one)      # it is the eighth battle
	var c := Campaign.create()
	c.data.ch = 7
	b = Chapters.make("forks").build(c, 1.0, 7)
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
	if OS.get_environment("WARM"): await v.warm_up()
	want = OS.get_environment("WANT").split(" ", false)
	Engine.time_scale = 12.0        # every frame is slow to draw here, so as few of them as will do
	v.begin([])
	await until(func() -> bool: return v.drawing)
	await calm()
	hush()
	if "draw" in want: await shot("draw")
	v.spd = 8.0
	v._end_turn()
	await until(func() -> bool: return not v.busy and b.turn_started)
	v.spd = 1.0
	await calm()
	for i in 3: await get_tree().process_frame
	hush()
	for what: String in ["open", "high", "teach", "tops", "paths", "swing", "lying", "trees", "down", "out", "play", "end", "night", "clip"]: if what in want: await call("_" + what)
	print("DONE")
	get_tree().quit()

var want: PackedStringArray
func pin(w: int, axe := false) -> Vector2:
	for i in v.forks.pins.pins.size(): if v.forks.pins.pins[i].k == w: return (v.forks.pins.boxes[i][1 if axe else 0] as Rect2).get_center()
	return Vector2.ZERO
func home() -> void:
	v._refresh()
	v.forks.open_view(true)
	v.forks.unpoint(); v.hud.hover_tip("")
	await calm()
	hush()
## a picture every so many frames while something runs
func strip(n: String, every: float, most: int) -> void:
	var i := 0
	Engine.time_scale = 1.0
	while i < most:
		await shot("%s-%02d" % [n, i])
		await get_tree().create_timer(every).timeout
		i += 1
	Engine.time_scale = 12.0

## as far out as the wheel goes
func _high() -> void:
	v._refresh()
	v.rig.zoom(9.0)
	await calm()
	for i in 3: await get_tree().process_frame
	await shot("high")

## with TEACH=1: the first word about it, and a consul's card
func _teach() -> void:
	await home()
	for i in 4: await get_tree().process_frame
	await shot("teach")
	v.prompts.close()
	v._on_tap(v.rig.cam.unproject_position(v.nodes[Ring.eyes(b).keys()[0]].position + Vector3(0, 1.2, 0)))
	for i in 4: await get_tree().process_frame
	await shot("card")

## where men have to stand: with a company in hand, from high up and from near, and after a turn has gone by with the view moved
func _tops() -> void:
	await home()
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return b.can_order(x) and not x.hero and not x.king)[2]
	v._select(u)
	for i in 6: await get_tree().process_frame
	await shot("tops-high")
	await near(Ring.post(b, u) if Ring.post(b, u) >= 0 else 0, 40.0)
	await shot("tops-near")
	v._clear_sel()
	v._refresh()
	await near(3, 50.0)
	v.spd = 8.0
	v._end_turn()
	await until(func() -> bool: return not v.busy and b.phase == "player")
	v.spd = 1.0
	await calm()
	for i in 6: await get_tree().process_frame
	await shot("tops-turn")

func _open() -> void:
	await shot("open")

func _swing() -> void:
	await home()
	v._on_hover(pin(4))
	for i in 2: await get_tree().process_frame
	await shot("swing-hover")
	var t0 := Time.get_ticks_usec()
	Engine.time_scale = 1.0
	v._on_tap(pin(4))
	print("tap ", (Time.get_ticks_usec() - t0) / 1000.0, " ms to the line starting")
	await shot("swing-mid")
	await until(func() -> bool: return not v.busy)
	print("tap ", (Time.get_ticks_usec() - t0) / 1000.0, " ms to the end")
	for i in 4: await get_tree().process_frame
	hush()
	await shot("swing-after")
	v._on_tap(pin(4))
	await until(func() -> bool: return not v.busy)
	for i in 4: await get_tree().process_frame

func near(w: int, d := 20.0, yaw := PI, step := "top") -> void:
	v.rig.look_at_point(v.forks._pos(Ring.ground(b).ways[w][step]), d)
	v.rig._goal_yaw = yaw
	await calm()
	for i in 3: await get_tree().process_frame
	hush()

func _paths() -> void:
	for w in 6: await near(w, 34.0, PI, "mouth"); await shot("path-%d" % (w + 1))

## a way where they've gone flat, and one with a band of shepherds on the skyline
func _lying() -> void:
	v.forks.press(0)
	await until(func() -> bool: return not v.busy)
	await home()
	await near(0, 17.0, PI + 0.5); await shot("lying")
	for w: Dictionary in Ring.ways(b): if w.band: await near(w.k, 19.0, atan2(-out_of(w).x, -out_of(w).z)); await shot("shepherds-%d" % (w.k + 1))
	v.forks.press(0)
	await until(func() -> bool: return not v.busy)
	await home()
func out_of(w: Dictionary) -> Vector3: return v.forks._pos(w.rim) - v.forks._pos(w.top)

## put these of his up this path, highest first
func climb(w: int, n: int) -> Array:
	var ids := []
	var x: Dictionary = Ring.ground(b).ways[w]
	var steps := ["neck", "mouth"] if n < 3 else ["top", "neck", "mouth"]
	for u in b.side_units("B"):
		if ids.size() >= n: break
		if u.boss != "" or u.cls in ["cav", "skirm"] or Ring.stands(b, u)[1] >= 0: continue
		b.place_unit(u, b.map.cells[x[steps[ids.size()]]])
		u.facing = 0
		ids.append(u.id)
	b.take_events()
	v._sync()
	return ids

func _trees() -> void:
	climb(3, 2)
	Ring.looks(b)
	b.take_events()
	await home()
	v._on_hover(pin(3, true))
	for i in 2: await get_tree().process_frame
	await shot("trees-before")
	v._on_tap(pin(3, true))
	await strip("trees", 0.12, 11)
	await until(func() -> bool: return not v.busy)
	await home()
	await shot("trees-after")
	await near(3, 22.0, 0.0, "mouth"); await shot("trees-near")

func _down() -> void:
	if Ring.of(b).fell[3] == 0: climb(3, 2); Ring.fell(b, 3); b.take_events(); v._sync()
	Ring._lay_down(b, 3)
	var evs := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "ring")
	v.busy = true
	v.play(evs)
	await strip("down", 0.36, 9)
	await until(func() -> bool: return v._playing == 0)
	v.busy = false
	for i in 12: await get_tree().process_frame
	await home()
	await near(3, 17.0, 0.4, "mouth"); await shot("down-pile")

func _out() -> void:
	var ids := climb(1, 3)
	Ring._out(b, b.unit_by_id(ids[0]))
	var evs := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "ring")
	await home()
	v.busy = true
	v.play(evs)
	await strip("out", 0.35, 4)
	await until(func() -> bool: return v._playing == 0)
	v.busy = false

func _end() -> void:
	await home()
	b.army.B.m = 1.0
	Army.hit(b, "B", 500.0, "hunger")
	b.check_end()
	v.busy = true
	v._after()
	await strip("end", 0.9, 7)
	for i in 400:
		await get_tree().process_frame
		if v.hud.dialogue_open(): break
	await shot("end-words")

## the scene of that night, the way Main puts it on
func _night() -> void:
	if not b.over: b.over = true
	var o: Dictionary = b.scenario.outro()
	await v.forks.evening()
	await get_tree().create_timer(3.0).timeout
	v.hud.say(o.lines)
	for i in 4: await get_tree().process_frame
	await shot("night-1")
	for i in 2: v.hud._next_line()
	for i in 4: await get_tree().process_frame
	await shot("night-2")
	await until(func() -> bool: return not v.hud.dialogue_open())
	v.hud.choose("Victory", o.prompt, o.options.map(func(x: Dictionary) -> Array: return [x.t, x.s]))
	for i in 4: await get_tree().process_frame
	await shot("night-choice")
	print(AfterBreak.how(b))

## every frame of the trees coming down and the shields after them, for a clip. Run it with FPS=20
func _clip() -> void:
	climb(3, 2)
	Ring.looks(b)
	b.take_events()
	await home()
	Engine.time_scale = 1.0
	v._on_hover(pin(3, true))
	await film_(14)
	v._on_tap(pin(3, true))
	await film_(3)
	while v.busy: await film_(1)
	await film_(16)
	Ring._lay_down(b, 3)
	var evs := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "ring")
	v.busy = true
	v.play(evs)
	await film_(3)
	while v._playing: await film_(1)
	v.busy = false
	await film_(30)
var _frame := 0
func film_(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("%s/f-%04d.jpg" % [out, _frame], 0.92)
		_frame += 1
		# somebody has something to say. He is given a second and a half
		_said = _said + 1 if v.hud.dialogue_open() else 0
		if _said > 30: _said = 1; v.hud._next_line()
var _said := 0
