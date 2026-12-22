extends GutTest
## The general's commands, the new special orders and the companies' drill trees.

func _field(skills: Array, mom := 6) -> Battle:
	var b := Battle.new()
	var rows := PackedStringArray()
	for i in 9: rows.append("...........")
	b.map = HexMap.parse(rows)
	b.phase = "player"
	b.turn = 2
	b.cp = 6; b.cp_max = 6; b.mom = mom
	b.skills = skills
	b.scenario = null
	_at(b, "hero", "A", 4, 4, {"hero": true, "name": "Menon"})
	_at(b, "libyan", "B", 10, 8)      # somebody has to be left on both sides, or the battle is over
	_at(b, "hypaspist", "A", 0, 0)
	return b

func _at(b: Battle, t: String, side: String, col: int, row: int, o := {}) -> Unit:
	var c := b.map.at(col, row)
	return b.mk_unit(t, side, c.q, c.r, o)

## the company's own record holds what it has learned
func _learn(u: Unit, l: Array) -> void: u.rec = {"tr": l}

func _cell(b: Battle, col: int, row: int) -> Cell: return b.map.at(col, row)

func test_press_is_known_from_the_start_and_given_once_a_turn() -> void:
	var b := _field([], 5)
	assert_eq(Commands.known(b), ["press"])
	assert_true(Commands.use(b, "press"))
	assert_eq([b.cp, b.mom], [7, 3])
	assert_false(Commands.use(b, "press"), "once a turn")
	b.turn += 1
	assert_true(Commands.use(b, "press"))
	b.turn += 1
	assert_false(Commands.use(b, "press"), "no momentum left")

func test_a_command_not_learned_cannot_be_given() -> void:
	var b := _field([])
	_at(b, "libyan", "B", 5, 4)
	for k: String in DB.data().skills:
		if DB.skill(k).has("act") and k != "press": assert_ne(Commands.why_not(b, k), "", k)

func test_at_them_again_gives_a_company_a_second_go() -> void:
	var b := _field(["c1", "c2", "c6"])
	var u := _at(b, "hypaspist", "A", 5, 4)
	b.order_wait(u)
	assert_true(u.acted)
	assert_true(Commands.use(b, "c6", b.hex_of(u)))
	assert_true(b.can_order(u))
	assert_eq(T.invariants(b), [])

func test_change_places() -> void:
	var b := _field(["c1", "c3", "c8"])
	var u := _at(b, "hypaspist", "A", 5, 4)
	var w := _at(b, "archer", "A", 3, 4)
	var uh := b.hex_of(u); var wh := b.hex_of(w)
	assert_true(Commands.use(b, "c8", uh, wh))
	assert_eq([b.hex_of(u), b.hex_of(w)], [wh, uh])
	assert_eq(T.invariants(b), [])

func test_dark_sky_hurts_what_it_says_and_only_the_enemy() -> void:
	var b := _field(["s8"])
	_at(b, "archer", "A", 3, 4); _at(b, "agrianian", "A", 4, 3)
	var pal := _at(b, "hypaspist", "A", 6, 4)
	var foe := _at(b, "libyan", "B", 7, 4)
	var at := b.hex_of(foe)
	var say: int = Commands.sky_hits(b, at)[foe.id]
	assert_eq(say, 18)
	var hp := foe.hp; var ph := pal.hp
	assert_true(Commands.use(b, "s8", at))
	assert_almost_eq(hp - foe.hp, float(say), 0.01)
	assert_eq(pal.hp, ph)

func test_shield_wall_blunts_the_blow_and_holds_the_ground() -> void:
	var b := _field([])
	var a := _at(b, "hypaspist", "A", 6, 4, {})
	_learn(a, ["wall"])
	var foe := _at(b, "libyan", "B", 7, 4)
	foe.atk = 90
	var open := b.forecast(foe, a)
	assert_true(b.order_wall(a))
	var shut := b.forecast(foe, a)
	assert_lt(shut.a.dmg, open.a.dmg)
	assert_ne(str(shut.ground), "back")
	a.facing = posmod(HexMap.dir_to(a, foe) + 3, 6)
	assert_eq(b.forecast(foe, a).a.dmg, shut.a.dmg, "no way round a wall of shields")

func test_the_forecast_with_an_order_is_the_blow_that_lands() -> void:
	for ab: String in ["rush", "pin", "shove"]:
		var b := _field([])
		var a := _at(b, {"rush": "hypaspist", "pin": "archer", "shove": "phalanx"}[ab], "A", 6, 4)
		if ab != "rush": _learn(a, [ab])
		var foe := _at(b, "libyan", "B", 8 if ab == "pin" else 7, 4)
		foe.maxhp = 400; foe.hp = 400
		var from := b.hex_of(a)
		assert_true(b.can_strike_from(a, foe, ab, from), ab)
		var f := b.forecast_with(a, foe, from, {ab: true})
		assert_false(a.pin_now or a.shove_now, "looking changes nothing")
		var hp := foe.hp
		assert_true(b.order_attack(a, foe, from, {ab: true}))
		var lost := hp - foe.hp
		assert_between(lost, f.lo * 0.99, f.hi * 2.2, "%s: %s in %s to %s, or a critical" % [ab, lost, f.lo, f.hi])
		assert_gt(int(a.cd.get(ab, 0)), 0, "%s needs a rest" % ab)
		if ab == "pin": assert_true(foe.pinned)
		if ab == "shove": assert_eq(HexMap.dist(a, foe), 2, "pushed back however light the blow")
		assert_eq(T.invariants(b), [])

