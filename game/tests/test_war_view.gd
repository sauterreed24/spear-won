extends GutTest
## War as it is seen: the landing and where it leaves things, the six sails off your shore, his stores in front of the
## town he makes ready in, saying what he's after, and what hangs beside the name of a town.

func after_each() -> void: Landing.by_itself = true

func _view(fac := "mac", foe := "car", auto := false) -> BattleView:
	seed(7)
	Landing.by_itself = false
	var b := War.create(fac, foe, "s", 1.0, 7, "Menon", {})
	b.take_events()
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = auto
	v.spd = 60.0
	await wait_process_frames(2)
	return v

func _land(v: BattleView, key := "") -> void:
	v.begin([])
	v.landing._skip = true
	await wait_until(func() -> bool: v.landing._skip = true; return v.landing.choosing, 10.0)
	v.landing._press(key if key != "" else str(v.landing.tags.keys()[0]))
	await wait_until(func() -> bool: v.landing._skip = true; return not v.busy, 20.0)

func test_the_war_opens_at_sea_and_waits_for_a_shore() -> void:
	var v: BattleView = await _view()
	var w := v.b.scenario as War
	var L := v.landing
	assert_eq(L.ships.ships.size(), LandingView.FLEET.size())
	assert_true(L.eye.current, "the picture starts behind the king")
	assert_false(v.hud.visible)
	var bright := v.field.env.environment.tonemap_exposure
	v.begin([])
	L._skip = true
	await wait_until(func() -> bool: L._skip = true; return L.choosing, 10.0)
	assert_eq(L.tags.size(), Landing.offer(w).size(), "a flag on each shore")
	assert_eq(v.b.turn, 1)
	assert_false(v.b.turn_started, "nothing moves until he has chosen")
	for x: Dictionary in Landing.offer(w):
		L.look(x.key)
		assert_true(L.card.visible)
		var said := " ".join(L.card.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		assert_string_contains(said, x.gift)
		assert_string_contains(said, "%d turn" % x.turns)
		for t: Dictionary in x.near: assert_string_contains(said, t.name)
	var key: String = L.tags.keys().back()
	L._press(key)
	await wait_until(func() -> bool: L._skip = true; return not v.busy, 20.0)
	assert_eq(w.state.shore.key, key)
	assert_true(v.b.turn_started)
	assert_gt(v.field.env.environment.tonemap_exposure, bright, "the glare off the water is gone")
	assert_almost_eq(v.field.env.environment.tonemap_exposure, L._open_eye, 0.001)
	assert_true(v.hud.visible)
	assert_true(v.rig.cam.current)
	assert_not_null(L.spear, "his spear stands in the sand")
	assert_not_null(L.tents, "and the camp is tents")
	for u in v.b.side_units("A"): assert_lt(v.nodes[u.id].position.distance_to(v.field.cell_pos(v.b.hex_of(u))), 0.1, "%s is in his hex" % u.name)
	assert_eq(L._crew.size(), 0, "nobody is left standing on the water")

func test_a_war_left_before_the_landing_goes_back_to_sea() -> void:
	var v: BattleView = await _view()
	DirAccess.remove_absolute(Main.WAR_SAVE)
	v.begin([])
	await wait_until(func() -> bool: v.landing._skip = true; return v.landing.choosing, 10.0)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Main.WAR_SAVE)).battle
	DirAccess.remove_absolute(Main.WAR_SAVE)
	var v2 := BattleView.new()
	add_child_autofree(v2)
	v2.setup(Battle.from_dict(saved), Campaign.create())
	v2.resume()
	await wait_until(func() -> bool: v2.landing._skip = true; return v2.landing.choosing, 10.0)
	assert_true(v2.landing.choosing)
	v2.landing._press(v2.landing.tags.keys()[0])
	await wait_until(func() -> bool: v2.landing._skip = true; return not v2.busy, 20.0)
	assert_true(v2.b.turn_started)
	assert_eq(v2.b.turn, 1)

func test_a_finger_reads_the_card_before_it_lands() -> void:
	var v: BattleView = await _view()
	v.touch = true
	v.begin([])
	await wait_until(func() -> bool: v.landing._skip = true; return v.landing.choosing, 10.0)
	var key: String = v.landing.tags.keys()[0]
	v.landing._press(key)
	assert_true(v.landing.choosing)
	assert_true(v.landing.card.visible)
	v.landing._press(key)
	assert_false(v.landing.choosing)
	await wait_until(func() -> bool: v.landing._skip = true; return not v.busy, 20.0)

func test_with_nobody_watching_it_lands_by_itself() -> void:
	Landing.by_itself = false
	var b := War.create("mac", "car", "s", 1.0, 7, "Menon", {})
	b.take_events()
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	v.spd = 400.0
	v.begin([])
	await wait_until(func() -> bool: return not v.busy, 30.0)
	assert_false((b.scenario as War).state.shore.is_empty())

