extends GutTest
## Enemy captains who get away and come back (docs/r22-the-funeral-games.md, section 6, and 13's tests 3, 6 and 7)

const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _camp(ch: int) -> Campaign:
	var c := Campaign.create()
	c.data.ch = ch
	c.data.wears = "menon"
	c.data.rivals.seleucus.bone = 0
	return c

func _battle(key: String, c: Campaign = null, s := 5) -> Battle:
	var b := Chapters.make(key).build(c if c else _camp(AT[key]), 1.0, s)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _cap(b: Battle) -> Unit:
	for u in b.units: if u.cap != "" and u.boss == "": return u
	return null

func _foot(b: Battle) -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return Rivals.yours(u) and u.cls in Commands.FOOT and u.rng.y <= 1 and not u.hero)

## the captain on open ground with room all round him and nobody near. Returns the hexes beside him in order
func _alone(b: Battle, d: Unit) -> Array[Cell]:
	for h in b.map.cells:
		if h.edge or b.unit_at(h) or b.nearest_dist(h, b.units.filter(func(o: Unit) -> bool: return o.alive() and o != d)) < 4: continue
		var out: Array[Cell] = []
		for dir in 6:
			var n := b.map.hex_at(h.q + HexMap.DIRS[dir].x, h.r + HexMap.DIRS[dir].y)
			if n and not n.edge and b.step_cost(d, n) < 99 and n.cost() <= 2: out.append(n)
		if out.size() < 6: continue
		b.place_unit(d, h)
		return out
	return []

# ------------------------------------------------------------------ 7. the way out

func test_two_on_opposite_sides_shut_him_in() -> void:
	for key: String in ["halycus", "lily", "landing"]:
		var b := _battle(key)
		var d := _cap(b)
		var ring := _alone(b, d)
		assert_eq(ring.size(), 6, key)
		var men := _foot(b)
		assert_false(Captains.shut_in(b, d), "nobody near")
		b.place_unit(men[0], ring[0])
		assert_false(Captains.shut_in(b, d), "one side is open")
		b.place_unit(men[1], ring[1])
		assert_false(Captains.shut_in(b, d), "two side by side leave a way out")
		b.place_unit(men[1], ring[3])
		assert_true(Captains.shut_in(b, d), "nowhere to go")
		men[1].routed = true
		assert_false(Captains.shut_in(b, d), "men who are running stop nobody")
		assert_true(Captains.shut_in(b, d, men[1], ring[3]), "but the one about to strike counts from where he'll stand")

func test_the_ground_shuts_him_in_and_his_friends_dont() -> void:
	var b := _battle("halycus")
	var d := _cap(b)
	var ring := _alone(b, d)
	var men := _foot(b)
	b.place_unit(men[0], ring[0])
	for i: int in [2, 3, 4]: ring[i].t = "cliff" if DB.data().terrain.has("cliff") else "wall"
	assert_true(Captains.shut_in(b, d), "a wall behind him")
	for i: int in [2, 3, 4]: ring[i].t = "plain"
	var mates := b.side_units("B").filter(func(u: Unit) -> bool: return u != d and u.boss == "")
	for i in 3: b.place_unit(mates[i], ring[2 + i])
	assert_false(Captains.shut_in(b, d), "his own men let him through")

func test_the_same_rule_in_a_war() -> void:
	var b := War.create("mac", "car", "m", 1.0, 77)
	var d: Unit = null
	for u in b.side_units("B"): if u.boss == "" and u.cls in Commands.FOOT: d = u; break
	var ring := _alone(b, d)
	assert_eq(ring.size(), 6)
	var men := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
	b.place_unit(men[0], ring[1])
	assert_false(Captains.shut_in(b, d))
	b.place_unit(men[1], ring[4])
	assert_true(Captains.shut_in(b, d))
	# and a captain of the war's is taken by it too
	var c := WarCaptains._new(b.scenario as War)
	WarCaptains._seat(b.scenario as War, c, d)
	d.mor = 1.0
	b.apply_damage(d, 5.0, men[0])
	assert_eq(c.at, "yours")

func test_he_is_taken_or_gets_away_and_once_taken_stays_so() -> void:
	for shut: bool in [false, true]:
		var b := _battle("halycus")
		var d := _cap(b)
		var ring := _alone(b, d)
		var men := _foot(b)
		b.place_unit(men[0], ring[0])
		if shut: b.place_unit(men[1], ring[3])
		d.mor = 1.0
		b.apply_damage(d, 5.0, men[0])
		assert_true(d.routed)
		assert_eq(Captains.of(b, d.cap).out, "taken" if shut else "away")
		# whatever happens to his men after that, it stands
		if shut: b.remove_unit(men[1])
		else: b.place_unit(men[1], ring[3])
		assert_eq(Captains.words(b, men[0], d, b.forecast(men[0], d), b.hex_of(men[0])), "")
		b.apply_damage(d, 999.0, men[0])
		assert_eq(Captains.of(b, d.cap).out, "taken" if shut else "away")
		assert_eq(b.units.filter(func(u: Unit) -> bool: return u.leaves > 0).size(), 1)

