extends GutTest
## Sound the retreat (docs/r22-the-funeral-games.md, section 7, and 13's test 8)

const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}
const TAKES := {"eryxA": ["elyAlly"], "eryxB": ["elySubject", "looted"], "halycus": ["agaBetrayed"], "lily": ["sacked"], "landing": ["fleetKept"], "tunis": ["bomilcarDeal"], "byrsa": ["carthBurned"]}

func _camp(ch: int) -> Campaign:
	seed(ch + 1)
	var c := Campaign.create()
	c.data.wears = "menon"
	c.data.talents = 400
	c.data.unlocked = ["companion"]
	for i in 4: c.data.roster.append(Campaign.rec("hypaspist", 3))
	c.data.ch = ch
	c.muster()
	return c

func _battle(key: String, c: Campaign, s := 5) -> Battle:
	if key.begins_with("eryx"): c.data.flags.eryxPath = key
	var b := Chapters.make(key).build(c, 1.0, s)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _lost(key: String, c: Campaign = null, s := 5) -> Battle:
	var b := _battle(key, c if c else _camp(AT[key]), s)
	b._finish(false, "The army broke.")
	return b

func test_where_it_can_be_sounded() -> void:
	for key: String in AT: assert_true(Retreat.offered(_lost(key)), key)
	assert_false(Retreat.offered(T.beach()))
	var c := _camp(3)
	c.data.last_retreat = 2
	assert_false(Retreat.offered(_lost("lily", c)), "never twice running")
	c.data.last_retreat = 1
	assert_true(Retreat.offered(_lost("lily", c)))
	var b := _battle("lily", c)
	b._finish(true, "")
	assert_false(Retreat.offered(b), "nobody runs from a win")

func test_in_battle_from_turn_4_with_our_bar_low() -> void:
	var b := _battle("lily", _camp(3))
	Army.hit(b, "A", 70, "test")
	assert_false(Retreat.offered(b), "too early")
	b.turn = 4
	assert_true(Retreat.offered(b))
	b.army.A.ledger = 60.0
	assert_false(Retreat.offered(b), "there's fight left in us")
	b.army.A.ledger = 70.0
	var c: Campaign = b.scenario.camp
	assert_ne(Retreat.sound(c, b, ""), {}, "nobody named: the first who can")
	assert_true(b.over)
	assert_false(b.won)
	assert_eq(int(c.data.ch), 4)
	assert_eq(Retreat.sound(c, b, ""), {}, "once")

func test_the_odds_on_the_page_are_the_table() -> void:
	var b := _lost("lily")
	var p := Retreat.page(b)
	assert_eq(p.cards.size(), 4)
	assert_eq(p.cards[3].k, "wing")
	var u := b.unit_by_id(p.cards[0].id)
	u.hp = u.maxhp * 0.4
	assert_eq(Retreat.odds(b, u), {"dead": 50, "captured": 35, "waiting": 15})
	u.hp = u.maxhp
	b.hex_of(u).t = "plain"
	assert_eq(Retreat.odds(b, u), {"dead": 35, "captured": 40, "waiting": 25})
	for t: String in Retreat.GROUND: b.hex_of(u).t = t; assert_eq(Retreat.odds(b, u), {"dead": 20, "captured": 45, "waiting": 35})
	for k: String in Retreat.ODDS: assert_eq(Retreat.ODDS[k].reduce(func(n: int, x: int) -> int: return n + x, 0), 100)
	assert_true("No pay" in " ".join(p.price))
	# over many battles they come up as they should
	var n := {"dead": 0, "captured": 0, "waiting": 0}
	b.hex_of(u).t = "plain"
	for i in 3000: b.rng.seed = i; n[Retreat.roll(b, u)] += 1
	assert_almost_eq(n.dead / 30.0, 35.0, 3.0)
	assert_almost_eq(n.captured / 30.0, 40.0, 3.0)

