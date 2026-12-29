extends GutTest
## What people who played R20 ran into: ground nobody marched to on purpose, turns that came back, promises kept that were
## called broken, and the numbers a player needs before he gives an order rather than after it.

const KEYS := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _built(key: String, seed_v := 7) -> Battle:
	seed(7)
	var c := Campaign.create()
	c.data.ch = KEYS[key]
	return Chapters.make(key).build(c, 1.0, seed_v)

func _with(key: String, kind := "", seed_v := 7) -> Battle:
	var b := _built(key, seed_v)
	Plan.end(b)
	if kind != "":
		b.plan.used = []
		var p := Plan.lay(b, kind, 1)
		assert_false(p.is_empty(), "%s allows %s" % [key, kind])
		Plan.take(b, p)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _field(pfac := "car", foe := "syr", seed_v := 9) -> Battle:
	var b := FieldBattle.create({"field": "tunis", "end": 0, "pfac": pfac, "foe": foe, "purse": 1350, "tod": "day", "wx": "clear", "diff": 1.0, "seed": seed_v,
		"army": [["elephant", false], ["libyan", false], ["libyan", false], ["libyan", false], ["slinger", false]]})
	b.auto = true
	Plan.end(b)
	b.start()
	b.events.clear()
	return b

func _men(b: Battle, side: String) -> Array[Unit]: return b.side_units(side).filter(func(u: Unit) -> bool: return Army.counts(u) and not u.routed)
func _foot(b: Battle, side: String) -> Unit: return _men(b, side).filter(func(u: Unit) -> bool: return u.cls in Battle.INF)[0]
func _events(b: Battle, e: String) -> Array: return b.events.filter(func(x: Dictionary) -> bool: return x.e == e)
func _pack(b: Battle) -> String: return JSON.stringify(b.to_dict())

## everybody off the field but these
func _only(b: Battle, keep: Array) -> void: for u in b.units: if u.alive() and not u in keep and not u.hero and u.boss == "": b.remove_unit(u)

## a run of `n` open, empty hexes in a line, as {line, dir}
func _row(b: Battle, n: int, clear := 0) -> Dictionary:
	for c in b.map.cells:
		for dir in 6:
			var line: Array[Cell] = []
			var x := c
			while line.size() < n and x and not x.edge and DB.is_open(x.t) and b.unit_at(x) == null and not b.lair.has(x.i) and x != Army.camp(b, "A") and x != Army.camp(b, "B") and x.i != int(b.spear.i):
				line.append(x)
				x = King._next(b, x, dir)
			if line.size() == n and (clear == 0 or line.all(func(h: Cell) -> bool: return b.nearest_dist(h, b.side_units("A") + b.side_units("B")) > clear)): return {"line": line, "dir": dir}
	return {}

# ------------------------------------------------------------------ the king and the men in hiding

## his men hidden at line[at], the king at line[0] and the foe at line[foe]
func _ambushed(foe: int, at: int) -> Dictionary:
	var b := _with("tunis", "reserve")
	var hid: Array = b.plan.hid.map(func(id: int) -> Unit: return b.unit_by_id(id))
	var k := King.unit(b)
	var e := _men(b, "B").filter(func(u: Unit) -> bool: return u.cls in ["skirm", "missile", "lcav"])[0] as Unit
	_only(b, [k, e] + _men(b, "B").slice(0, 6) + _men(b, "A").slice(0, 6))
	var r := _row(b, 6)
	b.lair.clear()
	b.place_unit(k, r.line[0])
	b.place_unit(e, r.line[foe])
	hid[0].q = r.line[at].q; hid[0].r = r.line[at].r
	b.lair[r.line[at].i] = hid[0]
	var o := b.free_near(r.line[at])
	hid[1].q = o.q; hid[1].r = o.r
	b.lair[o.i] = hid[1]
	b.events.clear()
	return {"b": b, "k": k, "e": e, "hid": hid[0], "line": r.line}

