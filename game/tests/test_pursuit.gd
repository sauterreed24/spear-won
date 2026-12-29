extends GutTest
## The turn after a break: the three things it can go on and what each does to the battles that follow.

func _broken(ch := 2, key := "halycus", seed_v := 7) -> Battle:
	var c := Campaign.create()
	c.data.ch = ch
	var b := Chapters.make(key).build(c, 1.0, seed_v)
	b.auto = true
	b.start()
	b.events.clear()
	b.army.B.ledger = 200.0
	b.after_action()
	# broken before either army had moved, they are all too far off. One of them was slow
	if not b.over:
		var d: Unit = b.side_units("B").filter(func(u: Unit) -> bool: return u.routed)[0]
		_beside(b, d, b.side_units("A")[0])
	return b

## a battle fought to the end of his army by the bot, stopped where the three cards come up. Null when it was lost
func _fought(key: String, s: int) -> Battle:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	seed(s)
	var b := Chapters.make(key).build(c, 1.0, s)
	b.auto = true
	var bot := Bot.new(b)
	bot.before()
	b.start()
	b.army.B.ledger = 30.0
	while not b.over and b.turn < 30:
		bot._orders()
		if not Pursuit.on(b) and not b.over: b.end_player_turn()
		if Pursuit.asking(b): return b
	return null

func _ours(b: Battle, t: String) -> Unit: return b.side_units("A").filter(func(x: Unit) -> bool: return x.t == t)[0]

func _again(b: Battle) -> Battle:
	var c := Campaign.from_json(b.scenario.camp.to_json())
	var o := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.data.roster, c.data.hero)
	o.scenario.camp = c
	return o

## stand one company next to another
func _beside(b: Battle, u: Unit, d: Unit) -> void:
	for n in b.map.neighbors(b.hex_of(d)):
		if n.cost() < 99 and not b.unit_at(n): b.place_unit(u, n); return

func _next(c: Campaign, key: String) -> Battle:
	c.data.ch = {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}[key]
	return Chapters.make(key).build(c, 1.0, 9)

func test_it_waits_for_a_choice() -> void:
	var b := _broken()
	assert_true(Pursuit.asking(b))
	assert_false(b.over)
	for u in b.side_units("A"): assert_false(b.can_order(u))
	assert_eq(Pursuit.choices(b).map(func(x: Dictionary) -> String: return x.k), ["ride", "camp", "go"])
	var c := _again(b)
	assert_eq(c.pursuit, b.pursuit)
	assert_true(Pursuit.asking(c), "closing the game doesn't lose it")
	assert_true(Pursuit.choose(c, "ride"))
	assert_true(_again(c).side_units("A").any(func(u: Unit) -> bool: return u.mv_buff == Pursuit.FAR))
	assert_eq(_again(c).pursuit, c.pursuit)

func test_no_pursuit_at_the_end_or_in_a_single_battle() -> void:
	assert_true(_broken(6, "byrsa").over)
	var f := FieldBattle.create({"field": "tunis", "end": 0, "pfac": "mac", "foe": "car", "purse": 1000, "tod": "day", "wx": "clear", "diff": 1.0, "seed": 5, "army": FieldBattle.buy("mac", 1000, 6)})
	f.start()
	f.army.B.ledger = 200.0
	f.after_action()
	assert_true(f.over and f.won)

func test_orders_cost_nothing_and_everyone_is_fresh() -> void:
	var b := _broken()
	Pursuit.choose(b, "ride")
	b.cp = 0
	for u in b.side_units("A"):
		assert_true(b.can_order(u))
		assert_eq(b.cost(u), 0)
	assert_eq(King.why_not(b), "The battle is won")
	assert_eq(Commands.why_not(b, "press"), "The battle is won")

func test_horse_and_light_foot_go_two_hexes_farther() -> void:
	var b := _broken()
	var was := {}
	for u in b.side_units("A"): was[u] = b.move_range(u).size()
	Pursuit.choose(b, "ride")
	for u: Unit in was:
		if u.cls in Pursuit.LIGHT: assert_gt(b.move_range(u).size(), was[u])
		else: assert_eq(b.move_range(u).size(), was[u])

