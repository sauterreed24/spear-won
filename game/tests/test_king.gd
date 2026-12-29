extends GutTest
## Alexander on the field: his charge, the seven he has left, the eighth, and the story going on without him.

func _beach(camp: Campaign = null) -> Battle:
	var b: Battle = Chapters.make("beach").build(camp if camp else Campaign.create(), 1.0, 7)
	b.auto = true
	b.start()
	return b

## an open field with the king at one end of a row and enemies standing in it
func _row(b: Battle, n: int) -> Dictionary:
	var k := King.unit(b)
	var foes: Array[Unit] = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	for u in b.units:
		if u != k and not u.hero and u.boss == "" and not u in foes.slice(0, n): b.remove_unit(u)
	for c in b.map.cells:
		for dir in 6:
			var line: Array[Cell] = []
			var x := c
			for i in 6:
				x = King._next(b, x, dir)
				if x == null or x.edge or not DB.is_open(x.t): break
				line.append(x)
			if line.size() < 6 or c.edge or c.cost() >= 4 or b.unit_at(c) or line.any(func(q: Cell) -> bool: return b.unit_at(q) != null): continue
			b.place_unit(k, c)
			for i in n: b.place_unit(foes[i], line[i + 1])
			return {"line": line, "foes": foes.slice(0, n)}
	return {}

func test_he_is_there_in_every_story_battle() -> void:
	for key in ["beach", "eryxA", "eryxB", "halycus", "lily", "landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]:
		var c := Campaign.create()
		for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
		var b: Battle = Chapters.make(key).build(c, 1.0, 3)
		assert_not_null(King.unit(b), key)
		assert_eq(b.cost(King.unit(b)), 0)
		assert_lt(HexMap.dist(King.unit(b), b.hero_of("A")), 4)
		assert_eq(T.invariants(b), [])

func test_he_goes_through_everyone_in_the_line() -> void:
	var b := _beach()
	var r := _row(b, 3)
	var L: Dictionary = King.lines(b).get(r.line[4].i, {})
	assert_eq(L.hits.size(), 3)
	var fc := King.forecast(b, L)
	var hp := {}
	for u: Unit in r.foes: hp[u.id] = u.hp
	var khp := King.unit(b).hp
	assert_true(King.charge(b, r.line[4]))
	assert_eq(b.hex_of(King.unit(b)), r.line[4])
	assert_eq(King.unit(b).hp, khp, "nobody strikes back")
	for f: Dictionary in fc:
		var u := b.unit_by_id(f.id)
		var took: float = hp[f.id] - u.hp
		assert_true(took >= minf(hp[f.id], f.dmg * 0.9) and took <= f.dmg * 1.1 + 1, "the forecast is honest: %s for %s" % [took, f.dmg])
	assert_eq(King.why_not(b), "He has charged once today")
	assert_false(King.charge(b, r.line[4]))

func test_ground_stops_him() -> void:
	var b := _beach()
	var r := _row(b, 1)
	r.line[2].t = "forest"
	assert_false(King.lines(b).has(r.line[3].i))

func test_seven_and_the_count() -> void:
	var c := Campaign.create()
	for n in 3:
		var b := _beach(c)
		assert_eq(int(b.king.left), 7 - n)
		b.king.used = true
		King.settle(c, b)
	assert_eq(int(King.of(c).charges), 4)
	assert_eq(King.of(Campaign.from_json(c.to_json())).charges, 4)

func test_the_eighth_kills_him_and_the_battle_goes_on() -> void:
	var c := Campaign.create()
	King.of(c).charges = 0
	var b := _beach(c)
	var r := _row(b, 2)
	assert_true(King.fatal(b))
	assert_true(King.charge(b, r.line[3]))
	assert_null(King.unit(b))
	assert_true(b.king.dead)
	assert_eq(b.king.how, "eighth")
	assert_true(b.hero_of("A").alive())
	assert_false(b.end_text.contains("king"))
	King.settle(c, b)
	assert_true(c.flag("kingDead"))
	c.data.ch = 1
	var after: Battle = Chapters.make("eryxA").build(c, 1.0, 7)
	var with_him: Battle = Chapters.make("eryxA").build(Campaign.create(), 1.0, 7)
	assert_null(King.unit(after))
	assert_eq(after.hero_of("A").mor_max, with_him.hero_of("A").mor_max - King.CEILING)
	after.auto = true
	after.start()
	var bot := Bot.new(after)
	for i in 3:
		if after.over: break
		bot.turn(); after.end_player_turn()
	assert_eq(T.invariants(after), [])

func test_struck_down_he_is_carried_off_and_it_costs_him_two() -> void:
	var c := Campaign.create()
	var b := _beach(c)
	b.apply_damage(King.unit(b), 999, b.side_units("B")[0])
	assert_null(King.unit(b))
	assert_false(b.king.dead)
	assert_true(b.king.out)
	assert_eq(T.invariants(b), [])
	assert_eq(King.tidy(JSON.parse_string(JSON.stringify(b.king))), b.king)
	b.king.used = true
	King.settle(c, b)
	assert_eq(int(King.of(c).charges), 4)
	assert_eq(King.of(c).spent.size(), 3)
	assert_true(King.of(c).alive)

func test_with_one_left_it_kills_him() -> void:
	var c := Campaign.create()
	King.of(c).charges = 2
	var b := _beach(c)
	b.king.used = true
	b.apply_damage(King.unit(b), 999, b.side_units("B")[0])
	assert_true(b.king.dead)

func test_cut_down_the_army_grieves() -> void:
	var c := Campaign.create()
	King.of(c).charges = 1
	var b := _beach(c)
	for u in b.side_units("A"): u.mor = 90.0
	b.apply_damage(King.unit(b), 999, b.side_units("B")[0])
	assert_true(b.king.dead)
	assert_eq(b.king.how, "cut down")
	for u in b.side_units("A"): assert_lt(u.mor, 70.0)
	assert_false(b.over)

func test_a_battle_lost_never_cost_him_anything() -> void:
	var c := Campaign.create()
	var b := _beach(c)
	b.king.used = true; b.king.dead = true
	assert_true(King.of(c).alive)
	assert_eq(int(King.of(c).charges), 7)

func test_old_campaigns_have_all_seven() -> void:
	var c := Campaign.create()
	var o: Dictionary = JSON.parse_string(c.to_json())
	o.erase("king")
	assert_eq(int(King.of(Campaign.from_json(JSON.stringify(o))).charges), 7)

func test_he_does_nothing_unless_told() -> void:
	var b := _beach()
	var at := b.hex_of(King.unit(b))
	b.end_player_turn()
	assert_eq(b.hex_of(King.unit(b)), at)

func test_his_charge_is_worth_more_than_his_everyday_blow() -> void:
	var b := _beach(Campaign.create())
	var k := King.unit(b)
	var foe: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")[0]
	for n in b.map.neighbors(b.hex_of(foe)):
		if n.edge or b.unit_at(n): continue
		var rear: int = b.calc(k, foe, n, false).dmg
		assert_gt(King._blow(b, k, foe), rear, "from %d,%d" % [n.q, n.r])

func test_he_can_charge_after_a_march() -> void:
	var b := _beach(Campaign.create())
	King.unit(b).moved_now = true
	assert_ne(King.why_not(b), "He charges from where he starts the turn")