func test_a_charge_finds_the_men_hidden_in_its_way() -> void:
	var x := _ambushed(1, 3)
	var b: Battle = x.b
	assert_true(King.lines(b).has(x.line[3].i), "the hex isn't greyed out: that would tell")
	var hp: float = x.e.hp
	assert_true(King.charge(b, x.line[3]))
	assert_eq(b.hex_of(x.k), x.line[2], "he stops on the last free hex before them")
	assert_false(x.hid.hid)
	assert_eq(b.hex_of(x.hid), x.line[3])
	assert_lt(x.e.hp, hp, "and the company he went through was struck")
	assert_true(b.king.used)
	assert_eq(b.plan.stage, "broken")
	assert_eq(T.invariants(b), [])

func test_a_charge_that_finds_them_first_is_a_march() -> void:
	var x := _ambushed(1, 2)
	var b: Battle = x.b
	var hp: float = x.e.hp
	assert_true(King.charge(b, x.line[2] if King.lines(b).has(x.line[2].i) else x.line[3]))
	assert_eq(b.hex_of(x.k), x.line[0])
	assert_eq(x.e.hp, hp)
	assert_false(x.hid.hid)
	assert_false(b.king.used, "nobody was struck, so it isn't one of his seven")
	assert_true(b.can_order(x.k), "and his turn isn't over")
	assert_gte(x.k.paid, 0, "but he has had his march")
	assert_eq(T.invariants(b), [])

func test_the_king_can_charge_into_a_camp() -> void:
	var b := _with("halycus")
	var c := Army.camp(b, "B")
	var k := King.unit(b)
	var e := _foot(b, "B")
	for dir in 6:
		var n := King._next(b, c, dir)
		var m := King._next(b, n, dir) if n else null
		if m == null or [n, m].any(func(h: Cell) -> bool: return h.edge or h.cost() >= 4 or h.water() or h.t in ["forest", "gate", "wall", "marsh"]): continue
		for h: Cell in [c, n, m]: if b.unit_at(h): b.remove_unit(b.unit_at(h))
		b.place_unit(e, n); b.place_unit(k, m)
		assert_true(King.charge(b, c))
		assert_null(Army.camp(b, "B"))
		return
	fail_test("no line into the camp")

func test_where_he_could_charge_from() -> void:
	var b := _with("halycus")
	var k := King.unit(b)
	var was := _pack(b)
	var runs := King.runs(b)
	assert_eq(_pack(b), was)
	assert_eq(King.no_run(b) == "", runs.size() > 0)
	# put somebody a march and a charge away from him
	var e := _foot(b, "B")
	_only(b, [k, e, _foot(b, "A")])
	var r := _row(b, 6)
	b.place_unit(k, r.line[1])
	b.place_unit(e, r.line[4])
	runs = King.runs(b)
	assert_eq(King.short_why(b) == "", King.lines(b).size() > 0)
	assert_true(runs.has(r.line[2].i))
	for i: int in runs:
		var o := _again(b)
		var h: Cell = o.map.cells[i]
		if h != o.hex_of(King.unit(o)): o.order_move(King.unit(o), h)
		assert_true(King.lines(o).values().any(func(l: Dictionary) -> bool: return l.hits.size() == runs[i].hits), "hex %d" % i)
	b.remove_unit(e)
	assert_eq(King.runs(b).size() > 0, King.no_run(b) == "")
	b.king.used = true
	assert_eq(King.runs(b), {})
	assert_eq(King.no_run(b), "He has charged today")

func _again(b: Battle) -> Battle:
	var o := Battle.from_dict(JSON.parse_string(_pack(b)))
	o.auto = true
	return o

# ------------------------------------------------------------------ ground nobody chose

func test_a_beast_that_bolts_takes_no_camp_and_no_spear() -> void:
	for what: String in ["camp", "spear"]:
		var b := _with("tunis")
		var e := _men(b, "B").filter(func(u: Unit) -> bool: return u.cls == "ele")[0] as Unit
		var a := _foot(b, "A")
		_only(b, [e, a] + _men(b, "A").slice(0, 5) + _men(b, "B").slice(0, 5))
		var r := _row(b, 5, 4)
		var to: Cell = r.line[0]
		if what == "camp": b.army.camps.A.i = to.i
		else: b.spear.i = to.i; b.spear.own = "A"
		b.place_unit(e, r.line[3])
		b.place_unit(a, r.line[4])
		e.hp = e.maxhp * 0.45
		b.bolters.append([e.id, r.line[4].i])
		Bolting.settle(b)
		assert_eq(b.hex_of(e), to)
		if what == "camp": assert_not_null(Army.camp(b, "A"), "it ran through the tents and took nothing")
		else:
			KingSpear.foe_holds(b)
			assert_eq(b.spear.own, "A")
			e.bolt = 2; e.wild = b.turn
			KingSpear.foe_holds(b)
			assert_eq(b.spear.own, "A", "nor on the turn its drivers lose to it")
			b.turn += 1
			KingSpear.foe_holds(b)
			assert_eq(b.spear.own, "B", "after that they are standing there because they mean to")

