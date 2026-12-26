extends GutTest
## The commands and special orders as the player gives them: buttons, clicks on the field, number keys.

func _open(skills: Array) -> BattleView:
	var camp := Campaign.create()
	camp.data.hero.skills = skills
	camp.data.hero.lvl = 6
	for r in camp.data.roster:
		r.lvl = 6
		r.tr = {"missile": ["ready", "pin"], "skirm": ["away"], "heavy": ["wall"]}.get(DB.unit(r.t).cls, [])
	var sc := Chapters.make("beach")
	var b := sc.build(camp, 1.0, 77)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, camp)
	v.hud.auto = true
	v.spd = 400.0
	b.start()
	await v.play(b.take_events())
	b.mom = 6
	v._refresh()
	return v

func _press(v: BattleView, text: String) -> bool:
	# by its name, which isn't written on it when the row is full
	for c in v.hud.actions.get_children():
		if c is Button and not c.is_queued_for_deletion() and c.get_meta("name", "") == text and not c.disabled: c.pressed.emit(); return true
	return false

func _of(v: BattleView, cls: String) -> Unit:
	for u in v.b.side_units("A"): if u.cls == cls: return u
	return null

func _settle(v: BattleView) -> void:
	for i in 400:
		await get_tree().process_frame
		if not v.busy: return
	fail_test("the screen never came back")

func test_every_known_command_has_a_button() -> void:
	var v := await _open(["c1", "c2", "s1", "s6", "v1", "v7"])
	var n := v.hud.cmds.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()
	assert_eq(n, 4, "One More Order, Paean, Burn the Fields, Challenge")

func test_a_command_with_no_target_is_given_at_once() -> void:
	var v := await _open(["c1", "c2"])
	v.command("c2")
	await _settle(v)
	assert_eq(v.b.mom, 4)
	assert_eq(v.aim_k, "")

func test_aiming_and_letting_go_costs_nothing() -> void:
	var v := await _open(["s1", "s6"])
	v.command("s6")
	assert_eq(v.aim_k, "s6")
	assert_gt(v._aim_at.size(), 0)
	v.aim_stop()
	assert_eq([v.aim_k, v.b.mom], ["", 6])
	v.command("s6")
	await v._aim_tap(null, v._aim_at[0])
	assert_eq(v.b.mom, 4, "and picking a hex gives it")

func test_change_places_takes_two_clicks() -> void:
	var v := await _open(["c1", "c3", "c8"])
	v.command("c8")
	var one: Cell = v._aim_at[0]
	var u := v.b.unit_at(one)
	await v._aim_tap(u, one)
	assert_eq([v.aim_k, v.aim_first], ["c8", u])
	var two: Cell = v._aim_at[0]
	await v._aim_tap(v.b.unit_at(two), two)
	assert_eq(v.b.hex_of(u), two)
	assert_eq(T.invariants(v.b), [])
	await _settle(v)
	var p := v.field.cell_pos(two)
	assert_almost_eq(Vector2(v.nodes[u.id].position.x, v.nodes[u.id].position.z), Vector2(p.x, p.z), Vector2(0.5, 0.5))

func test_wall_ready_and_face_from_the_buttons() -> void:
	var v := await _open([])
	for x in [["heavy", "Shield wall", "wall"], ["missile", "Stand ready", "ready"]]:
		var u := _of(v, x[0])
		await v._select(u)
		assert_true(_press(v, x[1]), "%s is offered" % x[1])
		await _settle(v)
		assert_true(bool(u.get(x[2])), x[1])
		assert_true(u.acted)
	var h := _of(v, "skirm")
	await v._select(h)
	var cp := v.b.cp
	assert_true(_press(v, "Face"))
	var n: Cell = v.b.map.neighbors(v.b.hex_of(h))[2]
	await v._aim_tap(null, n)
	assert_eq(h.facing, HexMap.dir_to(v.b.hex_of(h), n))
	assert_eq([v.b.cp, h.acted], [cp, false])

func test_strike_and_away_from_the_forecast() -> void:
	var v := await _open([])
	var b := v.b
	var u := _of(v, "skirm")
	var foe: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	foe.maxhp = 500; foe.hp = 500
	var spot: Cell = null
	for c in b.map.cells:
		if spot == null and HexMap.dist(c, foe) == 2 and b.unit_at(c) == null and foe in b.targets_from(u, c) and b.step_cost(u, c) < 99: spot = c
	b.occ.erase(b.hex_of(u).i); u.q = spot.q; u.r = spot.r; b.occ[spot.i] = u
	b.cp = 6
	await v._select(u)
	v._plan_attack(u, foe)
	assert_true(v.hud.forecast.visible)
	await v._do_attack(u, foe, v.plan.dest)
	await _settle(v)
	assert_true(u.away and b.can_order(u))
	assert_eq(v.sel, u, "they are picked up again")
	assert_true(_press(v, "Hold") or _press(v, "Done"))
	await _settle(v)
	assert_true(u.acted and not u.away)

func test_the_number_keys_give_orders() -> void:
	var v := await _open([])
	var u := _of(v, "heavy")
	await v._select(u)
	assert_false(v.hud.press_action(8))
	assert_true(v.hud.press_action(0))
	await _settle(v)
	assert_true(u.acted)
