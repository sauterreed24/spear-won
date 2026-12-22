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
