extends GutTest
## The Funeral Games: the marshal on the wing, the count, the half bones, and what the king makes of it
## (docs/r22-the-funeral-games.md, section 13)

const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _camp(ch: int, set_up := {}) -> Campaign:
	var c := Campaign.create()
	c.data.ch = ch
	c.data.wears = "menon"
	# (he starts with a debt to Seleucus that would be called in at the Tunis)
	c.data.rivals.seleucus.bone = 0
	c.data.merge(set_up, true)
	return c

func _battle(key: String, c: Campaign = null, s := 5) -> Battle:
	var b := Chapters.make(key).build(c if c else _camp(AT[key]), 1.0, s)
	b.auto = true
	b.start()
	b.take_events()
	return b

## one of ours, and an enemy on open ground beside him, with nothing else near
func _pair(b: Battle, u: Unit, d: Unit) -> void:
	for h in b.map.cells:
		if h.cost() > 2 or h.edge or b.unit_at(h) or b.nearest_dist(h, b.units.filter(func(o: Unit) -> bool: return o.alive() and o != u and o != d)) < 5: continue
		for n in b.map.neighbors(h):
			if n.cost() > 2 or n.edge or b.unit_at(n): continue
			b.place_unit(u, h)
			b.place_unit(d, n)
			return

func _mine(b: Battle) -> Unit: return b.side_units("A").filter(func(u: Unit) -> bool: return Rivals.yours(u) and u.cls in Commands.FOOT and u.rng.y <= 1 and not u.hero)[0]
func _foe(b: Battle) -> Unit: return b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and u.cls in Commands.FOOT and u.rng.y <= 1)[0]

## a mortal blow, struck as an order
func _breaks(b: Battle, u: Unit, d: Unit) -> void:
	d.hp = 1.0
	u.acted = false
	b.attack(u, d)
	b.take_events()

## a blow, and what Battle does after a man has been driven back (it asks Rivals.drove itself, and asking twice changes nothing)
func _blow(b: Battle, u: Unit, d: Unit) -> void:
	var was := b.hex_of(d)
	b.attack(u, d)
	if b.hex_of(d) != was: Rivals.drove(b, u, d, was)

## his company in trouble, an enemy on it, and one of yours at its other side, on open ground with nobody else near
func _spot(b: Battle, m: Unit, d: Unit, u: Unit, apart := 3) -> void:
	for h in b.map.cells:
		if h.cost() > 2 or h.edge or b.nearest_dist(h, b.units.filter(func(o: Unit) -> bool: return o.alive() and not o in [m, d, u])) < 4: continue
		var l := b.map.neighbors(h)
		if l.size() < 6 or l.any(func(c: Cell) -> bool: return c.cost() > 2 or c.edge or b.unit_at(c) != null and not b.unit_at(c) in [m, d, u]): continue
		var at := b.map.neighbors(h)[0]
		for c in l:
			if HexMap.dist(c, at) != mini(apart, 2) and apart < 3 or apart == 3 and HexMap.dir_diff(HexMap.dir_to(h, at), HexMap.dir_to(h, c)) != 3: continue
			b.place_unit(m, h); b.place_unit(d, at); b.place_unit(u, c)
			return

func _leaves(b: Battle) -> int: return b.units.reduce(func(n: int, u: Unit) -> int: return n + u.leaves, 0) + int(Rivals.of(b).his_x) + int(Rivals.of(b).my_x)

# ------------------------------------------------------------------ 1. the line is the move

func test_what_he_draws_is_what_he_does() -> void:
	var turns := {"perdiccas": 0, "craterus": 0, "seleucus": 0, "ptolemy": 0}
	var struck := turns.duplicate()
	var bent := 0
	for s in range(300, 340):
		for key: String in ["lily", "halycus", "tunis", "landing"]:
			var who: String = Rivals.WING[Campaign.CHAPTERS[AT[key]].id]
			if turns[who] >= 60: continue
			var b := _battle(key, null, s)
			var bot := Bot.new(b)
			while not b.over and b.turn < 14 and not Pursuit.on(b):
				bot.turn()
				if b.over or Pursuit.on(b): break
				var said := Rivals.plan(b)
				if said.size():
					turns[who] += 1
					b.take_events()
					var before := {}
					for id: int in said: if said[id].strike >= 0: before[id] = b.hex_of(b.unit_by_id(said[id].strike))
					await Rivals.move(b)
					var first := true
					for id: int in said:
						var u := b.unit_by_id(id)
						# (hurt enough by the answer to their blow, elephants bolt. That comes after the move he drew)
						if not u.alive() or u.routed or Bolting.out_of_hand(b, u): first = false; continue
						var go: Cell = said[id].back if said[id].back else said[id].go
						var t := b.unit_by_id(said[id].strike) if said[id].strike >= 0 else null
						if t: struck[who] += 1
						if b.hex_of(u) == go and (t == null or u.struck_t == b.turn and t.his_t == b.turn): first = false; continue
						# the second of them may find the first has already seen his man off or been thrown back. Nothing else excuses it
						if not first or (t and (not t.alive() or t.routed or b.hex_of(t) != before[id])): bent += 1
						else: fail_test("%s seed %d turn %d: %s was to go to %d,%d and is at %d,%d" % [key, s, b.turn, u.name, go.col, go.row, b.hex_of(u).col, b.hex_of(u).row])
						first = false
				if not b.over: await b.end_player_turn()
				b.take_events()
	gut.p([turns, struck, "the second had to think again ", bent])
	var all: int = turns.values().reduce(func(x: int, y: int) -> int: return x + y, 0)
	assert_gt(all, 199, "turns looked at")
	for who: String in turns: assert_gt(struck[who], 5, "%s strikes" % who)
	assert_lt(bent, all / 20)

## a wood or a hollow with men hidden in it is yours to find. He used to break a plan by stopping beside it
func test_he_never_breaks_a_plan_by_where_he_stops() -> void:
	var near := 0
	for x: Array in [["landing", "hammer"], ["lily", "reserve"], ["tunis", "reserve"], ["halycus", "hammer"], ["byrsa", "reserve"], ["eryxA", "hammer"]]:
		for s in 4:
			var b := _battle(x[0], null, 20 + s)
			if not x[1] in b.scenario.plans(): continue
			Plan.end(b)
			b.plan.used = []
			var p := Plan.lay(b, x[1], 1)
			if p.is_empty(): continue
			Plan.take(b, p)
			while not b.over and b.turn < 6 and Plan.live(b):
				var no := Plan.tender(b)
				if no.is_empty(): break      # (they have come out by themselves)
				var going := Rivals.plan(b)
				for id: int in going:
					var w: Dictionary = going[id]
					var to: Cell = w.back if w.back else w.go
					if HexMap.dist(to, b.map.cells[no.keys()[0]]) <= 6: near += 1
					assert_true(to == b.hex_of(b.unit_by_id(id)) or not no.has(to.i), "%s %d, turn %d" % [x[0], s, b.turn])
				b.end_player_turn()
				b.take_events()
	assert_gt(near, 5)