func test_men_driven_into_a_camp_take_it_only_if_they_stay() -> void:
	var b := _with("halycus")
	var a := _foot(b, "A")
	var c := Army.camp(b, "B")
	if b.unit_at(c): b.remove_unit(b.unit_at(c))
	b.place_unit(a, c)
	b.arrived(a, false)
	assert_not_null(Army.camp(b, "B"))
	Army.stood(b, "A")
	assert_null(Army.camp(b, "B"), "a turn later they are still in it")

func test_a_shove_takes_no_camp() -> void:
	var b := _with("halycus")
	var d := _foot(b, "B")
	var a := _foot(b, "A")
	_only(b, [a, d] + _men(b, "A").slice(0, 5) + _men(b, "B").slice(0, 5))
	var r := _row(b, 3, 3)
	b.army.camps.A.i = r.line[0].i
	b.place_unit(d, r.line[1]); b.place_unit(a, r.line[2])
	Ground.settle(b, a, d, "back")
	assert_eq(b.hex_of(d), r.line[0])
	assert_not_null(Army.camp(b, "A"))

func test_men_on_the_run_are_out_of_the_camp_before_we_choose() -> void:
	for key: String in ["halycus", "lily"]:
		var b := _with(key)
		var c := Army.camp(b, "B")
		if b.unit_at(c): b.remove_unit(b.unit_at(c)) if b.unit_at(c).boss == "" else b.place_unit(b.unit_at(c), b.free_near(c))
		var e := _foot(b, "B")
		b.place_unit(e, c)
		# nowhere to run to but out of the tents when it breaks
		e.pinned = true
		b.army.B.ledger = 200.0
		b.after_action()
		assert_true(Pursuit.asking(b), key)
		var o := b.unit_at(c)
		assert_true(o == null or o.side == "A", "%s: the camp is empty" % key)
		assert_eq(T.invariants(b), [])
	var b := _with("halycus")
	b.army.B.ledger = 200.0
	var c := Army.camp(b, "B")
	b.phase = "player"
	var e := _foot(b, "B")
	if b.unit_at(c): b.remove_unit(b.unit_at(c))
	b.place_unit(e, c)
	e.routed = true
	b.pursuit = {}
	Pursuit.ask(b)
	assert_null(b.unit_at(c))
	var a := _foot(b, "A")
	for n in b.map.neighbors(c): if b.unit_at(n) == null and b.step_cost(a, n) < 99: b.place_unit(a, n); break
	assert_true(Pursuit.choices(b)[1].ok, Pursuit.choices(b)[1].why)

# ------------------------------------------------------------------ turns and secrets given away

func test_battering_the_gate_from_inside_gives_the_climbers_away() -> void:
	var b := _built("lily", 3)
	b.auto = true
	var u: Unit = Climbers.who(b)[0]
	Climbers.send(b, u)
	b.start()
	b.turn = Climbers.COMES
	Climbers.turn(b, b.turn)
	assert_true(u.unseen)
	var g := b.map.at(6, 4)
	for n in b.map.neighbors(g):
		if n.col >= g.col or n.cost() >= 99: continue
		if b.unit_at(n): b.remove_unit(b.unit_at(n))
		b.place_unit(u, n); break
	assert_true(b.order_gate(u, g))
	assert_false(u.unseen)
	assert_eq(Climbers.of(b).stage, "seen")

