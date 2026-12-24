extends GutTest
## The boat, the silent drill, the wagon and the lanes as the player gives and sees them: where each order is found, what
## it says before it's given, what stands on the field afterwards, and a battle loaded half way through one.

## off the stack of the show before the view is taken down
func after_each() -> void: await wait_process_frames(1)

func _view(key: String, ch: int) -> BattleView:
	seed(7)
	var c := Campaign.create()
	c.data.ch = ch
	var b := Chapters.make(key).build(c, 1.0, 303)
	FieldPrompts.enabled = false
	b.take_events()
	var v := _screen(b, c)
	b.start()
	await v.play(b.take_events())
	v._refresh()
	return v

func _screen(b: Battle, c: Campaign) -> BattleView:
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 400.0
	return v

func _order(v: BattleView, start: String) -> Array:
	for a: Array in v._actions(): if str(a[0]).begins_with(start): return a
	return []

func _idle(v: BattleView) -> void:
	await wait_until(func() -> bool: return not v.busy, 8)

func _foot(b: Battle) -> Unit: return b.side_units("A").filter(func(o: Unit) -> bool: return o.t == "hypaspist")[0]

# ------------------------------------------------------------------ the boat

func test_the_boat_has_its_orders_when_nobody_is_chosen() -> void:
	var v: BattleView = await _view("beach", 0)
	var b := v.b
	assert_not_null(v.pieces.boat)
	assert_eq(v._actions().size(), 3, "two ways to row, and land")
	var u := _foot(b)
	await v._select(u)
	assert_eq(_order(v, "Land"), [], "a chosen company shows its own orders")
	v._deselect()
	var land := _order(v, "Land")
	assert_true(land[2])
	# rowing: the one the words name is the one who goes
	var f := Feint.forecast(b, 1)
	assert_string_contains(PieceA.row_words(b, 1), b.unit_by_id(f.id).name)
	v.pieces._show_row(1)
	assert_eq(v.pieces._asked.size(), 2, "where it goes, and where he goes")
	for a: Array in v._actions(): if str(a[0]).begins_with("Row"): (a[1] as Callable).call(); break
	await _idle(v)
	assert_eq(int(Feint.of(b).rows), 1)
	assert_almost_eq(v.pieces.boat.position.x, BoatNode.column(int(Feint.of(b).col)), 0.6)
	assert_eq(v.pieces._asked.size(), 0, "rubbed out once it's done")
	assert_eq(v.pieces._signs.size(), 1, "the guard's road stays on the ground")
	assert_eq(v._actions(), [], "once a turn")
	assert_string_contains(v.pieces.boat_words(), "had its turn")
	assert_string_contains(PieceA.land_words(b), "had its turn")

func test_the_boat_takes_a_click_but_never_one_meant_for_the_field() -> void:
	var v: BattleView = await _view("beach", 0)
	var u := _foot(v.b)
	v.rig.look_at_point(v.pieces.boat.position, 30.0)
	v.rig.snap()
	var spot := v.rig.cam.unproject_position(v.pieces.boat.global_position + Vector3(0, 1, 0))
	assert_true(v.pieces.at_boat(spot))
	await v._select(u)
	await v._on_tap(spot)
	assert_null(v.sel, "its orders come up")
	assert_eq(v._actions().size(), 3)
	# the same click, when it lands on a hex the chosen company can march to
	await v._select(u)
	var h := v._pick_cell(spot)
	if h == null: return
	v.rg[h.i] = v.rg.values()[0]
	v.touch = true
	await v._on_tap(spot)
	assert_eq(v.sel, u, "that's a march")

