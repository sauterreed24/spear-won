extends GutTest
## The four set pieces as the player meets them: where each order is, what it says before he gives it, what stands on the
## field after it, and the film of each from end to end.

func _view(key: String, ch: int, start := true, before := Callable()) -> BattleView:
	seed(7)
	var c := Campaign.create()
	c.data.ch = ch
	var b := Chapters.make(key).build(c, 1.0, 7)
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 400.0
	if before.is_valid(): before.call(b); for e: Dictionary in b.take_events(): v._lift(int(e.id))
	if start:
		v.hud.auto = true
		b.auto = true
		b.start()
		await v.play(b.take_events())
		v.hud.auto = false
		b.auto = false
		v.busy = false
		v._refresh()
	return v

## a test can end inside a call the view is making, and it can't be let go of there
func after_each() -> void: await get_tree().process_frame

func _named(list: Array, label: String) -> Array:
	for a: Array in list: if a[0] == label: return a
	return []

func _no_film(v: BattleView) -> bool: return not v.get_children().any(func(n: Node) -> bool: return n is PieceFilm and not n.is_queued_for_deletion())

func test_a_company_goes_up_the_wall_and_can_be_called_back() -> void:
	var v: BattleView = await _view("lily", 3, false)
	v.drawing = true
	v.busy = false
	var u: Unit = Climbers.who(v.b)[0]
	var a := _named(v.feats.draw_actions(u), "Up the wall")
	assert_eq(a[3], Climbers.words(u))
	assert_string_contains(v.feats.draw_words(), "One company of foot")
	await v.feats.send(u)
	assert_eq(Climbers.company(v.b), u)
	assert_false(v.nodes.has(u.id))
	assert_not_null(v.feats._ropes)
	assert_true(v.feats._ropes.visible)
	assert_true(v.feats.ropes.size() >= 2)
	for t: Array in v.feats.pieces("tower_"): for r in v.feats.ropes: assert_gt(Vector2(t[1].origin.x - r.foot.x, t[1].origin.z - r.foot.z).length(), 3.0, "not up the inside of a tower")
	for r in v.feats.ropes: assert_almost_eq((r.top as Vector3).y - v.field.height_at(r.foot.x, r.foot.z), 6.98, 0.6)
	assert_eq(_named(v.feats.draw_actions(null), "Call %s back" % u.name).size(), 5)
	await v.feats.call_back()
	assert_null(Climbers.company(v.b))
	assert_true(v.nodes.has(u.id))
	assert_false(v.feats._ropes.visible)

func test_inside_the_town_they_have_two_orders() -> void:
	var v: BattleView = await _view("lily", 3, true, func(x: Battle) -> void: Climbers.send(x, Climbers.who(x)[0]))
	var b := v.b
	var u := Climbers.company(b)
	assert_eq(_named(v.feats.actions(u), "Show the flags").size(), 0, "not from the ropes")
	b.turn = 4
	Climbers._arrive(b, 4)
	await v.play(b.take_events())
	u.acted = false
	var flags := _named(v.feats.actions(u), "Show the flags")
	var gate := _named(v.feats.actions(u), "Open the gate")
	assert_true(flags[2])
	assert_false(gate[2])
	assert_eq(gate[3], Climbers.open_why(b) + ".")
	assert_string_contains(v.feats.over(u), "Nobody in the town has seen them")
	Climbers.show_flags(b)
	await v.play(b.take_events())
	v._refresh()
	assert_not_null(v.feats.linen)
	assert_true(v.feats.roofs.size() >= 3, "%d roofs" % v.feats.roofs.size())

func test_a_gate_opened_from_inside_keeps_its_doors() -> void:
	var v: BattleView = await _view("lily", 3, true, func(x: Battle) -> void: Climbers.send(x, Climbers.who(x)[0]))
	var b := v.b
	var u := Climbers.company(b)
	b.turn = 4; Climbers._arrive(b, 4)
	await v.play(b.take_events())
	b.turn = 5; u.acted = false
	var g: Cell = b.map.cells.filter(func(c: Cell) -> bool: return c.has_gate())[0]
	for n in b.map.neighbors(g): if n.col < g.col and n.cost() < 99 and b.unit_at(n) == null: b.place_unit(u, n); break
	assert_eq(Climbers.open_why(b), "")
	assert_true(Climbers.open_gate(b))
	await v.play(b.take_events())
	assert_eq(v.feats.opened, g.i)
	var made: Dictionary = v.field.built.gates[g.i]
	assert_true(made.left.visible)
	assert_ne(made.left.transform.basis, Basis())
	# and a battle loaded after that shows the same
	v.feats.opened = -1
	v.feats.sync()
	assert_eq(v.feats.opened, g.i)