func test_the_same_fate_after_a_reload() -> void:
	var seen := {}
	for s in 12:
		var c := _camp(3)
		var b := _battle("lily", c, 40 + s)
		b.rng.randf()
		var c2 := Campaign.from_json(c.to_json())
		var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c2.data.roster, c2.data.hero)
		b2.scenario.camp = c2
		b2.rng.randf()
		for x: Battle in [b, b2]: x._finish(false, "")
		var k: String = Retreat.page(b).cards[0].k
		assert_eq(Retreat.page(b2), Retreat.page(b))
		Retreat.sound(c, b, k)
		Retreat.sound(c2, b2, k)
		assert_eq(c2.data.rear.fate, c.data.rear.fate)
		seen[c.data.rear.fate] = true
	assert_gt(seen.size(), 1, "and it isn't always the same")

func test_every_flag_a_later_chapter_needs() -> void:
	for key: String in TAKES:
		var c := _camp(AT[key])
		var b := _lost(key, c)
		var gold := int(c.data.talents)
		var u := b.hero_of("A")
		b.king.used = true
		b.remove_unit(u)
		u.hp = 0
		var p := Retreat.page(b)
		assert_true(p.price.any(func(t: String) -> bool: return "two thirds" in t), key)
		var out := Retreat.sound(c, b, p.cards[0].k)
		for f: String in TAKES[key]: assert_true(c.flag(f), "%s %s" % [key, f])
		assert_true(c.flag("lost_" + Campaign.CHAPTERS[AT[key]].id))
		assert_false(c.flag("numidAlly"))
		assert_eq(int(c.data.talents), gold, "%s: no pay and no plunder" % key)
		assert_eq(int(c.data.ch), AT[key] + 1)
		assert_eq(int(c.data.retreats), 1)
		assert_eq(int(c.data.last_retreat), AT[key])
		assert_eq(int(King.of(c).charges), King.CHARGES - 1, "the king's charge stays spent")
		assert_eq(c.data.wears, Rivals.WING.get(Campaign.CHAPTERS[AT[key]].id, "perdiccas"), key)
		assert_eq(out.act_end, key in ["lily", "byrsa"])
		assert_true(c.deployed() <= c.slots())
		assert_gt(out.lines.size(), 2)
		if key == "lily": assert_true(out.lines.any(func(l: Dictionary) -> bool: return "fourteen" in l.t), "the king tells him")
		if AT[key] + 1 == 6: assert_true(c.flag("bomilcarDeal"))
		# and the battle after
		c = Campaign.from_json(c.to_json())
		var next: String = Campaign.CHAPTERS[AT[key] + 1].id
		c.data.last_retreat = -1
		var was := _battle(next, c)
		c.data.last_retreat = AT[key]
		var h := Chapters.make(next).build(c, 1.0, 5).hero_of("A")
		assert_almost_eq(h.hp / h.maxhp, 2.0 / 3.0, 0.02)
		b = _battle(next, c)
		assert_eq(b.side_units("B").size() + b.plan.hid.size(), was.side_units("B").size() + was.plan.hid.size() + 1, next)
		assert_eq(b.foe_mom, was.foe_mom + 1, next)
		assert_eq(Retreat.arrival(b.scenario).size(), 1)
		assert_eq(b.units.filter(func(o: Unit) -> bool: return o.cap != "").size(), 0 if next == "forks" else 1)
		if key == "eryxA": assert_eq(b.units.filter(func(o: Unit) -> bool: return o.cap != "")[0].cap, "ailymas", "he's with them")

## walk one company through each fate, and through the evenings after
func _left(fate: String) -> Array:
	for s in 60:
		var c := _camp(2)
		var b := _lost("halycus", c, 100 + s)
		var u := b.unit_by_id(Retreat.page(b).cards[0].id)
		if Retreat.roll(b, u) != fate: continue
		var r: Dictionary = u.rec.duplicate(true)
		Retreat.sound(c, b, r.uid)
		assert_eq(c.data.rear.fate, fate)
		assert_false(c.data.roster.any(func(x: Dictionary) -> bool: return x.uid == r.uid), "gone from the army")
		return [Campaign.from_json(c.to_json()), r]
	return []