func test_standing_ready_shoots_who_walks_in() -> void:
	var b := _field([])
	var a := _at(b, "archer", "A", 3, 4)
	_learn(a, ["ready"])
	var foe := _at(b, "libyan", "B", 10, 4)
	assert_true(b.order_ready(a))
	b.phase = "enemy"
	var hp := foe.hp
	b.move_unit(foe, _cell(b, 7, 4))
	assert_eq(foe.hp, hp, "out of range")
	foe.moved_now = false
	b.move_unit(foe, _cell(b, 5, 4))
	assert_lt(foe.hp, hp, "shot as they came on")
	assert_eq(a.ready, 1)

func test_strike_and_away_leaves_a_march_after_the_blow() -> void:
	var b := _field([])
	var a := _at(b, "agrianian", "A", 6, 4)
	_learn(a, ["away"])
	var foe := _at(b, "libyan", "B", 8, 4)
	b.order_attack(a, foe, b.hex_of(a))
	assert_true(a.away and b.can_order(a))
	assert_eq(b.abilities_ready(a), [])
	assert_false(b.order_attack(a, foe, b.hex_of(a)), "one blow only")
	for k in b.move_range(a): assert_lte(HexMap.dist(b.move_range(a)[k].h, a), 2)

func test_facing_is_free() -> void:
	var b := _field([])
	var a := _at(b, "hypaspist", "A", 6, 4)
	var cp := b.cp
	assert_true(b.order_face(a, 4))
	assert_eq([a.facing, b.cp, a.acted], [4, cp, false])

func test_only_one_of_the_two_last_skills() -> void:
	for k: String in DB.data().skills:
		var S := DB.skill(k)
		if not S.has("ex"): continue
		assert_eq(DB.skill(S.ex).ex, k, "%s and %s close each other" % [k, S.ex])
		var all: Array = DB.data().skills.keys().filter(func(q: String) -> bool: return q != k)
		assert_false(DB.skill_open(k, all), "%s is closed once %s is learned" % [k, S.ex])
		all.erase(S.ex)
		assert_true(DB.skill_open(k, all))

func test_every_skill_can_be_reached() -> void:
	var known := []
	var grew := true
	while grew:
		grew = false
		for k: String in DB.data().skills:
			if not k in known and DB.skill_open(k, known): known.append(k); grew = true
	for k: String in DB.data().skills:
		if int(DB.skill(k).b) >= 0: assert_true(k in known or DB.skill(k).get("ex", "") in known, k)
		assert_true(Icons.has(DB.skill(k).ic), "%s has a picture" % k)
	for k: String in DB.data().traits: assert_true(Icons.has(DB.trait_def(k).ic), "%s has a picture" % k)

func test_taking_the_points_back_loses_none() -> void:
	var c := Campaign.create()
	c.data.hero.sp = 5
	for k in ["v1", "v2", "c1"]: assert_true(c.learn(k), k)
	assert_eq(int(c.data.hero.sp), 2)
	c.unlearn_all()
	assert_eq([int(c.data.hero.sp), c.data.hero.skills], [5, []])

func test_a_company_picks_one_of_each_pair_and_pays_to_change() -> void:
	var c := Campaign.create()
	c.data.talents = 100
	var r: Dictionary = c.data.roster[0]
	r.lvl = 6; r.tr = []
	var tree := DB.drills(DB.unit(r.t).cls)
	assert_true(Campaign.drills_due(r))
	assert_true(c.teach(r, 0, tree[0][0]))
	assert_true(c.teach(r, 1, tree[1][1]))
	assert_eq(int(c.data.talents), 100, "the first choice is free")
	assert_false(Campaign.drills_due(r))
	assert_false(c.teach(r, 2, tree[2][0]), "not before level 9")
	assert_true(c.teach(r, 0, tree[0][1]))
	assert_eq([r.tr, int(c.data.talents)], [[tree[0][1], tree[1][1]], 100 - Campaign.RETRAIN])
	assert_false(c.teach(r, 0, tree[0][0]), "no money to change again")

func test_a_company_from_an_older_save_keeps_what_it_learned() -> void:
	var c := Campaign.create()
	var r: Dictionary = c.data.roster[0]
	r.lvl = 6; r.tr = ["surefoot", "medic"]     # given at random, before the pairs
	var had: Array = r.tr.duplicate()
	assert_false(Campaign.drills_due(r))
	assert_false(c.teach(r, 0, DB.drills(DB.unit(r.t).cls)[0][0]) and r.tr.size() > had.size())
	for k in had: assert_true(k in r.tr)

func test_the_commands_survive_a_save() -> void:
	var b := T.beach()
	b.skills = ["c1"]; b.mom = 4
	Commands.use(b, "press")
	var u := b.side_units("A")[1]
	u.wall = true; u.ready = 2; u.pinned = true
	var s = JSON.parse_string(JSON.stringify(b.to_dict()))
	var z: Battle = Battle.from_dict(s)
	assert_ne(Commands.why_not(z, "press"), "", "still used this turn")
	var x: Unit = z.unit_by_id(u.id)
	assert_eq([x.wall, x.ready, x.pinned], [true, 2, true])
