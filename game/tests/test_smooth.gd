extends GutTest
## Work spread over many pictures has to come out exactly as it would have in one, and a field opened
## behind the curtain has to end up the same as one opened at once.

func _fight(slow: bool) -> Array:
	var b: Battle = War.create("mac", "car", "s", 1.0, 4242, "Menon")
	b.start(); b.take_events()
	var breaths := [0]
	if slow: b.breathe = func() -> void:
		breaths[0] += 1
		await get_tree().process_frame
	var seen := []
	for i in 3:
		if b.over: break
		await b.end_player_turn()
		b.take_events()
		seen.append(b.world_hash())
	return [seen, JSON.stringify(b.to_dict()), breaths[0]]

func test_an_enemy_turn_thought_over_slowly_is_the_same_turn() -> void:
	var straight: Array = await _fight(false)
	var slow: Array = await _fight(true)
	assert_gt(int(slow[2]), 5, "it stopped for breath")
	assert_eq(slow[0], straight[0])
	assert_eq(slow[1], straight[1])

func test_a_field_opens_behind_a_curtain() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 1)
	b.take_events()
	var c := Curtain.raise(self, "The beach", true)
	var steps := []
	var v := BattleView.new()
	add_child_autofree(v)
	await v.setup(b, Campaign.create(), false, func(k: float) -> void:
		steps.append(k)
		await get_tree().process_frame)
	await v.warm_up(c)
	assert_gt(steps.size(), 5, "made in small steps")
	for i in range(1, steps.size()): assert_gte(steps[i], steps[i - 1], "the bar never runs backwards")
	assert_eq(v.nodes.size(), b.units.filter(func(u: Unit) -> bool: return u.alive()).size(), "everyone is on the field")
	c.lift()
	await get_tree().create_timer(0.8).timeout
	assert_false(is_instance_valid(c), "and the curtain goes")

# ------------------------------------------------------------------ a story battle, with a general who has a plan

const STORIES := ["beach", "halycus", "lily", "tunis"]

func _story(key: String) -> Battle:
	seed(11)            # the men's names are drawn by lot
	var c := Campaign.create()
	c.data.flags = {"bostarSpared": 1, "elyAlly": 1, "agaHired": 1}
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b: Battle = Chapters.make(key).build(c, 1.0, 11)
	b.auto = true
	b.start()
	b.take_events()
	return b

## the same field with nothing remembered about it
func _fresh(b: Battle) -> void:
	b._his_mind = {}
	b._danger = {}
	b._threats = {}
	b._threat_key = ""
	b._blows_key = 0
	b.runs_for = 0
	b.chase = []
	b._reach_key = ""

func test_his_mind_read_slowly_is_the_same_mind() -> void:
	for key: String in STORIES:
		var b := _story(key)
		var bot := Bot.new(b)
		for t in 5:
			if b.over: break
			_fresh(b)
			b.compute_intent()
			var straight := JSON.stringify(b.intent)
			_fresh(b)
			b.breathe = func() -> void: await get_tree().process_frame
			assert_true(await b.compute_intent_slowly(func() -> bool: return false))
			assert_eq(JSON.stringify(b.intent), straight, "%s, turn %d" % [key, b.turn])
			assert_true(b.knows_his_mind())
			b.breathe = Callable()
			bot.turn()
			b.take_events()
			if not b.over: b.end_player_turn()
			b.take_events()

func test_a_reading_the_field_has_outrun_is_dropped() -> void:
	var b := _story("halycus")
	_fresh(b)
	b.compute_intent()
	var was := JSON.stringify(b.intent)
	_fresh(b)
	var n := [0]
	b.breathe = func() -> void: await get_tree().process_frame
	assert_false(await b.compute_intent_slowly(func() -> bool: n[0] += 1; return n[0] > 2))
	assert_eq(JSON.stringify(b.intent), was, "what was known before still stands")

