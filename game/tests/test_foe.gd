extends GutTest
## The enemy general's momentum and what he pays for with it, now that he does nothing for free.

const KEYS := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _battle(key := "beach", seed_v := 7) -> Battle:
	seed(7)   # the captains' names and natures come from here
	var c := Campaign.create()
	c.data.ch = KEYS[key]
	var b := Chapters.make(key).build(c, 1.0, seed_v)
	Plan.end(b)
	b.auto = true
	b.start()
	b.events.clear()
	b.foe_mom = Foe.MAX
	return b

func _his(b: Battle, cls: Array = []) -> Array[Unit]: return b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and (cls.is_empty() or u.cls in cls) and u.ai != "watch")
func _ours(b: Battle) -> Array[Unit]: return b.side_units("A").filter(func(u: Unit) -> bool: return Army.counts(u) and not u.hero)
func _beside(b: Battle, u: Unit, at: Unit) -> void:
	for n in b.map.neighbors(b.hex_of(at)):
		if not b.unit_at(n) and b.step_cost(u, n) < 99: b.place_unit(u, n); return

func _give(b: Battle, k: String, ids := [], more := {}) -> void:
	var w := {"k": k, "v": 1.0, "ids": ids}
	w.merge(more)
	var was := b.foe_mom
	Foe.give(b, w)
	assert_eq(b.foe_mom, was - int(Foe.INFO[k].cost), "%s is paid for" % k)
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "foe_command" and e.k == k and e.n != "" and e.left == b.foe_mom), "and the player is told")

# ------------------------------------------------------------------ what he has

func test_he_starts_with_two_and_earns_two_a_turn() -> void:
	var c := Campaign.create()
	var b := Chapters.make("beach").build(c, 1.0, 7)
	assert_eq(b.foe_mom, Foe.START)
	b.foe_mom = 1
	Foe.earn(b)
	assert_eq(b.foe_mom, 3)
	b.foe_mom = 6
	Foe.earn(b)
	assert_eq(b.foe_mom, Foe.MAX)

func test_the_spear_in_our_hands_costs_him_one_of_them() -> void:
	var b := Chapters.make("beach").build(Campaign.create(), 1.0, 7)
	assert_true(KingSpear.throw_at(b, KingSpear.pick(b, 4)))
	b.spear.own = "A"
	b.foe_mom = 1
	Foe.earn(b)
	assert_eq(b.foe_mom, 2)

func test_the_first_blow_from_the_side_each_turn_takes_one() -> void:
	var b := _battle()
	var o := _his(b)[0]
	Foe.flanked(b, o)
	Foe.flanked(b, o)
	assert_eq(b.foe_mom, Foe.MAX - 1)
	b.turn += 1
	Foe.flanked(b, o)
	assert_eq(b.foe_mom, Foe.MAX - 2)

func test_no_more_than_one_command_a_turn_and_never_on_credit() -> void:
	for key: String in ["halycus", "landing", "byrsa", "tunis"]:
		for s in 2:
			var c := Campaign.create()
			c.data.ch = KEYS[key]
			var b := Chapters.make(key).build(c, 1.0, 90 + s)
			var bot := Bot.new(b)
			b.auto = true
			b.start()
			while not b.over and b.turn < 9:
				bot.turn()
				b.events.clear()
				if not b.over: b.end_player_turn()
				assert_lte(b.events.filter(func(e: Dictionary) -> bool: return e.e == "foe_command").size(), 1)
				assert_between(b.foe_mom, 0, Foe.MAX)
				assert_false(b.events.any(func(e: Dictionary) -> bool: return e.e == "banner" and e.text in ["Javelin storm", "Stampede!", "Stones from the walls"]), "nothing for free any more")

func test_every_general_has_four_and_the_card_names_them() -> void:
	for key: String in KEYS:
		if key == "rome": continue      # nobody there gives commands
		var b := _battle(key)
		var row := Foe.card(b)
		assert_eq(row.size(), 2 if key in ["forks", "luceria", "vesuvius", "rome"] else 4, key)      # (the Romans have other things to think about)
		for x: Dictionary in row: assert_true(x.n != "" and x.d != "" and int(x.cost) > 0)
	for k: String in Foe.LIST: for c: String in Foe.LIST[k]: assert_true(Foe.INFO.has(c), c)
	for k: String in Foe.CRY: for c: String in Foe.CRY[k]: assert_true(c in Foe.LIST[k], "%s never gives %s" % [k, c])

