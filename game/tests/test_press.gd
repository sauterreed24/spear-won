extends GutTest
## Men struck hand to hand from more than one side in the same turn give way: harder blows and less heart for every side
## after the first, for both armies. Both of them know it and go for it.

func _battle(key := "halycus") -> Battle:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, 11)
	b.auto = true
	b.start()
	b.events.clear()
	return b

## one company of theirs (or ours) alone on open ground with foot of the other side on `n` hexes round it, spread out
func _ring(n: int, victim := "B") -> Dictionary:
	var b := _battle()
	var other := Army.other(victim)
	var foot := func(u: Unit) -> bool: return u.cls in ["heavy", "spear"] and u.boss == "" and not u.hero and not u.king
	var d: Unit = b.side_units(victim).filter(foot)[0]
	var by: Array = b.side_units(other).filter(foot)
	# (copies, where that side hasn't enough foot of its own)
	while by.size() < n: by.append(b.mk_unit("libyan" if other == "B" else "hypaspist", other, b.map.at(1, 1).q, b.map.at(1, 1).r) if b.unit_at(b.map.at(1, 1)) == null else null)
	for h in b.map.cells:
		if not DB.is_open(h.t) or h.edge: continue
		var around := b.map.neighbors(h)
		if around.size() < 6 or around.any(func(c: Cell) -> bool: return not DB.is_open(c.t) or b.unit_at(c) != null) or b.unit_at(h) != null: continue
		for u in b.side_units("A") + b.side_units("B"):
			if u != d and not u in by.slice(0, n) and HexMap.dist(u, h) <= 3: around = []; break
		if around.is_empty(): continue
		b.place_unit(d, h)
		d.facing = HexMap.dir_to(h, around[0])
		for i in n: b.place_unit(by[i], around[i * 2])
		return {"b": b, "d": d, "by": by.slice(0, n)}
	return {}

func test_the_second_and_third_side_count_for_more() -> void:
	for victim: String in ["B", "A"]:
		var x := _ring(3, victim)
		var b: Battle = x.b
		var d: Unit = x.d
		d.maxhp = 900; d.hp = 900.0
		Plan.end(b)      # his plan guards the front and nothing else, and that is measured in test_bite
		for i in 3: x.by[i].atk *= 5      # big enough that rounding doesn't hide it
		for i in 3:
			var a: Unit = x.by[i]
			d.facing = HexMap.dir_to(b.hex_of(d), b.hex_of(a))      # met from the front, so only the sides are measured
			var was: int = d.sides
			var f := b.forecast(a, d)
			d.sides = 0
			var plain := b.forecast(a, d)
			d.sides = was
			assert_eq(int(f.a.press), i, victim)
			assert_eq(int(plain.a.press), 0)
			assert_almost_eq(float(f.a.dmg) / plain.a.dmg, 1.0 + Battle.PRESS * i, 0.08)
			assert_eq(f.a.mods.any(func(m: Array) -> bool: return str(m[0]) == ["", "Struck from two sides", "Struck from three sides"][i]), i > 0, "the forecast says so")
			assert_almost_eq(b.dread(d, 10, a, 0, i) - b.dread(d, 10, a, 0, 0), Battle.PRESS_HEART * i * (0.65 if d.has_tr("steady") else 1.0), 0.01)
			b.attack(a, d)
		assert_eq(d.sides & ~63, 0)

func test_the_same_side_twice_is_one_side_and_it_is_over_with_the_turn() -> void:
	var x := _ring(2)
	var b: Battle = x.b
	b.attack(x.by[0], x.d)
	assert_eq(b.pressed(x.d, b.hex_of(x.by[0])), 0)
	assert_eq(b.pressed(x.d, b.hex_of(x.by[1])), 1)
	var o := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), [])
	assert_eq(o.unit_by_id(x.d.id).sides, x.d.sides, "a save remembers it")
	b.start_turn("A")
	assert_eq(b.pressed(x.d, b.hex_of(x.by[1])), 0)

func test_locked_shields_have_no_sides_and_arrows_dont_count() -> void:
	var x := _ring(2)
	var b: Battle = x.b
	b.attack(x.by[0], x.d)
	x.d.wall = true
	assert_eq(int(b.forecast(x.by[1], x.d).a.press), 0)
	x.d.wall = false; x.d.loose = true
	assert_eq(int(b.forecast(x.by[1], x.d).a.press), 0)
	x.d.loose = false
	assert_eq(int(b.calc(x.by[1], x.d, null, true).press), 0, "nor from a distance")
	assert_eq(int(b.calc(x.d, x.by[0], null, false, true).press), 0, "nor in striking back")
	var c := _ring(2)
	var bow: Unit = c.b.side_units("A").filter(func(u: Unit) -> bool: return u.rng.y > 1)[0]
	for h in c.b.map.within(c.b.hex_of(c.d), 2):
		if HexMap.dist(h, c.d) == 2 and c.b.unit_at(h) == null and h.cost() < 99: c.b.place_unit(bow, h); break
	c.b.attack(bow, c.d)
	assert_eq(c.d.sides, 0)

func test_war_goes_by_its_old_rules() -> void:
	var x := _ring(2)
	x.b.attack(x.by[0], x.d)
	x.b.army = {}
	assert_eq(x.b.pressed(x.d, x.b.hex_of(x.by[1])), 0)

func test_both_sides_would_rather_finish_what_a_friend_began() -> void:
	for victim: String in ["B", "A"]:
		var x := _ring(2, victim)
		var b: Battle = x.b
		var u: Unit = x.by[1]
		var score := func() -> float:
			var f := b.forecast(u, x.d)
			return f.a.dmg + Army.worth(b, u, x.d, f)
		var cold: float = score.call()
		b.attack(x.by[0], x.d)
		assert_gt(score.call(), cold, victim)

func test_what_he_means_to_do_counts_the_sides_too() -> void:
	var b := _battle()
	b.turn = 3
	var h := b.hero_of("A")
	var near := b.free_near(b.hex_of(Plan.general(b)))
	var was := h.sides
	var x := b.danger_at(h, near)
	assert_gt(x.ids.size(), 1)
	assert_eq(h.sides, was, "asking changes nothing")
	b.compute_intent()
	for u in b.units: assert_eq(u.sides, 0)
