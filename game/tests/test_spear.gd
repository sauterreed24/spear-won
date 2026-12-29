extends GutTest
## The King's Spear: throwing it, reaching it, holding it, losing it, throwing it again, and saving it.

func _beach(seed_v := 7) -> Battle:
	var b: Battle = Chapters.make("beach").build(Campaign.create(), 1.0, seed_v)
	b.auto = true
	return b

func _runner(b: Battle) -> Unit:
	for u in b.side_units("A"): if KingSpear.fetches(u): return u
	return null

func _throw(b: Battle, want := 4) -> void:
	assert_true(KingSpear.throw_at(b, KingSpear.pick(b, want)))

func _put(b: Battle, u: Unit) -> void:
	b.place_unit(u, KingSpear.cell(b))
	KingSpear.on_move(b, u)

func test_every_battle_has_ground_to_throw_it_on() -> void:
	for key in ["beach", "eryxA", "eryxB", "halycus", "lily", "landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]:
		var c := Campaign.create()
		for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
		var b: Battle = Chapters.make(key).build(c, 1.0, 3)
		_check_zone(b, key)
	for f: String in FieldBattle.FIELDS: for end in 2: for foe in ["car", "rom"]:
		var cfg := {"field": f, "end": end, "pfac": "mac", "foe": foe, "purse": 1000, "tod": "day", "wx": "clear", "diff": 1.0, "seed": 5, "army": FieldBattle.buy("mac", 1000, 5)}
		_check_zone(FieldBattle.create(cfg), "%s %d" % [f, end])

func _check_zone(b: Battle, what: String) -> void:
	var z := KingSpear.zone(b)
	assert_gt(z.size(), 5, what + " has somewhere to throw it")
	var far := {}
	for i: int in z:
		assert_between(int(z[i]), KingSpear.NEAR, KingSpear.FAR)
		assert_null(b.unit_at(b.map.cells[i]))
		far[z[i]] = true
	assert_gt(far.size(), 1, what + " gives a choice of how far")

func test_the_first_company_there_lifts_the_army() -> void:
	var b := _beach()
	_throw(b, 6)
	var d := int(b.spear.d)
	b.start()
	for u in b.side_units("A"): u.mor = 60.0
	b.mom = 0
	_put(b, _runner(b))
	assert_eq(b.spear.own, "A")
	assert_eq(b.mom, d / 2)
	for u in b.side_units("A"): assert_eq(u.mor, 80.0)
	KingSpear.on_move(b, _runner(b))
	assert_eq(b.mom, d / 2, "once only")

func test_spirits_can_stand_over_their_ceiling_and_rest_does_not_take_it_back() -> void:
	var b := _beach(); _throw(b); b.start()
	var u := _runner(b)
	u.mor = u.mor_max
	_put(b, u)
	assert_eq(u.mor, u.mor_max + 20)
	u.lift(8)
	assert_eq(u.mor, u.mor_max + 20)

func test_generals_do_not_fetch_it() -> void:
	var b := _beach(); _throw(b); b.start()
	for u: Unit in [b.hero_of("A"), King.unit(b)]:
		var was := b.hex_of(u)
		_put(b, u)
		assert_eq(b.spear.own, "")
		b.place_unit(u, was)

func test_ours_near_it_hit_harder_and_do_not_run() -> void:
	var b := _beach(); _throw(b); b.start()
	var u := _runner(b)
	var foe := b.side_units("B")[0]
	_put(b, u)
	u.atk *= 5        # big enough that rounding doesn't hide it
	var near: Dictionary = b.calc(u, foe, b.hex_of(u), false)
	b.spear.own = "B"
	var gone: Dictionary = b.calc(u, foe, b.hex_of(u), false)
	assert_almost_eq(float(near.dmg) / gone.dmg, 1.15, 0.06)
	b.spear.own = "A"
	u.mor = 2.0
	b.apply_damage(u, 5, foe)
	assert_false(u.routed)
	b.spear.own = "B"
	b.apply_damage(u, 5, foe)
	assert_true(u.routed)

func test_an_enemy_who_ends_his_turn_on_it_takes_it_and_we_can_win_it_back() -> void:
	var b := _beach(); _throw(b, 6); b.start()
	var d := int(b.spear.d)
	b.foe_mom = 0
	var foe: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	b.place_unit(foe, KingSpear.cell(b))
	for u in b.side_units("A"): u.mor = 60.0
	KingSpear.foe_holds(b)
	assert_eq(b.spear.own, "B")
	assert_eq(b.foe_mom, d / 2)
	for u in b.side_units("A"): assert_eq(u.mor, 40.0)
	b.remove_unit(foe)
	b.mom = 0
	_put(b, _runner(b))
	assert_eq(b.spear.own, "A")
	assert_eq(b.mom, 0, "the momentum went to whoever was there first")
	for u in b.side_units("A"): assert_eq(u.mor, 60.0)

func test_it_can_be_thrown_once_more() -> void:
	var b := _beach(); _throw(b, 2); b.start()
	var u := _runner(b)
	_put(b, u)
	assert_eq(KingSpear.why_not_again(b, u), "")
	var to: Cell = KingSpear.again_cells(b)[0]
	assert_true(KingSpear.throw_again(b, u, to))
	assert_eq(int(b.spear.i), to.i)
	assert_eq(b.spear.own, "")
	b.mom = 0
	_put(b, u)
	assert_eq(b.mom, int(b.spear.d) / 2, "it pays again")
	assert_ne(KingSpear.why_not_again(b, u), "")

func test_the_enemy_general_spends_what_he_took() -> void:
	var spent := 0
	for s in 8:
		var b := _beach(40 + s); _throw(b, 6); b.start()
		var bot := Bot.new(b)
		b.foe_mom = 6
		while not b.over and b.turn < 8:
			bot.turn()
			if not b.over: b.end_player_turn()
			b.events.clear()
		if b.foe_mom < 6: spent += 1
	assert_gt(spent, 5)

func test_taking_it_cannot_be_undone() -> void:
	var b := _beach(); _throw(b, 2); b.start()
	b.cp = 9
	for u in b.side_units("A"):
		if KingSpear.fetches(u) and b.move_range(u).has(int(b.spear.i)):
			assert_false(b.order_move(u, KingSpear.cell(b)))
			assert_eq(b.spear.own, "A")
			return
	fail_test("nobody could reach a spear two hexes off")

func test_saves() -> void:
	var b := _beach(); _throw(b); b.start()
	_put(b, _runner(b))
	b.foe_mom = 3
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	var c := Battle.from_dict(o)
	assert_eq(c.spear, b.spear)
	assert_eq(c.king, b.king)
	assert_eq(c.foe_mom, 3)
	assert_true(King.unit(c).king)
	for k in ["spear", "king", "foe_mom"]: o.erase(k)
	var old := Battle.from_dict(o)
	assert_false(KingSpear.on(old), "a battle saved before the spear goes on without it")
	old.scenario.camp = Campaign.create()
	Bot.new(old).turn()
	old.end_player_turn()
	assert_eq(T.invariants(old), [])

func test_both_sides_go_for_it() -> void:
	var a := 0
	var z := 0
	for s in 10:
		var b := _beach(60 + s); _throw(b, 5)
		var bot := Bot.new(b)
		b.start()
		while not b.over and b.turn < 20:
			bot.turn()
			if not b.over: b.end_player_turn()
			for e in b.take_events():
				if e.e == "spear" and e.what == "won": a += 1
				if e.e == "spear" and e.what == "lost": z += 1
	assert_gt(a, 5, "ours reach it")
	assert_gt(z, 0, "and theirs sometimes take it")

func test_stepping_forward_onto_a_lost_spear_wins_it_back_and_anybody_may() -> void:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	b.start()
	b.spear.own = "B"
	b.spear.won = true
	var k := King.unit(b)
	var at := KingSpear.cell(b)
	var o := b.unit_at(at)
	if o: b.remove_unit(o)
	b.place_unit(k, at)
	KingSpear.on_move(b, k)
	assert_eq(b.spear.own, "A")

func test_the_first_to_reach_it_is_a_company_and_a_company_at_it_stays() -> void:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	b.start()
	var at := KingSpear.cell(b)
	b.place_unit(King.unit(b), at)
	KingSpear.on_move(b, King.unit(b))
	assert_eq(b.spear.own, "")
	b.place_unit(King.unit(b), b.free_near(at))
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return KingSpear.fetches(x) and not x.ally)[0]
	b.place_unit(u, at)
	KingSpear.on_move(b, u)
	assert_eq(b.spear.own, "A")
	b.end_player_turn()
	if u.alive() and not u.routed: assert_eq(b.hex_of(u), at, "nobody told them to leave it")

func test_hold_the_rest_keeps_everybody_where_he_stands() -> void:
	var c := Campaign.create()
	var b := Chapters.make("eryxA").build(c, 1.0, 7)
	b.start()
	assert_gt(b.on_their_own().size(), 2)
	b.hold_rest()
	assert_eq(b.on_their_own().size(), 0)