func test_a_broken_company_struck_is_gone_and_the_forecast_says_so() -> void:
	var b := _broken()
	Pursuit.choose(b, "ride")
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return x.t == "hypaspist")[0]
	var d: Unit = b.side_units("B")[0]
	_beside(b, u, d)
	var f := b.forecast(u, d)
	assert_eq(f.kill_p, 1.0)
	assert_null(f.c)
	var hp := u.hp
	b.order_attack(u, d, null)
	assert_false(d.alive())
	assert_eq(u.hp, hp)
	assert_eq(int(b.pursuit.caught), 1)
	assert_eq(b.pursuit.struck, [u.rec.uid])
	assert_eq(T.invariants(b), [])
	b.end_player_turn()
	assert_true(b.over and b.won)

func test_what_was_caught_is_missing_next_time_and_the_riders_are_tired() -> void:
	for caught: int in [1, 2, 3, 4, 6, 9]:       # quarters of a company
		var b := _broken(0, "beach")
		var c: Campaign = b.scenario.camp
		Pursuit.choose(b, "ride")
		b.pursuit.caught = caught
		b.pursuit.quarters = caught
		b.pursuit.struck = [c.data.roster[0].uid]
		b.end_player_turn()
		var full := _next(Campaign.create(), "eryxA")
		var sm := c.win_battle(b, b.scenario.choose(0))
		var want := mini(2, caught / 4)
		var part := caught % 4 if caught < 8 else 0
		assert_eq(int(sm.pursuit.fewer), want)
		assert_eq(int(sm.pursuit.thin), part)
		assert_eq(Pursuit.short_of(sm.pursuit) != "", true)
		var n := _next(c, "eryxA")
		assert_eq(n.side_units("B").size(), full.side_units("B").size() - want)
		assert_eq(int(n.scenario.state.foes0), int(full.scenario.state.foes0) - want)
		assert_eq(n.units.filter(func(u: Unit) -> bool: return u.side == "B" and u.hp < u.maxhp).size(), 1 if part else 0, "one of them has men missing")
		assert_eq(Pursuit.arrival(n.scenario).size(), 1, "you're told")
		for u in n.side_units("A"):
			if u.rec is Dictionary and not u.hero and u.rec.uid == c.data.roster[0].uid: assert_eq(u.mor, 80.0)
		# it's used up when that battle is won, and still owed if it is lost
		var again := _next(Campaign.from_json(c.to_json()), "eryxA")
		assert_eq(again.side_units("B").size(), n.side_units("B").size())
		Pursuit.settle(c, n)
		assert_eq(int(c.data.wake.fewer) + int(c.data.wake.thin), 0)

func test_a_company_in_good_order_counts_twice_a_worn_one() -> void:
	var b := _broken()
	Pursuit.choose(b, "ride")
	var u := _ours(b, "hypaspist")
	var d: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	for part: float in [1.0, 0.5, 0.49, 0.1]:
		d.hp = d.maxhp * part
		assert_eq(Pursuit.quarters(d), 2 if part >= 0.5 else 1, str(part))
	_beside(b, u, d)
	b.order_attack(u, d, null)
	assert_eq([int(b.pursuit.caught), int(b.pursuit.quarters)], [1, 1])

func test_the_card_is_closed_when_nobody_can_be_caught() -> void:
	var b := _broken()
	for u in b.side_units("A"): u.pinned = true; u.mv = 0
	for u in b.side_units("B"):
		for h in b.map.cells:
			if h.cost() < 99 and not h.edge and b.unit_at(h) == null and b.nearest_dist(h, b.side_units("A")) > 7: b.place_unit(u, h); break
	assert_eq(Pursuit.matches(b).size(), 0)
	var x: Dictionary = Pursuit.choices(b)[0]
	assert_false(x.ok)
	assert_eq(x.why, "Nobody running can be reached.")
	assert_false(Pursuit.choose(b, "ride"))
	assert_true(Pursuit.asking(b))
	assert_true(Pursuit.choose(b, "go"), "letting them go is always open")

func test_the_card_is_closed_when_their_next_army_can_be_no_shorter() -> void:
	var b := _broken()
	Pursuit.wake(b.scenario.camp).fewer = 2
	var u := _ours(b, "hypaspist")
	_beside(b, u, b.side_units("B")[0])
	assert_false(Pursuit.choices(b)[0].ok)
	Pursuit.wake(b.scenario.camp).fewer = 1
	Pursuit.wake(b.scenario.camp).thin = 3
	assert_true(Pursuit.choices(b)[0].ok)
	assert_eq(int(Pursuit.offer(b).quarters), 1, "a quarter of a company is all that's left to take")
	b.scenario.state.fewer = 1
	assert_eq(Pursuit.room(b), 8, "those who were missing today have been counted already")