## asked twice about one field he says the same, and so he does when the battle has been saved and opened again
func test_the_line_is_the_same_after_a_save() -> void:
	var seen := 0
	var told := func(b: Battle) -> Array:
		var p := Rivals.plan(b)
		return p.keys().map(func(id: int) -> Array: return [id, p[id].go.i, p[id].strike, p[id].gate, p[id].back.i if p[id].back else -1])
	for x: Array in [["eryxB", 3], ["eryxB", 5], ["eryxB", 8], ["eryxA", 3], ["tunis", 2], ["halycus", 3], ["halycus", 6], ["byrsa", 3]]:
		var c := _camp(AT[x[0]])
		var b := _battle(x[0], c, x[1])
		while not b.over and b.turn < 12 and not Pursuit.on(b):
			Bot.new(b).turn()
			if b.over or Pursuit.on(b): break
			var drawn: Array = told.call(b)
			seen += drawn.size()
			b.wing_plan = []
			assert_eq(told.call(b), drawn, "%s %d, turn %d, asked again" % [x[0], x[1], b.turn])
			var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
			var y := Battle.from_dict(o, c.data.roster, c.data.hero)
			y.scenario.camp = c
			assert_eq(told.call(y), drawn, "%s %d, turn %d, after a save" % [x[0], x[1], b.turn])
			b.end_player_turn()
			b.take_events()
	assert_gt(seen, 60)

func test_the_plan_leaves_the_field_as_it_was() -> void:
	for key: String in ["lily", "halycus", "tunis", "byrsa"]:
		var b := _battle(key)
		b.turn = 5
		var was := JSON.stringify(b.to_dict())
		Rivals.plan(b)
		assert_eq(JSON.stringify(b.to_dict()), was, key)
		assert_eq(T.invariants(b), [])

func test_he_stands_somewhere_sensible_on_every_map() -> void:
	for key: String in AT:
		for who: String in Rivals.IDS if key == "byrsa" else [Rivals.WING[Campaign.CHAPTERS[AT[key]].id]]:
			var b := _battle(key, _camp(AT[key], {"wing": who}))
			assert_eq(Rivals.of(b).who, who)
			assert_eq(Rivals.men(b).size(), 2)
			assert_eq(T.invariants(b), [])
			if who == "ptolemy":
				for u in Rivals.men(b): assert_true(u.hid, "not here yet")
				b.turn = Rivals.COMES
				Rivals.turn(b, "A")
				assert_true(b.take_events().any(func(e: Dictionary) -> bool: return e.e == "spawn"))
				assert_eq(T.invariants(b), [])
			for u in Rivals.men(b):
				assert_true(u.alive(), "%s %s" % [key, u.name])
				assert_false(b.move_range(u).size() < 3, "%s: %s can move" % [key, u.name])
				assert_gt(b.nearest_dist(b.hex_of(u), b.side_units("B")), 1, "%s: %s starts clear" % [key, u.name])

# ------------------------------------------------------------------ 2. whose orders

func test_he_obeys_only_when_borrowed() -> void:
	var b := _battle("halycus")
	b.cp = 5
	for u in Rivals.men(b): assert_false(b.can_order(u), "his, not yours")
	b.start_turn("A")
	assert_true(Rivals.borrow(b))
	assert_eq(Rivals.bone(b, "craterus"), -1, "you owe him for it")
	var cp := b.cp
	for u in Rivals.men(b): assert_true(b.can_order(u)); assert_eq(b.cost(u), 0, "and they cost no command")
	b.finish_unit(Rivals.men(b)[0])
	assert_eq(b.cp, cp)
	assert_ne(Rivals.why_not_borrow(b), "", "once a battle")
	b.turn += 1
	for u in Rivals.men(b): u.acted = false; assert_false(b.can_order(u), "the turn after they're his again")

func test_he_cant_be_borrowed_when_you_owe_him() -> void:
	var c := _camp(2)
	c.data.rivals.craterus.bone = -1
	c.data.favour = {"ch": 2, "id": "", "ans": 0}
	var b := _battle("halycus", c)
	assert_eq(Rivals.why_not_borrow(b), "You owe Craterus already")
	assert_false(Rivals.borrow(b))

func test_he_leaves_the_spear_and_the_camps_alone() -> void:
	for key: String in ["lily", "halycus", "tunis"]:
		var b := _battle(key)
		b.turn = 5
		var u := Rivals.men(b)[1]
		var rg := b.move_range(u)
		for i: int in rg:
			if rg[i].h == b.hex_of(u): continue
			b.spear = {"i": i, "on": true}
			break
		if KingSpear.thrown(b): assert_false(RivalMind._ground(b, u).has(int(b.spear.i)), key)
		for s: String in b.army.camps: assert_false(RivalMind._ground(b, u).has(int(b.army.camps[s].i)), key)

# ------------------------------------------------------------------ 3. leaves

func test_a_leaf_for_each_company_and_the_general_is_one_of_them() -> void:
	var b := _battle("lily")
	var u := _mine(b)
	var d := _foe(b)
	_pair(b, u, d)
	_breaks(b, u, d)
	assert_eq(u.leaves, 1)
	assert_true(d.counted)
	Rivals.broke(b, d, u)
	assert_eq(u.leaves, 1, "once a company")
	var g := Army.general(b, "B")
	Rivals.broke(b, g, u)
	assert_eq(u.leaves, 2, "the general counts like anybody")
	assert_eq(Rivals.counts(b)[1], 2)
	assert_true(Rivals.of(b).log[-1].boss, "but he is written down")

func test_no_leaf_for_fire_panic_the_king_or_the_pursuit() -> void:
	var b := _battle("lily")
	var foes := b.side_units("B").filter(func(o: Unit) -> bool: return o.boss == "")
	b.apply_damage(foes[0], 9999.0, null)
	assert_eq(_leaves(b), 0, "nobody struck it")
	var king: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o.king)[0]
	b.apply_damage(foes[1], 9999.0, king)
	assert_eq(_leaves(b), 0, "the king isn't in the games")
	assert_true(foes[1].counted)
	b.army.broke = "B"
	b.apply_damage(foes[2], 9999.0, _mine(b))
	assert_eq(_leaves(b), 0, "running men count for nobody")

