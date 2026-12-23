extends GutTest
## The orders as the player sees them: the roll of companies, the marks on the hexes, the march itself.

func _view() -> BattleView:
	FieldPrompts.enabled = false
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 11)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 40.0
	b.start()
	await v.play(b.take_events())
	v._refresh()
	return v

func _tiles(v: BattleView) -> Array:
	return v.hud.roll.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())

func test_the_roll_has_every_company_and_picks_one() -> void:
	var v: BattleView = await _view()
	var own := v.b.side_units("A")
	assert_eq(_tiles(v).size(), own.size(), "one tile for each company")
	await v._from_roll(own[2].id)
	assert_eq(v.sel, own[2], "a click on a tile picks that company")
	assert_false(v.rg.is_empty(), "and shows where it can go")

func test_right_click_takes_back_the_march_then_the_company() -> void:
	var v: BattleView = await _view()
	var u: Unit = v.b.side_units("A")[1]
	await v._select(u)
	var home := v.b.hex_of(u)
	var to: Cell = null
	for k in v.rg: if v.rg[k].h != home and v.b.unit_at(v.rg[k].h) == null: to = v.rg[k].h
	await v._commit_move(u, to)
	assert_eq(v.b.hex_of(u), to)
	var stands: Vector3 = v.nodes[u.id].position
	assert_almost_eq(stands.distance_to(v.field.cell_pos(to)), 0.0, 0.01, "the company ends on its hex")
	if v.undo_ok:
		v._back_out()
		await wait_seconds(1.0)
		assert_eq(v.b.hex_of(u), home, "back where it started")
	v._back_out()
	await wait_seconds(0.3)
	assert_null(v.sel)

func test_men_reach_their_places_after_a_march() -> void:
	var v: BattleView = await _view()
	var u: Unit = v.b.side_units("A")[1]
	await v._select(u)
	var to: Cell = null
	for k in v.rg: if v.rg[k].h != v.b.hex_of(u) and v.b.unit_at(v.rg[k].h) == null: to = v.rg[k].h
	await v._commit_move(u, to)
	await wait_seconds(2.0)
	var n: UnitNode = v.nodes[u.id]
	assert_false(n.marching)
	for m in n.men: if m.alive: assert_lt(n.man_pos(m).distance_to(n.body.global_transform * (m.off as Vector3)), 0.3)

func test_red_beads_match_what_the_enemy_can_reach() -> void:
	var v: BattleView = await _view()
	await v._select(v.b.side_units("A")[1])
	var all := v.b.danger_hexes()
	for k in v.rg:
		var i: int = v.rg[k].h.i
		assert_eq(v._hot.has(i), all.has(i), "hex %d" % i)


## P2: letting go of a company that has marched, by Escape, by a right click or by picking another, never ends its turn
func _march(v: BattleView, u: Unit) -> Cell:
	await v._select(u)
	var home := v.b.hex_of(u)
	var to: Cell = null
	for k in v.rg:
		var c: Cell = v.rg[k].h
		if c != home and v.b.unit_at(c) == null and (to == null or HexMap.dist(c, home) < HexMap.dist(to, home)): to = c
	await v._commit_move(u, to)
	assert_true(v.moved and v.sel == u, "%s has marched" % u.name)
	return to

func _escape(v: BattleView) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	v._unhandled_key_input(e)
	await wait_seconds(0.6)

func test_escape_after_a_march_never_ends_a_companys_turn() -> void:
	var v: BattleView = await _view()
	var b := v.b
	for u: Unit in [b.hero_of("A"), King.unit(b) if King.unit(b) else b.side_units("A")[2]]:
		var home := b.hex_of(u)
		var to := await _march(v, u)
		var cp := b.cp
		v.undo_ok = true
		await _escape(v)
		assert_eq(b.hex_of(u), home, "the first takes back the march")
		assert_eq(v.sel, u, "and keeps %s chosen" % u.name)
		assert_false(u.acted)
		assert_false(v.moved)
		await v._commit_move(u, to)
		assert_eq(b.cp, cp, "it is paid for once")
		v.undo_ok = false
		await _escape(v)
		assert_null(v.sel, "a march that can't be taken back is let be")
		assert_eq(b.hex_of(u), to)
		assert_true(b.can_order(u), "%s can still strike" % u.name)
		assert_string_contains(v.hud.hint_l.text, "can still strike")
		await v._select(u)
		assert_true(v.moved and v.mode == "act", "picked up where they were left")
		assert_false(v.undo_ok)
		var a := v._actions().filter(func(x: Array) -> bool: return x[0] == "Done")
		assert_eq(a.size(), 1)
		await a[0][1].call()
		await wait_seconds(0.2)
		assert_false(b.can_order(u), "Done is what ends it")

func test_picking_another_leaves_the_first_waiting_with_its_march_to_take_back() -> void:
	var v: BattleView = await _view()
	var b := v.b
	var own := b.side_units("A")
	var u: Unit = b.hero_of("A")
	var home := b.hex_of(u)
	var to := await _march(v, u)
	var could := v.undo_ok
	var o: Unit = own.filter(func(x: Unit) -> bool: return x != u and b.can_order(x))[0]
	await v._select(o)
	assert_eq(v.sel, o)
	assert_true(b.can_order(u), "the first still has its blow")
	await v._select(u)
	assert_true(v.moved)
	assert_eq(v.undo_ok, could, "nothing has changed, so the march can still be taken back")
	assert_eq(v.origin, home)
	await v._select(o)
	var there: Cell = null
	for k in v.rg: if v.rg[k].h != b.hex_of(o) and b.unit_at(v.rg[k].h) == null and v.rg[k].h != home: there = v.rg[k].h
	await v._commit_move(o, there)
	await v._select(u)
	assert_false(v.undo_ok, "another company has moved since, so it can't")
	assert_eq(b.hex_of(u), to)
	assert_true(b.can_order(o), "and that one is waiting now")

func test_escape_puts_a_weighed_blow_aside_first() -> void:
	var v: BattleView = await _view()
	var u: Unit = v.b.side_units("A")[1]
	await _march(v, u)
	v.plan = {"dest": v.b.hex_of(u)}
	v.mode = "target"
	await _escape(v)
	assert_true(v.plan.is_empty())
	assert_eq(v.mode, "act")
	assert_eq(v.sel, u, "the company is still chosen, where it marched to")
	assert_true(v.moved)

func test_picking_a_company_in_plain_sight_leaves_the_view_alone() -> void:
	var v: BattleView = await _view()
	v.rig.look_at_point(v._centre("A"), 40.0)
	v.rig.snap()
	await wait_seconds(0.1)
	for u in v.b.side_units("A"):
		var p: Vector3 = v.nodes[u.id].position
		var seen := v._in_view(p)
		var at := v.rig._goal_target
		await v._from_roll(u.id)
		if seen: assert_eq(v.rig._goal_target, at, "%s can be seen from here" % u.name)
