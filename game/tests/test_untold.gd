extends GutTest
## A company nobody gave an order to in a story battle keeps with the army. It rides into no river and at no spears by itself,
## goes nowhere to fight when it's badly hurt, and does what the screen said it would. And the line about the danger
## Menon is in is only red when it means it.

func _battle(key := "halycus", seed_v := 7) -> Battle:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, seed_v)
	b.auto = true
	b.start()
	b.events.clear()
	return b

## the same ground with nobody on it but the two generals, ours at the back
func _bare() -> Battle:
	var b := _battle()
	for u in b.units.duplicate(): if u.alive() and not u.hero and u != b.scenario.boss: b.remove_unit(u)
	b.spear = {}
	b.scenario.state.erase("rival")
	b.scenario.boss.duped = true
	return b

## the ford by the road on the right: our bank, the far bank across two hexes of water, and a hex behind ours
func _ford(b: Battle) -> Array[Cell]:
	var out: Array[Cell] = [b.map.at(14, 7), b.map.at(14, 4), b.map.at(14, 8)]
	for c in out:
		assert_false(c.water())
		if b.unit_at(c): b.place_unit(b.unit_at(c), b.free_near(b.map.at(3, 2)))
	assert_true(b.map.at(14, 5).water() and b.map.at(14, 6).water())
	return out

func _put(b: Battle, kind: String, side: String, c: Cell, share := 1.0) -> Unit:
	var u := b.mk_unit(kind, side, c.q, c.r)
	u.hp = u.maxhp * share
	return u

func test_everybody_starts_with_the_army_and_the_foe_as_he_did() -> void:
	var b := _battle()
	for u in b.units:
		if u.hero or u.king: continue
		assert_eq(u.order, "with" if u.side == "A" else Battle.default_order(u.d))

func test_horse_do_not_ride_into_a_river_at_spears() -> void:
	for share: float in [1.0, 0.4]:
		var b := _bare()
		var at := _ford(b)
		b.place_unit(b.hero_of("A"), at[2])
		var u := _put(b, "companion", "A", at[0], share)
		var foe := _put(b, "libyan", "B", at[1])
		assert_true(b.move_range(u).has(b.map.at(14, 5).i), "they could")
		assert_true(foe in b.targets_from(u, b.map.at(14, 5)))
		var what := Standing.will_do(b, u)
		assert_false(what.go.water(), "not into the water")
		assert_eq(what.strike, -1, "nor at them across it")
		assert_lte(HexMap.dist(what.go, b.hero_of("A")), Standing.KEEP)
		foe.duped = true
		b.end_player_turn()
		assert_gt(b.hex_of(u).row, 6, "and it doesn't")
		assert_eq(foe.hp, float(foe.maxhp))
		# across is where it goes once the army is there
		b.remove_unit(foe)
		b.place_unit(b.hero_of("A"), b.map.at(14, 3))
		b._look_again()
		assert_lt(Standing.will_do(b, u).go.row, 7)

func test_horse_never_take_a_front_of_pikes_and_do_take_their_backs() -> void:
	var b := _bare()
	var c: Cell = b.map.at(9, 3)
	var e: Cell = b.map.neighbors(c)[0]
	b.place_unit(b.hero_of("A"), b.map.at(9, 1))
	var u := _put(b, "companion", "A", c)
	var foe := _put(b, "phalanx", "B", e)
	foe.facing = HexMap.dir_to(e, c)
	var f := b.forecast(u, foe, c)
	assert_eq(int(f.a.flank), 0)
	assert_false(Standing._fair(b, u, foe, c, f), "from the front")
	foe.hp = foe.maxhp * 0.5
	foe.facing = (foe.facing + 3) % 6
	f = b.forecast(u, foe, c)
	assert_eq(int(f.a.flank), 2)
	assert_true(Standing._fair(b, u, foe, c, f), "from behind")

func test_nobody_marches_off_to_a_fight_with_no_friend_by_him() -> void:
	var b := _bare()
	b.place_unit(b.hero_of("A"), b.map.at(3, 2))
	var u := _put(b, "hypaspist", "A", b.map.at(9, 2))
	var foe := _put(b, "slinger", "B", b.map.at(12, 2), 0.6)
	assert_true(b.move_range(u).values().any(func(x: Dictionary) -> bool: return foe in b.targets_from(u, x.h)), "they could get at them")
	var what := Standing.will_do(b, u)
	assert_eq(what.strike, -1)
	assert_lt(HexMap.dist(what.go, b.hero_of("A")), HexMap.dist(b.hex_of(u), b.hero_of("A")), "it comes back to the army")
	# with somebody at their side it's another matter
	_put(b, "hypaspist", "A", b.map.at(10, 3))
	assert_eq(Standing.will_do(b, u).strike, foe.id)