func test_the_general_goes_to_whoever_struck_him_last() -> void:
	var b := _battle("lily")
	var g := Army.general(b, "B")
	var u := _mine(b)
	g.struck_by = u.id
	Rivals.fell_with(b, g)
	assert_eq(u.leaves, 1)
	Rivals.fell_with(b, g)
	assert_eq(u.leaves, 1)

func test_first_to_the_spear_is_a_leaf_once() -> void:
	var b := _battle("lily")
	var u := _mine(b)
	Rivals.reached_spear(b, u)
	Rivals.reached_spear(b, u)
	assert_eq(u.leaves, 1)

func test_his_best_company_against_your_best() -> void:
	var b := _battle("lily")
	var l := b.side_units("A").filter(func(u: Unit) -> bool: return Rivals.yours(u))
	l[0].leaves = 2; l[1].leaves = 3
	Rivals.men(b)[0].leaves = 1; Rivals.men(b)[1].leaves = 2
	assert_eq(Rivals.counts(b), [2, 3], "neither side is added up")
	assert_eq(Rivals.best_of(b, "menon"), l[1])
	assert_eq(Rivals.leads(b), "menon")
	l[1].routed = true
	assert_eq(Rivals.counts(b), [2, 2], "a company that has run doesn't count")
	Rivals.men(b)[1].routed = true
	assert_eq(Rivals.counts(b), [1, 2], "his or yours")
	l[1].routed = false
	assert_eq(Rivals.counts(b), [1, 3], "until it rallies")

func test_the_words_under_the_count_say_what_it_is() -> void:
	var b := _battle("lily")
	var u := _mine(b)
	var m := Rivals.men(b)[0]
	Rivals._leaf(b, u, 2, "Gisgo's Guard")
	Rivals._leaf(b, m, 1, "Libyan Spearmen")
	Rivals.of(b).wears = "craterus"
	var t := Rivals.count_words(b)
	for x: String in ["Perdiccas has 1 and you have 2", "If it's level it's his", "Gisgo's Guard: +2", "Libyan Spearmen: +1", u.name, m.name]: assert_string_contains(t, x)
	Rivals.of(b).wears = "menon"
	assert_string_contains(Rivals.count_words(b), "If it's level it's yours")

func test_a_company_that_goes_down_takes_its_leaves_with_it_and_the_screen_hears() -> void:
	for mine: bool in [true, false]:
		var b := _battle("lily")
		var u: Unit = _mine(b) if mine else Rivals.men(b)[0]
		var other: Unit = b.side_units("A").filter(func(o: Unit) -> bool: return o != u and not o.hero and (Rivals.yours(o) if mine else Rivals.his(b, o)))[0]
		u.leaves = 3; other.leaves = 1
		b.take_events()
		b.apply_damage(u, 9999.0, _foe(b))
		var i := 1 if mine else 0
		assert_eq(Rivals.counts(b)[i], 1)
		var told := b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "leaf")
		assert_eq(told.size(), 1)
		assert_eq([int(told[0].id), int(told[0].n), told[0].count[i]], [u.id, -3, 1])

func test_left_to_it_costs_you() -> void:
	var b := _battle("lily")
	var m := Rivals.men(b)
	b.apply_damage(m[0], 9999.0, _foe(b))
	_pair(b, m[1], _foe(b))
	b.apply_damage(m[1], 9999.0, _foe(b))
	assert_eq(Rivals.bone(b, "perdiccas"), -1)

func test_his_men_are_in_trouble_under_two_thirds_or_wavering() -> void:
	var b := _battle("lily")
	var m := Rivals.men(b)[0]
	var d := _foe(b)
	_pair(b, m, d)
	assert_eq(Rivals.touches(b, d), "", "they're all right")
	m.hp = m.maxhp * 0.6
	assert_eq(Rivals.touches(b, d), "save")
	m.hp = m.maxhp
	m.mor = 29.0
	assert_eq(Rivals.touches(b, d), "save", "wavering, as their card says")
	m.routed = true
	assert_eq(Rivals.touches(b, d), "", "it's too late once they run")

func test_the_enemy_is_stiffer_with_a_marshal_about_and_so_are_his_late_men() -> void:
	var b := _battle("tunis")
	var k: float = Rivals.STIFF[5][1]
	assert_eq(Rivals.stiff(b), k)
	var h: float = Rivals.HEART[5][1]
	for u in b.side_units("B"): assert_eq(u.heart, h, u.name)
	var d := _foe(b)
	assert_lt(b.dread(d, 40.0, null), 40.0 * 0.45, "they stand more of a beating")
	var was := Army.bar(b)
	var come: int = b.scenario.coming().size()
	b.scenario.on_turn(5, "B")
	var late := b.side_units("B").filter(func(u: Unit) -> bool: return u.t == "iberian")
	assert_eq(late.size(), come)
	for u: Unit in late:
		assert_eq(u.heart, h)
		assert_almost_eq(u.maxhp / (Army.strength(u.t, u.lvl) * k), 1.0, 0.1)
	assert_almost_eq(float(Army.bar(b)[1]), float(was[1]), 1.0, "nobody's bar jumps when they turn up")
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), b.scenario.camp.data.roster, b.scenario.camp.data.hero)
	assert_eq(Rivals.stiff(b2), k)
	assert_eq(b2.unit_by_id(d.id).heart, h)
	assert_eq(Rivals.stiff(T.beach()), 1.0)

## a marshal's friends who took a place of yours are worth less padding on the other side
func test_the_enemy_is_less_stiff_when_you_gave_up_a_place() -> void:
	var c := _camp(5)
	c.data.wears = "ptolemy"
	assert_eq(Rivals.takes(c), 1)
	var given := Rivals.stiff(_battle("tunis", c))
	assert_almost_eq(given, 1.0 + (Rivals.STIFF[5][1] - 1.0) * Rivals.LEAN, 0.001)
	c = _camp(5)
	c.data.wears = "menon"
	assert_gt(Rivals.stiff(_battle("tunis", c)), given)

## the bot does what a person would with a man who's going under, and with men it could borrow
func test_the_bot_looks_after_the_wing() -> void:
	var b := _battle("lily")
	var u := _mine(b)
	var d := _foe(b)
	var m := Rivals.men(b)[0]
	_pair(b, u, d)
	var f := b.forecast(u, d)
	assert_eq(Rivals.worth(b, u, d, f), 0.0)
	for h in b.map.neighbors(b.hex_of(d)): if b.unit_at(h) == null and h.cost() < 99: b.place_unit(m, h); break
	m.hp = m.maxhp * 0.4
	assert_eq(Rivals.worth(b, u, d, b.forecast(u, d)), Rivals.HELPS)
	d.hp = 5.0
	assert_eq(Rivals.worth(b, u, d, b.forecast(u, d)), Rivals.SAVES)
	m.hp = m.maxhp
	d.his_t = b.turn
	assert_eq(Rivals.worth(b, u, d, b.forecast(u, d)), -Rivals.STEALS)
	Army.hit(b, "A", 60, "test")
	assert_eq(Rivals.worth(b, u, d, b.forecast(u, d)), 0.0, "it isn't proud when it's losing")

