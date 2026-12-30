extends "res://addons/gut/test.gd"
## The table: plans of your own in War, what they're worth, and the one who goes by himself (Counsel)

func _war(me := "mac", foe := "car", seed_v := 5) -> War:
	var b := War.create(me, foe, "m", 1.0, seed_v, "Menon", {})
	var w := b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	b.turn = Counsel.FROM
	b.take_events()
	return w

func _plan(w: War, k: String, who := "craterus", more := {}) -> Dictionary:
	var p := {"who": who, "k": k, "targets": [], "ids": [], "n": "it", "got": [], "held": 0, "days": 6, "begun": w.battle.turn, "due": w.battle.turn + 6}.merged(more, true)
	Counsel.of(w).plan = p
	return p

func test_the_table_is_laid_and_they_dont_all_want_the_same() -> void:
	for me: String in ["mac", "rom", "car", "syr"]:
		var w := _war(me, "car" if me != "car" else "rom")
		Counsel.turn(w, "A")
		assert_true(Counsel.laid(w), me)
		var L: Array = Counsel.of(w).table
		assert_between(L.size(), 2, 4)
		var kinds := {}
		for p: Dictionary in L:
			kinds[p.k] = true
			assert_ne(p.n, "")
			assert_ne(Counsel.task(w, p), "")
			assert_ne(Counsel.gain(w, p), "")
		assert_eq(kinds.size(), L.size())
		assert_ne(Counsel.bot_pick(w), "")

func test_not_before_its_turn_and_not_while_one_runs() -> void:
	var w := _war()
	w.battle.turn = Counsel.FROM - 1
	Counsel.turn(w, "A")
	assert_false(Counsel.laid(w))
	w.battle.turn = Counsel.FROM
	Counsel.turn(w, "A")
	assert_true(Counsel.take(w, Counsel.of(w).table[0].who))
	assert_false(Counsel.laid(w))
	w.battle.turn += 3
	Counsel.turn(w, "A")
	assert_false(Counsel.laid(w), "he has one running")

func test_an_army_broken_is_craterus_right() -> void:
	var w := _war()
	_plan(w, "army")
	Counsel.broke(w, "A")
	assert_eq(Counsel.plan(w).k, "army")
	var was := Will.of(w, "B")
	Counsel.broke(w, "B")
	assert_true(Counsel.plan(w).is_empty())
	assert_eq(Will.of(w, "B"), was + Counsel.WILL.army)
	assert_eq(Counsel.of(w).done[0].how, "off")
	assert_ne(Counsel.told(w), "")

func test_the_road_has_to_be_held_for_a_turn() -> void:
	var w := _war()
	var L: Array = w.towns_of("N").slice(0, 2)
	_plan(w, "road", "seleucus", {"targets": L.map(func(t: Dictionary) -> int: return int(t.i))})
	for t: Dictionary in L: t.side = "A"
	var n := w.battle.side_units("A").size()
	Counsel.turn(w, "A")
	assert_eq(Counsel.plan(w).get("k", ""), "road")
	Counsel.turn(w, "A")
	assert_true(Counsel.plan(w).is_empty())
	assert_eq(w.battle.side_units("A").size(), n + 1, "somebody from along it has joined")

func test_two_gates_without_a_blow() -> void:
	var w := _war()
	_plan(w, "gates", "ptolemy")
	var L := w.towns_of("N")
	var g := w.gold("A")
	Counsel.took(w, L[0], "A", "streets")
	assert_eq(Counsel.plan(w).got.size(), 0)
	Counsel.took(w, L[0], "A", "paid")
	Counsel.took(w, L[1], "A", "paid")
	assert_true(Counsel.plan(w).is_empty())
	assert_eq(w.gold("A"), g + Counsel.PURSE)

func test_a_town_talked_round_counts_as_much_as_one_that_was_paid() -> void:
	var w := _war()
	_plan(w, "gates", "ptolemy")
	var L: Array = w.towns_of("N").slice(0, 2)
	w.join_town(L[0], "A")
	assert_eq(Counsel.plan(w).got, [int(L[0].i)])
	w.join_town(L[1], "A")
	assert_true(Counsel.plan(w).is_empty(), "both of them, so it has come off")

func test_out_of_days() -> void:
	var w := _war()
	_plan(w, "man", "perdiccas")
	w.battle.turn += 7
	var was := Will.of(w, "A")
	Counsel.turn(w, "A")
	assert_eq(Will.of(w, "A"), was + Counsel.LATE)
	assert_eq(Counsel.of(w).out, "perdiccas")
	w.battle.turn += Counsel.AGAIN
	Counsel.turn(w, "A")
	assert_true(Counsel.laid(w))
	assert_false(Counsel.of(w).table.any(func(p: Dictionary) -> bool: return p.who == "perdiccas"))