func test_a_beast_out_of_hand_gets_no_second_turn() -> void:
	var b := _field()
	var e := b.side_units("A").filter(func(u: Unit) -> bool: return u.cls == "ele")[0] as Unit
	e.bolt = 1
	b.hold_rest()
	b.end_player_turn()
	assert_eq(e.bolt, 2)
	assert_false(b.can_order(e))
	b.place_unit(e, b.free_near(b.hex_of(b.hero_of("A"))))
	b.mom = 6
	b.skills = DB.data().skills.keys()
	var other := _foot(b, "A")
	b.place_unit(other, b.free_near(b.hex_of(b.hero_of("A"))))
	other.acted = true
	var again: String = DB.data().skills.keys().filter(func(k: String) -> bool: return DB.skill(k).get("act", "") == "again")[0]
	var feign: String = DB.data().skills.keys().filter(func(k: String) -> bool: return DB.skill(k).get("act", "") == "feign")[0]
	assert_false(b.hex_of(e) in Commands.targets(b, again))
	assert_true(b.hex_of(other) in Commands.targets(b, again))
	assert_true(Commands.use(b, feign))
	assert_true(b.can_order(other))
	assert_false(b.can_order(e))
	assert_false(b.can_order(_again(b).unit_by_id(e.id)), "nor after a save")

# ------------------------------------------------------------------ the promise to bring down the general

func _promised(fate := "taken") -> Dictionary:
	var b := _with("halycus")
	var c: Campaign = b.scenario.camp
	var men := _men(b, "A").filter(func(u: Unit) -> bool: return u.rec is Dictionary and u.cls in Battle.INF)
	c.data.ask = {"ch": 2, "uid": men[0].rec.uid, "k": "general", "uid2": "", "ans": 1, "s": 0, "was": ""}
	b.cp = 9
	var g := Plan.general(b)
	_only(b, men + _men(b, "B").slice(0, 5))
	var r := _row(b, 3, 2)
	b.place_unit(g, r.line[1]); b.place_unit(men[0], r.line[0]); b.place_unit(men[1], r.line[2])
	if fate != "taken": b.scenario = _Fate.of(b.scenario, fate)
	return {"b": b, "g": g, "u": men[0], "other": men[1], "camp": c}

class _Fate extends ChapterHalycus:
	var how := ""
	static func of(s: Scenario, f: String) -> _Fate:
		var o := _Fate.new()
		o.battle = s.battle; o.camp = s.camp; o.state = s.state; o.how = f
		o.relink()
		return o
	func fate() -> String: return how

func _kept(x: Dictionary) -> bool: return Asks.settle(x.camp, x.b)[2]

func test_a_promise_is_kept_by_whoever_kills_him() -> void:
	var x := _promised()
	x.g.hp = 1
	x.b.order_attack(x.u, x.g, null)
	assert_false(x.g.alive())
	assert_true(_kept(x))

func test_a_promise_is_kept_by_the_blow_at_him_that_breaks_the_army() -> void:
	for fate: String in ["taken", "away", "fell"]:
		var x := _promised(fate)
		x.b.army.B.ledger = 0.0
		x.b.army.B.ledger = Army._raw(x.b, "B") - 0.5
		x.g.facing = HexMap.dir_to(x.b.hex_of(x.g), x.b.hex_of(x.other))     # struck from behind, which is worth a point
		x.b.order_attack(x.u, x.g, null)
		assert_eq(x.b.army.broke, "B")
		assert_true(_kept(x), fate)

func test_a_promise_is_kept_by_the_last_to_strike_him_before_he_is_taken() -> void:
	for fate: String in ["taken", "away"]:
		var x := _promised(fate)
		x.b.order_attack(x.other, x.g, null)
		x.b.order_attack(x.u, x.g, null)
		assert_eq(x.g.struck_by, x.u.id)
		assert_eq(x.b.army.broke, "")
		x.b.army.B.ledger = 200.0
		x.b.after_action()
		assert_eq(_kept(x), fate == "taken", "%s: a man who got away from them wasn't brought down" % fate)

func test_a_promise_is_broken_when_others_had_the_last_of_him() -> void:
	var x := _promised()
	x.b.order_attack(x.u, x.g, null)
	x.b.order_attack(x.other, x.g, null)
	x.b.army.B.ledger = 200.0
	x.b.after_action()
	assert_false(_kept(x))

# ------------------------------------------------------------------ a plan with a name