# ------------------------------------------------------------------ 4. bones and the shout

## [he had, who earned it, the name you shout, may you, the bone after]
const TABLE := [
	[0, "his", "his", true, 0], [1, "his", "his", true, 1], [-1, "his", "his", true, -1],
	[0, "his", "menon", true, -1], [1, "his", "menon", true, 0], [-1, "his", "menon", true, -1],
	[0, "menon", "his", true, 1], [1, "menon", "his", true, 1], [-1, "menon", "his", true, 0],
	[0, "menon", "menon", true, 0], [1, "menon", "menon", true, 1], [-1, "menon", "menon", true, -1]]

func test_every_row_of_the_bone_table() -> void:
	for row: Array in TABLE:
		var c := _camp(3)
		c.data.favour = {"ch": 3, "id": "", "ans": 0}
		c.data.rivals.perdiccas.bone = row[0]
		var b := _battle("lily", c)
		if row[1] == "his": Rivals.men(b)[0].leaves = 5
		else: _mine(b).leaves = 5
		var page := Rivals.settle(c, b)
		assert_eq(page.earned, "perdiccas" if row[1] == "his" else "menon")
		var k: String = "perdiccas" if row[2] == "his" else "menon"
		assert_eq(page.options.filter(func(o: Dictionary) -> bool: return o.k == k)[0].ok, row[3], str(row))
		var j := Rivals.judge(c, b, k)
		assert_eq(int(c.data.rivals.perdiccas.bone), row[4], str(row))
		assert_eq(j.who, k)
		assert_eq(c.data.wears, j.who)
		assert_eq(Rivals.wreaths(c, j.who), 1)
		Rivals.judge(c, b, "menon" if k != "menon" else "perdiccas")
		assert_eq(c.data.wears, j.who, "you shout once")

func test_no_more_than_two_debts() -> void:
	var c := _camp(3)
	c.data.rivals.craterus.bone = 1
	c.data.rivals.ptolemy.bone = 1
	var b := _battle("lily", c)
	_mine(b).leaves = 5
	Rivals.judge(c, b, "perdiccas")
	assert_eq(int(c.data.rivals.perdiccas.bone), 0, "a third isn't to be had")
	assert_eq(c.data.wears, "perdiccas")

func test_a_level_day_goes_to_the_wreath_and_a_dead_king_leaves_it_to_perdiccas() -> void:
	for wears: String in ["menon", "craterus", ""]:
		var c := _camp(3)
		c.data.wears = wears
		var b := _battle("lily", c)
		_mine(b).leaves = 1
		Rivals.men(b)[0].leaves = 1
		var who := "menon" if wears == "menon" else "perdiccas"
		assert_eq(Rivals.settle(c, b).earned, who)
		assert_eq(Rivals.settle(c, b).reader, "alexander")
		b.king.dead = true
		assert_eq(Rivals.settle(c, b).reader, "perdiccas")
		Rivals.judge(c, b, "perdiccas")
		assert_eq(Rivals.settle(c, b).earned, who, "the wreath changing hands afterwards doesn't change the day")

func test_a_promise_to_ptolemy_can_be_kept_or_broken() -> void:
	for keep: bool in [true, false]:
		var c := _camp(3)
		c.data.rivals.ptolemy.bone = -1
		assert_eq(Rivals.today(c).id, "ptolemy")
		var b := _battle("lily", c)
		_mine(b).leaves = 9
		var page := Rivals.settle(c, b)
		assert_true(page.promised)
		assert_eq(page.options.map(func(o: Dictionary) -> Array: return [o.k, o.ok, o.cost]), [["ptolemy", true, 0], ["menon", true, Rivals.COST]])
		assert_string_contains(page.options[1].d, "starts the next battle %d morale down" % Rivals.COST)
		if keep: assert_eq(Rivals.close(c, b).who, "ptolemy", "left alone, you keep it")
		else: Rivals.judge(c, b, "menon")
		assert_eq(c.data.wears, "ptolemy" if keep else "menon")
		assert_eq(int(c.data.rivals.ptolemy.bone), 0 if keep else -1)
		assert_eq(c.data.rivals.ptolemy.broke, [] if keep else [3])

## nobody's name is ever shut. Your own over his day when you owe him already costs the next battle's morale, said on the button
func test_every_name_is_open_and_a_broken_word_is_paid_for_and_remembered() -> void:
	var c := _camp(3)
	c.data.rivals.perdiccas.bone = -1
	c.data.favour = {"ch": 3, "id": "", "ans": 0}
	var b := _battle("lily", c)
	Rivals.men(b)[0].leaves = 5
	var o: Dictionary = Rivals.settle(c, b).options[1]
	assert_eq([o.k, o.ok, o.cost], ["menon", true, Rivals.COST])
	assert_string_contains(o.d, "You'll still owe Perdiccas")
	assert_eq(Rivals.settle(c, b).options[0].cost, 0)
	Rivals.judge(c, b, "menon")
	assert_eq(c.data.wears, "menon")
	c.data.ch = 4
	c = Campaign.from_json(c.to_json())
	assert_eq(c.data.word, {"ch": 4, "id": "perdiccas", "promise": false})
	assert_string_contains(Rivals.standing(c).filter(func(x: Dictionary) -> bool: return x.id == "perdiccas")[0].broke, "at Lilybaeum")
	c.data.favour = {"ch": 4, "id": "", "ans": 0}
	var paid: float = _battle("landing", c).army.A.ledger
	assert_eq(_battle("landing", c).army.A.ledger, paid, "and again if it has to be fought again")
	c.data.word = {}
	assert_eq(paid - float(_battle("landing", c).army.A.ledger), float(Rivals.COST))

func test_a_save_from_before_the_price_still_opens() -> void:
	var c := _camp(3)
	c.data.erase("word")
	for id: String in Rivals.IDS: c.data.rivals[id].erase("broke")
	var back := Campaign.from_json(c.to_json())
	assert_eq(back.data.word, {})
	assert_eq(back.data.rivals.craterus.broke, [])
	var b := _battle("lily", c)
	b.scenario.state.rival.erase("wears")
	Rivals.tidy(b)
	assert_eq(Rivals.of(b).wears, str(c.data.wears))