func test_the_ships_are_aimed_and_called_off() -> void:
	var v: BattleView = await _view("landing", 4)
	var b := v.b
	assert_not_null(v.feats._press)
	assert_true(v.feats._press.visible)
	assert_string_contains(v.feats._press.text, str(ShipVolley.VOLLEYS))
	await v.feats.start("ships")
	assert_eq(v.aim_k, "ships")
	assert_eq(v.feats._reach.size(), ShipVolley.zone(b).size())
	var far: Array = b.map.cells.filter(func(c: Cell) -> bool: return not v.feats._reach.has(c.i))
	if far.size(): await v.feats.aim_tap(far[0]); assert_eq(v.aim_k, "ships", "a miss says so and the aim is kept")
	var to: Cell = b.map.cells[v.feats._reach.keys()[0]]
	var foe := b.side_units("B")[0]
	b.place_unit(foe, to)
	var t := v.feats.ship_words(to)
	assert_string_contains(t, foe.name)
	assert_string_contains(t, "-%d" % mini(ShipVolley.HIT, roundi(foe.hp)))
	v.touch = false
	await v.feats.aim_tap(to)
	assert_eq(ShipVolley.marked(b), to)
	assert_eq(v.aim_k, "")
	assert_string_contains(v.feats.words(to), "Stones")
	assert_string_contains(v.feats._press.text, "Move it")
	await v.feats.start("ships")
	assert_string_contains(v.feats.ship_words(to), "call it off")
	await v.feats.aim_tap(to)
	assert_null(ShipVolley.marked(b))
	assert_eq(ShipVolley.left(b), ShipVolley.VOLLEYS)

func test_with_a_finger_the_first_tap_only_shows_it() -> void:
	var v: BattleView = await _view("landing", 4)
	v.touch = true
	await v.feats.start("ships")
	var to: Cell = v.b.map.cells[v.feats._reach.keys()[0]]
	await v.feats.aim_tap(to)
	assert_null(ShipVolley.marked(v.b))
	assert_eq(v.aim_k, "ships")
	await v.feats.aim_tap(to)
	assert_eq(ShipVolley.marked(v.b), to)

## an elephant with room to run, and one of ours beside it
func _beast(v: BattleView) -> Array:
	var b := v.b
	for x: Unit in b.side_units("B").filter(func(u: Unit) -> bool: return u.cls == "ele" and u.boss == ""):
		x.hp = x.maxhp * 0.51
		for n in b.map.neighbors(b.hex_of(x)):
			if n.cost() < 99 and b.unit_at(n) == null and Bolting.route(b, x, n).path.size() > 1:
				var by := b.side_units("A").filter(func(u: Unit) -> bool: return not u.king and u.cls in ["heavy", "pike", "spear"])[0] as Unit
				b.place_unit(by, n)
				by.acted = false
				return [x, by]
	return []

func test_an_attack_shows_where_the_elephant_would_run() -> void:
	var v: BattleView = await _view("tunis", 5)
	var b := v.b
	var pair := _beast(v)
	var x: Unit = pair[0]; var by: Unit = pair[1]
	await v._select(by)
	var f: Dictionary = b.forecast_with(by, x, b.hex_of(by), {})
	var would := Bolting.forecast(b, by, x, b.hex_of(by), f)
	assert_true(would.size() > 0)
	var t := v.feats.over(x, b.hex_of(by), f)
	for w: Dictionary in would: assert_string_contains(t, Bolting.words(b, w))
	assert_true(v.feats._ribbon.visible)
	v.feats.hover_off()
	assert_false(v.feats._ribbon.visible)
	b.intent.bolts = []
	assert_string_contains(v.feats.over(x), "it bolts")
	b.intent.bolts = would
	assert_string_contains(v.feats.over(x), "as he means to")
	b.intent.bolts = []
	# chosen and not yet struck, the arrow stays while the pointer goes to the button
	v._plan_attack(by, x)
	v.feats.hover_off()
	assert_true(v.feats._ribbon.visible)
	v.plan = {}
	v.feats.hover_off()
	assert_false(v.feats._ribbon.visible)

