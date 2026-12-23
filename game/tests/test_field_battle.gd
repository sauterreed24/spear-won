extends GutTest
## Single battles: any field, either end, any two powers

func _cfg(i: int, s: int) -> Dictionary:
	var P: Array = War.POWERS
	var c := {"field": FieldBattle.FIELDS.keys()[i % 5], "end": (i / 5) % 2, "pfac": P[i % 4], "foe": P[(i + 1 + (i / 4) % 3) % 4], "purse": FieldBattle.PURSES[i % 3][0],
		"tod": "day", "wx": ["clear", "mist", "storm"][i % 3], "diff": [0.8, 1.0, 1.25][i % 3], "seed": s}
	c.army = FieldBattle.buy(c.pfac, c.purse, s + 1)
	return c

func test_armies_fit_the_purse_and_the_power() -> void:
	for i in 40:
		var c := _cfg(i, i * 7 + 1)
		assert_lte(FieldBattle.total(c.army), int(c.purse))
		assert_between(c.army.size(), 3, FieldBattle.MAX)
		for a: Array in c.army: assert_has(FieldBattle.kinds(c.pfac), a[0])
		assert_eq(FieldBattle.foe_army(c), FieldBattle.foe_army(c), "the scouts count the army you meet")

func test_every_field_from_both_ends_plays_to_the_finish() -> void:
	var won := 0
	for i in 10:
		var c := _cfg(i, 500 + i)
		var b := FieldBattle.create(c)
		assert_eq(b.side_units("A").size(), c.army.size() + 1, "%s %d: everyone you paid for is there" % [c.field, c.end])
		assert_eq(T.invariants(b), [], "%s %d sound" % [c.field, c.end])
		var hero := b.hero_of("A")
		assert_gt(HexMap.dist(b.hex_of(hero), b.hex_of(b.scenario.boss)), 5)
		var r := Bot.new(b).play(30)
		assert_false(r.stall, "%s end %d %s v %s stalled" % [c.field, c.end, c.pfac, c.foe])
		if r.win: won += 1
	assert_between(won, 3, 10, "winnable")

## R20 made these far too hard and nothing noticed. A few battles are enough to catch that: tools/field_probe.gd does the tuning
func test_they_can_be_won() -> void:
	for row: Array in [[0.8, 10, 8], [1.0, 12, 6]]:
		var won := 0
		for i in row[1]:
			var c := _cfg(i, 40 + i)
			c.diff = row[0]; c.wx = "clear"; c.purse = 700
			c.army = FieldBattle.buy(c.pfac, 700, 41 + i)
			seed(i)
			if Bot.new(FieldBattle.create(c)).play(30).win: won += 1
		gut.p("at %s the bot won %d of %d" % [row[0], won, row[1]])
		assert_gte(won, row[2], "at %s" % row[0])

func test_the_whole_enemy_army_comes() -> void:
	var c := _cfg(2, 77)
	var b := FieldBattle.create(c)
	var all := FieldBattle.foe_army(c).size()
	var here := b.units.filter(func(u: Unit) -> bool: return u.side == "B").size() - 1
	assert_lt(here, all, "a second line hangs back")
	b.auto = true
	b.start()
	b.scenario.on_turn(3, "A")
	assert_eq(b.units.filter(func(u: Unit) -> bool: return u.side == "B").size() - 1, all, "the ones he has hidden among them")

func test_a_single_battle_survives_a_save() -> void:
	var c := _cfg(6, 31)
	var b := FieldBattle.create(c)
	b.auto = true
	b.start()
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(d.mode, "field")
	assert_eq(d.scenario.objective(), b.scenario.objective())
	var again := FieldBattle.tidy(d.scenario.state.cfg)
	assert_eq(FieldBattle.foe_army(again), FieldBattle.foe_army(c), "fighting it again meets the same army")
	assert_false(Bot.new(d).play(30).stall)

func _watch(fps: float, secs: float, vp: Viewport) -> void:
	for i in int(fps * secs): Quality.watch(1.0 / fps, vp)