func test_refusing_a_favour_squares_it_and_the_army_hears() -> void:
	var c := _camp(3)
	c.data.rivals.ptolemy.bone = -1
	var plain: float = Army.bar(Chapters.make("lily").build(_camp(3), 1.0, 5))[0]
	Rivals.answer(c, false)
	var b := _battle("lily", c)
	assert_eq(Rivals.bone(b, "ptolemy"), 0)
	assert_lt(Army.bar(b)[0], plain)
	assert_false(Rivals.of(b).promise)

func test_every_favour_he_calls_does_what_it_says() -> void:
	var c := _camp(3)
	c.data.rivals.craterus.bone = -1
	var b := _battle("lily", c)
	var lent := b.unit_by_id(int(Rivals.of(b).lent))
	assert_eq(lent.wing, "craterus")
	assert_false(b.can_order(lent))
	assert_false(Rivals.yours(lent), "what it breaks isn't yours")
	c = _camp(3)
	c.data.rivals.perdiccas.bone = -1
	b = _battle("lily", c)
	assert_true(KingSpear.thrown(b), "Perdiccas has thrown the spear")
	c = _camp(5)
	c.data.rivals.seleucus.bone = -1
	b = _battle("tunis", c)
	var tied := b.unit_by_id(int(Rivals.of(b).tied))
	assert_true(b.can_order(tied), "it is still yours")
	b.place_unit(Rivals.men(b)[0], b.map.at(0, 0))
	if HexMap.dist(tied, Rivals.men(b)[0]) > Rivals.KEEP:
		assert_ne(Rivals.loose_words(b), "")
		var bar: float = Army.bar(b)[0]
		await Rivals.move(b)
		assert_lt(float(Army.bar(b)[0]), bar)

func test_every_favour_you_call() -> void:
	for who: String in ["perdiccas", "craterus", "seleucus"]:
		var c := _camp(3)
		c.data.rivals[who].bone = 1
		var b := _battle("lily", c)
		var u := _mine(b)
		_pair(b, u, _foe(b))
		u.hp = u.maxhp * 0.4
		if who == "perdiccas": u.acted = true; u.struck_t = b.turn
		assert_eq(Rivals.why_not_call(b, who), "", who)
		assert_has(Rivals.call_on(b, who), u)
		assert_true(Rivals.call_in(b, who, u))
		assert_eq(Rivals.bone(b, who), 0)
		match who:
			"perdiccas": assert_true(b.can_order(u))
			"craterus": assert_true(u.firm)
			"seleucus":
				assert_true(u.gone and u.hp > 0.0)
				assert_true(b.side_units("A").any(func(o: Unit) -> bool: return o.name == "Seleucus' Reserve"))
		for other: String in Rivals.IDS:
			if other == who: continue
			Rivals.of(b).bones[other] = 1
			assert_eq(Rivals.why_not_call(b, other), "One favour a battle")
		Rivals.of(b).bones[who] = 0
		assert_ne(Rivals.why_not_call(b, who), "One favour a battle", "the one you called is good for a second time")
		Rivals.of(b).calls = Rivals.CALLS
		assert_eq(Rivals.why_not_call(b, who), "One favour a battle", "and no more than that")
		assert_eq(T.invariants(b), [])

func test_the_company_seleucus_relieves_comes_home() -> void:
	var c := _camp(3)
	c.data.rivals.seleucus.bone = 1
	var b := _battle("lily", c)
	var u := _mine(b)
	_pair(b, u, _foe(b))
	u.hp = u.maxhp * 0.4
	var n: int = c.data.roster.size()
	Rivals.call_in(b, "seleucus", u)
	c.absorb(b)
	assert_eq(c.data.roster.size(), n, "it walked off alive")

func test_the_wreath_takes_a_place_and_picks_the_road() -> void:
	# places with your name on the wreath, and with his
	for x: Array in [[1, 6], [2, 7], [3, 9], [4, 9], [5, 10], [6, 10]]:
		var c := _camp(x[0])
		assert_eq(c.slots(), x[1])
		assert_eq(Rivals.road(c, c.chapter_meta().id), -1)
		c.data.wears = "craterus"
		assert_eq(c.slots(), x[1] - 1)
		if x[0] > 1:
			var id: String = c.chapter_meta().id
			var long := Rivals.road(c, id)
			c.data.wears = "seleucus"
			assert_ne(Rivals.road(c, id), long, "Seleucus takes the short road")
			Roads.take(c, id, long)
			assert_eq(Roads.picked(c, id), Rivals.road(c, id), "yours isn't asked")

func test_squaring_a_man_brings_his_secret() -> void:
	var c := _camp(3)
	c.data.rivals.perdiccas.bone = -1
	c.data.favour = {"ch": 3, "id": "", "ans": 0}
	var b := _battle("lily", c)
	_mine(b).leaves = 5
	assert_eq(Rivals.secret(c), "")
	Rivals.judge(c, b, "perdiccas")
	assert_eq(Rivals.secret(c), "perdiccas")
	var told := Campaign.from_json(c.to_json())
	Rivals.hear(c, "perdiccas", true)
	assert_eq(int(c.data.rivals.perdiccas.bone), 1)
	assert_eq(Rivals.secret(c), "")
	Rivals.hear(told, "perdiccas", false)
	assert_true(told.data.rivals.perdiccas.done)
	assert_eq(Rivals.wreaths(told, "perdiccas"), 0, "and his latest wreath with it")
	assert_false(Rivals.can_ask(told, "perdiccas"))

func test_the_last_shout_is_for_the_heir() -> void:
	var c := _camp(6, {"wing": "craterus"})
	c.data.rivals.ptolemy.wreaths = [{"ch": 1, "why": "x"}, {"ch": 4, "why": "x"}]
	c.data.menon_wreaths = [{"ch": 0, "why": "x"}]
	c.data.favour = {"ch": 6, "id": "", "ans": 0}
	var b := _battle("byrsa", c)
	assert_eq(Rivals.bone(b, "ptolemy"), -1, "he minds being passed over")
	_mine(b).leaves = 5
	var page := Rivals.settle(c, b)
	assert_true(page.final)
	assert_eq(page.says, "menon", "two each, and he has just put it on")
	Rivals.men(b)[0].leaves = 9
	page = Rivals.settle(c, b)
	assert_eq(page.says, "ptolemy")
	assert_eq(page.options.map(func(o: Dictionary) -> String: return o.k), ["ptolemy", "menon"])
	Rivals.judge(c, b, "menon")
	assert_eq(c.data.heir_said, "menon")
	assert_eq(Rivals.wreaths(c, "craterus"), 1)

