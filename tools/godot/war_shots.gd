extends Node
## Pictures of the war on the battle screen, for looking at. Run it the way king_shots.gd is run with --fixed-fps 6 besides (the pictures
## come slowly here and the films must not), with BODY set to this
## file's full path and WANT to sea, theirs, base, naming, neck, stake or clip. FAC, FOE, SIZE and SEED choose the war, KEY the shore, KIND the scheme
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
func calm(v: BattleView) -> void:
	v.rig.snap()
	for i in 6: await get_tree().process_frame
func hush(v: BattleView) -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0
func _go() -> void:
	await get_tree().process_frame
	FieldPrompts.enabled = OS.get_environment("TEACH") != ""
	FieldPrompts.path = "user://shots-prompts.json"
	FieldPrompts.forget()
	Landing.by_itself = false
	var want := env("WANT", "sea")
	if OS.get_environment("SAVE") != "": await _saved(want); return
	var b := War.create(env("FAC", "mac"), env("FOE", "car"), env("SIZE", "m"), 1.0, int(env("SEED", "7")), "Menon", {})
	b.take_events()
	var w := b.scenario as War
	if want in ["base", "naming", "lesson", "neck"] and not w.state.landing.is_empty(): Landing.land(w, env("KEY", Landing.bot_pick(w))); b.take_events()
	if want in ["base", "naming", "lesson"]: await _play_on(b, w)
	var v := BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	if OS.get_environment("WARM"): await v.warm_up()
	print("built")
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.6"))
	call(want, v, w)

## a war out of a save (SAVE=<war-in-progress.json>), carried on where it stood
func _saved(want: String) -> void:
	var b := Battle.from_dict(JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SAVE"))).battle)
	var v := BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create())
	print("built ", Time.get_ticks_msec())
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.7"))
	get_viewport().disable_3d = true
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush(v)
	call(want, v, b.scenario as War)

## a fight as a save left it, around the town AT, from every height of DISTS, with nobody chosen and then with SEL chosen.
## Says how many of the signs in the picture nothing else covers
func heap(v: BattleView, w: War) -> void:
	var at: Dictionary = {}
	for t: Dictionary in w.state.towns: if t.name == env("AT", "Leontini"): at = t
	var c := w.cell(at)
	for x: String in env("DISTS", "34,44,54").split(","):
		v._clear_sel()
		v.info_unit = null
		v.rig._goal_yaw = float(env("YAW", "0"))
		v.rig.look_at_point(v.field.cell_pos(c) + Vector3(float(env("DX", "0")), 0, float(env("DZ", "0"))), float(x))
		v.rig.snap()
		await _settle(v)
		_count_signs(v, "nobody chosen from " + x)
		await shot("%s-%s" % [env("NAME", "heap"), x])
	var near := w.battle.side_units("A").filter(func(u: Unit) -> bool:
		if not w.battle.can_order(u): return false
		v._find_reach(u)
		return v.atk_set.size() > 0)
	near.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, c) < HexMap.dist(y, c))
	if near.size():
		v._select(near[mini(int(env("SEL", "0")), near.size() - 1)])
		await _settle(v)
		_count_signs(v, "%s chosen" % v.sel.name)
		await shot("%s-chosen" % env("NAME", "heap"))
	get_tree().quit()

## the company with the most orders to choose from, chosen
func orders(v: BattleView, w: War) -> void:
	var best: Unit = null
	var most := 0
	for u in w.battle.side_units("A"):
		if not w.battle.can_order(u): continue
		await v._select(u)
		if v._actions().size() > most: most = v._actions().size(); best = u
	await v._select(best)
	v.rig.look_at_point(v.nodes[best.id].position, 40.0)
	v.rig.snap()
	await _settle(v)
	print("ORDERS %s: %s" % [best.name, v._actions().map(func(a: Array) -> String: return str(a[0]))])
	await shot("orders")
	get_tree().quit()

## the same view of AT in each of War's weathers, as it is when the weather has turned
func skies(v: BattleView, w: War) -> void:
	for t: Dictionary in w.state.towns: if t.name == env("AT", "Leontini"): v.rig.look_at_point(v.field.cell_pos(w.cell(t)), 48.0)
	v.rig.snap()
	for k: String in ["clear", "mist", "rain", "storm"]:
		v.field.turn_weather(k)
		get_viewport().disable_3d = true
		for i in 40: await get_tree().process_frame
		await _settle(v)
		await shot("sky-" + k)
	get_tree().quit()

## time goes by for the signs to find their places, without the field being painted for it
func _settle(v: BattleView) -> void:
	get_viewport().disable_3d = true
	for i in 60: await get_tree().process_frame
	get_viewport().disable_3d = false
	for i in 3: await get_tree().process_frame
	print("settled ", Time.get_ticks_msec())

