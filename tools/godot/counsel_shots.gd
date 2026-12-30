extends Node
## Pictures of the table in War and the plan you took. Use counsel_shots.sh.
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
## FILM=1, with FPS=36: the whole evening as pictures twelve to the second, each man's plan pointed at in turn and PICK taken
var _rolling := false
func _roll() -> void:
	var k := 0
	while _rolling:
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, k], 0.93)
		k += 1
func frames(n: int) -> void: for i in n: await get_tree().process_frame
## LOST=1: an army of yours a company from running, the general taken, and what there is to do about it
func _lost() -> void:
	var b := v.b
	var h := b.hero_of("A")
	var g := Scheme.general(w)
	var mine := b.side_units("A").filter(func(u: Unit) -> bool: return u != h and Fields.counts(u))
	var his := b.side_units("B").filter(func(u: Unit) -> bool: return u != g and Fields.counts(u))
	var spots := w._spots(b.hex_of(h), 9)
	for i in 3: b.place_unit(his[i], spots[6 + i]); his[i].unseen = false
	var f := {"id": 1, "broke": "", "A": Fields._side(), "B": Fields._side(), "shown": [16, 61], "at": -1, "since": b.turn, "last": b.turn}
	for u: Unit in [h] + mine.slice(0, 4): f.A.ids[u.id] = 10.0
	for u: Unit in his.slice(0, 3): f.B.ids[u.id] = 10.0
	f.A.ledger = 84.0; f.B.ledger = 39.0
	w.state.fields = [f]
	Counsel.of(w).plan = {"who": "craterus", "k": "army", "targets": [], "ids": [], "n": "it", "got": [], "held": 0, "days": 7, "begun": 4, "due": b.turn + 1, "will": -8}
	Counsel._goes(w, {"who": "perdiccas", "k": "man", "targets": [], "ids": [], "n": "Hamilcar"})
	b.take_events()
	v._sync(); v._refresh(); v._show_intent()
	v.rig.look_at_point(v.field.cell_pos(b.hex_of(h)), 34.0)
	await calm()
	await shot("w1-edge")
	v._end_turn()
	await frames(12)
	await calm()
	await shot("w2-asked")
	v.hud.calm_end()
	w.state.fields = []
	WarPursuit._taken(b, his[0], h)
	w.state.gold.A = 420
	b.take_events()
	v._sync(); v._refresh(); v._show_intent()
	var u := Counsel.his(w)
	v.rig.look_at_point(v.field.cell_pos(b.hex_of(u)), 34.0)
	await calm()
	await shot("w3-taken")
	v.war_ui._general()
	await frames(6)
	await shot("w4-page")
	v.war_ui.close()
	print("DONE"); get_tree().quit()
func _filmed() -> void:
	await frames(30)
	_rolling = true
	_roll()
	await frames(30)
	v.counsel.ask()
	var c: CounselCards = null
	while c == null:
		await get_tree().process_frame
		for x in v.hud.get_children(): if x is CounselCards: c = x
	await frames(70)
	for x: Dictionary in c.list:
		v.counsel.point(x.k)
		await frames(48)
	v.counsel.point("")
	await frames(24)
	c.picked.emit(int(env("PICK", "0")))
	await frames(170)
	_rolling = false
	print("DONE"); get_tree().quit()
func _go() -> void:
	await get_tree().process_frame
	FieldPrompts.enabled = false
	name_ = "%s-%s" % [env("ME", "mac"), env("FOE", "car")]
	var b := War.create(env("ME", "mac"), env("FOE", "car"), "m", 1.0, int(env("SEED", "5")), "Menon", {})
	w = b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	b.turn = Counsel.FROM
	b.cp = 5; b.mom = 5
	if env("SORE", "") != "": Counsel.of(w).over[env("SORE", "")] = 1
	Counsel.turn(w, "A")
	b._look_again()
	b.take_events()
	v = BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	print("built ", Counsel.of(w).table.map(func(p: Dictionary) -> String: return p.who + ": " + p.n))
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	v.resume()
	for i in 6: await get_tree().process_frame
	hush()
	if env("FILM", "") != "": await _filmed(); return
	if env("LOST", "") != "": await _lost(); return
	v.counsel.ask()
	var c: CounselCards = null
	for i in 60:
		await get_tree().process_frame
		var L := v.hud.get_children().filter(func(x: Node) -> bool: return x is CounselCards)
		if L.size(): c = L[0]; break
	if c == null: print("ERROR: never came up"); get_tree().quit(); return
	for i in 14: await get_tree().process_frame
	await shot("a-table")
	var who: String = c.list[int(env("PICK", "0"))].k
	v.counsel.point(who)
	for i in 3: await get_tree().process_frame
	await shot("b-point")
	c.picked.emit(int(env("PICK", "0")))
	if env("GOES", "") != "":
		# he was passed over last time as well (SORE), so he goes by himself: the going, and his first march
		await watch("g", int(env("EVERY", "10")))
		for i in 6: await get_tree().process_frame
		await shot("h-gone")
		var him := Counsel.his(w)
		if him:
			v.rig.look_at_point(v.field.cell_pos(b.hex_of(him)), 34.0)
			await calm()
			await shot("i-his-company")
		v._end_turn()
		await get_tree().process_frame
		await watch("m", int(env("EVERY", "10")))
		print("DONE")
		get_tree().quit()
		return
	for i in 6: await get_tree().process_frame
	await shot("c-took")
	for i in 40:
		await get_tree().process_frame
		if v.hud.dialogue_open(): _click()
		if i in [8, 16, 24]: await shot("d-%02d" % i)
	await shot("e-after")
	print("DONE")
	get_tree().quit()