func test_nobody_at_the_screen_gets_a_name_shouted_anyway() -> void:
	var c := _camp(3)
	var b := _battle("lily", c)
	_mine(b).leaves = 5
	b.over = true; b.won = true
	var sm := c.win_battle(b, {})
	assert_eq(sm.judged.who, "menon")
	assert_eq(int(c.data.ch), 4)
	assert_ne(Rivals.report(sm.judged), "")

func test_no_wing_in_a_single_battle_or_on_the_beach() -> void:
	assert_false(Rivals.on(T.beach()))
	var c := Campaign.create()
	c.data.erase("rivals")
	c.data.ch = 3
	var b := Chapters.make("lily").build(c, 1.0, 5)
	assert_false(Rivals.on(b))
	assert_eq(Rivals.close(c, b), {})

# ------------------------------------------------------------------ 5. fight again

func test_fight_again_leaves_the_campaign_as_it_was() -> void:
	var c := Campaign.from_json(_camp(3).to_json())
	c.data.rivals.ptolemy.bone = 1
	c.data.rivals.craterus.bone = -1
	c.data.ask = {}
	Rivals.answer(c, true)
	var was := c.to_json()
	var b := _battle("lily", c)
	Rivals.call_in(b, "ptolemy")
	Rivals.borrow(b)
	var bot := Bot.new(b)
	for i in 3: if not b.over: bot.turn(); await b.end_player_turn()
	c.data.erase("opened")      # (how his plan opened, so that next time it opens another way. That is meant to stay)
	assert_eq(c.to_json(), was)
	var again := _battle("lily", c)
	assert_eq(Rivals.of(again).bones.ptolemy, 1)
	assert_eq(int(Rivals.of(again).lent) > 0, true, "and Craterus' favour is asked for again")

# ------------------------------------------------------------------ 6. the forecast says what will happen

func test_the_forecast_never_lies_about_him() -> void:
	var n := {"save": 0, "theft": 0, "none": 0}
	for i in 220:
		var b := _battle("lily" if i % 2 else "halycus", null, 900 + i)
		var u := _mine(b)
		var d := _foe(b)
		_pair(b, u, d)
		var who: String = Rivals.of(b).who
		Rivals.of(b).bones[who] = i % 3 - 1
		var kind: String = ["save", "theft", "none"][(i / 3) % 3]
		if kind == "save":
			var m := Rivals.men(b)[0]
			for h in b.map.neighbors(b.hex_of(d)): if b.unit_at(h) == null and h.cost() < 99: b.place_unit(m, h); break
			m.hp = m.maxhp * 0.3
		elif kind == "theft": d.his_t = b.turn
		d.hp = 12.0
		var f := b.forecast(u, d)
		var says: String = Rivals.words(b, u, d, f)
		var had: int = Rivals.of(b).bones[who]
		var x := [int(Rivals.of(b).his_x), int(Rivals.of(b).my_x)]
		var off := Rivals.drives_off(b, d, f, b.hex_of(u))
		var here := b.hex_of(d)
		_blow(b, u, d)
		var got: int = Rivals.of(b).bones[who] - had
		var fell: bool = d.counted
		if not fell:
			assert_false(says.begins_with("Takes"), "seed %d: it said so for certain and they stood" % i)
			if off and b.hex_of(d) != here: assert_eq(got, 1 if had < 1 else 0, "driven off him"); assert_string_contains(says.to_lower(), "saves")
			else: assert_eq(got, 0, "nothing broke, nothing moved")
			continue
		n[kind] += 1
		if says == "": assert_eq(got, 0, "seed %d: it said nothing" % i); assert_eq(kind, "none"); continue
		assert_true(("saves" in says.to_lower()) == (kind == "save"), says)
		if says.contains("owe"): assert_eq(got, 1 if kind == "save" else -1, says); assert_eq(had, 0)
		elif says.contains("square"): assert_eq(got, 1 if kind == "save" else -1, says); assert_eq(had + got, 0)
		else:
			assert_eq(got, 0, says)
			assert_eq(int(Rivals.of(b).my_x if kind == "save" else Rivals.of(b).his_x), x[1 if kind == "save" else 0] + 1, says)
	gut.p(n)
	for k: String in n: assert_gt(n[k], 20, k)

func test_a_blow_that_only_might_break_them_says_if() -> void:
	var b := _battle("halycus", null, 7)
	var u := _mine(b)
	var d := _foe(b)
	_pair(b, u, d)
	d.his_t = b.turn
	d.hp = d.maxhp
	var f := b.forecast(u, d)
	d.mor = b.dread(d, ceilf(f.a.dmg * 1.08), u, f.a.flank, f.a.press) - 0.1
	assert_eq(Rivals.words(b, u, d, f), "If they break: takes his kill. You'll owe him one.")
	d.mor = 1.0
	assert_eq(Rivals.words(b, u, d, f), "Takes his kill. You'll owe him one.")

# ------------------------------------------------------------------ working with his line

func test_relieving_his_men_saves_them_once() -> void:
	for had: int in [-1, 0, 1]:
		var c := _camp(2)
		c.data.favour = {"ch": 2, "id": "", "ans": 0}
		var b := _battle("halycus", c)
		b.cp = 5
		Rivals.of(b).bones.craterus = had
		var m := Rivals.men(b)[0]
		var u := _mine(b)
		var d := _foe(b)
		_spot(b, m, d, u)
		assert_eq(Rivals.relief(b, u).size(), 0, "they're all right")
		m.hp = m.maxhp * 0.5
		assert_eq(Rivals.relief(b, u), [m] as Array[Unit])
		assert_false(m in b.relief_targets(u), "the button is there once")
		assert_string_contains(Rivals.relief_words(b, u, m), {-1: "Then you're square.", 0: "He'll owe you one.", 1: "One more leaf for you."}[had])
		var was := [b.hex_of(u), b.hex_of(m), b.cp]
		assert_true(Rivals.relieve(b, u, m))
		assert_eq([b.hex_of(m), b.hex_of(u)], [was[0], was[1]])
		assert_lt(b.cp, int(was[2]), "it costs what any relief costs")
		assert_true(m.acted and u.acted)
		assert_true(Rivals.of(b).saved)
		assert_eq(Rivals.bone(b, "craterus"), mini(1, had + 1))
		assert_eq(int(Rivals.of(b).my_x), 1 if had == 1 else 0)
		assert_eq(T.invariants(b), [])
		u.acted = false
		_spot(b, m, d, u)
		assert_false(Rivals.relief_words(b, u, m).contains("Saves"), "once a battle")
		assert_true(Rivals.relieve(b, u, m), "though you may still do it")
		assert_eq(Rivals.bone(b, "craterus"), mini(1, had + 1))