func test_a_captain_is_one_leaf_either_way() -> void:
	for shut: bool in [false, true]:
		var b := _battle("halycus")
		var d := _cap(b)
		var ring := _alone(b, d)
		var men := _foot(b)
		b.place_unit(men[0], ring[0])
		if shut: b.place_unit(men[1], ring[3])
		d.hp = 1.0
		b.attack(men[0], d)
		assert_eq(men[0].leaves, 1)

func test_the_pursuit_can_catch_him() -> void:
	var b := _battle("halycus")
	var d := _cap(b)
	d.mor = 1.0
	b.apply_damage(d, 5.0, null)
	assert_eq(Captains.of(b, d.cap).out, "away")
	Army.hit(b, "B", 200, "test")
	b.check_end()
	assert_true(Pursuit.asking(b))
	b.pursuit.k = "ride"; b.pursuit.stage = "run"; b.phase = "player"
	assert_eq(Captains.words(b, _foot(b)[0], d, b.forecast(_foot(b)[0], d), b.hex_of(_foot(b)[0])) if d.alive() else "", "This takes %s." % Captains.name_of(b, d))
	b.attack(_foot(b)[0], d)
	assert_eq(Captains.of(b, d.cap).out, "taken")
	assert_eq(Captains.settle(b.scenario.camp, b)[0].fate, "taken")
	assert_eq(Captains.record(b.scenario.camp, d.cap).fate, "taken")

# ------------------------------------------------------------------ 6. the forecast's line

func test_the_forecast_never_lies_about_him() -> void:
	var n := {"away": 0, "taken": 0, "": 0}
	for i in 220:
		var b := _battle(["halycus", "lily", "landing"][i % 3], null, 700 + i)
		var d := _cap(b)
		var ring := _alone(b, d)
		if ring.size() < 6: continue
		var men := _foot(b)
		var x := i % 6
		b.place_unit(men[0], ring[x])
		if i % 4: b.place_unit(men[1], ring[(x + [0, 3, 2, 1][i % 4]) % 6])
		d.hp = [5.0, d.maxhp * 0.5][i / 4 % 2]
		d.mor = [100.0, 3.0, 60.0][i % 3]
		var f := b.forecast(men[0], d)
		var says := Captains.words(b, men[0], d, f, b.hex_of(men[0]))
		assert_true(b.stakes(men[0], d, b.hex_of(men[0]), f).says.has(says) or says == "")
		b.attack(men[0], d)
		var out := str(Captains.of(b, d.cap).out)
		n[out] += 1
		if out == "":
			assert_true(says == "" or says.begins_with("If they break: "), "seed %d: it said so for certain and they stood" % i)
			continue
		assert_eq(says.trim_prefix("If they break: ").to_lower(), "himilco gets away." if out == "away" else "nowhere to run. this takes himilco.", "seed %d" % i)
		assert_true("Himilco" in says)
	gut.p(n)
	assert_gt(n.away, 30)
	assert_gt(n.taken, 30)

# ------------------------------------------------------------------ who comes, and when

func test_one_to_a_battle_and_never_a_general() -> void:
	for key: String in AT:
		var b := _battle(key)
		var caps := b.units.filter(func(u: Unit) -> bool: return u.cap != "")
		# Rome has nobody of the sort, and two consuls
		if key == "forks":
			assert_eq(caps.size(), 0)
			assert_eq(b.units.filter(func(u: Unit) -> bool: return u.side == "B" and u.boss != "").size(), 2)
			continue
		if key in ["luceria", "vesuvius", "rome"]:
			assert_eq(caps.size(), 0)
			continue
		assert_eq(caps.size(), 1, key)
		assert_eq(b.units.filter(func(u: Unit) -> bool: return u.side == "B" and u.boss != "").size(), 1, key)
		assert_eq(caps[0].cap, "ailymas" if key == "eryxA" else "himilco")
		assert_false(caps[0].hid, key)
		assert_eq(caps[0].boss, "ailymas" if key == "eryxA" else "")
	assert_null(_cap(T.beach()))

