extends Node
## Pictures of the marshal on the wing and the captains on the battle screen, for looking at. Run it the way king_shots.gd is run,
## with BODY set to this file's full path. CH is the battle (halycus, eryxA, lily, landing, tunis, byrsa) and WANT one of the functions below
var out := OS.get_environment("OUT")
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)
func until(f: Callable) -> void:
	while not f.call(): await get_tree().process_frame
func calm(v: BattleView, n := 14) -> void:
	v.rig.snap()
	for i in n: await get_tree().process_frame
func hush(v: BattleView) -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0
## the pointer goes to a spot on the field, or on a panel
func point(v: BattleView, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = v.get_viewport().get_screen_transform() * at
	e.global_position = e.position
	e.relative = Vector2(1, 0)
	Input.warp_mouse(e.position)
	v.get_viewport().push_input(e)
	for i in 4: await get_tree().process_frame
func over(v: BattleView, u: Unit) -> Vector2: return v.rig.cam.unproject_position(v.nodes[u.id].position + Vector3(0, 1.2, 0))

func _go() -> void:
	await get_tree().process_frame
	FieldPrompts.enabled = false
	# the scale the game gives itself (main.gd, _fit_ui)
	var win := get_window()
	var k := minf(win.size.x / 1600.0, win.size.y / 900.0)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(roundi(win.size.x / k), roundi(win.size.y / k))
	var key := env("CH", "halycus")
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	c.data.wears = "menon"
	for x: String in env("BONES", "").split(",", false): c.data.rivals[x.get_slice("=", 0)].bone = int(x.get_slice("=", 1))
	c.data.favour = {"ch": int(c.data.ch), "id": env("FAVOUR", ""), "ans": 1}
	var b: Battle = Chapters.make(key).build(c, 1.0, int(env("SEED", "7")))
	b.auto = true
	b.take_events()
	# the turns before the picture are played by the bot, with nobody looking
	await b.start()
	for i in int(env("TURNS", "0")):
		if b.over: break
		Bot.new(b).turn()
		await b.end_player_turn()
	b.take_events()
	var v := BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, c)
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	v.spd = 6.0
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush(v)
	await calm(v)
	print("built ", Time.get_ticks_msec())
	await call(env("WANT", "first"), v, b)
	print("DONE")
	get_tree().quit()

func first(v: BattleView, _b: Battle) -> void: await shot(env("CH", "halycus") + "-first")

## where everybody stands and what the marshal means to do, then his line lit and his card
func line(v: BattleView, b: Battle) -> void:
	var n := env("CH", "halycus")
	var m := Rivals.men(b)[0]
	print(Rivals.plan(b).keys(), " ", WingShow.next_move(b, m))
	v.rig.look_at_point(v.nodes[m.id].position if not m.hid else v.field.cell_pos(b.map.cells[int(Rivals.of(b).flag)]), float(env("DIST", "46")))
	await calm(v)
	print("lines ", v.wing._lines.size(), " shown ", v.wing._root.visible)
	await shot(n + "-dim")
	await point(v, over(v, m))
	await shot(n + "-pointed")
	v.info_unit = m
	v._refresh()
	await calm(v)
	await shot(n + "-card")

## Ptolemy's flag before he's here, and the words over it
func flag(v: BattleView, b: Battle) -> void:
	var c := b.map.cells[int(Rivals.of(b).flag)]
	for d: float in [24.0, 52.0]:
		v.rig.look_at_point(v.field.cell_pos(c), d)
		await calm(v)
		if d > 30.0: await point(v, v.rig.cam.unproject_position(v.field.cell_pos(c)))
		await shot("flag-%d" % int(d))

## everything about the captain: his card, and his return
func captain(v: BattleView, b: Battle) -> void:
	for u in b.side_units("B"):
		if not v.wing.leads(u): continue
		v.rig.look_at_point(v.nodes[u.id].position, 36.0)
		v.info_unit = u
		v._refresh()
		await calm(v)
		await shot(env("CH", "x") + "-captain")
		v.info_unit = null
		v._refresh()
		v.wing.returns(v.nodes[u.id], WingShow.captain(b, u))
		await until(func() -> bool: return v.hud.has_node("CaptainBack") and v.hud.get_node("CaptainBack")._t > 1.2)
		await shot(env("CH", "x") + "-back")
		return

## the list of favours, one being aimed, and a leaf on its way
func favours(v: BattleView, b: Battle) -> void:
	await point(v, v.hud.favour_btn.get_global_rect().get_center())
	v.wing.open()
	await calm(v)
	await shot("favours")
	for id: String in v.wing.favours():
		if id == "ptolemy" or Rivals.why_not_call(b, id) != "": continue
		await v.wing.call_on(id)
		await calm(v)
		await shot("favour-aim")
		v.aim_stop()
		break
	hush(v)
	var h := b.hero_of("A")
	v.spd = 1.0
	v.wing.play({"e": "leaf", "id": h.id, "n": 2, "count": [1, 5]})
	for i in 5: await get_tree().process_frame
	await shot("leaf-up")
	for i in 3: await get_tree().process_frame
	await shot("leaf-flies")
	await point(v, v.hud.army.leaf_at() + Vector2(30, 0))
	await get_tree().create_timer(2.0).timeout
	await shot("leaf-words")
