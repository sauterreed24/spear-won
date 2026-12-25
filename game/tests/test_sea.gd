extends GutTest
## Armies by sea in War mode: who can sail, what the voyage costs, the landing, storms, food, saves, and
## the computer's raids.

func _war(seed_value := 5) -> Battle:
	var b := War.create("mac", "car", "m", 1.0, seed_value)
	b.auto = true
	b.start()
	b.events.clear()
	(b.scenario as War).state.gold.A = 500
	return b

func _co(b: Battle) -> Unit:
	var w := b.scenario as War
	# where Macedon lands a free town can be two hexes off, and nobody loads a ship with its militia beside him
	for u in b.side_units("A"): if not u.hero and not Sea.port(w, u).is_empty() and not b.in_contact(u): return u
	return null

func _next(b: Battle) -> void: b.end_player_turn()

func test_a_company_sails_from_a_coastal_town_and_lands_a_turn_later() -> void:
	var b := _war()
	var w := b.scenario as War
	var u := _co(b)
	assert_not_null(u, "the army starts beside its camp, on the coast")
	var ways := Sea.landings(w, u)
	assert_gt(ways.size(), 10)
	for i: int in ways:
		var h: Cell = b.map.cells[i]
		assert_true(w.is_coast(h) and h.t != "town" and not b.unit_at(h) and HexMap.dist(h, w.cell(Sea.port(w, u))) > Sea.NEAR)
		for j in ways[i].path.size():
			assert_eq(b.map.cells[ways[i].path[j]].t, "sea")
			if j: assert_eq(HexMap.dist(b.map.cells[ways[i].path[j]], b.map.cells[ways[i].path[j - 1]]), 1)
	var to := -1
	for i: int in ways: if int(ways[i].turns) == 1 and float(ways[i].loss) == 0.0 and Sea.held_beach(w, b.map.cells[i], "A") == null: to = i
	assert_gt(to, -1)
	var n := b.side_units("A").size()
	var gold := w.gold("A")
	var pay := w.upkeep("A")
	assert_true(Sea.embark(w, u, to))
	assert_eq(w.gold("A"), gold - Sea.fare(u))
	assert_eq(b.side_units("A").size(), n - 1, "off the island")
	assert_almost_eq(w.upkeep("A"), pay, 0.01, "still on the payroll")
	assert_eq(w.check(), "")
	assert_eq(T.invariants(b), [])
	var hp := u.hp
	b.weather = "clear"
	_next(b)
	var back := b.unit_by_id(u.id)
	assert_not_null(back)
	if back:
		assert_eq(b.hex_of(back).i, to)
		assert_true(back.hp >= hp and Sea.fed(w, back))
	assert_eq(Sea.ships(w).size(), 0)
	assert_eq(T.invariants(b), [])

func test_enemy_towns_on_the_way_and_men_on_the_beach_cost_you() -> void:
	var b := _war()
	var w := b.scenario as War
	var u := _co(b)
	var ways := Sea.landings(w, u)
	var worst := 0.0
	for i: int in ways:
		worst = maxf(worst, ways[i].loss)
		assert_eq(float(ways[i].loss) > 0, ways[i].towns.size() > 0)
	assert_gt(worst, 0.0, "Lilybaeum puts out its boats")
	var cap := w.cap_town("B")
	var before := worst
	w.bld(cap).harbour = 2
	for x in Sea.landings(w, u).values(): worst = maxf(worst, x.loss)
	assert_gt(worst, before, "a harbour has more of them")
	# a watched beach
	var to := -1
	for i: int in ways:
		if int(ways[i].turns) == 1 and float(ways[i].loss) == 0.0 and w._spots(b.map.cells[i]).size() and not Sea.held_beach(w, b.map.cells[i], "A"): to = i; break
	assert_true(Sea.embark(w, u, to))
	var at: Cell = w._spots(b.map.cells[to])[0]
	b.mk_unit("libyan", "B", at.q, at.r, {"fac": "car"})
	var mor := u.mor
	Sea.turn(w, "A")
	var back := b.unit_by_id(u.id)
	assert_true(back.acted, "no orders this turn")
	assert_lt(back.mor, mor)