func test_passed_over_twice_he_goes_by_himself() -> void:
	var w := _war()
	var b := w.battle
	var gone := ""
	var had := b.side_units("A").size()
	for i in 2:
		Counsel.turn(w, "A")
		assert_true(Counsel.laid(w))
		Counsel.take(w, "ptolemy")
		Counsel.of(w).plan = {}
		b.turn = int(Counsel.of(w).next)
	var u := Counsel.his(w)
	assert_not_null(u)
	if u == null: return
	assert_eq(b.side_units("A").size(), had, "he takes one of yours and raises none")
	gone = u.wing
	assert_ne(gone, "ptolemy")
	assert_false(b.can_order(u))
	assert_false(u in Standing.pending(b))
	var far := HexMap.dist(u, Counsel._his_goal(w))
	Counsel.marches(w)
	assert_true(u.acted)
	assert_lt(HexMap.dist(u, Counsel._his_goal(w)), far, "he goes where he wanted to")
	# a company of yours comes up beside him
	u.acted = false
	for n in b.map.neighbors(b.hex_of(u)):
		if b.unit_at(n) or n.cost() >= 99: continue
		b.mk_unit("hoplite", "A", n.q, n.r, {"fac": "mac"})
		break
	Counsel.turn(w, "A")
	assert_eq(u.wing, "")
	assert_true(b.can_order(u))

func test_he_stays_when_you_have_nobody_to_spare() -> void:
	var w := _war()
	var b := w.battle
	var p := {"who": "perdiccas", "k": "man", "targets": [], "ids": [], "n": "Hamilcar"}
	assert_eq(Counsel.would_take(w, p).t, "prodromoi", "he likes a horse")
	assert_false(Counsel.will_go(w, p), "not the first time")
	Counsel.of(w).over.perdiccas = 1
	assert_true(Counsel.will_go(w, p))
	while Counsel._men(w).filter(func(u: Unit) -> bool: return not u.hero and u.cls != "siege").size() > Counsel.LEAVES:
		b.remove_unit(b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and u.cls != "siege")[0])
	assert_null(Counsel.would_take(w, p))
	assert_false(Counsel.will_go(w, p))

func test_his_company_lost_costs_you() -> void:
	var w := _war()
	Counsel._goes(w, {"who": "perdiccas", "k": "man", "targets": [], "ids": [], "n": "Hamilcar"})
	var u := Counsel.his(w)
	var was := Will.of(w, "A")
	w.battle.remove_unit(u)
	Counsel.fell(w, u)
	assert_eq(Will.of(w, "A"), was + Counsel.HIS_LOST)
	assert_true(Counsel.of(w).own.is_empty())

func test_the_blow_is_harder_and_says_whose_plan() -> void:
	var w := _war()
	var b := w.battle
	var a := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)[0] as Unit
	var g := Scheme.general(w)
	var mods := []
	assert_eq(Counsel.hit(w, a, g, mods), 1.0)
	_plan(w, "man", "perdiccas", {"ids": [g.id]})
	assert_eq(Counsel.hit(w, a, g, mods), Counsel.HIT)
	assert_eq(mods[0][0], "Perdiccas' plan")
	assert_eq(Counsel.hit(w, g, a, mods), 1.0)

func test_it_comes_back_from_a_save() -> void:
	var w := _war()
	Counsel.turn(w, "A")
	Counsel.take(w, Counsel.of(w).table[0].who)
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.battle.to_dict()))
	var w2 := Battle.from_dict(d).scenario as War
	assert_eq(JSON.stringify(Counsel.of(w2), "", true), JSON.stringify(Counsel.of(w), "", true))

func test_everybody_has_a_face_and_something_to_say() -> void:
	var w := _war()
	for fac: String in Counsel.TABLE:
		for who: String in Counsel.TABLE[fac]:
			assert_true(Portraits.LOOKS.has(CounselTalk.face(who)), who)
			var p := {"who": who, "k": Counsel.TABLE[fac][who], "n": "his army near Gela"}
			for s: String in CounselTalk.SAY[who]: assert_false("{" in CounselTalk._in(s, p.n), s)
			assert_true(CounselTalk._in("{n}. Go.", p.n).begins_with("His army"))
			for what: String in ["off", "late"] + (["goes", "falls_in", "his_off", "his_lost"] if Counsel.TAKES.has(who) else []): assert_ne(CounselTalk.after(who, what, "Gela"), "", who + what)
			assert_ne(CounselTalk.say(w, p), "")

