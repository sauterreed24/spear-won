extends Node
## Pictures of keeping the island (Reign): the last page of a war won, the winter, and the first turn of the next war on the same ground. Use reign_shots.sh.
var out := OS.get_environment("OUT")
var name_ := ""
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s-%s.png" % [out, name_, n])
	print("shot ", n)
func _go() -> void:
	await get_tree().process_frame
	FieldPrompts.enabled = false
	UIKit.init()
	name_ = "%s-%s" % [env("ME", "mac"), env("FOE", "car")]
	var b := War.create(env("ME", "mac"), env("FOE", "car"), "m", 1.0, int(env("SEED", "5")), "Menon", {})
	var w := b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.auto = true
	var bot := WarBot.new(b)
	b.start()
	while not b.over and b.turn < int(env("TURNS", "9")):
		bot.turn()
		if not b.over: b.end_player_turn()
	Will.add(w, "B", -200, "quarters")
	b.check_end()
	if w.state.why == "": Peace.close(w, "A", "will")
	if Peace.owed(w): Peace.sign(w, "A", {"towns": Peace.towns(w, "A").map(func(t: Dictionary) -> int: return int(t.i)), "tribute": false, "hostages": false, "oath": false})
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.theme = UIKit.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	if env("ONLY", "") == "film":
		w.state.reign = {"n": 3, "beaten": ["car", "syr"], "wars": [Reign._note(w).merged({"foe": "car", "turns": 23, "sacked": ["Henna"], "battles": [{"n": "Henna", "won": "A", "A": 4, "B": 5}]}, true), Reign._note(w).merged({"foe": "syr", "turns": 17, "him": "Sosistratus", "took_him": true, "battles": [{"n": "The Halycus", "won": "B", "A": 4, "B": 4}, {"n": "Akragas", "won": "A", "A": 5, "B": 4}]}, true)], "trophies": [], "kept": ["Henna Pezhetairoi"], "did": []}
		w.state.foe = "rom"
		for u: Unit in Reign.companies(w):
			if u.t == "peze" or str(DB.unit(u.t).n) == "Pezhetairoi": u.name = "Henna Pezhetairoi"; break
		var film := Telling.new(ReignFilm.shots(w))
		root.add_child(film)
		ReignFilm.play(film, w)
		await film.painted()
		if env("FILM", "") != "":      # with FPS=24, a picture of every other frame: the clip
			for i in 900:
				for j in 2: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				if not is_instance_valid(film) or film._now == 3 and film._st > 7.0: break
				get_tree().root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, i], 0.93)
			print("DONE"); get_tree().quit(); return
		for i in 40:
			await get_tree().create_timer(0.8).timeout
			await shot("film-%02d" % i)
			if not is_instance_valid(film) or film._now == 3 and film._st > 5.0: break
		print("DONE"); get_tree().quit(); return
	if env("ONLY", "") == "last":      # the last thing seen of the war, before the peace
		var lv := BattleView.new()
		add_child(lv)
		lv.setup(w.battle, Campaign.create())
		for i in 30: await get_tree().process_frame
		BreakShow.whole = true
		# where two of them stand nearest to each other
		var near := INF
		for p: Unit in w.battle.side_units("A"):
			for q: Unit in w.battle.side_units("B"):
				if not lv.nodes.has(p.id) or not lv.nodes.has(q.id): continue
				var d: float = lv.nodes[p.id].position.distance_to(lv.nodes[q.id].position)
				if d < near and q.t != "militia": near = d; lv.last_at = lv.nodes[q.id].position
		print("LAST due ", LastDay.due(lv), " at ", lv.last_at, " near ", near)
		var over := [false]
		var go := func() -> void: await LastDay.play(lv); over[0] = true
		go.call()
		for i in 60:
			if over[0]: break
			for j in 8: await get_tree().process_frame
			await shot("l-last-%02d" % i)
		print("DONE"); get_tree().quit(); return
	if env("SKIP", "") == "":
		WarPage.show_over(root, w, [])
		for i in 40: await get_tree().process_frame
		await shot("a-last-page")
		for c in root.get_children(): c.queue_free()
		var pg := WinterPage.new()
		root.add_child(pg)
		pg.ask(w)
		for i in 10: await get_tree().process_frame
		await shot("b-winter")
		pg._toggle(pg.works, "walls", 2)
		pg._toggle(pg.works, "train", 2)
		for i in 4: await get_tree().process_frame
		await shot("c-picked")
	for c in root.get_children(): c.queue_free()
	Landing.by_itself = false
	var nb := Reign.next(w, Reign.bot_keep(w), ["walls", "train"], 9)
	nb.take_events()
	var field := env("ONLY", "") == "field"
	var on: Cell = null
	if field:      # the company with a field for a name comes back to it, and finds one of his there
		var all: Array = (nb.scenario as War).state.reign.trophies
		all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.won == "A" and q.won != "A")
		all.resize(1)
		var x: Dictionary = all[0]
		var men := nb.side_units("A").filter(func(q: Unit) -> bool: return OldField.named(nb.scenario as War, q, x))
		on = nb.map.cells[int(x.i)]
		var spots: Array = (nb.scenario as War)._spots(on, 4).filter(func(c: Cell) -> bool: return HexMap.dist(c, on) <= 2)
		var him: Unit = nb.side_units("B").filter(func(q: Unit) -> bool: return not q.hero and q.t != "militia")[0]
		if men.size() and spots.size() > 1:
			var own: Unit = men[0]
			own.q = spots[0].q; own.r = spots[0].r
			spots.sort_custom(func(p: Cell, q: Cell) -> bool: return HexMap.dist(p, spots[0]) == 1 and HexMap.dist(q, spots[0]) != 1)
			var near := spots.filter(func(c: Cell) -> bool: return HexMap.dist(c, nb.map.at(own.q, own.r)) == 1)
			var c2: Cell = near[0] if near.size() else on
			him.q = c2.q; him.r = c2.r
			set_meta("own", own.id); set_meta("him", him.id)
	var v := BattleView.new()
	get_tree().root.add_child(v)
	v.setup(nb, Campaign.create())
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	var n := nb.scenario as War
	v.hud.modal = null
	if env("ONLY", "") != "field":
		var went := [false]
		var go := func() -> void: await v.reign.round(); went[0] = true
		go.call()
		for i in 5:
			while not went[0] and not v.hud.dialogue_open(): await get_tree().process_frame
			if went[0]: break
			for j in 40: await get_tree().process_frame
			await shot("d-round-%d" % i)
			v.hud._lines = []; v.hud.dlg.visible = false; v.hud.dlg_catch.visible = false; v.hud.dialogue_done.emit()
			for j in 3: await get_tree().process_frame
	v.begin([{"c": "menon", "t": Reign.news(n)}])
	for i in 30: await get_tree().process_frame
	await shot("d-news")
	for i in 20:
		var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.pressed = i % 2 == 0
		Input.parse_input_event(e)
		await get_tree().process_frame
	for i in 20: await get_tree().process_frame
	await shot("e-home")
	var T: Array = n.state.reign.trophies
	if T.size():
		v.rig.look_at_point(v.field.cell_pos(nb.map.cells[int(T[0].i)]), float(env("NEAR", "26")))
		v.rig.snap()
		for i in 6: await get_tree().process_frame
		await shot("f-trophy")
	if field and has_meta("own"):
		var own := nb.unit_by_id(int(get_meta("own")))
		var him := nb.unit_by_id(int(get_meta("him")))
		v.rig.look_at_point(v.field.cell_pos(on), 30.0); v.rig.snap()
		nb.turn += 1
		OldField.came(n, own)
		await v.play(nb.take_events())
		await shot("h-words")
		await v._select(own)
		v._plan_attack(own, him)
		for i in 12: await get_tree().process_frame
		await shot("i-forecast")
		v._clear_sel()
		T[0].won = "B"
		v.reign._at[on.i].queue_free(); v.reign._at[on.i] = v.reign._put(T[0])
		await shot("j-lost")
		OldField.broke(n, on.i)
		v.play(nb.take_events())
		for i in 5:
			for j in 3: await get_tree().process_frame
			await shot("k-back-%d" % i)
		print("DONE"); get_tree().quit(); return
	if env("ONLY", "") == "trophy": print("DONE"); get_tree().quit(); return
	v.rig.look_at_point(v.field.cell_pos(nb.map.at(nb.map.cols / 2, nb.map.rows / 2)), 90.0)
	v.rig.snap()
	for i in 6: await get_tree().process_frame
	await shot("g-island")
	print("DONE")
	get_tree().quit()