func test_naming_his_plan_takes_half_the_steadiness_out_of_it_at_once() -> void:
	var b := _with("halycus", "refuse")
	var d := b.unit_by_id(int(b.plan.roles.keys()[0]))
	assert_eq(Plan.steady(b), Plan.STEADY)
	var a := _foot(b, "A")
	var was: int = b.calc(a, d, null, false).dmg
	Plan.say(b, "refuse")
	assert_almost_eq(1.0 - Plan.steady(b), (1.0 - Plan.STEADY) / 2.0, 0.001)
	assert_gt(int(b.calc(a, d, null, false).dmg), was)
	var c := _with("halycus", "refuse")
	Plan.say(c, "hammer")
	assert_eq(Plan.steady(c), Plan.STEADY, "a wrong guess changes nothing")

func test_a_named_plan_says_how_to_break_it() -> void:
	for row: Array in [["halycus", "envelop"], ["halycus", "refuse"], ["landing", "retreat"], ["tunis", "reserve"], ["landing", "hammer"]]:
		var b := _with(row[0], row[1])
		assert_eq(Plan.advice(b), {}, "nothing until it's named")
		Plan.say(b, row[1])
		var was := _pack(b)
		var x := Plan.advice(b)
		assert_eq(_pack(b), was)
		assert_ne(x.text, "", row[1])
		assert_true(x.cells.size() > 0 or x.ids.size() > 0, row[1])
		assert_between(x.turn, 3, 4)
		assert_eq(x.text.count("."), 2 if x.late else 1, x.text)
		assert_eq(x.ids.size(), 1 if row[1] in ["retreat", "refuse"] else 0)
		for i: int in x.cells: assert_true(Plan._walk(b.map.cells[i]))
		b.turn = 5
		assert_eq(Plan.advice(b).turn, 5)

func test_doing_what_it_says_breaks_it() -> void:
	var b := _with("halycus", "refuse")
	Plan.say(b, "refuse")
	b.plan.stage = "move"; b.turn = 3; b.plan.hold = 6
	var x := Plan.advice(b)
	assert_true(x.text.begins_with("Strike the marked "), x.text)
	var d := b.unit_by_id(x.ids[0])
	var a := _foot(b, "A")
	for i: int in x.cells: if b.unit_at(b.map.cells[i]) == null: b.place_unit(a, b.map.cells[i]); break
	b.attack(a, d)
	b.after_action()
	assert_eq(b.plan.stage, "broken")
	b = _with("tunis", "reserve")
	Plan.say(b, "reserve")
	x = Plan.advice(b)
	for i: int in x.cells: if b.unit_at(b.map.cells[i]) == null and not b.lair.has(i): b.place_unit(_foot(b, "A"), b.map.cells[i]); break
	assert_eq(Plan.ahead(b).stage, "broken")

# ------------------------------------------------------------------ before he marches, not after

func test_what_could_come_at_him_on_a_hex() -> void:
	var b := _with("halycus")
	b.turn = 3
	var h := b.hero_of("A")
	var rg := b.move_range(h)
	var was := _pack(b)
	var top := 0
	var t0 := Time.get_ticks_usec()
	for i: int in rg:
		var x := b.danger_at(h, rg[i].h)
		top = maxi(top, x.dmg)
		assert_eq(x.fall, x.dmg >= h.hp)
		assert_eq(x.ids.is_empty(), x.dmg == 0)
	gut.p("danger_at: %.2f ms a hex over %d hexes" % [(Time.get_ticks_usec() - t0) / 1000.0 / rg.size(), rg.size()])
	assert_eq(_pack(b), was, "asking changes nothing")
	assert_eq(T.invariants(b), [])
	assert_eq(b.danger_at(h, b.hex_of(_foot(b, "B"))), {})
	# in among them
	var e := Plan.general(b)
	var near := b.free_near(b.hex_of(e))
	var deep := b.danger_at(h, near)
	assert_gt(int(deep.dmg), 0)
	assert_gt(deep.ids.size(), 1)
	h.hp = 1
	assert_true(b.danger_at(h, near).fall)