# ------------------------------------------------------------------ one by one

func test_orders_that_steady_his_men() -> void:
	var b := _battle()
	var u := _his(b, Battle.INF)[0]
	_give(b, "lock", [u.id])
	assert_true(u.wall)
	b.foe_mom = 6
	_give(b, "hold", [u.id])
	u.mor = 2.0
	b.apply_damage(u, 5, null)
	assert_false(u.routed, "he can't be routed")
	u.firm = false
	b.apply_damage(u, 5, null)
	assert_true(u.routed)
	var t := _battle("tunis")
	var foot := _his(t, Battle.INF)[0]
	var a := _ours(t)[0]
	var was: float = t.calc(a, foot, null, false, false).dmg
	_give(t, "close", [foot.id])
	assert_almost_eq(float(t.calc(a, foot, null, false, false).dmg) / was, 0.85, 0.04 + 0.5 / was)   # (blows are whole numbers, and smaller than they were)
	var l := _battle("landing")
	var r := _his(l, ["lcav", "cav"])[0]
	var x := _ours(l)[0]
	_beside(l, x, r)
	r.facing = (HexMap.dir_to(l.hex_of(r), l.hex_of(x)) + 3) % 6
	assert_gt(int(l.calc(x, r, null, false, false).flank), 0)
	_give(l, "scatter", [r.id])
	assert_eq(int(l.calc(x, r, null, false, false).flank), 0)
	for k in ["hour", "vow", "drivers"]:
		l.foe_mom = 6
		r.firm = false
		_give(l, k, [r.id])
		assert_true(r.firm, k)
	# and all of it is over when his next turn begins
	l.end_player_turn()
	l.start_turn("B")
	assert_false(r.firm or r.loose)

func test_orders_that_hurt() -> void:
	for k in ["storm", "stones"]:
		var b := _battle()
		var u := _ours(b)[0]
		var hp := u.hp
		_give(b, k, [u.id])
		assert_eq(u.hp, hp - Foe.BITE, k)
	var w := _battle("lily")
	var s := _ours(w)[0]
	s.wall = true
	var had := s.hp
	_give(w, "sand", [s.id])
	assert_almost_eq(s.hp, had - s.maxhp * 0.1, 0.6)
	var f := _battle("eryxA")
	var o := _ours(f).filter(func(x: Unit) -> bool: return Commands.burns(f.hex_of(x)))
	if o.size():
		f.weather = "clear"
		_give(f, "olives", [o[0].id])
		assert_gt(f.hex_of(o[0]).fire, 0)

func test_a_second_blow() -> void:
	var b := _battle()
	var u := _his(b, Battle.INF)[0]
	var t := _ours(b)[0]
	_beside(b, t, u)
	u.acted = true
	_give(b, "beacon", [u.id], {"t": t.id})
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "clash" and int(e.a) == u.id))
	assert_true(u.acted)
	var h := _battle("halycus")
	var c := _his(h, ["chariot"])[0]
	var v := _ours(h)[0]
	_beside(h, v, c)
	_give(h, "about", [c.id], {"t": v.id})
	assert_true(h.events.any(func(e: Dictionary) -> bool: return e.e == "clash" and int(e.a) == c.id))
	var l := _battle("landing")
	var riders := _his(l, ["lcav", "cav"])
	var x := _ours(l)[0]
	x.maxhp = 900; x.hp = 900.0; x.mor = 500.0
	for r: Unit in riders.slice(0, 3): _beside(l, r, x); l.foe_reach[r.id] = {l.hex_of(r).i: true}
	_give(l, "dunes", riders.slice(0, 3).map(func(r: Unit) -> int: return r.id), {"t": x.id})
	assert_gte(l.events.filter(func(e: Dictionary) -> bool: return e.e == "clash" and int(e.d) == x.id).size(), 2)
	for r: Unit in riders: assert_eq(r.buff_atk, 0.0)
	assert_eq(T.invariants(l), [])

func test_orders_that_send_them_farther() -> void:
	var b := _battle("halycus")
	var c := _his(b, ["chariot"])[0]
	var reach := b.move_range(c).size()
	_give(b, "whip", [c.id])
	assert_gt(b.move_range(c).size(), reach)
	for k in ["ford", "stampede", "goat", "round"]:
		var x := _battle("tunis")
		var u := _his(x)[0]
		var was := x.move_range(u).size()
		_give(x, k, [u.id])
		assert_gt(x.move_range(u).size(), was, k)
		if k in ["ford", "stampede"]: assert_gt(u.buff_atk, 1.0)

