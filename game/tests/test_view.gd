extends GutTest
## The battle screen plays a whole Beach battle without stalling: the bot gives the orders, the view plays
## every event back, and the battle ends in a win or a loss.

func test_view_plays_a_whole_battle() -> void:
	var camp := Campaign.create()
	var sc := Chapters.make("beach")
	var b := sc.build(camp, 1.0, 4242)
	b.take_events()
	b.auto = true
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = true
	v.spd = 400.0
	var ended := [false]
	v.finished.connect(func(_w: bool): ended[0] = true)
	await v.begin(sc.intro_lines())
	var bot := Bot.new(b)
	var turns := 0
	while not b.over and turns < 30:
		turns += 1
		bot.turn()
		await v.play(b.take_events())
		if b.over: break
		await v._end_turn()
	assert_true(b.over, "the battle ended")
	assert_true(ended[0], "the view reported the end")
	# what the view shows matches the rules
	for u in b.units:
		assert_eq(v.nodes.has(u.id), u.alive(), "%s drawn only while alive" % u.name)

func test_select_shows_reach_and_marches() -> void:
	var camp := Campaign.create()
	var sc := Chapters.make("beach")
	var b := sc.build(camp, 1.0, 77)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = true
	v.spd = 400.0
	await v.begin([])
	var u: Unit = null
	for x in b.side_units("A"):
		if x.t == "hypaspist": u = x; break
	await v._select(u)
	assert_gt(v.rg.size(), 1, "a selected company shows where it can march")
	assert_gt(v.field.marks.get_child_count(), 1, "and the reach is drawn")
	var dest: Cell = null
	for k in v.rg:
		if v.rg[k].h != b.hex_of(u): dest = v.rg[k].h; break
	await v._commit_move(u, dest)
	assert_eq(b.hex_of(u), dest, "the march happened")
	assert_true(v.moved and v.mode == "act", "and the company waits for its next order")
	assert_eq(v.nodes[u.id].position.distance_to(v.field.cell_pos(dest)) < 0.01, true, "the figures stand on the new hex")

func test_a_company_can_batter_a_gate_from_the_screen() -> void:
	var camp := Campaign.create()
	camp.data.ch = 1
	var sc := Chapters.make("eryxB")
	var b := sc.build(camp, 1.0, 5)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = true
	v.spd = 400.0
	b.start()
	await v.play(b.take_events())
	var g := b.map.at(9, 4)
	assert_true(g.has_gate())
	# put the hypaspists two hexes below the gate, clear of everyone, and order the blow from the screen
	var u: Unit = null
	for x in b.side_units("A"): if x.t == "hypaspist": u = x; break
	var spot := b.map.at(9, 6)
	if b.unit_at(spot): b.remove_unit(b.unit_at(spot))
	b.place_unit(u, spot)
	b.cp = 3
	await v._select(u)
	assert_true(v.atk_set.has(g.i), "the gate is in reach")
	var hp0 := g.gate_hp
	await v._hit_gate(u, g)
	assert_lt(g.gate_hp, hp0, "the gate took damage")
	assert_true(u.acted)
	assert_eq(HexMap.dist(b.hex_of(u), g), 1, "they marched up to it")

func test_war_plays_through_the_screen() -> void:
	# War on the real screen: the town panel builds and raises, an event is answered, and the bot plays on
	var had_save := FileAccess.file_exists(Main.WAR_SAVE)
	var b := War.create("syr", "rom", "s", 1.0, 99)
	b.take_events()
	b.auto = true
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	await v.begin([])
	var w := b.scenario as War
	assert_not_null(v.war_ui, "the treasury bar and town panel are up")
	assert_eq(v._town_marks.size(), w.state.towns.size(), "every town is drawn with its flag and name")
	w.state.gold.A = 3000
	var cap := w.cap_town("A")
	v.war_ui.open_town(cap)
	assert_true(v.war_ui.is_open())
	await v.war_do(func(): w.build_town("A", cap, "market"), "build")
	assert_eq(int(w.bld(cap).market), 1)
	var n := b.side_units("A").size()
	await v.war_do(func(): w.recruit("A", cap, "hoplite"), "raise")
	assert_eq(b.side_units("A").size(), n + 1)
	assert_true(v.nodes.has(b.side_units("A").back().id), "the new company is drawn")
	w.state.pending = "grain"
	await v._after()
	assert_eq(str(w.state.pending), "", "the event was answered")
	var bot := WarBot.new(b)
	for i in 6:
		if b.over: break
		bot.turn()
		await v.play(b.take_events())
		if b.over: break
		await v._end_turn()
	assert_eq(T.invariants(b), [])
	for u in b.units:
		assert_eq(v.nodes.has(u.id), u.alive(), "%s drawn only while alive" % u.name)
	if not had_save: DirAccess.remove_absolute(Main.WAR_SAVE)