func test_the_boat_takes_the_pointer_only_where_it_is_drawn() -> void:
	var v: BattleView = await _view("beach", 0)
	var vs := v.get_viewport().get_visible_rect().size
	var at: Vector3 = v.pieces.boat.position
	for far: float in [12.0, 30.0, 60.0]:
		v.rig.look_at_point(at, far)
		v.rig.snap()
		var spot := v.rig.cam.unproject_position(v.pieces.boat.global_position + Vector3(0, 1, 0))
		assert_true(v.pieces.at_boat(spot), "from %d away it can be clicked" % far)
		# the hull with a little water round it, and nothing more
		var wide := v.rig.cam.unproject_position(v.pieces.boat.global_position + v.rig.cam.global_basis.x * (BoatNode.HALF + 3.0)) - spot
		assert_false(v.pieces.at_boat(spot + wide), "but not from beside it")
		assert_false(v.pieces.at_boat(spot - wide))
	# close in on the men ashore, with the boat behind the camera or out past the edge
	for u in v.b.side_units("A"):
		for far: float in [14.0, 22.0]:
			v.rig.look_at_point(v.nodes[u.id].position, far)
			v.rig.snap()
			if v.pieces._hull_on_screen().size(): continue
			for x in 9: for y in 7: assert_false(v.pieces.at_boat(Vector2(vs.x * x / 8.0, vs.y * y / 6.0)), "%s at %d" % [u.name, far])

func test_the_boat_lies_clear_of_the_ships_and_stays_on_the_sand() -> void:
	var v: BattleView = await _view("beach", 0)
	var b := v.b
	for col in [0, 5, 10, 15, 19]:
		v.pieces.boat.lie(col)
		var x: float = v.pieces.boat.gap(BoatNode.column(col))
		for n in v.fleet.ships:
			var d := Vector2(n.position.x - v.pieces.boat.position.x, n.position.z - v.pieces.boat.position.z).length()
			assert_gt(d, 8.0, "column %d is clear of a hull" % col)
			if n.position.z < 60.0: assert_gt(absf(n.position.x - x), 4.6, "and so is the way in")
	v.pieces.boat.lie(10)
	(_order(v, "Land")[1] as Callable).call()
	await _idle(v)
	var id := int(Feint.of(b).landed)
	assert_true(v.nodes.has(id))
	assert_eq(v.pieces.boat.crew.size(), 0, "nobody left aboard")
	assert_lt(v.pieces.boat.position.z, BoatNode.wait_z() - 10.0)
	assert_eq(v._actions(), [], "and no more orders for it")
	# the same battle, loaded
	var at := v.pieces.boat.position
	var kept := JSON.stringify(b.to_dict())
	var c := v.camp
	v.queue_free()
	await wait_process_frames(2)
	var w := _screen(Battle.from_dict(JSON.parse_string(kept)), c)
	w._refresh()
	assert_lt(w.pieces.boat.position.distance_to(at), 0.5, "where it ran ashore")
	assert_eq(w.pieces.boat.crew.size(), 0)

# ------------------------------------------------------------------ the drill

func test_the_shout_is_on_the_card_and_says_who_hears_it() -> void:
	var v: BattleView = await _view("eryxA", 1)
	var b := v.b
	var u := _foot(b)
	await v._select(u)
	assert_false(_order(v, "Shout")[2], "not before they've stood a turn")
	assert_string_contains(PieceA.drill_words(b, u), "stand a whole turn")
	var o: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return SilentDrill.rider(x) and x.boss == "")[0]
	for c in b.map.within(b.hex_of(u), 2): if not b.unit_at(c) and b.step_cost(o, c) < 99 and HexMap.dist(c, u) == 2: b.place_unit(o, c); break
	SilentDrill.of(b).quiet = [u.id]
	o.mor = 70
	assert_string_contains(PieceA.drill_words(b, u), "from 70 morale to 50")
	v._refresh()
	v.pieces._show_drill(u)
	assert_gt(v.pieces._asked.size(), 0, "and where they'd go")
	(_order(v, "Shout")[1] as Callable).call()
	await _idle(v)
	assert_almost_eq(o.mor, 50.0, 0.5)
	assert_lt(v.nodes[o.id].position.distance_to(v.field.cell_pos(b.hex_of(o))), 1.0)
	u.acted = false
	await v._select(u)
	assert_eq(_order(v, "Shout"), [], "once a battle")