func test_relieving_them_into_the_same_enemy_saves_nobody() -> void:
	var b := _battle("halycus")
	b.cp = 5
	var m := Rivals.men(b)[0]
	var u := _mine(b)
	_spot(b, m, _foe(b), u, 1)
	m.hp = m.maxhp * 0.5
	assert_string_contains(Rivals.relief_words(b, u, m), "won't count")
	assert_true(Rivals.relieve(b, u, m))
	assert_false(Rivals.of(b).saved)
	assert_eq(Rivals.bone(b, "craterus"), 0)

func test_driving_them_off_him_saves_him() -> void:
	var n := 0
	for i in 30:
		var b := _battle("halycus", null, 40 + i)
		var m := Rivals.men(b)[0]
		var d := _foe(b)
		var u := _mine(b)
		_spot(b, m, d, u, 1)
		m.hp = m.maxhp * 0.5
		u.atk *= 4
		d.maxhp = 90; d.hp = 90.0; d.mor = 95.0
		d.facing = HexMap.dir_to(d, u)
		var f := b.forecast(u, d)
		if not Rivals.drives_off(b, d, f, b.hex_of(u)): continue
		assert_eq(Rivals.words(b, u, d, f), "Saves Craterus. He'll owe you one.")
		u.acted = false
		_blow(b, u, d)
		if not d.alive() or d.routed: continue
		n += 1
		assert_true(Rivals.of(b).saved)
		assert_eq(Rivals.bone(b, "craterus"), 1)
	gut.p(n)
	assert_gt(n, 4)

func test_he_hits_harder_where_yours_have_struck() -> void:
	var b := _battle("tunis")
	var m := Rivals.men(b)[1]
	var u := _mine(b)
	var d := _foe(b)
	_spot(b, m, d, u, 1)
	var named := func() -> bool: return b.forecast(m, d).a.mods.any(func(x: Array) -> bool: return x[0] == "Your men struck them first" and x[1] == Rivals.OPENED)
	assert_false(named.call())
	d.maxhp = 500; d.hp = 500.0
	u.acted = false
	b.attack(u, d)
	assert_true(named.call())
	assert_false(b.forecast(u, d).a.mods.any(func(x: Array) -> bool: return x[0] == "Your men struck them first"), "it's his bonus and not yours")
	b.turn += 1
	assert_false(named.call(), "this turn only")

## "Craterus finishes them." means that he does, and "breaks them if you leave them" too
func test_the_forecast_keeps_its_word_about_his_kills() -> void:
	var n := {"finishes": 0, "leave": 0, "not": 0}
	for s in range(700, 708):
		for key: String in ["lily", "halycus", "tunis", "eryxB"]:
			var b := _battle(key, null, s)
			var bot := Bot.new(b)
			while not b.over and b.turn < 11 and not Pursuit.on(b):
				var did := -1
				var kind := ""
				for u in b.side_units("A"):
					if did >= 0 or not Rivals.yours(u) or u.hero or not b.can_order(u) or b.cp < b.cost(u): continue
					var spots := {}      # the best place to strike each of them from
					var rg := b.move_range(u)
					for i: int in rg: for t in b.targets_from(u, rg[i].h):
						var f := b.forecast(u, t, rg[i].h)
						if not spots.has(t) or f.a.dmg > spots[t][0].a.dmg: spots[t] = [f, rg[i].h]
					for t: Unit in spots:
						var says := Rivals.words(b, u, t, spots[t][0], spots[t][1])
						if s % 2 == 0 and says.ends_with("finishes them.") and b.order_attack(u, t, spots[t][1]): did = t.id; kind = "finishes"
						elif s % 2 and says.ends_with("if you leave them."): did = t.id; kind = "leave"
						if did >= 0: break
				if did >= 0 and not Pursuit.on(b) and not b.over:
					var t := b.unit_by_id(did)
					if t.alive() and not t.routed:
						await Rivals.move(b)
						if t.alive() and not t.routed: n.not += 1
						else: n[kind] += 1
				if not b.over and not Pursuit.on(b): bot.turn()
				if not b.over: await b.end_player_turn()
				b.take_events()
	gut.p(n)
	assert_gt(n.finishes, 5)
	assert_gt(n.leave, 2)
	assert_lt(n.not, (n.finishes + n.leave) / 20 + 1)

func test_asking_what_he_would_do_changes_nothing() -> void:
	for key: String in ["lily", "halycus", "tunis"]:
		var b := _battle(key)
		var bot := Bot.new(b)
		for i in 3: bot.turn(); await b.end_player_turn()
		var was := JSON.stringify(b.to_dict())
		var asked := 0
		for u in b.side_units("A"):
			if not Rivals.yours(u): continue
			var rg := b.move_range(u)
			for i: int in rg: for t in b.targets_from(u, rg[i].h): b.stakes(u, t, rg[i].h, b.forecast(u, t, rg[i].h)); asked += 1
		Bot.chances(b)
		assert_gt(asked, 0)
		assert_eq(JSON.stringify(b.to_dict()), was, key)
		assert_eq(T.invariants(b), [])

func test_nobody_on_the_wing_stands_idle_for_three_turns() -> void:
	var turns := 0
	for s in range(500, 503):
		for key: String in ["lily", "halycus", "tunis", "landing"]:
			var b := _battle(key, null, s)
			var bot := Bot.new(b)
			while not b.over and b.turn < 14 and not Pursuit.on(b):
				bot.turn()
				if b.over or Pursuit.on(b): break
				await b.end_player_turn()
				b.take_events()
				turns += 1
				for u in Rivals.men(b): assert_lt(Rivals.idle(b, u), 3, "%s %d turn %d: %s" % [key, s, b.turn, u.name])
	gut.p(turns)

func test_craterus_walks_up_behind_you() -> void:
	var came := 0
	for s in range(20, 26):
		var b := _battle("halycus", null, s)
		var foes := b.side_units("B")
		while b.turn < RivalMind.WAITS and not b.over and not Rivals.of(b).woke:
			Bot.new(b).turn()
			var front: int = b.side_units("A").filter(func(o: Unit) -> bool: return Rivals.yours(o) and not o.routed).map(func(o: Unit) -> int: return b.nearest_dist(b.hex_of(o), foes)).min()
			var p := Rivals.plan(b)
			for id: int in p:
				if p[id].go == b.hex_of(b.unit_by_id(id)): continue
				came += 1
				assert_gt(b.nearest_dist(p[id].go, foes), front, "seed %d turn %d" % [s, b.turn])
			await b.end_player_turn()
			b.take_events()
			foes = b.side_units("B")
	assert_gt(came, 6)