func test_a_company_of_his_is_fuller_and_carries_his_name() -> void:
	var c := _camp(2)
	var b := _battle("halycus", c)
	var d := _cap(b)
	assert_true(d.name.begins_with("Himilco's "))
	c.data.captains = null
	var was := _battle("halycus", c).unit_by_id(d.id)
	assert_almost_eq(d.maxhp / float(was.maxhp), Captains.FULLER, 0.02)

func _over(c: Campaign, b: Battle, won := true) -> Array:
	b.over = true; b.won = won
	return Captains.settle(c, b)

func test_the_ones_who_get_away_come_back() -> void:
	var c := _camp(1)
	var b := _battle("eryxA", c)
	b.unit_by_id(int(b.scenario.state.boss)).hurt = {"flank": 30.0, "missile": 10.0}
	var got := _over(c, b)
	assert_eq(got[0].fate, "free")
	assert_eq(_over(c, b), [], "once")
	c.data.ch = 2
	b = _battle("halycus", c)
	assert_eq(_cap(b).cap, "himilco", "a new man, with nobody due")
	_cap(b).hurt = {"missile": 40.0}
	_over(c, b)
	c.data.ch = 3
	c = Campaign.from_json(c.to_json())
	b = _battle("lily", c)
	var d := _cap(b)
	assert_eq(d.cap, "ailymas", "the first one back")
	assert_eq(d.trick, ["flank"])
	assert_eq(Captains.arrival(b.scenario).size(), 1)
	assert_eq(Captains.card(b, d).tricks.size(), 1)
	assert_eq(Captains.card(b, d).face, "ailymas|4", "a scar on the side we came from")
	d.hurt = {"flank": 90.0, "charge": 20.0}
	_over(c, b)
	c.data.ch = 4
	b = _battle("landing", c)
	assert_eq(_cap(b).cap, "himilco")
	assert_eq(_cap(b).trick, ["missile"])
	Captains.of(b, "himilco").out = "taken"
	_over(c, b)
	c.data.ch = 5
	b = _battle("tunis", c)
	assert_eq(_cap(b).cap, "ailymas")
	assert_eq(_cap(b).trick, ["flank", "charge"], "he had an answer to the side already")
	_over(c, b)
	c.data.ch = 6
	assert_eq(_cap(_battle("byrsa", c)).cap, "adherbal", "the next new man, with Himilco a prisoner")

func test_after_a_retreat_he_is_there_at_once() -> void:
	var c := _camp(2)
	c.data.captains = [{"id": "ailymas", "name": "Ailymas", "face": "", "scar": 1, "tricks": ["charge"], "met": 1, "by": "", "by_n": "", "last": "charge", "back": 3, "fate": "free"}]
	_over(c, _battle("halycus", c), false)
	c.data.ch = 3
	c.data.last_retreat = 2
	assert_eq(_cap(_battle("lily", c)).cap, "himilco", "before the man who was due")

func test_when_everybody_has_been_taken_nobody_leads() -> void:
	var c := _camp(6)
	for p: Dictionary in Captains.NEW: c.data.captains.append({"id": p.id, "name": p.name, "face": "", "scar": 0, "tricks": [], "met": 2, "by": "", "by_n": "", "last": "", "back": 4, "fate": "taken"})
	assert_null(_cap(_battle("byrsa", c)))
	c.data.captains[1].fate = "free"
	c.data.captains[1].back = 7
	assert_eq(_cap(_battle("byrsa", c)).cap, "adherbal", "the one who's left comes early")

# ------------------------------------------------------------------ the tricks

func test_every_trick_does_what_his_card_says() -> void:
	var b := _battle("halycus")
	var d := _cap(b)
	var ring := _alone(b, d)
	var u: Unit = _foot(b)[0]
	b.place_unit(u, ring[0])
	d.facing = 3
	var mate: Unit = b.side_units("B").filter(func(o: Unit) -> bool: return o != d and o.boss == "")[0]
	var plain := b.calc(u, d, ring[0], false).dmg as int
	assert_eq(b.calc(u, d, ring[0], false).flank, 2)
	d.trick = ["flank"]
	assert_eq(b.calc(u, d, ring[0], false).dmg, plain, "not without a friend")
	b.place_unit(mate, ring[3])
	var with := b.calc(u, d, ring[0], false)
	assert_true(with.mods.any(func(m: Array) -> bool: return m[0] == "Himilco has a friend beside him"))
	d.trick = []
	assert_almost_eq(with.dmg * b.side_worth(d, 2), float(b.calc(u, d, ring[0], false).dmg), 2.0)
	# missiles
	var shot: int = b.calc(u, d, ring[0], true).dmg
	d.trick = ["missile"]
	assert_almost_eq(b.calc(u, d, ring[0], true).dmg * 2.0, float(shot), 2.0)
	# a grudge
	d.trick = ["grudge"]
	Captains.of(b, d.cap).by = Captains.key_of(b, u)
	assert_true(b.calc(d, u, b.hex_of(d), false).mods.any(func(m: Array) -> bool: return m[0] == "Himilco remembers them"))
	assert_false(b.calc(d, _foot(b)[1], b.hex_of(d), false).mods.any(func(m: Array) -> bool: return m[0] == "Himilco remembers them"))
	# taken, he has nothing left to teach them
	Captains.of(b, d.cap).out = "taken"
	assert_false(b.calc(d, u, b.hex_of(d), false).mods.any(func(m: Array) -> bool: return m[0] == "Himilco remembers them"))