func test_everything_the_card_promises_can_be_had() -> void:
	var met := 0
	var kinds := {}
	for key: String in ["beach", "eryxA", "halycus", "landing", "tunis", "lily"]:
		for s in 3:
			var b := _fought(key, 500 + s)
			if b == null: continue
			var x := Pursuit.offer(b)
			assert_eq(Pursuit.choices(b)[0].ok, x.full + x.worn > 0)
			assert_lte(int(x.full) + int(x.worn), int(x.run))
			if x.full + x.worn == 0: continue
			met += 1
			var card: Dictionary = PursuitCards.words(b)[0]
			assert_lt((str(card.gain) + str(card.cost)).length(), 175, "read in five seconds: " + str(card.gain))
			var list := Pursuit.matches(b)
			assert_eq(list.size(), x.full + x.worn)
			kinds[list.size() < x.run] = true
			Pursuit.choose(b, "ride")
			for row: Array in list:
				assert_true(b.over or b.order_attack(row[0], row[1], row[2]), "%s %d" % [key, s])
				assert_false(row[1].alive())
			assert_eq(int(b.pursuit.caught), list.size(), "%s %d: every one of them, by one of ours each" % [key, s])
			assert_gte(int(b.pursuit.quarters), int(x.quarters))
			if not b.over: b.end_player_turn()
			var r := Pursuit.settle(b.scenario.camp, b)
			assert_eq(int(r.fewer) * 4 + int(r.thin), int(x.quarters), "and it pays what it said")
			assert_ne(Pursuit.short_of(r), "")
			assert_true(Pursuit.short_of(r) in AfterBreak.brought(r, b)[0], "the report says it in the same words")
	assert_gt(met, 6)
	assert_true(kinds.has(true), "and there are battles where somebody gets away")

func test_a_broken_army_runs_apart_and_the_worn_dont_get_far() -> void:
	var b := _broken()
	b = Chapters.make("halycus").build(b.scenario.camp, 1.0, 7)
	b.auto = true
	b.start()
	var men := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	var tired: Unit = men[0]
	tired.hp = tired.maxhp * 0.3
	var at := {}
	for u: Unit in men: at[u] = b.hex_of(u)
	b.events.clear()
	b.army.B.ledger = 200.0
	b.after_action()
	var steps := {}
	for e: Dictionary in b.events: if e.e == "move": steps[int(e.id)] = steps.get(int(e.id), 0) + e.path.size() - 1
	assert_lte(int(steps.get(tired.id, 0)), tired.mv / 2)
	var touching := 0
	for u: Unit in men: for o: Unit in men: if o.id > u.id and HexMap.dist(u, o) == 1: touching += 1
	assert_lt(touching, men.size() / 2, "they aren't all in one heap")
	assert_eq(T.invariants(b), [])

func test_a_mountain_that_isnt_carthages_doesnt_pay_the_debt() -> void:
	var c := Campaign.create()
	Pursuit.wake(c).fewer = 1
	var e := _next(c, "eryxB")
	assert_eq(int(e.scenario.state.get("fewer", 0)), 0)
	Pursuit.settle(c, e)
	assert_eq(int(c.data.wake.fewer), 1)
	assert_eq(int(_next(c, "halycus").scenario.state.fewer), 1, "Gisgo is the one who misses them")

func test_only_plain_companies_are_missing() -> void:
	for key: String in ["halycus", "tunis", "byrsa"]:
		var c := Campaign.create()
		var full := _next(c, key)
		Pursuit.wake(c).fewer = 2
		var b := _next(c, key)
		assert_eq(int(b.scenario.state.fewer), 2)
		for t in ["sacred", "elephant", "chariot"]:
			assert_eq(b.side_units("B").filter(func(u: Unit) -> bool: return u.t == t).size(), full.side_units("B").filter(func(u: Unit) -> bool: return u.t == t).size())
		assert_eq(T.invariants(b), [])

