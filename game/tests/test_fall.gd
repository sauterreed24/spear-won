extends "res://addons/gut/test.gd"
## What is done with a town that has fallen, and the name a side gets for it (Fall)

func _war(me := "car", foe := "rom") -> War:
	var b := War.create(me, foe, "m", 1.0, 5, "Menon", {})
	var w := b.scenario as War
	if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
	b.phase = "player"
	b.take_events()
	return w

## a free town with your company in it, taken for the asking
func _taken(w: War, side := "A", was := "N", how := "streets", nm := "") -> Dictionary:
	var b := w.battle
	for t: Dictionary in w.state.towns:
		if t.side != "N" or t.cap or nm != "" and t.name != nm: continue
		var c := w.cell(t)
		var m := b.unit_at(c)
		if m: b.withdraw([m])
		if was != "N": t.side = was; t.own = w.fac_of(was); t.of = was
		var u := b.mk_unit("hoplite", side, c.q, c.r, {"fac": w.fac_of(side)})
		w._capture(u, t, was, how in ["walls", "siege"], how)
		return {"t": t, "u": u}
	return {}

func test_you_are_asked_once() -> void:
	var w := _war()
	var x := _taken(w)
	assert_eq(int(Fall.asking(w).i), int(x.t.i))
	assert_true(Fall.answer(w, "spare"))
	assert_true(Fall.asking(w).is_empty())
	assert_eq(Fall.name_of(w, "A"), 1)
	assert_eq(x.t.side, "A")
	_taken(w, "A", "N", "paid")
	assert_true(Fall.asking(w).is_empty(), "a town that was bought came over by itself")

func test_nobody_answered() -> void:
	var w := _war()
	_taken(w)
	Fall.let_be(w)
	assert_eq(int(Fall.of(w).n.spare), 1)

func test_a_sack() -> void:
	var w := _war()
	var x := _taken(w, "A", "B")
	var had := w.gold("A")
	var will := Will.of(w, "B")
	var n := Fall.loot(w, "A", x.t)
	assert_gt(n, 0)
	assert_true(Fall.answer(w, "sack"))
	assert_eq(w.gold("A"), had + n)
	assert_eq(Will.of(w, "B"), will + Fall.HORROR)
	assert_eq(Fall.name_of(w, "A"), -2)
	assert_true(Fall.burnt(w, x.t))
	assert_eq(int(w.bld(x.t).walls), 0)
	var poor := w.town_income(x.t)
	assert_ne(Gifts.asleep(w, x.t), "", "its gift is gone")
	w.battle.turn += 1
	Fall.turn(w, "A")
	assert_true(x.u.acted, "they're no use to anybody the day after")
	w.battle.turn += Fall.BURNS
	Fall.turn(w, "A")
	assert_false(x.t.has("burnt"))
	assert_gt(w.town_income(x.t), poor)

func test_given_back() -> void:
	var w := _war()
	var x := _taken(w)
	var had := w.income("A")
	assert_true(Fall.answer(w, "free"))
	assert_eq(x.t.side, "N")
	assert_true(Fall.friend(x.t, "A"))
	assert_ne(w.battle.unit_at(w.cell(x.t)), x.u, "they've marched out")
	assert_eq(w.battle.unit_at(w.battle.hex_of(x.u)), x.u)
	assert_eq(w.battle.unit_at(w.cell(x.t)).side, "N")
	assert_eq(Fall.from_friends(w, "A"), Battle.jround(w.town_income(x.t, "A") * Fall.SHARE))
	assert_gt(w.income("A"), 0)
	assert_eq(Fall.name_of(w, "A"), 2)
	assert_not_null(had)
	var men := w.battle.side_units("A").filter(func(u: Unit) -> bool: return u.name == "Men of " + str(x.t.name))
	assert_eq(men.size(), 1, "and some of its men come along")
	Fall._march(w, "A", x.t)
	assert_eq(w.battle.side_units("A").filter(func(u: Unit) -> bool: return u.name == "Men of " + str(x.t.name)).size(), 1, "one company of them at a time")