func _king_at_the_wall(v: BattleView) -> Unit:
	var b := v.b
	var k := King.unit(b)
	for c in b.map.cells:
		if c.cost() < 99 and b.unit_at(c) == null and Leap.spots(b, c).size(): b.place_unit(k, c); break
	k.acted = false
	return k

func test_the_king_goes_over_the_wall() -> void:
	var v: BattleView = await _view("byrsa", 6)
	var b := v.b
	var k := King.unit(b)
	var a := _named(v.feats.actions(k), "Over the wall")
	assert_eq(a[2], Leap.why_not(b, k) == "")
	_king_at_the_wall(v)
	v._sync()
	assert_true(_named(v.feats.actions(k), "Over the wall")[2])
	await v._select(k)
	await v.feats.start("leap")
	assert_eq(v.aim_k, "leap")
	var to: Cell = v.feats._spots[0]
	await v.feats.aim_tap(to)
	assert_eq(v.feats.plan.to, to)
	assert_false(Leap.gone(b), "he hasn't jumped until it is confirmed")
	assert_string_contains(v.hud.fc_l.text if "fc_l" in v.hud else Leap.words(b, k, to), Leap.words(b, k, to).left(20))
	v.feats._unplan()
	assert_eq(v.aim_k, "leap")
	v.aim_stop()
	assert_true(Leap.go(b, k, to))
	await v.play(b.take_events())
	v._refresh()
	assert_eq(v.feats._afoot, k.id)
	assert_false(v.nodes[k.id].riders, "no horse inside")
	var close := b.map.neighbors(to).filter(func(n: Cell) -> bool: return n.cost() < 99)
	for n: Cell in close: if b.unit_at(n) and b.unit_at(n).side == "A": b.unit_at(n).alive()
	if v.feats.alone(): assert_string_contains(v.feats.warning(""), "The king is alone")
	var pal: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return Leap.helps(u))[0]
	for n: Cell in close: if b.unit_at(n) == null: b.place_unit(pal, n); break
	assert_false(v.feats.alone())
	assert_eq(v.feats.warning("x"), "x")
	Leap.turn(b, b.turn, "B")
	await v.play(b.take_events())
	v._refresh()
	assert_eq(v.feats._afoot, -1, "back in the saddle")

func test_what_he_is_told_the_first_time() -> void:
	for k: String in ["climbers", "volley", "bolting", "overwall"]:
		assert_true(k in FieldPrompts.STORY)
		assert_true(FieldPrompts.TITLES.has(k))
		assert_true(FieldPrompts.text(k, null, false).length() < 340, k)
	assert_string_contains(FieldPrompts.text("volley", null, false), "%d times" % ShipVolley.VOLLEYS)

func test_a_city_wall_faces_away_from_the_city() -> void:
	for key: String in ["lily", "byrsa"]:
		var v: BattleView = await _view(key, 3 if key == "lily" else 6, false)
		var town := Vector3.ZERO
		var n := 0
		for c in v.b.map.cells: if c.t == "town": town += v.field.cell_pos(c); n += 1
		town /= n
		for x: Array in v.feats.pieces("wall_"):
			var at: Transform3D = x[1]
			assert_lt(at.basis.z.dot(town - at.origin), 0.0, "%s: the battlements are on the outside" % key)

# ---- the films, run from end to end at a pace nobody could watch

func _films(v: BattleView) -> Array:
	var out := []
	for e: Dictionary in v.b.take_events():
		if e.e in ["climb", "volley", "bolt", "leap"]:
			assert_true(await PieceBFilms.play(v.feats, e), "%s %s" % [e.e, e.get("what", "")])
			out.append("%s %s" % [e.e, e.get("what", "")])
	assert_true(_no_film(v), "every film gives the camera back")
	return out