func test_the_camp_becomes_a_city_and_is_there_again_after_loading() -> void:
	var v: BattleView = await _view()
	await _land(v)
	var w := v.b.scenario as War
	var c := LandingView.camp_of(w)
	assert_true(LandingView.is_camp(w, c))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(v.b.to_dict()))
	var b2 := Battle.from_dict(saved)
	var v2 := BattleView.new()
	add_child_autofree(v2)
	v2.setup(b2, Campaign.create())
	assert_not_null(v2.landing.spear)
	assert_not_null(v2.landing.tents)
	assert_eq(v2.landing.ships.ships.size(), v.landing.ships.ships.size())
	w.bld(w.town_at(c)).hall = 2
	v._war_dress(c.i)
	v.landing.grow(c.i)
	assert_null(v.landing.tents, "houses stand where the tents were")
	await wait_process_frames(2)

func test_their_sails_lie_off_the_shore_a_turn_before() -> void:
	var v: BattleView = await _view("car", "mac")
	var w := v.b.scenario as War
	assert_eq(v.landing.ships.ships.size(), 6)
	v.begin([])
	await wait_until(func() -> bool: return not v.busy, 30.0)
	assert_not_null(v.landing._lead, "and the shore says who is coming")
	v._end_turn()
	await wait_until(func() -> bool: return not v.busy and v.b.turn == 2, 60.0)
	v._end_turn()
	await wait_until(func() -> bool: return not v.busy and v.b.turn == 3, 60.0)
	assert_false(w.state.shore.is_empty())
	assert_not_null(v.landing.spear)
	assert_not_null(v.landing.tents)
	assert_lt(v.landing.ships.ships.size(), 6, "the rest have pulled off")
	for u in v.b.side_units("B"): if v.nodes.has(u.id): assert_lt(v.nodes[u.id].position.distance_to(v.field.cell_pos(v.b.hex_of(u))), 0.1)

func test_a_landing_is_shown_as_one_thing() -> void:
	var evs := [{"e": "chron"}, {"e": "town", "i": 1}, {"e": "spawn"}, {"e": "spawn"}, {"e": "spear_in", "i": 1}, {"e": "banner"}]
	assert_eq(LandingView.span(evs, 1), 4)
	assert_eq(LandingView.span(evs, 0), 0)
	assert_eq(LandingView.span([{"e": "town", "i": 1}, {"e": "move"}, {"e": "spear_in", "i": 1}], 0), 0)

## a war in which he is making ready
func _ready_war() -> BattleView:
	var v: BattleView = await _view("car", "syr", true)
	var b := v.b
	await b.start()
	while Scheme.goods(b.scenario as War).kind == "" and b.turn < 9: await b.end_player_turn()
	b.take_events()
	v._sync()
	return v

func test_his_stores_lie_in_front_of_his_town_and_say_what_he_means() -> void:
	var v: BattleView = await _ready_war()
	var w := v.b.scenario as War
	var i := int(Scheme.goods(w).i)
	assert_ne(Scheme.goods(w).kind, "")
	assert_not_null(v.square._store)
	var town: Vector3 = v.field.cell_pos(v.b.map.cells[i])
	assert_between(v.square._store.position.distance_to(town), HexMap.HR, HexMap.HR * 5.0, "near it")
	assert_true(v.square._at < 0 or v.b.unit_at(v.b.map.cells[v.square._at]) == null, "and nobody stands on them")
	for k: String in Scheme.KINDS + ["canvas"]:
		v.square.put(i, k)
		assert_gt(v.square._store.get_child_count(), 1, k)
		assert_eq(v.square.sign.kind, k, "and a drawing of it over the town")
		assert_ne(v.war_ui.town_words(v.b.map.cells[i]), "")
	assert_eq(v.square._beasts.size(), 0, "the mules went when the canvas came back")
	v.square.put(i, "")
	assert_null(v.square._store)
	v.square._hold_up()
	assert_false(v.square.sign.visible)

func test_naming_his_scheme() -> void:
	var v: BattleView = await _ready_war()
	var w := v.b.scenario as War
	v.hud.auto = false
	v.busy = false
	var i := int(Scheme.goods(w).i)
	var base: Cell = v.b.map.cells[i]
	assert_true(v.square.asks(base))
	assert_true(v.square.asks(w.cap_cell("B")), "his seat will do as well")
	assert_false(v.square.asks(w.cap_cell("A")))
	v._war_tap(base)
	assert_true(v.general.tablet.visible)
	var leaves: Array = v.general.tablet._grid.get_children()
	assert_eq(leaves.map(func(x: Node) -> String: return x.get_meta("k")), Scheme.KINDS)
	var kind: String = w.state.scheme.kind
	await v.general.guess(kind)
	assert_false(v.general.tablet.visible)
	assert_eq(w.state.scheme.called, "right")
	assert_eq(v.general.signs.rings(), Scheme.rings(w).size(), "the towns he wants are ringed")
	assert_eq(v.square._road != null, Scheme.road(w).size() > 1, "and his road is red")
	assert_false(v.square.asks(base), "one guess")
	v._war_tap(base)
	assert_false(v.general.tablet.visible)