func test_a_friends_gift_works_for_you() -> void:
	var w := _war()
	var name_: String = w.towns_of("N").filter(func(y: Dictionary) -> bool: return Gifts.TOWNS.has(y.name))[0].name
	var x := _taken(w, "A", "N", "streets", name_)
	Fall.answer(w, "free")
	assert_true(Gifts.has(w, "A", name_))
	assert_false(Gifts.has(w, "B", name_))
	Fall.broken(w, x.t, "A")
	assert_false(Gifts.has(w, "A", name_), "not once you've struck it")
	assert_eq(Fall.name_of(w, "A"), 0)

func test_over_the_walls() -> void:
	var w := _war()
	var b := w.battle
	var t: Dictionary = w.towns_of("B").filter(func(y: Dictionary) -> bool: return y.cap)[0]
	w.bld(t).walls = 1
	var c := w.cell(t)
	if b.unit_at(c): b.withdraw([b.unit_at(c)])
	var u := b.mk_unit("hoplite", "A", c.q, c.r, {"fac": "car"})
	assert_ne(Fall.cant_carry(w, u), "")
	t.siege = {"side": "A", "left": 3}
	assert_eq(Fall.cant_carry(w, u), "")
	var n := Fall.toll(w, u)
	assert_gt(n, 0)
	var hp := u.hp
	b.cp = 4
	assert_true(Fall.carry(w, u))
	assert_eq(int(u.hp), int(hp - n))
	assert_eq(t.side, "A")
	assert_true(Fall.burnt(w, t), "nobody was there to stop them")

func test_a_general_can_stop_them() -> void:
	var w := _war()
	var b := w.battle
	var h := b.hero_of("A")
	var t: Dictionary = w.towns_of("B")[0]
	var c := w.cell(t)
	if b.unit_at(c): b.withdraw([b.unit_at(c)])
	var u := b.mk_unit("hoplite", "A", c.q, c.r, {"fac": "car"})
	for q: Cell in b.map.within(c, 2):
		if b.unit_at(q) == null and q.t != "sea": b.occ.erase(b.hex_of(h).i); h.q = q.q; h.r = q.r; b.occ[q.i] = h; break
	t.siege = {"side": "A", "left": 3}
	b.cp = 4
	assert_true(Fall.carry(w, u))
	assert_false(Fall.burnt(w, t))
	assert_eq(int(Fall.asking(w).i), int(t.i), "so it's up to you")

func test_a_name_goes_ahead() -> void:
	var w := _war()
	var b := w.battle
	Fall._name(w, "A", -3)
	Fall.of(w).first.A = "Gela"
	assert_true(Fall.feared(w, "A"))
	assert_eq(Fall.envoys_k(w, "A"), 0.5)
	var t: Dictionary = w.towns_of("N").filter(func(y: Dictionary) -> bool: return b.map.neighbors(w.cell(y)).any(func(h: Cell) -> bool: return b.unit_at(h) == null and h.t != "sea"))[0]
	w.bld(t).walls = 0
	var h: Cell = b.map.neighbors(w.cell(t)).filter(func(q: Cell) -> bool: return b.unit_at(q) == null and q.t != "sea")[0]
	b.mk_unit("hoplite", "A", h.q, h.r, {"fac": "car"})
	for i in 12: if t.side == "N": Fall.turn(w, "A")
	assert_eq(t.side, "A", "they'd heard")
	assert_true(Fall.asking(w).is_empty())
	Fall._name(w, "A", 6)
	assert_true(Fall.trusted(w, "A"))
	assert_eq(Fall.envoys_k(w, "A"), 2.0)