func test_the_camp_pays_and_ends_it() -> void:
	var b := _broken()
	var c: Campaign = b.scenario.camp
	var at := Army.camp(b, "B")
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return x.t == "hypaspist")[0]
	assert_false(Pursuit.choices(b)[1].ok, "too far from where they stand")
	assert_false(Pursuit.choose(b, "camp"))
	if b.unit_at(at): b.remove_unit(b.unit_at(at))
	b.place_unit(u, b.free_near(b.free_near(at)))
	var step: Cell = null
	for n in b.map.neighbors(at): if b.unit_at(n) == null and n.cost() < 99: step = n
	b.place_unit(u, step)
	assert_true(Pursuit.choose(b, "camp"))
	b.order_move(u, at)
	b.finish_unit(u)
	assert_true(b.over and b.won)
	c.data.talents = 0
	c.data.sup = {"kit": 0, "wine": 0, "pitch": 0}
	var out := Pursuit.settle(c, b)
	assert_eq(int(c.data.talents), 150)
	assert_eq(c.sup_count(), 2)
	assert_eq(out.sup.size(), 2)

func test_a_camp_taken_in_the_battle_is_paid_for_and_closed() -> void:
	var b := _broken()
	b.army.camps.B.lost = true
	b.army.purse = 50
	assert_eq(Pursuit.choices(b)[1].why, "You took it during the battle.")
	Pursuit.choose(b, "go")
	assert_true(b.over)
	assert_eq(int(Pursuit.settle(b.scenario.camp, b).gold), 50 + 60)

func test_letting_them_go_softens_every_army_after_to_fifteen() -> void:
	var c := Campaign.create()
	for i in 4:
		var b := _broken()
		b.scenario.camp = c
		assert_true(Pursuit.choose(b, "go"))
		assert_true(b.over and b.won)
		Pursuit.settle(c, b)
		assert_false(c.flag("mercy"), "that's another story")
		assert_eq(Army.bar(_next(c, "lily")), [100, 100 - mini(15, 5 * (i + 1))])
	assert_eq(int(Campaign.from_json(c.to_json()).data.wake.let_go), 4)

func test_nobody_who_ends_the_turn_without_choosing_is_stuck() -> void:
	var b := _broken()
	b.end_player_turn()
	assert_true(b.over and b.won)

func test_old_campaigns_owe_nothing() -> void:
	var c := Campaign.create()
	var o: Dictionary = JSON.parse_string(c.to_json())
	o.erase("wake")
	assert_eq(Campaign.from_json(JSON.stringify(o)).data.wake, {"fewer": 0, "thin": 0, "let_go": 0})

func test_the_bot_uses_the_turn_and_never_picks_what_pays_nothing() -> void:
	var ks := {}
	for ch: Array in [[0, "beach"], [2, "halycus"], [4, "landing"], [5, "tunis"]]:
		for s in 6:
			var c := Campaign.create()
			c.data.ch = ch[0]
			var b := Chapters.make(ch[1]).build(c, 1.0, 300 + s)
			b.auto = true
			b.start()
			b.army.B.ledger = 60.0
			var bot := Bot.new(b)
			while not b.over and b.turn < 30:
				bot.turn()
				if not b.over: b.end_player_turn()
			assert_true(b.over)
			if not b.won: continue
			var k := str(b.pursuit.k)
			ks[k] = int(ks.get(k, 0)) + 1
			if k == "ride": assert_gt(int(b.pursuit.quarters), 1)
			if k == "camp": assert_true(b.pursuit.got)
	assert_gt(ks.size(), 1, "it isn't always the same: %s" % ks)

func test_the_screen_asks_and_the_battle_goes_on_to_its_end() -> void:
	var b := _broken()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, b.scenario.camp)
	v.hud.auto = true
	v.spd = 400.0
	var ended := [false]
	v.finished.connect(func(_w: bool): ended[0] = true)
	v.resume()
	for i in 400:
		if Pursuit.running(b) and not v.busy: break
		await get_tree().process_frame
	assert_true(Pursuit.running(b), "a choice that was waiting in a save is asked again")
	var list := Pursuit.matches(b)
	if list.size():
		b.order_attack(list[0][0], list[0][1], list[0][2])
		await v.play(b.take_events())
	await v._end_turn()
	assert_true(b.over and b.won)
	assert_true(ended[0])
