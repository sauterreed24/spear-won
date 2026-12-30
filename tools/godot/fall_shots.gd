extends Node
## Pictures of a town that has fallen: the cards, the fire, and the smoke from the other side of the island. Use fall_shots.sh.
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
	FieldPrompts.enabled = false
	var me := env("ME", "car")
	name_ = "%s-%s" % [me, env("TOWN", "Akragas").to_lower()]
	var b := War.create(me, env("FOE", "rom"), "m", 1.0, 5, "Menon", {})
	w = b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	b.turn = int(env("TURN", "7"))
	var t: Dictionary
	for x: Dictionary in w.state.towns: if x.name == env("TOWN", "Akragas"): t = x
	var c := w.cell(t)
	var m := b.unit_at(c)
	if m: b.withdraw([m])
	t.side = "B"; t.own = w.fac_of("B"); t.of = "B"
	var u := b.mk_unit("hoplite", "A", c.q, c.r, {"fac": w.fac_of("A")})
	for d: Cell in b.map.neighbors(c): if d.t not in ["sea", "mount", "river"] and b.unit_at(d) == null: b.mk_unit("hoplite", "A", d.q, d.r, {"fac": w.fac_of("A")}); break
	var storm := env("DO", "sack") == "storm"
	if storm: t.siege = {"side": "A", "left": 4}; w.bld(t).walls = 2; u.acted = false
	else: w._capture(u, t, "B", true, env("HOW", "streets"))
	b.take_events()
	v = BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	print("built")
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	var at := v.field.cell_pos(c)
	v.resume()
	if storm:
		for i in 60: await get_tree().process_frame
		v.rig.look_at_point(at, 22.0)
		await calm()
		v.busy = false
		v.sel = u
		v.falls._carry()
		await watch("s", int(env("EVERY", "6")))
		await shot("z")
		print("DONE"); get_tree().quit(); return
	print("asking ", Fall.asking(w), " ", b.phase)
	for i in 150:
		if i % 20 == 0: print("frame ", i, " busy ", v.busy)
		await get_tree().process_frame
		if v.hud.get_children().any(func(n: Node) -> bool: return n is FallCards): break
	for i in 12: await get_tree().process_frame
	await shot("a-cards")
	v.falls.point(c.i, "sack")
	for i in 8: await get_tree().process_frame
	await shot("b-torch")
	for n in v.hud.get_children(): if n is FallCards: (n as FallCards).picked.emit(1 if env("DO", "sack") == "sack" else 2)
	for i in 5: await get_tree().process_frame
	await watch("c", int(env("EVERY", "10")))
	hush()
	for x: Array in [["d-near", 26.0, 8], ["e-far", 60.0, 30], ["f-island", 110.0, 20]]:
		v.rig.look_at_point(at, x[1])
		v.rig.snap()
		for i in x[2]: await get_tree().process_frame
		await shot(x[0])
	b.turn += Fall.BURNS - 3
	v._sync()
	v.rig.look_at_point(at, 34.0)
	v.rig.snap()
	for i in 10: await get_tree().process_frame
	await shot("g-later")
	print("DONE")
	get_tree().quit()