## the box each sign really fills just now, wherever it is on its way to
func _count_signs(v: BattleView, when: String) -> void:
	var high := get_viewport().get_visible_rect().size.y
	var one := high / 900.0
	var screen := get_viewport().get_visible_rect()
	var over := v._under_panels()
	var l: Array[Rect2] = []
	for id: int in v.nodes:
		var n: UnitNode = v.nodes[id]
		if not is_instance_valid(n) or not n.is_visible_in_tree() or v.rig.cam.is_position_behind(n.bar_bg.global_position): continue
		var r := n.plate_box(v.rig.cam, high)
		r.position += Vector2(n._plate_at.x, -n._plate_at.y) * one
		if screen.encloses(r) and not over.any(func(o: Rect2) -> bool: return o.encloses(r)): l.append(r)
	var free := 0
	for i in l.size():
		var alone := not over.any(func(o: Rect2) -> bool: return o.intersects(l[i].grow(-1.0)))
		for j in l.size(): if i != j and l[i].grow(-0.5).intersects(l[j].grow(-0.5)): alone = false
		if alone: free += 1
	print("SIGNS %s: %d of %d stand clear" % [when, free, l.size()])

func sea(v: BattleView, w: War) -> void:
	var L := v.landing
	v.begin([])
	for t: float in [0.3, 2.0, 3.2]:
		await until(func() -> bool: return L._t >= t)
		await shot("sea-%.1f" % t)
	for t: float in [4.6, 5.6, 6.6, 7.6]:
		await until(func() -> bool: return L._t >= t)
		await shot("rise-%.1f" % t)
	await until(func() -> bool: return L.choosing)
	await calm(v)
	await shot("choose")
	for k: String in (L.tags.keys() if OS.get_environment("ALL") else [L.tags.keys()[-1]]):
		L.look(k)
		await calm(v)
		await shot("choose-%s" % k)
	L._press(env("KEY", L.tags.keys()[0]))
	await until(func() -> bool: return is_instance_valid(L._say))
	for i in 14:
		await shot("run-%02d" % i)
		await get_tree().create_timer(0.7).timeout
		if not L.film: break
	await until(func() -> bool: return not v.busy)
	await calm(v)
	hush(v)
	await shot("turn1")
	v.rig.look_at_point(v.field.cell_pos(LandingView.camp_of(w)), 26.0)
	await calm(v)
	await shot("camp")
	get_tree().quit()

## the page to choose on, without the film before it
func shores(v: BattleView, _w: War) -> void:
	v.begin([])
	await until(func() -> bool: return v.landing.film)
	v.landing._skip = true
	if OS.get_environment("LAID") != "": get_window().content_scale_size = Vector2i(get_window().size)
	await until(func() -> bool: return v.landing.choosing)
	await calm(v)
	for k: String in v.landing.tags: print(k, " ", v.landing.tags[k].tag.get_global_rect(), " head ", v.landing._head.get_global_rect())
	await shot("shores")
	get_tree().quit()

func theirs(v: BattleView, w: War) -> void:
	v.begin([])
	await until(func() -> bool: return v.landing.ships.ships.size() > 0)
	await get_tree().create_timer(1.4).timeout
	await shot("sails")
	await until(func() -> bool: return not v.busy)
	hush(v)
	await calm(v)
	await shot("sails-turn1")
	v.rig.ease_k = 6.0
	v._end_turn()
	await until(func() -> bool: return not v.busy and w.battle.turn == 2)
	hush(v)
	v.rig.look_at_point(v.field.cell_pos(v.landing._shore), 60.0)
	await calm(v)
	await shot("sails-turn2")
	v._end_turn()
	await until(func() -> bool: return v.landing._lead == null)
	for i in 9:
		await get_tree().create_timer(0.35).timeout
		await shot("theirs-%d" % i)
	await until(func() -> bool: return not v.busy)
	hush(v)
	v.rig.look_at_point(v.field.cell_pos(LandingView.camp_of(w)), 52.0)
	await calm(v)
	await shot("theirs-turn2")
	get_tree().quit()

## what a player sees who has never been told: the first lesson, and the words at the pointer
func lesson(v: BattleView, w: War) -> void:
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush(v)
	FieldPrompts.enabled = true
	v._teach()
	v.rig.look_at_point(v.field.cell_pos(w.battle.map.cells[int(Scheme.goods(w).i)]), 52.0)
	await calm(v)
	v.hud.hover_tip(v.war_ui.town_words(v.square._base()))
	await shot("lesson")
	get_tree().quit()

## a war played until he is making ready, then his stores as they lie there, under canvas and as every kind
func base(v: BattleView, w: War) -> void:
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush(v)
	var S: Dictionary = w.state.scheme
	print("base ", w.town_at(w.battle.map.cells[int(S.base)]).name, " ", S.kind)
	v.rig.look_at_point(v.field.cell_pos(w.battle.map.cells[int(S.base)]), 52.0)
	await calm(v)
	await shot("canvas-52")
	for k: String in Scheme.KINDS:
		v.square.put(int(S.base), k)
		await calm(v)
		await shot("base-" + k)
	v.square.sync()
	v.rig.frame_all()
	await calm(v)
	await shot("canvas-all")
	get_tree().quit()