func test_the_film_of_the_climbers() -> void:
	var v: BattleView = await _view("lily", 3, false)
	if v.crowd == null: pending("no crowd here"); return
	v.spd = 12.0
	var b := v.b
	var u: Unit = Climbers.who(b)[0]
	Climbers.send(b, u)
	assert_eq(await _films(v), ["climb sent"])
	for n: UnitNode in v.nodes.values(): assert_true(n.visible, "whoever was kept out of the picture is back")
	b.turn = 4; Climbers._arrive(b, 4)
	assert_eq(await _films(v), ["climb up"])
	assert_true(v.nodes.has(u.id))
	u.acted = false
	b.phase = "player"
	assert_eq(Climbers.flags_why(b), "")
	Climbers.show_flags(b)
	assert_eq(await _films(v), ["climb flags"])
	assert_eq(v.feats.linen.scale, Vector3.ONE)

func test_the_film_of_the_ships() -> void:
	var v: BattleView = await _view("landing", 4)
	if v.crowd == null: pending("no crowd here"); return
	v.spd = 12.0
	var b := v.b
	assert_eq(v.feats.engines.size(), 3)
	var foe := b.side_units("B")[0]
	var to: Cell = b.map.cells[ShipVolley.zone(b).keys()[0]]
	b.place_unit(foe, to); v._sync()
	ShipVolley.mark(b, to); b.take_events()
	ShipVolley.fall(b)
	var e: Dictionary = b.take_events().filter(func(x: Dictionary) -> bool: return x.e == "volley")[0]
	assert_true(await PieceBFilms.play(v.feats, e))
	assert_true(v.feats.volleyed)
	assert_true(v.feats.felt({"e": "hurt", "id": foe.id, "why": "ships", "hp": foe.hp}), "the blow is shown once")
	assert_false(v.feats.felt({"e": "hurt", "id": foe.id, "why": "ships", "hp": foe.hp}))
	assert_true(_no_film(v))

func test_the_film_of_the_elephant() -> void:
	var v: BattleView = await _view("tunis", 5)
	if v.crowd == null: pending("no crowd here"); return
	v.spd = 12.0
	var b := v.b
	var pair := _beast(v)
	v._sync()
	var x: Unit = pair[0]
	b.apply_damage(x, x.maxhp * 0.1, pair[1])
	Bolting.settle(b)
	assert_eq(await _films(v), ["bolt "])
	assert_almost_eq(v.nodes[x.id].position, v.field.cell_pos(b.hex_of(x)), Vector3.ONE * 0.2)

func test_the_film_of_the_king_over_the_wall() -> void:
	var v: BattleView = await _view("byrsa", 6)
	if v.crowd == null: pending("no crowd here"); return
	v.spd = 12.0
	var b := v.b
	var k := _king_at_the_wall(v)
	v._sync()
	var to := Leap.spots(b, b.hex_of(k))[0]
	Leap.go(b, k, to)
	assert_eq(await _films(v), ["leap in"])
	assert_eq(v.feats._afoot, k.id)
	assert_almost_eq(v.nodes[k.id].position, v.field.cell_pos(to), Vector3.ONE * 0.2)
	var pal: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return Leap.helps(u))[0]
	for n in b.map.neighbors(to): if n.cost() < 99 and b.unit_at(n) == null: b.place_unit(pal, n); break
	v._sync()
	Leap.turn(b, b.turn, "B")
	assert_eq(await _films(v), ["leap reached"])
	assert_eq(v.feats._afoot, -1)

func test_a_war_with_fleets_has_no_volley_to_aim() -> void:
	var b := Battle.new()
	b.scenario = Scenario.new()
	b.scenario.state.ships = [{"to": 3}]
	assert_false(ShipVolley.on(b))
	assert_eq(ShipVolley.left(b), 0)

func test_everything_is_drawn_once_behind_the_curtain_and_put_away() -> void:
	for x: Array in [["lily", 3], ["landing", 4], ["byrsa", 6]]:
		var v: BattleView = await _view(x[0], x[1], false)
		if v.crowd == null: pending("no crowd here"); return
		var stage := Node3D.new()
		v.add_child(stage)
		v.feats.warm(stage, Vector3.ZERO)
		assert_true(v.feats._guests.size() > 0, x[0])
		v.feats.warmed()
		assert_eq(v.feats._guests.size(), 0)
		assert_false(v.feats._ribbon.visible)