func _on(c: Campaign) -> void: c.data.ch = int(c.data.ch) + 1; Retreat.evening(c)
func _has(c: Campaign, r: Dictionary) -> Dictionary:
	for x: Dictionary in c.data.roster: if x.uid == r.uid: return x
	return {}

func test_dead() -> void:
	var x := _left("dead")
	assert_eq(x[0].data.dead[-1].n, x[1].cap.n, "on the list of the dead")
	assert_eq(Retreat.tonight(x[0]).fate, "dead")
	_on(x[0])
	assert_eq(Retreat.tonight(x[0]), {})
	assert_eq(_has(x[0], x[1]), {})

func test_captured_and_ransomed_or_not() -> void:
	var x := _left("captured")
	var c: Campaign = x[0]
	assert_true(Retreat.tonight(c).ask)
	c.data.talents = 50
	assert_false(Retreat.answer(c, true), "no money")
	c.data.talents = 150
	assert_true(Retreat.answer(c, true))
	assert_eq(int(c.data.talents), 50)
	assert_almost_eq(_has(c, x[1]).short / float(_has(c, x[1]).hp), 0.5, 0.02)
	assert_eq(_has(c, x[1]).cap.n, x[1].cap.n, "under the same captain")
	assert_false(Retreat.answer(c, true), "he asks once")
	x = _left("captured")
	Retreat.answer(x[0], false)
	assert_false(Retreat.envoy(x[0]))
	_on(x[0])
	assert_eq(_has(x[0], x[1]), {})

func test_an_envoy_nobody_answers_is_paid_if_there_is_money() -> void:
	for gold: int in [150, 20]:
		var x := _left("captured")
		x[0].data.talents = gold
		_on(x[0])
		assert_eq(_has(x[0], x[1]).size() > 0, gold == 150)
		assert_eq(int(x[0].data.talents), 50 if gold == 150 else 20)
		assert_false(Retreat.tonight(x[0]).ask)

func test_the_man_who_walks_back_in() -> void:
	var x := _left("waiting")
	var c: Campaign = x[0]
	assert_eq(Retreat.tonight(c).fate, "waiting")
	assert_eq(_has(c, x[1]), {})
	_on(c)
	var r := _has(c, x[1])
	assert_eq(int(r.lvl), int(x[1].lvl) + 1)
	assert_almost_eq(r.short / float(r.hp), 0.5, 0.02)
	assert_true(Retreat.tonight(c).lines[0].t in GamesTalk.FATES.back.map(func(t: String) -> String: return t.replace("{H}", "Menon")) or Retreat.tonight(c).lines[0].t in GamesTalk.FATES.back)
	_on(c)
	assert_eq(Retreat.tonight(c), {})
	assert_true(_has(c, x[1]).size() > 0)

func test_by_rome_at_the_latest() -> void:
	for s in 60:
		var c := _camp(9)
		var b := _lost("vesuvius", c, 200 + s)
		var u := Retreat.rear(b)[0]
		if Retreat.roll(b, u) != "waiting": continue
		var r: Dictionary = u.rec
		Retreat.sound(c, b, r.uid)
		assert_true(_has(c, r).size() > 0, "he's in camp before Rome")
		assert_eq(Retreat.tonight(c).fate, "back")
		return
	fail_test("nobody got away")