func test_storms_and_why_not() -> void:
	var b := _war()
	var w := b.scenario as War
	var u := _co(b)
	b.weather = "storm"
	assert_ne(Sea.why_not(w, u), "")
	b.weather = "clear"
	assert_eq(Sea.why_not(w, u), "")
	w.state.gold.A = 3
	assert_ne(Sea.why_not(w, u), "")
	w.state.gold.A = 300
	var ways := Sea.landings(w, u)
	assert_true(Sea.embark(w, u, ways.keys()[0]))
	b.weather = "storm"
	var left := int(w.state.ships[0].left)
	Sea.turn(w, "A")
	assert_eq(int(w.state.ships[0].left), left, "a turn lost")
	var guard := 0
	while Sea.ships(w).size() and guard < 6: Sea.turn(w, "A"); guard += 1
	assert_lt(b.unit_by_id(u.id).hp, u.hp, "and men with it")

func test_ships_are_saved() -> void:
	var b := _war()
	var w := b.scenario as War
	var u := _co(b)
	assert_true(Sea.embark(w, u, Sea.landings(w, u).keys()[0]))
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	var w2 := b2.scenario as War
	b2.auto = true
	assert_eq(Sea.ships(w2, "A").size(), 1)
	assert_eq(Sea.at(w2.state.ships[0]), Sea.at(w.state.ships[0]))
	for i in 4: if Sea.ships(w2, "A").size(): Sea.turn(w2, "A")
	assert_eq(b2.unit_by_id(u.id).t, u.t)
	assert_eq(T.invariants(b2), [])

func test_the_enemy_raids_an_open_town() -> void:
	var sailed := 0
	# (he sends ships only for a scheme that needs them, so it takes a few wars to see it)
	for s in 10:
		if sailed: break
		var b := _war(40 + s)
		var w := b.scenario as War
		for i in 14:
			if b.over: break
			_next(b)
			sailed += int(w.state.ai.get("sailed", 0))
			assert_eq(T.invariants(b), [])
	gut.p("companies the enemy put to sea: %d" % sailed)
	assert_gt(sailed, 0)

func test_every_town_can_be_reached_on_foot() -> void:
	for size in ["s", "m"]:
		for i in 12:
			var p: String = War.POWERS[i % 4]
			var b := War.create(p, War.POWERS[(i + 1 + i / 4) % 4], size, 1.0, 100 + i)
			var w := b.scenario as War
			var walk := b.walk_field(b.hero_of("A"), w.cap_cell("A"))
			for t in w.state.towns: assert_true(walk.has(w.cell(t).i), "%s, map %s %d" % [t.name, size, 100 + i])

## the orders on the card, the shore picked on the map, the ship on the water and the men ashore, as a player does it
func test_a_voyage_through_the_battle_screen() -> void:
	var b := _war()
	var w := b.scenario as War
	var v := BattleView.new()
	add_child(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	b.take_events()
	await v._select(b.hero_of("A"))
	var u := _co(b)
	await v._select(u)
	var act: Array = v._actions().filter(func(x: Array) -> bool: return str(x[0]).begins_with("Take ship"))
	assert_eq(act.size(), 1)
	assert_true(act[0][2])
	act[0][1].call()
	assert_eq(v.mode, "sail")
	var to := -1
	for i: int in v.ways: if int(v.ways[i].turns) == 1 and float(v.ways[i].loss) == 0.0 and Sea.held_beach(w, b.map.cells[i], "A") == null: to = i
	v._plan_voyage(u, b.map.cells[to])
	assert_true(v.hud.forecast.visible)
	v._end_voyage()
	assert_eq(v.mode, "move", "you can think better of it")
	assert_false(v.hud.forecast.visible)
	v._take_ship(u)
	v._plan_voyage(u, b.map.cells[to])
	for x: Button in v.hud.fc_box.find_children("*", "Button", true, false):
		if x.text == "Set sail" and not x.is_queued_for_deletion(): x.pressed.emit(); break
	while v.busy: await get_tree().process_frame
	assert_eq(Sea.ships(w, "A").size(), 1)
	assert_false(v.nodes.has(u.id), "off the field")
	assert_ne(v.sea.ship_pos(u.id), Vector3.INF, "and on the water")
	b.weather = "clear"
	v._end_turn()
	await get_tree().process_frame
	while v.busy: await get_tree().process_frame
	assert_true(v.nodes.has(u.id), "ashore")
	assert_eq(v.sea.ship_pos(u.id), Vector3.INF)
	if b.unit_by_id(u.id): assert_lt(v.nodes[u.id].position.distance_to(v.field.cell_pos(b.hex_of(b.unit_by_id(u.id)))), 0.1)
	v.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

# ------------------------------------------------------------------ the second wind, and what it costs to look

const WIND := [["libyan", 2], ["libyan", 2], ["punicCav", 2]]

func _wind(b: Battle) -> War:
	var w := b.scenario as War
	Sea.reinforce(w, "B", WIND, w.cap_cell("B").i)
	return w

func test_a_second_wind_is_seen_a_turn_ahead() -> void:
	# called in your turn it comes with his next but one, called in his it comes with his next
	for his: bool in [false, true]:
		var b := _war()
		if his: b.phase = "enemy"
		var w := _wind(b)
		var e := b.take_events()
		assert_eq(e.filter(func(x: Dictionary) -> bool: return x.e == "sails" and x.what == "wind" and x.i == w.cap_cell("B").i).size(), 1)
		assert_eq(e.filter(func(x: Dictionary) -> bool: return x.e == "spawn").size(), 0, "nobody is on the island yet")
		var on: Array = Sea.ships(w, "B")
		assert_eq(on.size(), 3)
		var path: Array = on[0].path
		var edge: Cell = b.map.cells[path[0]]
		assert_true(edge.col in [0, b.map.cols - 1] or edge.row in [0, b.map.rows - 1], "from over the horizon")
		assert_eq(HexMap.dist(b.map.cells[path.back()], w.cap_cell("B")), 1)
		for i: int in path: assert_eq(b.map.cells[i].t, "sea")
		var w2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).scenario as War
		assert_eq(Sea.ships(w2, "B").size(), 3)
		var n := b.side_units("B").size()
		b.weather = "storm"
		if not his:
			Sea.turn(w, "B")
			assert_eq(b.side_units("B").size(), n, "you have a whole turn to get to the port")
		Sea.turn(w, "B")
		assert_eq(b.side_units("B").size(), n + 3, "whatever the weather")
		assert_eq(Sea.ships(w, "B"), [])
		for u in b.side_units("B").slice(-3): assert_lte(HexMap.dist(u, w.cap_cell("B")), 2)
		assert_eq(T.invariants(b), [])

