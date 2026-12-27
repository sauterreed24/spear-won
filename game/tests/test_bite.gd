extends GutTest
## A good move has to be worth making: a blow from the side or the rear takes a bite you can see, the plan's guard only
## covers the front, and what the page after the battle says agrees with what was on the screen.

const T := preload("res://tests/helpers.gd")
const KEYS := {"halycus": 2, "lily": 3, "landing": 4, "tunis": 5}

func _built(key: String, seed_v := 7) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = KEYS[key]
	var b := Chapters.make(key).build(c, 1.0, seed_v)
	b.auto = true
	b.start()
	b.take_events()
	return b

## one of ours and one of theirs side by side on open ground, with room all round
func _pair(b: Battle, u: Unit, d: Unit) -> void:
	for h in b.map.cells:
		if h.cost() > 1 or h.edge or b.nearest_dist(h, b.units.filter(func(o: Unit) -> bool: return o.alive() and o != u and o != d)) < 4: continue
		for n in b.map.neighbors(h):
			if n.cost() > 1 or n.edge or b.unit_at(n): continue
			b.place_unit(u, h)
			b.place_unit(d, n)
			return

func _turned(u: Unit, d: Unit, flank: int) -> void:
	d.facing = (HexMap.dir_to(d, u) + [0, 2, 3][flank]) % 6

## (what share of a full company that is in a real campaign, with the levels men have by then, is counted by story_probe.sh: a
## quarter or more from the rear by the right troops)
func test_from_the_side_and_the_rear_it_bites_far_deeper_than_head_on() -> void:
	var n := 0
	for key: String in KEYS:
		var b := _built(key)
		for a in b.side_units("A"):
			if a.wing != "" or a.king or a.rng.y > 1: continue
			a.atk *= 5        # big enough that rounding doesn't hide it
			for d in b.side_units("B"):
				if d.boss != "" or d.cls in ["siege", "ele"] or d.hid: continue
				_pair(b, a, d)
				var got := []
				for flank in 3:
					_turned(a, d, flank)
					var f := b.calc(a, d, b.hex_of(a), false)
					assert_eq(int(f.flank), flank)
					got.append(float(f.dmg))
				if got[0] < 12: continue        # too small to tell from the rounding
				n += 1
				assert_gt(got[1], got[0] * 1.4, "%s on %s" % [a.name, d.name])
				assert_gt(got[2], got[0] * 2.0, "%s on %s" % [a.name, d.name])
	gut.p(n)
	assert_gt(n, 60)

func test_the_plans_guard_faces_one_way() -> void:
	var b := _built("halycus")
	var d: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return Plan.steadies(b, u) and u.cls in Commands.FOOT)[0]
	var u: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o.wing == "" and not o.king and not o.hero and o.cls in Commands.FOOT and o.rng.y <= 1)[0]
	_pair(b, u, d)
	for flank in 3:
		_turned(u, d, flank)
		var f := b.calc(u, d, b.hex_of(u), false)
		assert_eq(int(f.flank), flank)
		assert_eq(f.guard, flank == 0, "only the front")

func test_a_marshal_on_the_wing_brings_out_more_of_them() -> void:
	for key: String in KEYS:
		var b := _built(key)
		var more: int = Rivals.BROUGHT[KEYS[key]][1]
		assert_gt(more, 0)
		assert_gt(b.side_units("B").filter(func(u: Unit) -> bool: return u.t == Retreat.MORE[KEYS[key]]).size(), more - 1, key)
		assert_eq(T.invariants(b), [], key)
		for u in b.side_units("B"): assert_true(b.hex_of(u) != null and (u.hid or b.unit_at(b.hex_of(u)) == u), "%s: %s stands somewhere of his own" % [key, u.name])

func test_the_page_tells_your_own_losses_from_your_allies() -> void:
	var b := _built("halycus")
	assert_eq(Campaign.losses(b), "You lost [b]none[/b] of your own companies.")
	for u: Unit in Rivals.men(b): b.apply_damage(u, 9999.0, null)
	b.apply_damage(b.side_units("A").filter(func(u: Unit) -> bool: return u.rec is Dictionary and not u.hero)[0], 9999.0, null)
	assert_eq(Campaign.losses(b), "You lost [b]1[/b] of your own companies and [b]2[/b] of your allies'.")
	assert_eq(b.lost, 3)

func test_the_camp_can_say_what_being_struck_down_cost_the_king() -> void:
	var c := Campaign.create()
	c.data.ch = 2
	assert_eq(King.toll(c), {})
	assert_eq(King.toll_words(c), "")
	for x: Array in [[["eryx"], 1, false], [["eryx", "eryx"], 2, true], [["beach", "eryx", "eryx", "eryx"], 3, true]]:
		King.of(c).spent = x[0]
		King.of(c).charges = 7 - x[0].size()
		var t := King.toll(Campaign.from_json(c.to_json()))
		assert_eq([t.cost, t.struck, t.left], [x[1], x[2], 7 - x[0].size()])
	assert_eq(King.toll_words(c), "The king was struck down at Eryx and carried off. That took two charges out of him, and the one he made took another.")