## the turns go by before there is anything to draw, or it would take all day
func _play_on(b: Battle, w: War) -> void:
	await b.start()
	while Scheme.goods(w).kind == "" and b.turn < 9: await b.end_player_turn()
	b.take_events()
	w.state.pending = ""
	print("turn ", b.turn, " ", w.state.scheme)

## saying what he's after: the tablet, and then his road
func naming(v: BattleView, w: War) -> void:
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush(v)
	var S: Dictionary = w.state.scheme
	v._war_tap(w.battle.map.cells[int(S.base)])
	await calm(v)
	await shot("tablet")
	v.general.guess(S.kind)
	await until(func() -> bool: return not v.busy)
	await get_tree().create_timer(1.0).timeout
	await calm(v)
	await shot("named")
	hush(v)
	# two of ours cut off, to see their road and pictures go dim
	for t: Dictionary in w.state.towns:
		if t.name in ["Akragas", "Kamarina"]: t.side = "A"; t.own = w.state.pfac
		elif t.side == "N": t.side = "B"; t.own = w.state.foe
		v._war_dress(int(t.i))
	v._sync()
	v.rig.frame_all()
	await calm(v)
	await shot("whole")
	get_tree().quit()

## the ground outside his seat, with nobody in the way of it
func neck(v: BattleView, w: War) -> void:
	v.resume()
	await until(func() -> bool: return not v.busy)
	hush(v)
	var seat := w.cap_cell("B")
	for z: float in [34.0, 60.0]:
		v.rig.look_at_point(v.field.cell_pos(seat), z)
		await calm(v)
		await shot("neck-%s-%s-%d" % [w.state.foe, w.state.size, int(z)])
	get_tree().quit()


## the end of our turn in a war out of a save, his turn after it, and the start of the next, TURNS times: for the last throw. A picture
## whenever a banner is up, somebody speaks or a new turn begins. CLICK=him opens his page at the end, with what it says
func stake(v: BattleView, w: War) -> void:
	var name_of := env("NAME", "stake")
	await _settle(v)
	await shot(name_of + "-0")
	get_viewport().disable_3d = true      # painted for the pictures only, or it takes an hour
	var last := ""
	var n := 0
	var stop := w.battle.turn + int(env("TURNS", "1"))
	while w.battle.turn < stop and not w.battle.over:
		if not v.busy and w.battle.phase == "player":
			if env("BOT", "") != "":
				v.busy = true
				w.battle.auto = true
				WarBot.new(w.battle).turn()
				w.battle.auto = false
				await v.play(w.battle.take_events())
				v.busy = false
				await v._after()
				if w.battle.over: break
			v._end_turn()
			if v.hud.asking_end: v._end_turn()
		await get_tree().process_frame
		while v.busy or w.battle.phase != "player":
			await get_tree().process_frame
			var now := ""
			if v.hud.ban.modulate.a > 0.9: now = v.hud.ban_t.text
			if v.general and v.general._herald.modulate.a > 0.9: now += v.general._herald_l.text
			if is_instance_valid(v.hud._bub) and v.hud._bub.visible and v.hud._bub.modulate.a > 0.9: now += str(v.hud._bub.get_instance_id())
			if now != "" and now != last:
				n += 1
				last = now
				get_viewport().disable_3d = false
				await shot("%s-%d-t%d" % [name_of, n, w.battle.turn])
				get_viewport().disable_3d = true
			if is_instance_valid(v.hud.modal): break
		if is_instance_valid(v.hud.modal): n += 1; get_viewport().disable_3d = false; await shot("%s-%d-modal" % [name_of, n]); break
	# and what is said in the morning
	for i in 90:
		await get_tree().process_frame
		if is_instance_valid(v.hud._bub) and v.hud._bub.modulate.a > 0.9: get_viewport().disable_3d = false; await shot(name_of + "-morning"); get_viewport().disable_3d = true; break
	hush(v)
	await _settle(v)
	await shot(name_of + "-end")
	if env("CLICK", "") != "":
		v.war_ui._toggle(env("CLICK", ""))
		await _settle(v)
		await shot(name_of + "-page")
	get_tree().quit()

## the landing from the choice of a shore to the first turn, for --write-movie: it says between which frames to cut
func clip(v: BattleView, _w: War) -> void:
	v.begin([])
	get_viewport().disable_3d = true
	await until(func() -> bool: return v.landing.film)
	v.landing._skip = true
	await until(func() -> bool: return v.landing.choosing)
	v.landing._skip = false
	get_viewport().disable_3d = false
	var L := v.landing
	var key := env("KEY", L.tags.keys()[0])
	L.look(key)
	for i in 30: await get_tree().process_frame
	print("CLIP from ", Engine.get_process_frames())
	for i in 36: await get_tree().process_frame
	L._press(key)
	var n := 0
	while n < 700 and (v.busy or n < 40): n += 1; await get_tree().process_frame
	for i in 40: await get_tree().process_frame
	print("CLIP to ", Engine.get_process_frames())
	get_tree().quit()