func test_shutting_the_ports_turns_them_back() -> void:
	var b := _war()
	b.phase = "enemy"
	var w := _wind(b)
	var room := func(t: Dictionary) -> bool: return b.map.neighbors(w.cell(t)).any(func(h: Cell) -> bool: return h.cost() < 99 and b.unit_at(h) == null)
	for t in w.state.towns: if t.side == "N" and w.is_coast(w.cell(t)) and room.call(t): t.side = "B"; break
	var other: Dictionary = w.towns_of("B").filter(func(t: Dictionary) -> bool: return not t.cap)[0]
	var o := b.unit_at(w.cell(other))
	if o: b.remove_unit(o)
	Gifts.refresh(w)
	var spot: Cell = b.map.neighbors(w.cap_cell("B")).filter(func(h: Cell) -> bool: return h.cost() < 99)[0]
	if b.unit_at(spot): b.remove_unit(b.unit_at(spot))
	b.mk_unit("hoplite", "A", spot.q, spot.r)
	var n := b.side_units("B").size()
	assert_eq(Sea._open_port(w, "B", w.cap_cell("B")), other, "his next port")
	var spot2: Cell = b.map.neighbors(w.cell(other)).filter(func(h: Cell) -> bool: return h.cost() < 99 and b.unit_at(h) == null)[0]
	b.mk_unit("hoplite", "A", spot2.q, spot2.r)
	Sea.turn(w, "B")
	assert_eq(b.side_units("B").size(), n, "lost")
	assert_eq(Sea.ships(w, "B"), [])
	assert_eq(T.invariants(b), [])

## each port's water is worked out once, and worked out again when a town changes
func test_the_water_is_worked_out_once() -> void:
	var b := _war()
	var w := b.scenario as War
	var u := _co(b)
	var first := Sea.landings(w, u)
	assert_eq(w.memo.water.size(), 1)
	assert_eq(Sea.landings(w, u), first)
	assert_eq(w.memo.water.size(), 1)
	Gifts.refresh(w)
	assert_false(w.memo.has("water"))
	assert_eq(Sea.landings(w, u), first)
	assert_eq(Sea.landings(w, u, [b.map.cells[first.keys()[0]]]).keys(), [first.keys()[0]])

func test_he_holds_the_ports() -> void:
	var b := _war()
	var w := b.scenario as War
	var u := _co(b)
	var t: Dictionary = w.cap_town("B")
	w.state.scheme.prize = {"kind": "coast", "targets": [t.i]}
	assert_ne(Sea.why_not(w, u), "")
	assert_eq(Sea.why_not(w, b.side_units("B")[0]).contains("ports"), false, "his own sail")
	t.side = "A"      # one of them back
	assert_eq(Sea.why_not(w, u), "")
	t.side = "B"
	w.state.scheme.prize = {}
	assert_eq(Sea.why_not(w, _co(b)), "")
