extends Node
## Pictures of what each power can do once in a war, out of the saves once_find.gd makes. Use once_shots.sh.
## WANT: call (the order, the panel, the arrival and what it can do next turn) or his (what he means to do, and then doing it)
var out := OS.get_environment("OUT")
var v: BattleView
var w: War
var name_ := ""
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s-%s.png" % [out, name_, n])
	print("shot ", n)
func until(f: Callable) -> void:
	while not f.call(): await get_tree().process_frame
func hush() -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0
func calm() -> void:
	v.rig.snap()
	for i in 6: await get_tree().process_frame
## a picture every so many frames while it is busy, and any talk clicked through
func watch(n: String, every: int) -> void:
	var k := 0
	var i := 0
	while v.busy and i < 1600:
		if OS.has_environment("CLIP"):        # every frame, for a film
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_jpg("%s/%s-clip-%04d.jpg" % [out, name_, i], 0.95)
			await get_tree().process_frame
			i += 1
			if v.hud.dialogue_open() and i % 60 == 0: _click()
			continue
		await get_tree().process_frame
		i += 1
		if v.hud.dialogue_open() and i % 8 == 0:
			await shot("%s-say%02d" % [n, k]); k += 1
			_click()
		elif i % every == 0: await shot("%s-%02d" % [n, k]); k += 1
func _click() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.pressed = down
		Input.parse_input_event(e)
func _go() -> void:
	await get_tree().process_frame
	if OS.has_environment("LEVEL"): Quality.level = int(OS.get_environment("LEVEL"))
	FieldPrompts.enabled = OS.get_environment("TEACH") != ""
	FieldPrompts.path = "user://shots-prompts.json"
	FieldPrompts.forget()
	var p := OS.get_environment("SAVE")
	name_ = p.get_file().get_basename()
	var b := Battle.from_dict(JSON.parse_string(FileAccess.get_file_as_string(p)).battle)
	w = b.scenario as War
	w.state.pending = ""
	v = BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	print("built")
	var t0 := Time.get_ticks_msec()
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush()
	print("ready after ", Time.get_ticks_msec() - t0, " quick ", KingCharge.quick(v))
	if OS.get_environment("ONLY") == "card": await card_()
	elif name_.ends_with("call"): await call_()
	elif name_.ends_with("ride"): await ride_()
	else: await his()
	print("DONE")
	get_tree().quit()
func call_() -> void:
	var g := w.battle.hero_of("A")
	await v._select(g)
	v.rig.look_at_point(v.nodes[g.id].position, 40.0)
	await calm()
	await shot("a-card")
	if OS.get_environment("ONLY") != "ride":
		v.once.ask()
		await calm()
		await shot("b-panel")
	var c: Cell = Once._best_mark(w, "A") if Once.kind(w, "A") == "engines" else null
	if c:
		v.once._first_hex()
		v.once.aim_hover(c)
		await calm()
		await shot("c-aim")
	v.once.call_it(c)
	await watch("d", int(env("EVERY", "10")))
	hush()
	await calm()
	await shot("e-after")
	# and the turn after it
	v.hud.end_btn.disabled = false
	print("turn ", w.battle.turn)
	await w.battle.end_player_turn()
	w.battle.take_events()
	v._sync(); v._refresh()
	await ride_()
## two armies meet: the name of it
func card_() -> void:
	var f: Dictionary = w.state.fields[0]
	var u := w.battle.unit_by_id(int(f.A.ids.keys()[0]))
	var x := Battles.of(w, int(f.id))
	if x.is_empty(): x = Battles.begin(w.battle, f, w.battle.hex_of(u))
	print(x)
	BattleCard.play(v, {"i": x.at, "n": x.n, "A": f.A.ids.keys(), "B": f.B.ids.keys()})
	for i in 7: await get_tree().process_frame
	await shot("card")
## the turn after it was called
func ride_() -> void:
	hush()
	if Once.kind(w, "A") == "engines": return
	for u in Once.riders(w, "A"):
		if Once.why_not(w.battle, u) != "":
			var rg := w.battle.move_range(u)
			for i: int in rg: if Once.lines(w.battle, u, w.battle.map.cells[i]).size(): w.battle.order_move(u, w.battle.map.cells[i]); w.battle.take_events(); v._sync(); break
		if Once.why_not(w.battle, u) != "": print("no: ", Once.why_not(w.battle, u)); continue
		await v._select(u)
		v.once.start("ride")
		await calm()
		await shot("f-lines")
		var best := Once.next(w, u, null, 0.0)
		if best.is_empty(): continue
		v.once.aim_tap(v.b.map.cells[int(best.key)])
		await calm()
		await shot("g-plan")
		v.once.ride(int(best.key))
		await watch("h", int(env("EVERY", "10")))
		await shot("i-after")
		break
func his() -> void:
	v._sync(); v._refresh()
	for u in Once.riders(w, "B"):
		v.rig.look_at_point(v.nodes[u.id].position, 40.0)
	if Once.kind(w, "B") == "engines": v.rig.look_at_point(v.field.cell_pos(w.battle.map.cells[int(Once.of(w, "B").mark)]), 40.0)
	await calm()
	await shot("a-road")
	if OS.get_environment("ONLY") == "road": return
	v.busy = true
	v.spd = 1.0
	if Once.kind(w, "B") != "engines": Once.opens(w)
	else: Once._fall(w, "B")
	if Once.kind(w, "B") != "engines" and w.battle.events.is_empty():
		w.battle.turn += 1; Once.opens(w)
	print("events ", w.battle.events.map(func(e: Dictionary) -> String: return str(e.e)))
	_run()
	await watch("b", int(env("EVERY", "10")))
	await shot("c-after")
func _run() -> void:
	await v.play(w.battle.take_events())
	v.busy = false