func test_a_shield_wall_is_not_offered_twice() -> void:
	var v: BattleView = await _view("eryxB", 1)
	var b := v.b
	var u := _foot(b)
	b.turn = 2
	Wagons.bring(b)
	b.place_unit(u, Wagons.lane(b)[2])
	await v.play(b.take_events())
	v._refresh()
	assert_not_null(v.pieces.wagon)
	assert_eq(v.pieces.wagon.hands.size(), 2)
	assert_eq(v.pieces._signs.size(), 2, "its road is on the ground and its name is over it")
	assert_string_contains(v.pieces.words(Wagons.lane(b)[1]), u.name)
	assert_eq(v.pieces.words(b.map.at(0, 11)), "")
	b.cp = 6
	await v._select(u)
	assert_true(_order(v, "Lock shields")[2])
	assert_eq(_order(v, "Shield wall"), [])
	(_order(v, "Lock shields")[1] as Callable).call()
	await _idle(v)
	assert_true(u.wall)
	assert_string_contains(v.pieces.words(Wagons.lane(b)[1]), "goes over")
	Wagons.roll(b)
	await v.play(b.take_events())
	assert_null(v.pieces.wagon, "gone, and nothing left lying about")
	assert_almost_eq(v.nodes[u.id].hp, u.hp, 0.1)

# ------------------------------------------------------------------ the lanes

func test_the_ranks_part_and_close() -> void:
	var v: BattleView = await _view("halycus", 2)
	var b := v.b
	var u := _foot(b)
	var c: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o.cls == "chariot" and o.boss == "")[0]
	for h in b.map.within(b.hex_of(u), 3): if not b.unit_at(h) and b.step_cost(c, h) < 99 and HexMap.dist(h, u) == 3: b.place_unit(c, h); break
	b.cp = 6
	b.intent = {}
	b.compute_intent()
	await v._select(u)
	assert_string_contains(PieceA.lanes_words(b, u), "25% harder")
	for x: Dictionary in Lanes.forecast(b, u): assert_string_contains(PieceA.lanes_words(b, u), b.unit_by_id(x.id).name)
	(_order(v, "Open lanes")[1] as Callable).call()
	await _idle(v)
	var n: UnitNode = v.nodes[u.id]
	var clear := func() -> bool: return n.men.all(func(m: Dictionary) -> bool: return not m.alive or absf(m.off.x) > 1.2)
	assert_true(clear.call(), "nobody stands in the lane")
	await v._select(u)
	assert_eq(_order(v, "Open lanes"), [])
	Lanes.close(b)
	v._refresh()
	assert_false(clear.call(), "and they close up")

func test_scenes_take_what_belongs_to_them_and_no_more() -> void:
	var v: BattleView = await _view("halycus", 2)
	var p := v.pieces
	var evs := [{"e": "move", "id": 5, "path": []}, {"e": "face", "id": 5, "facing": 1}, {"e": "lanes", "what": "through", "id": 2, "a": 5, "to": 40},
		{"e": "move", "id": 5, "path": []}, {"e": "chron", "txt": ""}, {"e": "move", "id": 6, "path": []}]
	assert_eq(p.span(evs, 0), 4, "the run up to it, the lanes and the way through")
	assert_eq(p.span(evs, 5), 0)
	evs = [{"e": "wagon", "what": "rolls"}, {"e": "chron"}, {"e": "hurt", "id": 1, "why": "wagon"}, {"e": "hurt", "id": 1, "why": "fire"}]
	assert_eq(p.span(evs, 0), 3, "a fire that burns on is another matter")
	assert_eq(p.span([{"e": "drill"}, {"e": "ground"}, {"e": "rout"}, {"e": "spawn"}], 0), 3)

func test_a_finger_is_told_first() -> void:
	var v: BattleView = await _view("beach", 0)
	v.touch = true
	(_order(v, "Land")[1] as Callable).call()
	assert_true(v.hud.forecast.visible, "what it would do, and a button to do it")
	assert_eq(int(Feint.of(v.b).landed), 0)