func test_he_burns_one_of_yours_and_some_get_out() -> void:
	var w := _war()
	var t: Dictionary = w.towns_of("A").filter(func(y: Dictionary) -> bool: return y.cap)[0]
	var o: Dictionary = w.towns_of("N").filter(func(y: Dictionary) -> bool: return not y.cap)[0]
	o.side = "A"; o.own = "car"; w.bld(o).hall = 2
	assert_not_null(t)
	var c := w.cell(o)
	if w.battle.unit_at(c): w.battle.withdraw([w.battle.unit_at(c)])
	var u := w.battle.mk_unit("hastati", "B", c.q, c.r, {"fac": "rom"})
	var was := w.battle.side_units("A").size()
	o.side = "B"
	Fall.do_it(w, {"i": o.i, "id": u.id, "was": "A", "how": "streets"}, "sack")
	assert_eq(w.battle.side_units("A").size(), was + 1)

func test_it_comes_through_a_save() -> void:
	var w := _war()
	var x := _taken(w)
	Fall._name(w, "A", -2)
	var again := (Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict()))).scenario as War)
	assert_eq(int(Fall.asking(again).i), int(x.t.i))
	assert_eq(Fall.name_of(again, "A"), -2)
	assert_true(Fall.answer(again, "sack"))

func test_whole_wars_use_all_three() -> void:
	for foe: String in ["rom", "syr"]:
		var b := War.create("car", foe, "s", 1.0, 11, "Menon", {})
		var w := b.scenario as War
		await b.start()
		var bot := WarBot.new(b)
		while not b.over and b.turn < 16:
			await bot.turn()
			assert_true(b.over or Fall.asking(w).is_empty())
			if not b.over: await b.end_player_turn()
			b.take_events()
		assert_gt(int(Fall.of(w).n.spare) + int(Fall.of(w).n.sack) + int(Fall.of(w).n.free), 0)

func test_the_company_that_beat_the_garrison_may_go_in() -> void:
	var w := _war()
	var b := w.battle
	for t: Dictionary in w.state.towns:
		if t.side != "N" or War._i(w.bld(t).get("walls", 0)) > 0: continue
		var c := w.cell(t)
		var from: Cell = null
		for n in b.map.neighbors(c): if n.cost() < 99 and not n.water() and b.unit_at(n) == null: from = n
		if from == null: continue
		var m := b.unit_at(c)
		if m: b.withdraw([m])
		var a := b.mk_unit("hoplite", "A", from.q, from.r, {"fac": w.fac_of("A")})
		var d := b.mk_unit("slinger", "N", c.q, c.r, {"fac": "neu"})
		d.hp = 0
		b.occ.erase(c.i)
		Ground.settle(b, a, d, "")
		assert_eq(Ground.who(b), a)
		Ground.step_up(b)
		assert_eq(t.side, "A")
		assert_eq(int(Fall.asking(w).i), int(t.i))
		return

func test_the_last_page_says_what_was_done_to_the_towns() -> void:
	var w := _war()
	assert_eq(Fall.told(w), "")
	Fall.of(w).did = {"A": {"Henna": {"w": "sack"}, "Akragas": {"w": "free"}}, "B": {"Himera": {"w": "sack"}, "Gela": {"w": "sack"}}}
	assert_true(Fall.told(w).begins_with("You burned Henna and gave Akragas back to its own people."), Fall.told(w))
	assert_true(Fall.told(w).ends_with("burned Himera and Gela."), Fall.told(w))