## every battle opens behind our own line with the enemy up the screen (Eryx A turns side-on, clear of the temple)
func test_battles_open_behind_our_line() -> void:
	for key in ["beach", "lily", "tunis"]:
		var camp := Campaign.create()
		camp.data.ch = {"beach": 0, "lily": 3, "tunis": 5}[key]
		var b := Chapters.make(key).build(camp, 1.0, 5)
		b.take_events()
		var v := BattleView.new()
		add_child_autofree(v)
		v.setup(b, camp)
		v.view_lines(true)
		var own := v.rig.cam.position.distance_to(v._centre("A"))
		var foe := v.rig.cam.position.distance_to(v._centre("B"))
		assert_lt(own, foe, "%s: the camera stands on our side" % key)
		var s := v.rig.cam.unproject_position(v._centre("B"))
		assert_lt(s.y, v.rig.cam.unproject_position(v._centre("A")).y, "%s: the enemy is up the screen" % key)

func test_keys_step_through_the_companies_and_hold() -> void:
	var camp := Campaign.create()
	var sc := Chapters.make("beach")
	var b := sc.build(camp, 1.0, 77)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = true
	v.spd = 400.0
	await v.begin([])
	assert_true(await v.key(KEY_TAB, false))
	var first: Unit = v.sel
	assert_not_null(first, "Tab picks a company")
	await v.key(KEY_TAB, false)
	assert_ne(v.sel, first, "and then the next")
	await v.key(KEY_TAB, true)
	assert_eq(v.sel, first, "Shift and Tab goes back")
	await v.key(KEY_X, false)
	for i in 30: await get_tree().process_frame
	assert_true(first.acted, "X holds it in place")
	await v.key(KEY_F, false)
	assert_gt(v.rig._goal_dist, 50.0, "F draws back to the whole field")

## a player should know a company by looking at it: every people and guard has a dress of its own, near and far
func test_every_people_has_its_own_dress() -> void:
	var seen := {}
	for t: String in UnitNode.DRESS:
		var kit: String = UnitNode.DRESS[t]
		assert_true(Crowd.has_kit(kit) and Crowd.meta.kits.has(kit + "@far"), "%s has nothing to wear" % t)
		assert_false(seen.has(kit), "%s is dressed like %s" % [t, seen.get(kit, "")])
		seen[kit] = t
		assert_true(kit in UnitNode.SPEARS or kit in UnitNode.SWORDS, "%s doesn't know how to strike" % t)
	assert_gt(UnitNode.CLOTH.mac.h - 0.5, 0.2, "Macedon is purple")
	assert_lt(UnitNode.CLOTH.car.h, 0.05, "Carthage is red")

## Rome's second line goes in from its card and still has its blow to strike
func test_step_through_from_the_card() -> void:
	var b := Battle.new()
	b.map = HexMap.parse(PackedStringArray([".......", ".......", ".......", ".......", "......."]))
	b.auto = true; b.mode = "drill"
	var put := func(t: String, side: String, c: int, r: int, o := {}) -> Unit:
		var h := b.map.at(c, r)
		return b.mk_unit(t, side, h.q, h.r, o)
	put.call("hero", "A", 0, 4, {"hero": true, "name": "Postumius"})
	var tired: Unit = put.call("hastati", "A", 2, 2)
	var fresh: Unit = put.call("principes", "A", 1, 2)
	var foe: Unit = put.call("libyan", "B", 3, 2)
	foe.hp = 200; foe.maxhp = 200
	b.cp = 3; b.cp_max = 3; b.phase = "player"
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	await v._select(fresh)
	var order := v._actions().filter(func(x: Array) -> bool: return str(x[0]).begins_with("Step through"))
	assert_eq(order.size(), 1, "the order is on the card")
	var front := b.hex_of(tired)
	await order[0][1].call()
	while v.busy: await get_tree().process_frame
	assert_eq(b.hex_of(fresh), front)
	assert_eq(v.sel, fresh, "they stay in hand")
	assert_true(v.moved and v.mode == "act" and not fresh.acted, "with a blow still to strike")
	assert_lt(v.nodes[fresh.id].position.distance_to(v.field.cell_pos(front)), 0.01)
	assert_lt(v.nodes[tired.id].position.distance_to(v.field.cell_pos(b.hex_of(tired))), 0.01)
	assert_eq(v._actions().filter(func(x: Array) -> bool: return str(x[0]).begins_with("Step through")).size(), 0, "once a turn")
	assert_eq(b.cp, 3)
