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