## with no screen the films are skipped, so nobody would know if one of them stopped halfway and left its wall standing on the map
func test_every_film_plays_to_its_end() -> void:
	var w := _war()
	var b := w.battle
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.spd = 3.0
	v.hud.auto = true          # nobody here to click through what they say
	await wait_process_frames(2)
	KingCharge.in_full = true
	var towns: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return not t.cap).slice(0, 2)
	for i in 2:
		var t: Dictionary = towns[i]
		var c := w.cell(t)
		if b.unit_at(c): b.withdraw([b.unit_at(c)])
		var u := b.mk_unit("hoplite", "A", c.q, c.r, {"fac": "car"})
		t.siege = {"side": "A", "left": 3}
		b.cp = 4
		b._look_again()
		b.take_events()
		v._sync()
		assert_true(Fall.carry(w, u), str(t.name))
		if Fall.asking(w).size(): Fall.answer(w, ["sack", "spare"][i])
		else: Fall.do_it(w, {"i": t.i, "id": u.id, "was": "N", "how": "walls"}, "free")
		var done := [false]
		var go := func() -> void: await v.play(b.take_events()); done[0] = true
		go.call()
		await wait_until(func() -> bool: return done[0], 40.0)
		assert_true(done[0], "%s: the film came to an end" % t.name)
		assert_false(v.get_children().any(func(x: Node) -> bool: return x is KingCharge or x.name == &"TheWall" and not x.is_queued_for_deletion()), "and put everything away")
		assert_eq(Engine.time_scale, 1.0)
	KingCharge.in_full = false

## what a player who broke the men outside is offered on the spot (BattleView._offer_ground)
func test_straight_over_the_walls_after_breaking_the_men_outside() -> void:
	var w := _war()
	var b := w.battle
	for t: Dictionary in w.state.towns:
		if t.side != "N" or t.cap: continue
		var c := w.cell(t)
		if b.unit_at(c): b.withdraw([b.unit_at(c)])
		var by: Array = b.map.neighbors(c).filter(func(h: Cell) -> bool: return b.unit_at(h) == null and h.cost() < 99)
		if by.is_empty(): continue
		w.bld(t).walls = 1
		var u := b.mk_unit("hoplite", "A", by[0].q, by[0].r, {"fac": w.fac_of("A")})
		assert_eq(Fall.cant_carry(w, u, t), "")
		var says := Fall.toll(w, u, t)
		assert_gt(says, 0)
		u.acted = true
		b.place_unit(u, c)
		w.on_move(u, c)
		assert_false(t.siege.is_empty())
		assert_false(Fall.carry(w, u), "their orders are spent")
		var hp := u.hp
		assert_true(Fall.carry(w, u, true))
		assert_eq(roundi(hp - u.hp), says, "it costs what was said")
		assert_eq(t.side, "A")
		assert_true(u.acted)
		return

func test_a_town_you_gave_back_isnt_bought_back() -> void:
	var w := _war()
	var x := _taken(w)
	Fall.answer(w, "free")
	var h := w.battle.hero_of("A")
	var c := w.cell(x.t)
	var by: Array = w.battle.map.within(c, 2).filter(func(o: Cell) -> bool: return w.battle.unit_at(o) == null and o.cost() < 99)
	w.battle.place_unit(h, by[0])
	w.state.gold.A = 5000
	assert_false(w.envoy_towns(h).has(x.t))
	assert_false(w.send_envoys(h, x.t))
	assert_true(w.pay_town(h).get("name", "") != x.t.name)

func test_a_new_company_can_be_sent_home() -> void:
	var w := _war()
	var t := w.cap_town("A")
	w.state.gold.A = 3000
	var k: String = w.recruitable(w.fac_of("A"), w.bld(t), t, "A")[0]
	var n := w.battle.side_units("A").size()
	var u := w.recruit("A", t, k)
	assert_eq(WarWorks.levy(w, "A", t, k).size(), 1)
	assert_true(WarWorks.send_home(w, "A", t, k))
	assert_eq(w.gold("A"), 3000)
	assert_eq(w.battle.side_units("A").size(), n)
	assert_false(u.alive() and w.battle.units.has(u))
	assert_false(WarWorks.send_home(w, "A", t, k))
	w.recruit("A", t, k)
	w.battle.turn += 1
	assert_true(WarWorks.levy(w, "A", t, k).is_empty())