func test_a_slow_machine_is_turned_down_and_a_fast_one_is_not() -> void:
	var vp := SubViewport.new()
	add_child_autofree(vp)
	var was := Quality.get_level()
	var last := Quality.STEPS.size() - 1
	var fresh := func(at: int):
		Quality.step = at; Quality._lightest_ok = 0; Quality._stuck = false; Quality.rest()
	fresh.call(0)
	_watch(60, 30, vp)
	assert_eq(Quality.step, 0, "60 frames a second is left alone")
	fresh.call(0)
	_watch(30, 2.5, vp)
	assert_eq(Quality.step, 0, "nothing in the first seconds, while things load")
	_watch(30, 3, vp)
	assert_eq(Quality.step, 1, "first the edges are smoothed the cheap way, at full size")
	assert_almost_eq(vp.scaling_3d_scale, 1.0, 0.01)
	_watch(60, 60, vp)
	assert_eq(Quality.step, 1, "that was enough, and it doesn't go back to what was too slow")
	fresh.call(1)
	_watch(60, 60, vp)
	assert_eq(Quality.step, 1, "nothing is made finer in the middle of a fight")
	Quality.rest(vp)
	assert_eq(Quality.step, 0, "time to spare buys the finer picture for the next one")
	fresh.call(0)
	for i in 60 * 30:
		if Quality.step == 0: Quality.watch(0.05 if i % 5 == 0 else 1.0 / 60.0, vp)
	assert_eq(Quality.step, 1, "a stutter every few pictures is turned down too")
	fresh.call(1)
	_watch(5, 6, vp)
	assert_eq(Quality.step, last, "a crawl goes straight to the lightest step")
	fresh.call(1)
	_watch(30, 60, vp)
	assert_eq(Quality.step, 1, "where a lighter picture buys nothing, the good one comes back")
	for i in 60 * 20: Quality.watch(0.4 if i % 100 == 0 else 1.0 / 60.0, vp)
	assert_eq(Quality.step, 1, "one long frame now and then is not a slow machine")
	Quality.level = was
	fresh.call(0)

func test_it_knows_when_no_graphics_chip_is_drawing() -> void:
	assert_true(Quality.no_chip("ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (Subzero) (0x0000C0DE)), SwiftShader driver)"))
	assert_true(Quality.no_chip("ANGLE (Microsoft, Microsoft Basic Render Driver (0x0000008C) Direct3D11 vs_5_0 ps_5_0, D3D11)"))
	assert_false(Quality.no_chip("ANGLE (Intel, Intel(R) Arc(TM) Graphics (0x00007D55) Direct3D11 vs_5_0 ps_5_0, D3D11)"))

func _press(root: Node, text: String) -> bool:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and not b.disabled and not b.is_queued_for_deletion(): b.pressed.emit(); return true
	return false

## the setup screen's own buttons, with the field behind it, then the battle played through the real view
func test_set_up_and_fight_through_the_screen() -> void:
	var fs := FieldSetup.new(_cfg(0, 9))
	fs.cfg.purse = 700
	fs.cfg.army = FieldBattle.buy(fs.cfg.pfac, 700, 10)
	add_child_autofree(fs)
	var v := BattleView.new()
	add_child(v)
	v.setup(FieldBattle.create(fs.cfg), Campaign.create(), true)
	fs.armies.connect(func(c: Dictionary): v.swap_armies(FieldBattle.create(c)))
	assert_true(_press(fs, "Carthage"), "changing sides")
	await get_tree().process_frame
	assert_true(_press(fs, "Your army"))
	await get_tree().process_frame
	assert_true(_press(fs, "Clear"))
	await get_tree().process_frame
	assert_eq(fs.cfg.army.size(), 0)
	assert_false(_press(fs, "To battle"), "nobody marches alone")
	assert_true(_press(fs, War.dr(FieldBattle.cost(FieldBattle.kinds(fs.cfg.pfac)[0])) + " dr"), "hiring")
	await get_tree().process_frame
	assert_eq(fs.cfg.army.size(), 1)
	assert_true(_press(fs, "Veteran +"))
	await get_tree().process_frame
	assert_true(fs.cfg.army[0][1])
	assert_true(_press(fs, "Pick for me"))
	await get_tree().process_frame
	assert_eq(v.nodes.size(), v.b.side_units("A").size() + v.b.side_units("B").size(), "the field shows the army you have now")
	var got := []
	fs.begin.connect(func(c: Dictionary): got.append(c))
	assert_true(_press(fs, "To battle"))
	assert_eq(got.size(), 1)
	v.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var b := FieldBattle.create(got[0])
	b.auto = true
	v = BattleView.new()
	add_child(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	await v.begin(b.scenario.intro_lines())
	var bot := Bot.new(b)
	for i in 30:
		bot.turn()
		await v.play(b.take_events())
		if b.over: break
		v._end_turn()
		await get_tree().process_frame
		while v._computer or v.busy: await get_tree().process_frame
		if b.over: break
	assert_true(b.over, "it ends")
	assert_true(Deeds.field(b, false).is_empty())
	v.queue_free()
	await get_tree().process_frame