func test_the_name_of_a_town_carries_its_gift() -> void:
	var v: BattleView = await _view("car", "rom", true)
	var w := v.b.scenario as War
	for t: Dictionary in w.state.towns:
		var x: Dictionary = v.square._pics[int(t.i)]
		assert_eq(x.has("gift"), Gifts.TOWNS.has(t.name), t.name)
		assert_eq(x.has("crown"), t.cap == true, "a crown on the capitals")
	var far: Dictionary = {}
	for t: Dictionary in w.state.towns: if t.side == "N" and Gifts.TOWNS.has(t.name): far = t
	var free: Color = v.square._pics[int(far.i)].gift.modulate
	far.side = "A"; far.own = "car"; far.unrest = 2
	v._war_dress(int(far.i))
	v.square.sync()
	assert_lt(v.square._pics[int(far.i)].gift.modulate.a, free.a, "dim while it sleeps")
	assert_string_contains(v.war_ui.town_words(w.cell(far)), Gifts.asleep(w, far))

func test_roads_that_lead_nowhere_are_grey() -> void:
	var v: BattleView = await _view("car", "rom", true)
	var w := v.b.scenario as War
	assert_null(v.square._dead)
	var t: Dictionary = {}
	var home := w.cap_cell("A").i
	for x: Dictionary in w.state.towns:
		if x.side == "N" and not w.state.links.any(func(l: Array) -> bool: return int(x.i) in [int(l[0]), int(l[1])] and home in [int(l[0]), int(l[1])]): t = x
	for x: Dictionary in w.state.towns: if x.side == "N": x.side = "B"; x.own = "rom"
	t.side = "A"; t.own = "car"
	assert_true(w.cut_off(t))
	v.square.sync()
	assert_not_null(v.square._dead)
	for x: Array in v.square.dead_roads():
		var way := v.square._way(int(x[0]), int(x[1]))
		assert_eq(way.size() > 1, true)
		assert_false(way.any(func(i: int) -> bool: return v.b.map.cells[i].t in ["sea", "mount"]))

func test_the_second_wind_is_seen_coming() -> void:
	var v: BattleView = await _view("car", "rom", true)
	var w := v.b.scenario as War
	var port: Dictionary = {}
	for t: Dictionary in w.state.towns: if t.side == "B": port = t
	v.b.take_events()
	Sea.reinforce(w, "B", Will.WIND.rom.map(func(k: String) -> Array: return [k, 1]), int(port.i))
	var evs := v.b.take_events()
	assert_true(evs.any(func(e: Dictionary) -> bool: return e.e == "sails" and e.what == "wind"))
	await v.play(evs)
	assert_eq(v.sea.ships.size(), Sea.ships(w, "B").size(), "a hull for each company on its way")

func test_hostages_who_talk_put_his_scheme_on_the_screen() -> void:
	var v: BattleView = await _view("car", "rom", true)
	v.hud.auto = false
	await v.square.told({"e": "scheme", "what": "named", "kind": "coast", "right": true, "i": 0})
	assert_eq(v.hud.ban_t.text, "Your hostages talked")
	assert_eq(v.hud.ban_s.text, Scheme.NAMES.coast)

func test_a_morning_with_a_lot_of_news_has_one_banner_for_it() -> void:
	var l := [{"text": "Storm", "kind": "", "what": "weather"}, {"text": "Gela taken by Rome", "kind": "red"}, {"text": "The men want to go home", "kind": "", "big": true}, {"text": "A herald from Rome", "kind": "gold", "what": "herald"}]
	assert_eq(BattleView.morning(l).text, "The men want to go home", "what matters most")
	assert_eq(BattleView.morning(l.slice(0, 2)).text, "Gela taken by Rome")
	assert_eq(BattleView.morning([l[0], l[3]]), {}, "the weather goes under the turn's own and a herald comes in himself")
	var v: BattleView = await _view("car", "rom", true)
	v.hud.auto = false
	for e: Dictionary in l: e.e = "banner"; e.dawn = true
	await v.play(l)
	assert_eq(v._dawn.size(), 4, "nothing is called out before the turn is")
	await v.play([{"e": "turn", "side": "A", "n": 3}])
	assert_eq(v.hud.ban_t.text, "The men want to go home")
	assert_eq(v._dawn, [])

