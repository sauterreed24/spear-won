extends Node
## Pictures of a duel in War, under the walls of his capital. Use duel_shots.sh.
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
	name_ = "%s-%s" % [env("ME", "mac"), env("FOE", "car")]
	var b := War.create(env("ME", "mac"), env("FOE", "car"), "m", 1.0, int(env("SEED", "5")), "Menon", {})
	w = b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	b.turn = 8
	b.cp = 5; b.mom = 5
	var g := Once.general(w, "B")
	var h := Once.general(w, "A")
	var c := b.hex_of(g)
	var men := b.side_units("A").filter(func(u: Unit) -> bool: return u != h)
	var k := 0
	for d: Cell in b.map.neighbors(c) + b.map.within(c, 2):
		if d.cost() >= 99 or b.unit_at(d): continue
		if k == 0: b.place_unit(h, d)
		elif k <= men.size(): b.place_unit(men[k - 1], d)
		k += 1
	b._look_again()
	b.take_events()
	v = BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	print("built")
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	v.resume()
	for i in 6: await get_tree().process_frame
	hush()
	v._duel(h, g)
	var n := 0
	for i in 900:
		await get_tree().process_frame
		if v.hud.dialogue_open() and i % 3 == 0: _click()
		elif v.hud.duel and v.hud.duel.visible and v.hud._du_btns[0].visible and i % 5 == 0:
			await shot("pick%02d" % n); n += 1
			v.hud.duel_pick.emit({"strike": "guard", "feint": "strike", "guard": "feint"}.get("strike") if n % 2 else "strike")
		elif i % int(env("EVERY", "8")) == 0: await shot("%02d" % n); n += 1
		if not v.busy and i > 20: break
	await shot("z-after")
	print("DONE")
	get_tree().quit()