func test_shooters_do_not_step_into_reach_of_foot_without_a_line() -> void:
	var b := _bare()
	b.place_unit(b.hero_of("A"), b.map.at(9, 1))
	var u := _put(b, "slinger", "A", b.map.at(9, 2))
	var foe := _put(b, "libyan", "B", b.map.at(14, 2))
	var what := Standing.will_do(b, u)
	if what.go != b.hex_of(u): assert_eq(int(b.threats(u).get(what.go.i, 0)), 0, "nowhere they could be struck")
	assert_true(foe.alive())

func test_a_badly_hurt_company_marches_to_no_fight() -> void:
	for key: String in ["halycus", "landing", "lily"]:
		var b := _battle(key)
		var bot := Bot.new(b)
		var seen := 0
		for i in 7:
			if b.over or Pursuit.on(b): break
			for u in b.on_their_own(): if u.id % 2: u.hp = minf(u.hp, u.maxhp * 0.4)
			var plan := Standing.plan(b)
			for u in Standing.pending(b):
				if u.hp >= u.maxhp * Standing.WEAK: continue
				seen += 1
				if plan[u.id].strike >= 0 and plan[u.id].go != b.hex_of(u): assert_gt(HexMap.dist(plan[u.id].go, b.unit_by_id(plan[u.id].strike)), 1, "%s in %s goes off to fight" % [u.name, key])
			for u in b.on_their_own(): u.acted = u.id % 2 == 1
			bot.goes_on = false
			bot.turn()
			if not b.over: b.end_player_turn()
			b.events.clear()
		assert_gt(seen, 0)

## where it says it will go is where it goes, whom it says it will strike it strikes, and in between nobody has moved
func test_what_the_story_shows_is_what_is_done() -> void:
	var told := [0, 0, 0, 0]      # places, as said, blows, as said
	for key: String in ["halycus", "landing", "tunis"]:
		var b := _battle(key, 11)
		var bot := Bot.new(b)
		bot.goes_on = false
		for i in 8:
			var left := b.on_their_own().filter(func(u: Unit) -> bool: return (u.id + i) % 2 == 0)
			for u: Unit in left: u.acted = true
			bot.turn()
			if b.over or Pursuit.on(b): break
			for u: Unit in left: if u.alive() and not u.routed: u.acted = false
			b.standing = []
			var stood := JSON.stringify(b.to_dict())
			var plan := Standing.plan(b).duplicate(true)
			assert_eq(JSON.stringify(b.to_dict()), stood, "asking changes nothing")
			b.standing = []
			b.breathe = func() -> void: assert_eq(JSON.stringify(b.to_dict()), stood, "between two of them everybody stands where he does")
			assert_true(await Standing.plan_slowly(b))
			b.breathe = Callable()
			assert_eq(b.standing[1], plan, "and asked slowly they say the same")
			var from := {}
			for id: int in plan: from[id] = b.hex_of(b.unit_by_id(id))
			b.events.clear()
			b.end_player_turn()
			var went := from.duplicate()
			var hit := {}
			for e: Dictionary in b.events:
				if e.e == "turn" and e.side == "B": break
				if e.e == "move" and plan.has(e.id) and not hit.has(e.id): went[e.id] = b.map.hex_at(e.path[-1][0], e.path[-1][1])
				if e.e == "strike" and not e.counter and plan.has(e.a) and not hit.has(e.a): hit[e.a] = e.d
			b.events.clear()
			for id: int in plan:
				told[0] += 1
				if went[id] == plan[id].go: told[1] += 1
				if plan[id].strike >= 0:
					told[2] += 1
					if hit.get(id, -1) == plan[id].strike: told[3] += 1
			if b.over: break
	gut.p("%d places, %d as said. %d blows, %d as said" % told)
	assert_gt(told[2], 10)
	assert_gte(told[1], int(told[0] * 0.8))
	assert_gte(told[3], int(told[2] * 0.7))

func test_a_story_battle_saved_before_this_opens_with_everybody_by_the_army() -> void:
	var b := _battle()
	for u in b.side_units("A"): u.order = Battle.default_order(u.d)
	var held: Unit = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king)[0]
	held.order = "hold"
	var d: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	d.erase("orders")
	var z := Battle.from_dict(d)
	for u in z.side_units("A"): if not u.hero: assert_eq(u.order, "hold" if u.id == held.id else "with")
	z.end_player_turn()
	assert_eq(T.invariants(z), [])

# ------------------------------------------------------------------ the line about Menon

func test_the_line_is_red_only_when_he_may_well_go_down() -> void:
	# the outsider's own: eight companies near enough, and nobody much meaning to strike him
	assert_eq(Battle.outlook(204, 4, 124.0).word, "hurt")
	assert_lt(int(Battle.outlook(204, 4, 124.0).likely), 40)
	assert_eq(Battle.outlook(130, 0, 124.0).word, "hurt", "only at the very worst")
	assert_eq(Battle.outlook(60, 0, 124.0).word, "")
	# and when they mean it
	assert_eq(Battle.outlook(130, 100, 124.0).word, "fall")
	assert_eq(Battle.outlook(400, 0, 124.0).word, "fall", "far more than enough of them all round him")
	assert_eq(Battle.outlook(120, 120, 124.0).word, "hurt", "it can't quite kill him")