func test_what_is_remembered_is_what_would_be_worked_out_again() -> void:
	for key: String in STORIES:
		var b := _story(key)
		var bot := Bot.new(b)
		for t in 5:
			if b.over: break
			b.compute_intent()
			var red := b.danger_hexes()
			var runs := King.runs(b)
			var at := {}
			for u in b.side_units("A"): if u.hero or u.king: at[u] = b.danger_at(u, b.hex_of(u))
			_fresh(b)
			assert_eq(red, b.danger_hexes(), "%s, turn %d: the red hexes" % [key, b.turn])
			assert_eq(runs.keys(), King.runs(b).keys(), "the king's runs")
			for u: Unit in at: assert_eq(at[u], b.danger_at(u, b.hex_of(u)), u.name)
			# and it doesn't outlive the field it was worked out for
			var o: Unit = b.side_units("B")[0]
			var knew := b.knows_his_mind()
			o.mv_buff += 4
			assert_true(knew and not b.knows_his_mind(), "one of his is faster and it's thought over again")
			o.mv_buff -= 4
			bot.turn()
			b.take_events()
			if not b.over: b.end_player_turn()
			b.take_events()

func test_a_story_turn_thought_over_slowly_is_the_same_turn() -> void:
	for key: String in ["halycus", "tunis"]:
		var ends := []
		for slow: bool in [false, true]:
			var b := _story(key)
			if slow: b.breathe = func() -> void: await get_tree().process_frame
			for t in 3:
				if b.over: break
				await b.end_player_turn()
				b.take_events()
			ends.append(JSON.stringify(b.to_dict()).hash())
		assert_eq(ends[0], ends[1], key)

## the ways to walk, against the plainest way there is of finding them
func test_the_way_round_is_as_long_as_it_was() -> void:
	var b := _story("halycus")
	for u in b.units.slice(0, 6):
		var goal := b.map.cells[(u.id * 53) % b.map.cells.size()]
		var got := b.walk_field(u, goal)
		var want := {goal.i: 0.0}
		var again := true
		while again:
			again = false
			for c in b.map.cells:
				if not want.has(c.i): continue
				var step := 0 if c == goal else b.step_cost(u, c)
				if step >= 99: continue
				for n in b.map.neighbors(c):
					if want[c.i] + step / 2.0 < want.get(n.i, 1e9): want[n.i] = want[c.i] + step / 2.0; again = true
		assert_eq(got.size(), want.size())
		for i: int in want: assert_almost_eq(float(got.get(i, -1.0)), float(want[i]), 0.001)

func test_looking_for_the_first_view_leaves_the_camera_alone() -> void:
	var b := _story("beach")
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v._open_view(true)
	var now := [v.rig._goal_target, v.rig._goal_dist, v.rig._goal_yaw]
	v.rig.look_at_point(Vector3(10, 0, 10), 33.0)
	var held := [v.rig._goal_target, v.rig._goal_dist, v.rig._goal_yaw]
	var best: Dictionary = await v._best_view([v.nodes[b.hero_of("A").id].position] as Array[Vector3], [v.nodes[b.hero_of("A").id].position] as Array[Vector3], [v.nodes[b.side_units("B")[0].id].position], [] as Array[Vector3], held, INF, false)
	assert_gt(best.size(), 0)
	assert_eq([v.rig._goal_target, v.rig._goal_dist, v.rig._goal_yaw], held)
	v._open_view()
	assert_almost_eq(v.rig._goal_dist, float(now[1]), 0.5, "and it finds the one that is there at once")

func test_who_could_strike_where_is_counted_right() -> void:
	for key: String in STORIES:
		var b := _story(key)
		for u: Unit in [b.side_units("A")[0], b.side_units("B")[0]]:
			_fresh(b)
			var got := b.threats(u)
			var want := {}
			for f in b._threatens(u):
				var seen := {}
				var far := f.rng.y + (1 if f.rng.y > 1 else 0)
				var from: Dictionary = {0: {"h": b.hex_of(f)}} if f.cls == "siege" else b.move_range(f)
				for k: int in from: for c in b.map.neighbors(from[k].h) if far <= 1 else b.map.within(from[k].h, far): seen[c.i] = true
				for i: int in seen: want[i] = want.get(i, 0) + 1
			for c in b.map.cells: assert_eq(int(got.get(c.i, 0)), int(want.get(c.i, 0)))