func test_a_dropped_shield_is_lit_from_above_and_none_floats() -> void:
	var v: PackedVector3Array = Fx._shield_mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, v.size(), 3):
		var up := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).y      # Godot's front faces go clockwise
		if absf(up) > 1e-7 and up < 0.0: fail_test("a piece of the shield faces the ground"); return
	pass_test("every piece faces the sky")
	var had := UnitNode.field_height
	var fx := Fx.new()
	add_child_autofree(fx)
	UnitNode.field_height = func(_x: float, _z: float) -> float: return -1.0
	fx.drop_shield(Vector3.ZERO, Color.RED, -0.75)
	await wait_seconds(0.2)
	assert_eq(fx._dropped.size(), 0, "a shield lay on the water")
	UnitNode.field_height = func(_x: float, _z: float) -> float: return 1.0
	fx.drop_shield(Vector3.ZERO, Color.RED, -0.75)
	await wait_seconds(0.2)
	assert_eq(fx._dropped.size(), 1)
	UnitNode.field_height = had

func test_every_shield_on_the_ground_is_scuffed_whoever_dropped_it() -> void:
	for dye: Color in [Color("#f08a24"), Color("#b8432c"), Color(1.6, 1.2, 0.9)]:
		for i in 20: assert_lte(Fx.scuffed(dye).v, 0.361)
	var l := BreakShow.Litter.new(4)
	add_child_autofree(l)
	assert_true((l.material_override as StandardMaterial3D).vertex_color_is_srgb, "a broken army's are drawn with the same paint")
	var had := UnitNode.field_height
	UnitNode.field_height = func(_x: float, _z: float) -> float: return -1.0
	l.toss(Vector3.ZERO, Vector3.ZERO, Color.RED)
	assert_lt((l.up[0][2] as Vector3).y, -0.5, "and one thrown in the river goes to the bottom")
	UnitNode.field_height = had

# ------------------------------------------------------------------ the last throw

func test_what_he_stakes_everything_on_is_marked_and_the_mark_goes_when_it_is_over() -> void:
	var v: BattleView = await _view("mac", "rom")
	var w := v.b.scenario as War
	await _land(v)
	v.b.turn = 9
	for i in 6:
		var h := T._free_cell_near(v.b, w.cap_cell("B"))
		v._spawn(v.b.unit_view(v.b.mk_unit("hastati", "B", h.q, h.r, {"fac": "rom"})), true)
	w.state.will.B = LastThrow.LOW
	for k: String in ["general", "capital"]:
		w.state["throw"].B = LastThrow._none()
		v.b.take_events()
		assert_true(LastThrow.stake(w, "B", k))
		var L := v.b.take_events()
		assert_lt(L.find_custom(func(e: Dictionary) -> bool: return e.e == "throw"), L.find_custom(func(e: Dictionary) -> bool: return e.e == "banner"), "you see the place first")
		await v.play(L)
		var c := LastThrow.at(w, "B")
		assert_eq(v.square._under(), c)
		assert_eq(v.square.throw_rings(), [{"i": c.i, "r": 1, "what": "wants"}])
		assert_gt(v.general.signs.rings(), 0, "a red ring round it")
		assert_gt(v.square._throw_road().size(), 1, "and the way he's coming")
		assert_string_contains(v.square.base_words(c), "next turn")
		assert_string_contains(WarPanel.brief(w), LastThrow.of(w, "B").name)
		assert_false("you lose 8" in WarPanel.will_now(w))
	LastThrow._end(w, "B", "late")
	var end := v.b.take_events()
	assert_true(end.any(func(e: Dictionary) -> bool: return e.e == "banner" and "never got to" in e.text), "and the end of it is told")
	await v.play(end)
	assert_eq(v.square.throw_rings(), [])
	assert_false("staked" in v.square.base_words(LastThrow.at(w, "B")))

func test_you_can_call_your_own_last_throw_from_his_page() -> void:
	var v: BattleView = await _view("mac", "rom")
	var w := v.b.scenario as War
	await _land(v)
	var row := func() -> Array: return v.war_ui.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text == "Make your last throw")
	v.war_ui._toggle("him")
	assert_eq(row.call().size(), 0, "not while the war is still open")
	w.state.will.A = LastThrow.LOW
	for i in 4:
		var h := T._free_cell_near(v.b, v.b.hex_of(v.b.hero_of("A")))
		v._spawn(v.b.unit_view(v.b.mk_unit("phalanx", "A", h.q, h.r, {"fac": "mac"})), true)
	assert_eq(LastThrow.can_call(w), "")
	v.war_ui.refresh()
	assert_eq(row.call().size(), 1)
	v.war_ui._throw()
	await wait_process_frames(2)
	(v.hud.modal.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
	await wait_until(func() -> bool: return LastThrow.live(w, "A") and not v.busy, 10.0)
	assert_true(LastThrow.live(w, "A"))
	assert_eq(v.square.throw_rings()[0].what, "hinge")