func test_no_blow_in_his_next_turn_is_worse_than_that() -> void:
	for s in 4:
		var b := _with("halycus", "", 20 + s)
		var bot := Bot.new(b)
		for t in 4:
			bot.turn()
			if b.over or Pursuit.on(b): break
			var h := b.hero_of("A")
			var x := b.danger_at(h, b.hex_of(h))
			b.compute_intent()
			# (his arrows are thought out a company at a time, and two of them can count on the same hex. Only one can have it)
			var by := {}
			for r: Dictionary in b.intent.list: if r.t == h.id: by[[r.q, r.r]] = maxi(int(r.hi), by.get([r.q, r.r], 0))
			assert_lte(by.values().reduce(func(m: int, v: int) -> int: return m + v, 0), int(x.dmg), "seed %d turn %d" % [s, b.turn])
			b.end_player_turn()
			if b.over: break

func test_the_forecast_says_what_a_blow_takes_off_the_bar() -> void:
	var seen := {"dead": 0, "runs": 0, "side": 0}
	for s in 12:
		var b := _with("halycus", "", 30 + s)
		var d: Unit = _men(b, "B")[s % 5]
		var a := _foot(b, "A")
		_only(b, [a, d] + _men(b, "A").slice(0, 5) + _men(b, "B").slice(0, 7))
		var r := _row(b, 2, 2)
		b.place_unit(a, r.line[0]); b.place_unit(d, r.line[1])
		d.facing = HexMap.dir_to(r.line[1], r.line[0])
		match s % 3:
			0: d.hp = 1; seen.dead += 1
			1: d.mor = 1; d.hp = d.maxhp; seen.runs += 1
			2: d.facing = posmod(d.facing + 3, 6); d.hp = d.maxhp; d.mor = 100; seen.side += 1
		if s >= 6: b.army.B.ledger += Army._raw(b, "B") - 0.5
		var f := b.forecast(a, d)
		var t: Dictionary = b.stakes(a, d, r.line[0], f).army
		var was: int = Army.bar(b)[1]
		b.order_attack(a, d, null)
		assert_eq(t.breaks, s >= 6, "seed %d" % s)
		assert_eq(b.army.broke == "B", t.breaks, "seed %d" % s)
		if not t.breaks: assert_almost_eq(float(was - Army.bar(b)[1]), float(t.n), 1.01, "seed %d %s" % [s, t])
		assert_eq(Army.toll_words(t), "This breaks their army." if s >= 6 else "About %d off their army." % t.n)

func test_the_last_company_but_one_breaks_them() -> void:
	var b := _field()
	b.scenario.state.second = []
	var d := _men(b, "B")[0]
	var o := _men(b, "B")[1]
	for u in _men(b, "B"): if u != d and u != o: b.remove_unit(u); u.hp = 0
	b.army.B.ledger = -80.0
	var a := _foot(b, "A")
	var r := _row(b, 2)
	b.place_unit(a, r.line[0]); b.place_unit(d, r.line[1])
	assert_eq(Army.toll(b, a, d, b.forecast(a, d)).p, 0.0)
	d.hp = 1
	assert_true(Army.toll(b, a, d, b.forecast(a, d)).breaks)
	b.order_attack(a, d, null)
	assert_eq(b.army.broke, "B")

func test_the_blow_that_leaves_the_spear() -> void:
	var b := _with("beach")
	var a := _foot(b, "A")
	var e := _foot(b, "B")
	_only(b, [a, e] + _men(b, "A").slice(0, 5) + _men(b, "B").slice(0, 7))
	var r := _row(b, 4)
	b.spear.i = r.line[0].i; b.spear.own = "A"
	b.place_unit(a, r.line[0]); b.place_unit(e, r.line[2])
	var was := _pack(b)
	var x := b.stakes(a, e, r.line[1], b.forecast(a, e, r.line[1]))
	assert_true(x.leaves_spear)
	assert_gte(int(x.spear_risk), 1)
	assert_eq(_pack(b), was)
	assert_eq(T.invariants(b), [])
	b.place_unit(e, r.line[1])
	assert_false(b.stakes(a, e, r.line[0], b.forecast(a, e)).leaves_spear)
	assert_eq(b.attack_spot(a, e, false), r.line[0], "they strike from beside the spear when they can")
	b.spear.own = ""
	assert_false(b.stakes(a, e, r.line[2], b.forecast(a, e)).leaves_spear)