func test_his_men_brace_on_every_turn_of_ours() -> void:
	var c := _camp(2)
	c.data.captains = [{"id": "himilco", "name": "Himilco", "face": "", "scar": 1, "tricks": ["charge"], "met": 0, "by": "", "by_n": "", "last": "charge", "back": 2, "fate": "free"}]
	var b := _battle("halycus", c)
	assert_true(_cap(b).alive() and _cap(b).braced)
	for i in 3:
		if _cap(b).alive() and not _cap(b).routed: assert_true(_cap(b).braced, "turn %d" % b.turn)
		b.end_player_turn()

func test_he_learns_from_what_hurt_him_most() -> void:
	var b := _battle("halycus")
	var d := _cap(b)
	var men := _foot(b)
	var ring := _alone(b, d)
	b.place_unit(men[0], ring[0])
	b.apply_damage(d, 5.0, men[0], 1)
	assert_eq(d.hurt, {"flank": 5.0})
	men[0].charged = true
	b.apply_damage(d, 9.0, men[0])
	men[0].charged = false
	b.apply_damage(d, 2.0, men[0])
	assert_eq(Captains.learns(b, d).k, "charge")
	b.apply_damage(d, 12.0, men[0])
	var x := Captains.learns(b, d)
	assert_eq(x.k, "grudge")
	assert_eq(x.by, men[0].rec.uid)

func test_he_gives_his_name_and_has_a_last_word() -> void:
	var b := _battle("halycus")
	var l := Captains.arrival(b.scenario)
	assert_eq(l.size(), 1)
	assert_eq(l[0].t, GamesTalk.CAPTAINS.himilco.meet)
	assert_eq(Captains.arrival(_battle("eryxA").scenario), [], "Ailymas has said his piece")
	b.take_events()
	var d := _cap(b)
	d.mor = 1.0
	b.apply_damage(d, 5.0, _foot(b)[0])
	assert_eq(b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "word" and e.id == d.id and e.n == "Himilco").size(), 1)

func test_he_goes_through_a_save_and_every_line_is_there() -> void:
	var c := _camp(4)
	for k: String in Captains.TRICKS:
		for id: String in ["ailymas", "himilco", "adherbal", "maharbal", "carthalo"]:
			for by: String in ["menon", "u1"]:
				var p := Captains._known(id)
				c.data.captains = [{"id": id, "name": p.name, "face": "", "scar": 1, "tricks": [k], "met": 2, "by": by, "by_n": "Menon", "last": k, "back": 4, "fate": "free"}]
				var sc := Chapters.make("landing")
				sc.build(c, 1.0, 4)
				assert_eq(Captains.arrival(sc).size(), 1)
				assert_false(":" in Captains.arrival(sc)[0].t)
	var b := _battle("landing", c)
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.data.roster, c.data.hero)
	b2.scenario.camp = c
	assert_eq(Captains.card(b2, _cap(b2)), Captains.card(b, _cap(b)))
	for i in 2:
		b.end_player_turn(); b2.auto = true; b2.end_player_turn()
	assert_eq(b2.units.map(func(u: Unit) -> Array: return [u.id, roundi(u.hp), u.q, u.r]), b.units.map(func(u: Unit) -> Array: return [u.id, roundi(u.hp), u.q, u.r]))

func test_a_man_who_won_didnt_run() -> void:
	var c := _camp(2)
	var out := _over(c, _battle("halycus", c), false)
	assert_eq(out.size(), 1)
	assert_string_contains(out[0].says, "has the field")
	var m: Dictionary = c.data.captains[0]
	assert_true(m.beat)
	assert_eq(int(m.ran), 0)
	c.data.ch = 3
	assert_true(GamesTalk.captain(c, m, "back").t in GamesTalk.CAPTAIN_ANY.beat)
	m.beat = false; m.ran = 2
	assert_false(GamesTalk.captain(c, m, "back").t in GamesTalk.CAPTAIN_ANY.beat)
