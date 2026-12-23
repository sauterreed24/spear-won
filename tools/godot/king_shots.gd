extends Node
## Pictures of the spear and the charge on the battle screen, for looking at. Usage, from game/:
## OUT=dir xvfb-run -a -s "-screen 0 1366x768x24" godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1366x768 -s ../tools/godot/play_by_hand_run.gd
## with BODY set to this file's full path and WANT to throw, won, charge or eighth
var out := OS.get_environment("OUT")
func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)
func calm(v: BattleView) -> void:
	v.rig.snap()
	v.field.set_process(true)
	for i in 4: await get_tree().process_frame; print("frame ", Time.get_ticks_msec())
## the banner off the screen, to see what's under it
func hush(v: BattleView) -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0
func until(f: Callable) -> void:
	while not f.call(): await get_tree().process_frame
func _go() -> void:
	await get_tree().process_frame
	if OS.has_environment("LEVEL"): Quality.level = int(OS.get_environment("LEVEL"))
	FieldPrompts.enabled = OS.get_environment("TEACH") != ""
	FieldPrompts.path = "user://shots-prompts.json"
	FieldPrompts.forget()
	var key := OS.get_environment("CH") if OS.get_environment("CH") else "beach"
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var want := OS.get_environment("WANT")
	if want == "eighth": King.of(c).charges = 0
	var b: Battle = Chapters.make(key).build(c, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, c)
	get_viewport().scaling_3d_scale = 0.6        # the words stay sharp, the field is only there to stand on
	print("built")
	if OS.get_environment("WARM"): await v.warm_up()
	print("warm")
	v.spd = 6.0
	v.begin([])
	await until(func() -> bool: return v.drawing)
	v._end_turn()
	await until(func() -> bool: return v.royal.throwing)
	print("throwing")
	await calm(v)
	hush(v)
	if want == "" or want == "throw":
		await shot("throw-chosen")
		var far: Cell = null
		for i: int in v.royal.zone: if v.royal.zone[i] == 6 and (far == null or v.royal.risk[i] > v.royal.risk[far.i]): far = b.map.cells[i]
		Input.warp_mouse(v.rig.cam.unproject_position(v.field.cell_pos(far)) * get_window().size.x / get_viewport().get_visible_rect().size.x)
		v.royal.hover(far)
		await shot("throw-far")
	v.spd = 1.5
	v._end_turn()
	if want == "throw":
		await get_tree().create_timer(1.3).timeout
		await shot("throw-air")
	await until(func() -> bool: return not v.busy)
	v.spd = 6.0
	await calm(v)
	if want == "throw": await shot("turn1")
	if want == "won":
		var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return KingSpear.fetches(x))[0]
		b.place_unit(u, KingSpear.cell(b))
		v._sync()
		KingSpear.on_move(b, u)
		v.rig.look_at_point(v.field.cell_pos(KingSpear.cell(b)), 40.0)
		await calm(v)
		v.spd = 1.0
		v.play(b.take_events())
		await get_tree().create_timer(0.8).timeout
		await shot("won")
		await until(func() -> bool: return v._playing == 0)
		b.foe_mom = 2
		v._refresh()
		await v._select(u)
		await shot("ours-card")
		await v.royal.start("spear")
		var to: Cell = KingSpear.again_cells(b).back()
		v.royal.aim_hover(to)
		await shot("throw-on")
	if want in ["charge", "eighth"]:
		var k := King.unit(b)
		var foes: Array = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "").slice(0, 3)
		var h := b.hex_of(k)
		var done := false
		for c2 in b.map.within(h, 8):
			if done or b.unit_at(c2) or c2.edge or c2.cost() >= 4 or c2.water(): continue
			for dir in 6:
				var line: Array[Cell] = []
				var x := c2
				for i in 6:
					x = King._next(b, x, dir)
					if x == null or x.edge or not DB.is_open(x.t) or b.unit_at(x): break
					line.append(x)
				if line.size() < 6 or done: continue
				b.place_unit(k, c2)
				for i in 2: b.place_unit(foes[i], line[i + 1])
				b.place_unit(foes[2], line[4])
				done = true
		b.intent = {}
		v._sync()
		v.rig.look_at_point(v.nodes[k.id].position, 46.0)
		await v._select(k)
		await calm(v)
		await shot("king-card")
		await v.royal.start("charge")
		var L: Dictionary = v.royal.line_to(b.hex_of(foes[1]))
		v.royal.aim_hover(L.to)
		await shot("charge-aim")
		await v.royal.aim_tap(L.to)
		await shot("charge-panel")
		v.spd = 1.0
		v.royal.ride(L.to)
		for i in 5:
			await get_tree().create_timer(1.0).timeout
			await shot("charge-%d" % i)
	print("DONE")
	get_tree().quit()