func test_perdiccas_looks_first_when_half_his_men_are_gone() -> void:
	var b := _battle("lily")
	var m := Rivals.men(b)[1]
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and u.cls in Commands.FOOT and u.rng.y <= 1)
	_spot(b, m, foes[0], foes[1])
	for d: Unit in foes.slice(0, 2): d.maxhp = 400; d.hp = 400.0; d.mor = 95.0
	assert_gte(Rivals.plan(b)[m.id].strike, 0, "he goes in, two of them or not")
	m.hp = m.maxhp * 0.4
	var p: Dictionary = Rivals.plan(b)[m.id]
	assert_eq(p.strike, -1)
	assert_lt(foes.filter(func(o: Unit) -> bool: return HexMap.dist(o, p.go) == 1).size(), 2, "he steps out from between them")
	assert_lte(b.threat_at(m, p.go), b.threat_at(m, b.hex_of(m)))
	foes[0].hp = 3.0
	assert_eq(int(Rivals.plan(b)[m.id].strike), foes[0].id, "unless he can finish one")

func test_what_he_remembers_is_saved() -> void:
	var b := _battle("tunis")
	Rivals.of(b).opened = {"t": b.turn, "ids": [_foe(b).id]}
	Rivals.of(b).idle = {str(Rivals.men(b)[0].id): 2}
	var o: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	var y := Battle.from_dict(o, b.scenario.camp.data.roster, b.scenario.camp.data.hero)
	assert_true(Rivals.opened(y, y.unit_by_id(_foe(b).id)))
	assert_eq(Rivals.idle(y, Rivals.men(y)[0]), 2)
	Rivals.of(y).erase("opened"); Rivals.of(y).erase("idle")
	Rivals.tidy(y)
	assert_false(Rivals.opened(y, _foe(y)), "a battle saved before there was any of this")
	assert_eq(Rivals.idle(y, Rivals.men(y)[0]), 0)

# ------------------------------------------------------------------ 9. saves

func _r21() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/story-r21-tunis.json"))

func test_an_r21_campaign_opens_and_plays_on() -> void:
	var c := Campaign.from_json(JSON.stringify(_r21().camp))
	assert_eq(int(c.data.ch), 5)
	assert_eq(Rivals.wreaths(c, "menon"), 5, "a wreath for every battle he won")
	assert_eq(c.data.wears, "menon")
	assert_eq(Rivals.bone(_battle("lily"), "seleucus"), 0)
	assert_eq(int(c.data.rivals.seleucus.bone), -1, "the river, and the Tunis still to come")
	assert_eq(c.data.captains, [])
	assert_eq(c.data.rear, {})
	assert_eq(int(c.data.retreats), 0)
	c.bot_camp()
	var b := _battle("tunis", c)
	assert_eq(Rivals.of(b).who, "seleucus")
	assert_true(int(Rivals.of(b).tied) > 0, "and he calls it in")
	var bot := Bot.new(b)
	for i in 3: if not b.over: bot.turn(); await b.end_player_turn()
	assert_eq(T.invariants(b), [])

func test_an_r21_battle_plays_out_with_nobody_on_the_wing() -> void:
	var o := _r21()
	var c := Campaign.from_json(JSON.stringify(o.camp))
	var b := Battle.from_dict(o.battle, c.data.roster, c.data.hero)
	b.scenario.camp = c
	b.auto = true
	assert_false(Rivals.on(b))
	var bot := Bot.new(b)
	while not b.over and b.turn < 40: bot.turn(); if not b.over: await b.end_player_turn()
	assert_true(b.over)
	b.won = true
	var sm := c.win_battle(b, {})
	assert_eq(sm.judged.who, "menon", "his own wreath")
	assert_eq(Rivals.wreaths(c, "menon"), 6)

func test_a_battle_with_a_wing_is_saved_and_goes_the_same_way() -> void:
	for key: String in ["halycus", "landing", "tunis"]:
		var c := _camp(AT[key])
		var b := _battle(key, c, 31)
		var bot := Bot.new(b)
		for i in 2: bot.turn(); await b.end_player_turn()
		var c2 := Campaign.from_json(c.to_json())
		var norm := func(d: Variant) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify(d)))
		var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c2.data.roster, c2.data.hero)
		b2.scenario.camp = c2
		b2.auto = true
		assert_eq(norm.call(b2.to_dict()), norm.call(b.to_dict()), key)
		var bot2 := Bot.new(b2)
		for i in 3:
			if b.over: break
			bot.turn()
			if not b.over: await b.end_player_turn()
			bot2.turn()
			if not b2.over: await b2.end_player_turn()
		assert_eq(Rivals.counts(b2), Rivals.counts(b), key)
		assert_eq(b2.units.map(func(u: Unit) -> Array: return [u.id, roundi(u.hp), u.q, u.r]), b.units.map(func(u: Unit) -> Array: return [u.id, roundi(u.hp), u.q, u.r]), key)

func test_the_campaign_round_trips() -> void:
	var c := _camp(3)
	c.data.rivals.ptolemy.bone = -1
	Rivals.answer(c, true)
	c.data.rivals.craterus.wreaths = [{"ch": 2, "why": "Broke two at the Halycus"}]
	var back := Campaign.from_json(c.to_json())
	assert_eq(back.data.rivals, c.data.rivals)
	assert_eq(back.data.favour, c.data.favour)
	assert_eq(Rivals.standing(back), Rivals.standing(c))

func test_telling_the_king_takes_the_wreath_off_his_head() -> void:
	var c := _camp(3)
	c.data.rivals.perdiccas.bone = -1
	c.data.favour = {"ch": 3, "id": "", "ans": 0}
	var b := _battle("lily", c)
	_mine(b).leaves = 5
	Rivals.judge(c, b, "perdiccas")
	assert_eq(c.data.wears, "perdiccas")
	Rivals.hear(c, "perdiccas", false)
	assert_eq(c.data.wears, "", "nobody has it now")
	c.data.ch = 4
	assert_eq(Rivals.takes(c), 0, "and his friends have lost their place")
	assert_eq(Rivals.road(c, "tunis"), -1, "the road is yours again")

func test_words_that_count_and_words_that_own() -> void:
	assert_eq(Rivals.whose("craterus"), "Craterus'")
	assert_eq(Rivals.whose("ptolemy"), "Ptolemy's")
	for id: String in Rivals.IDS: assert_string_starts_with(Rivals.report({"on": true, "who": id, "his": 1, "mine": 0, "earned": id, "k": "menon"}), "%s earned the day, 1 leaf to 0." % ("You" if id == "menon" else Rivals.NAMES[id]))