func test_the_red_hexes_are_the_ones_he_could_strike() -> void:
	for key: String in STORIES:
		var b := _story(key)
		var want := {}
		var mind := b._mind(b._no_intent())
		b._as_he_will(mind, func() -> void:
			for u in b.units:
				if not u.alive() or u.side == "A" or u.routed or u.duped or u.bolt == 1 or u.ai == "watch" or Plan.caught(b, u): continue
				# (where his own men stand now counts too, for they may have gone by the time he comes)
				var rg := Plan.rein(b, Plan.order(b, u), b.move_range(u, -1, true))
				if u.boss != "" and Foe.on(b) and not b.boss_out(u) and b._why_out(u) == "": rg = {b.hex_of(u).i: {"h": b.hex_of(u)}}
				for k: int in rg:
					var r := b.range_of(u, rg[k].h)
					for h in b.map.within(rg[k].h, r.y): if HexMap.dist(rg[k].h, h) >= r.x: want[h.i] = true)
		if mind.cmd.get("k", "") == "sortie": for n in b.map.neighbors(b.map.cells[int(mind.cmd.i)]): want[n.i] = true
		for i: int in b.scenario.perils(null): want[i] = true
		var got := b.danger_hexes().keys(); got.sort()
		var all := want.keys(); all.sort()
		assert_gt(all.size(), 0)
		assert_eq(got, all, key)

## the map of who could strike where is kept under a key of its own. It must never be handed out for a field that has changed
func test_the_kept_reach_is_never_an_old_one() -> void:
	for key: String in STORIES:
		var b := _story(key)
		b.auto = true
		var bot := Bot.new(b)
		for n in 3:
			for u: Unit in b.units.slice(0, 30):
				if not u.alive(): continue
				var foes := b._threatens(u)
				var kept: Dictionary = b._threats_now(u, foes).duplicate()
				b._threats = {}
				if kept != b._threats_now(u, foes): fail_test("%s, turn %d, %s" % [key, b.turn, u.name]); return
			bot.turn(); b.events.clear()
			if b.over: break
			b.end_player_turn(); b.events.clear()
			if b.over: break
	pass_test("the same")

func test_the_open_ground_is_worked_out_again_when_a_gate_opens() -> void:
	var b := _story("lily")
	assert_eq(Plan._parts(b), Plan._part(b))
	var was := Plan._parts(b).duplicate()
	for c in b.map.cells: if c.t == "gate" and c.gate_side == "B": c.gate_hp = 0
	assert_eq(Plan._parts(b), Plan._part(b), "with the gates down")
	assert_ne(Plan._parts(b), was, "and that joins what was apart")
	var o := _story("beach")
	assert_eq(Plan._parts(o), Plan._part(o), "another field")

## the browser's engine is built without Godot's deprecated calls: one of them in a script and the game doesn't start there
func test_no_script_uses_a_call_the_browsers_engine_has_not_got() -> void:
	var gone := RegEx.create_from_string("\\bImage\\.create\\(|\\bTileMap\\b")
	var found: Array[String] = []
	var dirs: Array[String] = ["res://view", "res://rules", "res://chapters", "res://data", "res://web"]
	var read := 0
	while dirs.size():
		var d: String = dirs.pop_back()
		if not DirAccess.dir_exists_absolute(d): continue
		for s in DirAccess.get_directories_at(d): dirs.append(d + "/" + s)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"): continue
			read += 1
			var m := gone.search(FileAccess.get_file_as_string(d + "/" + f))
			if m: found.append("%s: %s" % [f, m.get_string()])
	assert_gt(read, 50, "the scripts were read")
	assert_eq(found, [] as Array[String], "calls the browser hasn't got")