func test_a_company_that_comes_up_beside_him_stops_him_there_and_then() -> void:
	var w := _war()
	var b := w.battle
	Counsel._goes(w, {"who": "perdiccas", "k": "man", "targets": [], "ids": [], "n": "Hamilcar"})
	var u := Counsel.his(w)
	var o := b.side_units("A").filter(func(x: Unit) -> bool: return x != u and not x.hero and x.t != "militia" and HexMap.dist(x, u) > 1)
	assert_gt(u.hp * 2, u.maxhp)
	var far: Unit = b.mk_unit("hoplite", "A", b.hex_of(w.battle.hero_of("A")).q, b.hex_of(w.battle.hero_of("A")).r, {"fac": "mac"}) if o.is_empty() else o[0]
	b.finish_unit(far)
	assert_ne(u.wing, "", "nobody near him yet")
	for n in b.map.neighbors(b.hex_of(u)):
		if b.unit_at(n) or n.cost() >= 99: continue
		b.place_unit(far, n)
		break
	b.finish_unit(far)
	assert_eq(u.wing, "")
	assert_true(b.take_events().any(func(e: Dictionary) -> bool: return e.e == "counsel" and e.what == "falls_in"))

func test_he_doesnt_ride_off_with_men_who_are_nearly_done() -> void:
	var w := _war()
	var p := {"who": "perdiccas", "k": "man", "targets": [], "ids": [], "n": "Hamilcar"}
	var u := Counsel.would_take(w, p)
	u.hp = u.maxhp * 0.3
	assert_ne(Counsel.would_take(w, p), u)

func test_two_free_towns_next_door_are_worth_less() -> void:
	var w := _war()
	for t: Dictionary in w.state.towns: if t.side == "N" and HexMap.dist(w.cell(t), w.cap_cell("A")) > Counsel.NEAR: t.side = "A"
	var p := Counsel.lay(w, "road")
	if p.is_empty(): pass_test("nothing near"); return
	p.k = "road"
	var near: bool = p.targets.all(func(i: int) -> bool: return w.town_at(w.battle.map.cells[i]).side == "N")
	assert_eq(Counsel.worth(p), Counsel.NEAR_WILL if near else Counsel.WILL.road)
	assert_eq(Counsel.worth({"k": "road"}), Counsel.WILL.road, "and one from an older save is what it was")

func test_he_says_so_when_theres_a_turn_left_after_this() -> void:
	var w := _war()
	_plan(w, "man", "perdiccas")
	w.battle.turn += 5
	Counsel.turn(w, "A")
	assert_true(w.battle.take_events().any(func(e: Dictionary) -> bool: return e.e == "counsel" and e.what == "short"))
	assert_ne(CounselTalk.after("perdiccas", "short"), "")

# ------------------------------------------------------------------ your general in their hands

func _lost_him(w: War) -> Unit:
	var h := w.battle.hero_of("A")
	h.lvl = 6
	WarPursuit._taken(w.battle, Scheme.general(w), h)
	return h

func test_he_comes_back_when_an_army_of_theirs_breaks() -> void:
	var w := _war()
	_lost_him(w)
	assert_true(OurMan.held(w))
	assert_eq(int(w.state.hero.lvl), 6, "at the level he had")
	OurMan.freed(w)
	assert_false(OurMan.held(w))
	w._general_back("A")
	assert_eq(w.battle.hero_of("A").lvl, 6)

func test_he_can_be_paid_for() -> void:
	var w := _war()
	_lost_him(w)
	w.state.gold.A = OurMan.PRICE - 1
	assert_false(OurMan.pay(w))
	w.state.gold.A = OurMan.PRICE + 5
	assert_true(OurMan.pay(w))
	assert_eq(w.gold("A"), 5)
	assert_false(OurMan.pay(w), "once is enough")

func test_the_table_is_laid_without_him_and_craterus_wants_him_back() -> void:
	var w := _war()
	_lost_him(w)
	assert_true(Counsel.can_lay(w))
	var p := {"who": "craterus", "k": "army", "n": "his army near Gela"}
	assert_string_contains(CounselTalk.say(w, p), "Menon")
	assert_string_contains(Counsel.gain(w, p), "Menon")

func test_an_army_a_company_from_running_says_so() -> void:
	var w := _war()
	var b := w.battle
	assert_true(OurMan.edge(b).is_empty(), "nobody's fighting")
	var h := b.hero_of("A")
	var g := Scheme.general(w)
	var mine := b.side_units("A").filter(func(u: Unit) -> bool: return u != h and Fields.counts(u))
	var his := b.side_units("B").filter(func(u: Unit) -> bool: return u != g and Fields.counts(u))
	var f := {"id": 1, "broke": "", "A": Fields._side(), "B": Fields._side(), "shown": [100, 100], "at": -1}
	for u: Unit in [h] + mine.slice(0, 4): f.A.ids[u.id] = 10.0
	for u: Unit in [g] + his.slice(0, 3): f.B.ids[u.id] = 10.0
	w.state.fields = [f]
	assert_true(OurMan.edge(b).is_empty(), "all of them fresh")
	f.A.ledger = 80.0
	assert_true(OurMan.edge(b).him)
	assert_true(Fields.raw(b, f, "A") > 0.0, "and it hasn't broken yet")