func test_the_marshals_men_will_do_it_unless_you_owe_him() -> void:
	for had: int in [1, 0, -1]:
		var c := _camp(3)
		c.data.rivals.perdiccas.bone = had
		c.data.favour = {"ch": 3, "id": "", "ans": 0}
		var b := _lost("lily", c)
		var card: Dictionary = Retreat.page(b).cards[-1]
		assert_eq(card.ok, had >= 0)
		var n: int = c.data.roster.size()
		Retreat.sound(c, b, "wing")
		if had < 0: assert_ne(c.data.rear.fate, "wing"); continue
		assert_eq(int(c.data.rivals.perdiccas.bone), had - 1)
		assert_eq(c.data.roster.size(), n, "nobody of yours is left")
		assert_eq(Retreat.tonight(c).fate, "wing")

func test_a_dead_king_stays_dead_and_says_nothing() -> void:
	for key: String in TAKES:
		var c := _camp(AT[key])
		var b := _battle(key, c)
		b.king.dead = true
		b._finish(false, "")
		for l: Dictionary in Retreat.sound(c, b, "").lines:
			assert_ne(l.c, "alexander", key)
			assert_false("Basileus" in l.t, l.t)
		assert_true(c.flag("kingDead"))
		assert_false(King.lives(c))

func test_the_evening_after_everybody_knows_who_got_them_away() -> void:
	for dead: bool in [false, true]:
		var c := _camp(2)
		if dead: King.of(c).alive = false; c.data.flags.kingDead = 1; c.data.flags.kingMourned = 1
		var b := _lost("halycus", c)
		Retreat.sound(c, b, Retreat.page(b).cards[0].k)
		var l: Array = Retreat.tonight(c).lines
		assert_eq(l.size(), 3)
		assert_true(l.any(func(x: Dictionary) -> bool: return x.c == "craterus"))
		assert_eq(l.any(func(x: Dictionary) -> bool: return x.c == "alexander"), not dead)
		_on(c)
		if Retreat.tonight(c).size(): assert_eq(Retreat.tonight(c).lines.size(), 1, "once")

func test_the_talk_after_a_lost_field_doesnt_call_it_a_win() -> void:
	for f: Dictionary in [{}, {"kingDead": true, "kingMourned": 1}]:
		f.lost_eryx = 1; f.lost_landing = 1; f.lost_halycus = 1; f.lost_tunis = 1
		var said := " ".join((Story.interlude("halycus", f) + Story.interlude("tunis", f)).map(func(l: Dictionary) -> String: return l.t))
		assert_false("You did well on the mountain" in said)
		assert_false("and it worked" in said)
		assert_false("broke at Tunis" in Story.news("byrsa", f))
		assert_false("firewood" in Story.news("lily", f))

## 8. from every chapter to the next, and on to the end of the story
func test_a_retreat_from_each_chapter_plays_to_the_end() -> void:
	for key: String in TAKES:
		var c := _camp(AT[key])
		var b := _battle(key, c)
		var bot := Bot.new(b)
		for i in 2: if not b.over: bot.turn(); if not b.over: b.end_player_turn()
		b.over = false
		b._finish(false, "")
		Retreat.sound(c, b, Retreat.bot_who(b))
		while int(c.data.ch) < Campaign.CHAPTERS.size():
			c = Campaign.from_json(c.to_json())
			var id: String = c.chapter_meta().id
			Roads.take(c, id, 0)
			c.bot_camp()
			assert_false(Retreat.envoy(c) and Retreat.can_pay(c))
			b = _battle(Chapters.key_for(id, c.data.flags), c, 9)
			bot = Bot.new(b)
			for i in 2: if not b.over: bot.turn(); if not b.over: b.end_player_turn()
			assert_eq(T.invariants(b), [], "%s then %s" % [key, id])
			b.over = true
			b.won = true
			c.win_battle(b, b.scenario.choose(0), 0.9)
		assert_eq(int(c.data.retreats), 1)
		# (nobody is named the evening they were driven off the walls)
		assert_eq(str(c.data.heir_said) == "", key == "byrsa", key)