func test_wheeling_away_and_changing_the_watch() -> void:
	var b := _battle("eryxA")
	var r := _his(b, ["lcav", "cav"])[0]
	var a := _ours(b)[0]
	_beside(b, a, r)
	var here := b.hex_of(r)
	_give(b, "wheel", [r.id])
	assert_ne(b.hex_of(r), here)
	assert_gt(HexMap.dist(r, a), 1)
	var w := _battle("lily")
	var men := _his(w, Battle.INF)
	_beside(w, men[1], men[0])
	var h0 := w.hex_of(men[0])
	_give(w, "watch", [men[1].id, men[0].id])
	assert_eq(w.hex_of(men[1]), h0)
	assert_eq(T.invariants(w), [])

func test_the_gate_the_sortie_and_the_street() -> void:
	var b := _battle("eryxB")
	var g: Cell = null
	for c in b.map.cells: if c.has_gate() and c.gate_side == "B": g = c
	g.gate_hp = 40
	_give(b, "bar", [], {"i": g.i})
	assert_eq(g.gate_hp, 70)
	var s := _battle("lily")
	var gate: Cell = null
	for c in s.map.cells: if c.has_gate() and c.gate_side == "B": gate = c
	var u: Unit = null
	for o in _ours(s):
		if o.cls == "siege": continue
		u = o
		break
	for c in s.map.within(gate, 2):
		if HexMap.dist(c, gate) == 2 and c.col > gate.col and not s.unit_at(c): s.place_unit(u, c); break
	var w := Foe.worth(s, "sortie")
	assert_gt(w.size(), 0, "a company of ours stands before his gate")
	assert_true(s.danger_hexes().has(s.hex_of(u).i), "and the display says so")
	var home := s.hex_of(s.unit_by_id(w.ids[0]))
	_give(s, "sortie", w.ids, w)
	assert_true(s.events.any(func(e: Dictionary) -> bool: return e.e == "clash" and int(e.a) == int(w.ids[0])))
	if s.unit_by_id(w.ids[0]).alive(): assert_eq(s.hex_of(s.unit_by_id(w.ids[0])), home, "they go back in")
	assert_eq(T.invariants(s), [])
	var y := _battle("byrsa")
	var road: Cell = null
	for c in y.map.cells: if c.t == "road" and not y.unit_at(c): road = c; break
	_give(y, "shut", [], {"i": road.i})
	assert_eq(int(y.foe.shut), road.i)
	for o in _ours(y): assert_false(y.move_range(o).has(road.i), "closed to us")
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(y.to_dict())))
	assert_eq(int(d.foe.shut), road.i, "and a save remembers")

func test_men_called_up_come_once() -> void:
	for row in [["beach", "marines"], ["halycus", "libyans"], ["lily", "band"]]:
		var b := _battle(row[0])
		b.turn = 5
		var n := b.side_units("B").size()
		assert_true(Foe.can(b, row[1]))
		_give(b, row[1])
		assert_eq(b.side_units("B").size(), n + 2, row[1])
		b.foe_mom = 6
		assert_false(Foe.can(b, row[1]), "once")
		assert_eq(T.invariants(b), [])

func test_bomilcar_defends_himself_until_he_is_sent_for() -> void:
	var b := _battle("tunis")
	var sc: ChapterTunis = b.scenario
	assert_eq(Foe.worth(b, "send"), {}, "nobody has touched him")
	sc.wing[0].hp -= 10
	sc.after_action()
	for u in sc.wing: assert_gt(u.guard, 0)
	var w := Foe.worth(b, "send")
	assert_gt(w.size(), 0)
	_give(b, "send", w.ids)
	for u in sc.wing: assert_eq(u.guard, 0)
	assert_eq(Foe.worth(b, "send"), {}, "once")

# ------------------------------------------------------------------ saves

func test_it_all_survives_a_save() -> void:
	var b := _battle()
	b.foe_mom = 4
	var u := _his(b, Battle.INF)[0]
	_give(b, "hold", [u.id])
	var d := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(d.foe_mom, 2)
	assert_eq(d.foe, b.foe)
	assert_true(d.unit_by_id(u.id).firm)
