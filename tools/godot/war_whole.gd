extends Node
## One whole war for the camera: the real game from its landing to its last page, the bot's orders for ours, and a picture of
## the start of every turn and of everything that comes up. It also writes down whenever two things talk at once, or one of
## them takes the place of another too soon to be read. Usage, from game/:
## OUT=dir xvfb-run -a -s "-screen 0 1366x768x24" godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1366x768 -s ../tools/godot/play_by_hand_run.gd
## with BODY set to this file's full path. ME, FOE, SIZE, DIFF and SEED choose the war. EVERY=3 takes every third turn only,
## TEACH=1 leaves the lessons on, LAST the turn to stop at. HEADLESS=1 skips the pictures and only listens
var out := OS.get_environment("OUT")
var m: Main
var n := 0
var up := {}                 ## what is on the screen now: its kind to [its words, when it came]
var both := {}
var asked := 0
var quick := OS.get_environment("HEADLESS") != ""
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) else d
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; _go()

func shot(name_of: String) -> void:
	if quick: return
	get_viewport().disable_3d = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	n += 1
	get_tree().root.get_texture().get_image().save_png("%s/%03d-%s.png" % [out, n, name_of])
	print("shot %03d-%s" % [n, name_of])
	get_viewport().disable_3d = true
func until(f: Callable, secs := 90.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > int(secs * 1000.0): print("WAITED TOO LONG"); return false
	return true

## who is talking in this picture
func _process(_d: float) -> void:
	var v: BattleView = m.view if m else null
	if v == null or not is_instance_valid(v) or v.preview or v.hud == null: return
	var now := {}
	var h := v.hud
	if h.ban.modulate.a > 0.5: now.banner = h.ban_t.text + " / " + h.ban_s.text
	if is_instance_valid(h._bub) and h._bub.visible and h._bub.modulate.a > 0.5: now.bubble = _all(h._bub)
	if v.general and v.general._herald.modulate.a > 0.5: now.line = v.general._herald_l.text
	if v.prompts and v.prompts.visible and v.prompts.modulate.a > 0.5: now.lesson = v.prompts.cur
	if h.dialogue_open(): now.talk = h.dlg_text.text
	if is_instance_valid(h.modal): now.page = "table " + h.modal.mode if h.modal is PeaceView else "choice"
	if h.has_node("PursuitCards"): now.cards = "the pursuit"
	var T := Time.get_ticks_msec()
	for k: String in up.keys():
		if now.get(k, "") != up[k][0]: print("  t%d %s %.1fs: %s" % [v.b.turn, k, (T - up[k][1]) / 1000.0, up[k][0].left(110)]); up.erase(k)
	for k: String in now: if not up.has(k): up[k] = [now[k], T]
	if now.size() > 1:
		var key := "%d %s" % [v.b.turn, " + ".join(now.keys())]
		if not both.has(key): both[key] = 1; print("BOTH t%d: %s" % [v.b.turn, " || ".join(now.keys().map(func(k: String) -> String: return k + " " + str(now[k]).left(80)))])
func _all(x: Node) -> String:
	var t := ""
	for l: Node in x.find_children("*", "Label", true, false): t += l.text + " "
	return t

func _go() -> void:
	await get_tree().process_frame
	Peace.path = "user://whole-treaties.json"
	WarTalk.path = "user://whole-talk.json"
	FieldPrompts.path = "user://whole-prompts.json"
	FieldPrompts.enabled = env("TEACH", "") != ""
	FieldPrompts.forget()
	get_window().size = Vector2i(int(env("W", "1366")), int(env("H", "768")))
	m = load("res://view/main.gd").new()
	get_tree().root.add_child(m)
	await until(func() -> bool: return m.view != null or m.ui != null)
	await get_tree().create_timer(1.0).timeout
	print("screen ", get_viewport().get_visible_rect().size)
	m._start_war({"pfac": env("ME", "mac"), "foe": env("FOE", "car"), "size": env("SIZE", "m"), "diff": float(env("DIFF", "1.0")), "seed": int(env("SEED", "11")), "treaty": JSON.parse_string(env("TREATY", "{}"))})
	await until(func() -> bool: return m.view != null and not m.view.preview and m.view.b.mode == "war" and not is_instance_valid(m._curtain))
	var v := m.view
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.8"))
	get_viewport().disable_3d = true
	if v.landing and v.landing.due():
		await until(func() -> bool: return v.landing.film)
		await get_tree().create_timer(1.2).timeout
		await shot("sea")
		await until(func() -> bool: return v.landing.choosing)
		await shot("shores")
		var key: String = env("KEY", Landing.bot_pick(v.b.scenario))
		v.landing.look(key)
		await shot("card")
		v.landing._press(key)
		await until(func() -> bool: return is_instance_valid(v.landing._say))
		await shot("king")
		await until(func() -> bool: return not v.landing.film)
	while v.b.phase != "player" or v.busy:
		if v.hud.dialogue_open(): await get_tree().create_timer(0.8).timeout; await shot("opening"); v.hud._next_line()
		await get_tree().process_frame
	v.spd = float(env("SPD", "4"))
	var b := v.b
	var w := b.scenario as War
	print("AT ", b.turn, " ", b.phase)
	var said := func(what: String) -> void: await shot("t%02d-%s" % [b.turn, what])
	_answer(v)
	while not b.over and b.turn < int(env("LAST", "40")):
		await until(func() -> bool: return not v.busy and b.phase == "player" or b.over)
		if b.over: break
		await _calm(v)
		if (b.turn - 1) % int(env("EVERY", "1")) == 0:
			await said.call("start")
			var st: Dictionary = w.state.scheme
			print("TURN %d will %s towns %d/%d scheme %s %s fields %d" % [b.turn, w.state.will, w.held("A"), w.held("B"), st.kind, st.stage, w.state.fields.size()])
		# ours, as the bot would give them, shown as they happen
		v.busy = true
		b.auto = true
		var bot := WarBot.new(b)
		var off := w.state.peace.herald as bool
		bot.turn()
		b.auto = false
		if off: print("the bot answered a herald the table should have had")
		await v.play(b.take_events())
		v.busy = false
		await v._after()
		if b.over: break
		await _calm(v)
		if env("MID", "") != "": await said.call("orders")
		v._end_turn()
		if v.hud.asking_end: v._end_turn()      # it asks once when there is command left over
		await get_tree().process_frame
	print("OVER ", b.over, " won ", b.won, " why ", w.state.why, " turn ", b.turn)
	await until(func() -> bool: return m.view != v or is_instance_valid(v.hud.modal) and not v.hud.modal is PeaceView or v.busy == false and w.state.why != "" and not Peace.owed(w) and b.over)
	# the last page comes once the table is put away
	await until(func() -> bool: return m.find_children("*", "WarPage", true, false).size() > 0, 60.0)
	await get_tree().create_timer(2.5).timeout
	await shot("last")
	get_tree().quit()
## until nobody is saying anything
func _calm(v: BattleView) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000 and (v.busy or v.general.speaking() or v.general._words.size() or v.hud.ban.modulate.a > 0.02): await get_tree().process_frame
	v.rig.snap()
	for i in 3: await get_tree().process_frame

## whatever is put in front of the player, seen and answered: the table, the cards and any choice
func _answer(v: BattleView) -> void:
	while is_instance_valid(v) and v.is_inside_tree():
		await get_tree().process_frame
		if not is_instance_valid(v): return
		var tag := "t%02d-" % v.b.turn
		if v.hud.has_node("PursuitCards"):
			await get_tree().create_timer(0.6).timeout
			await shot(tag + "cards")
			var c: PursuitCards = v.hud.get_node("PursuitCards")
			var ks := c.list.map(func(x: Dictionary) -> String: return x.k)
			for k: String in ["ride", "baggage", "go"]: if c.list[ks.find(k)].ok: c.picked.emit(ks.find(k)); break
			await get_tree().process_frame
			continue
		var h := v.hud.modal
		if not is_instance_valid(h): continue
		if h is PeaceView:
			await get_tree().create_timer(1.2).timeout
			await shot(tag + "table-" + h.mode)
			match h.mode:
				"herald":
					asked += 1
					h.press("sign" if asked >= int(env("SIGN", "2")) else "refuse")
				"supper":
					h.press("where" if Scheme.live(h.w) else "next")
					await get_tree().create_timer(1.0).timeout
					await shot(tag + "supper-told")
					for x: Button in h._row.get_children(): x.pressed.emit()
				"win": h.press("sign")
				"lost": h.press("accept")
			await until(func() -> bool: return not is_instance_valid(h) or h.is_queued_for_deletion() or v.hud.modal != h, 20.0)
			continue
		await shot(tag + "choice")
		var L: Array = h.find_children("*", "BaseButton", true, false).filter(func(x: BaseButton) -> bool: return not x.disabled)
		if v.b.over: return
		if L.size(): L[0].pressed.emit()
		await get_tree().create_timer(0.5).timeout