func test_a_second_retreat_later_on() -> void:
	var c := _camp(1)
	Retreat.sound(c, _lost("eryxA", c), "")
	assert_false(Retreat.offered(_lost("halycus", c)))
	var b := _battle("halycus", c)
	b.over = true; b.won = true
	c.win_battle(b, b.scenario.choose(0), 0.9)
	b = _lost("lily", c)
	assert_true(Retreat.offered(b))
	assert_ne(Retreat.sound(c, b, ""), {})
	assert_eq(int(c.data.retreats), 2)

func test_the_king_knows_who_led_them_out_whoever_wears_it_now() -> void:
	var c := _camp(2)
	var b := _lost("halycus", c)
	var led: String = Retreat.sound(c, b, "").who
	assert_eq(c.data.rear.led, led)
	Rivals.standing(c)
	c.data.wears = ""         # the king has just taken it off him
	c = Campaign.from_json(c.to_json())
	assert_eq(Retreat.tonight(c).lines[0].t, Story.heard(GamesTalk.credit(c, led), c.data.flags)[0].t)

func test_the_captain_left_behind_is_named_and_the_odds_have_a_reason() -> void:
	var c := _camp(3)
	var b := _lost("lily", c)
	for x: Dictionary in Retreat.page(b).cards:
		if x.k != "wing": assert_true(str(x.get("why", "")) in Retreat.WHY.values(), str(x))
	var u: Unit = Retreat.rear(b)[0]
	var got := Retreat.sound(c, b, u.rec.uid)
	assert_false(got.is_empty())
	var line := Retreat.stayed(c)
	assert_true(u.name.get_slice(",", 0).trim_prefix("The ") in line, line)
	if u.rec.get("cap") is Dictionary:
		assert_true(Company.title(u.rec) in line, line)
		assert_true(got.lines.any(func(l: Dictionary) -> bool: return Company.title(u.rec) in l.t), "and in the goodbye")

func test_what_the_enemy_says_we_have_taken() -> void:
	assert_eq(Retreat.taken({}), "So far you've taken a beach, a hill and a river.")
	assert_false("a river" in Retreat.taken({"lost_halycus": true}))
	assert_false("a hill and" in Retreat.taken({"lost_eryx": true}))

func test_nothing_is_promised_after_the_last_battle() -> void:
	for id: String in ["byrsa", "forks", "luceria", "vesuvius", "rome"]:
		var c := _camp(Campaign.CHAPTERS.find_custom(func(x: Dictionary) -> bool: return x.id == id))
		var said := " ".join(Retreat.page(_lost(id, c)).price)
		for x: String in ["next road", "next army"]: assert_eq(x in said, id != "rome", "%s: %s" % [id, said])

func test_a_field_that_was_given_up_cant_be_started_over() -> void:
	var c := _camp(3)
	var m := Main.new()
	m.camp = c
	m.view = BattleView.new()
	m.view.b = _lost("lily", c)
	assert_true(m.can_start_over())
	Retreat.sound(c, m.view.b, "")
	assert_false(m.can_start_over(), "the campaign has gone on to the next one")
	m.view.free()
	m.free()

func test_after_rome_you_hear_what_became_of_them_there_and_then() -> void:
	for i in 12:
		var c := _camp(10)
		c.data.talents = 0 if i % 2 else 500
		var b := _lost("rome", c, i + 1)
		var u: Unit = Retreat.rear(b)[0]
		var got := Retreat.sound(c, b, u.rec.uid)
		assert_true(got.final)
		assert_false("Nobody has heard" in got.stayed, got.stayed)
		assert_true(["None of them", "walked in", "Rome sold", "Rome has"].any(func(x: String) -> bool: return x in got.stayed), got.stayed)
		# whoever is on the last page came back, and whoever came back is on it
		assert_eq(c.data.roster.any(func(r: Dictionary) -> bool: return r.uid == u.rec.uid), "walked in" in got.stayed or "Rome sold" in got.stayed, got.stayed)
	assert_false("war goes on" in GamesTalk.price("perdiccas", true))
