extends GutTest
## The bot plays the whole story, Sicily and Africa, as a campaign: camp spending between battles, every
## story choice both ways, and each chapter must be winnable on Veteran within three tries (tools/campaign.sh
## in the web build).

## play chapters until the campaign ends; picks: one digit per choice, in the order they come (Bostar, the
## Eryx road, the treasury when Eryx is stormed, Agathocles, Lilybaeum, the ships, Bomilcar's letter, Carthage)
func _campaign(diff: float, picks: String, seed0: int) -> Dictionary:
	seed(seed0)     # who joins after a battle, and what he's like, comes from the game's own dice: with those loose about one run in ten lost a chapter three times
	var c := Campaign.create()
	var log := []
	var pi := [0]   # lambdas capture locals by value, so the cursor lives in an array
	var pick := func() -> int:
		var v := int(picks[pi[0]]) if pi[0] < picks.length() else 0
		pi[0] += 1
		return v
	var s := seed0
	while int(c.data.ch) < Campaign.CHAPTERS.size():
		c.bot_camp()
		var id: String = c.chapter_meta().id
		if id == "eryx": c.data.flags.eryxPath = "eryxB" if pick.call() == 1 else "eryxA"
		var key := Chapters.key_for(id, c.data.flags)
		var won := false
		for attempt in 3:
			s += 1
			var b := Chapters.make(key).build(c, diff, s)
			var r := Bot.new(b).play(30)
			log.append("%s try %d: %s in %d turns%s" % [key, attempt + 1, "won" if r.win else "lost", r.turns, " STALL" if r.stall else ""])
			assert_false(r.stall, "%s stalled" % key)
			if r.stall:
				for u in b.units:
					if u.alive(): gut.p("  %s %s %s@%d,%d hp %d %s ai=%s guard=%d acted=%s" % [u.side, u.t, u.name, b.hex_of(u).col, b.hex_of(u).row, u.hp, "ROUTED" if u.routed else "", u.ai, u.guard, u.acted])
			assert_eq(T.invariants(b), [], "%s board is sound" % key)
			if r.win:
				var opts: Array = b.scenario.outro().options
				var i: int = pick.call() if opts.size() else 0
				var best := Company.nominees(b)
				c.win_battle(b, b.scenario.choose(i))
				if best.size(): Company.award(best[0], b.chapter)
				won = true
				break
			c.data.fails[id] = int(c.data.fails.get(id, 0)) + 1
		if not won: return {"ok": false, "log": log, "camp": c}
		# the save survives the round trip between battles
		var back := Campaign.from_json(c.to_json())
		assert_eq(back.data.roster.size(), c.data.roster.size())
		c = back
	return {"ok": true, "log": log, "camp": c}

func test_campaign_defend_spare_hire_burn_deal_spare() -> void:
	var r := _campaign(1.0, "00000000", 100)
	gut.p("\n".join(r.log))
	assert_true(r.ok, "the whole story won: spare Bostar, defend Eryx, hire Agathocles, spare Lilybaeum, burn the ships, take Bomilcar's offer, spare Carthage")
	var c: Campaign = r.camp
	for k in ["bostarSpared", "elyAlly", "agaHired", "mercy", "numidAlly", "burned", "bomilcarDeal", "carthSpared"]:
		assert_true(c.flag(k), k)
	assert_eq(int(c.data.ch), Campaign.CHAPTERS.size(), "past the last chapter")

func test_campaign_execute_storm_loot_betray_sack_keep_expose_destroy() -> void:
	var r := _campaign(1.0, "11111111", 200)
	gut.p("\n".join(r.log))
	assert_true(r.ok, "the whole story won: execute Bostar, storm and loot Eryx, hand Agathocles over, sack Lilybaeum, keep the fleet, expose Bomilcar, destroy Carthage")
	var c: Campaign = r.camp
	for k in ["bostarExecuted", "looted", "agaBetrayed", "sacked", "fleetKept", "bomilcarExposed", "carthBurned"]:
		assert_true(c.flag(k), k)

## Bomilcar's wing at Tunis watches: it neither moves nor strikes, the threat display and standing orders
## leave it alone, and it joins the fight the moment one of its companies is hurt
func test_bomilcar_wing_watches_until_hurt() -> void:
	var c := Campaign.create()
	c.data.ch = 5
	var b := Chapters.make("tunis").build(c, 1.0, 9)
	var sc: ChapterTunis = b.scenario
	var where := sc.wing.map(func(u: Unit) -> Cell: return b.hex_of(u))
	var danger := b.danger_hexes()
	for u in sc.wing: assert_eq(u.ai, "watch")
	for u in sc.wing: u.ai = ""
	assert_gt(b.danger_hexes().size(), danger.size(), "a watching company adds no danger to the threat display")
	for u in sc.wing: u.ai = "watch"
	b.auto = true
	b.start()
	b.end_player_turn()   # the enemy moves once
	for i in sc.wing.size():
		assert_eq(b.hex_of(sc.wing[i]), where[i], "%s stayed where it was" % sc.wing[i].name)
		assert_eq(sc.wing[i].hp, float(sc.wing[i].maxhp), "and nobody touched it")
	# the player's standing orders don't pick a watching company as a target
	var h := b.hero_of("A")
	var P = b.ai_pick(h, "advance")
	if P: for f in P.foes: assert_ne(f.ai, "watch")
	# hurt one and the whole wing commits
	b.events.clear()
	sc.wing[1].hp -= 10
	sc.after_action()
	for u in sc.wing: assert_eq(u.ai, "", "%s fights now" % u.name)
	var said := false
	for e in b.take_events(): if e.e == "say": said = true
	assert_true(said, "Bomilcar says so")

## Bomilcar's wing at Tunis: when Hanno is hurt badly, the wing marches off the field, and it counts as
## neither slain nor lost
func test_bomilcar_wing_withdraws() -> void:
	var c := Campaign.create()
	c.data.ch = 5
	var b := Chapters.make("tunis").build(c, 1.0, 5)
	b.take_events()
	var sc: ChapterTunis = b.scenario
	assert_eq(sc.wing.size(), 4)
	var n_b := b.side_units("B").size()
	var slain := b.slain
	sc.boss.hp = sc.boss.maxhp * 0.3
	# one heavy blow from full strength to under a third: Hanno goes through both phases at once
	b.check_boss_phases()
	assert_eq(b.boss_queue.size(), 2, "both phases queued")
	b.run_boss_queue()
	for u in sc.wing: assert_false(u.alive(), "%s left the field" % u.name)
	assert_eq(b.side_units("B").size(), n_b - 4, "the wing is gone, and nobody comes up for nothing in its place")
	assert_eq(b.slain, slain, "a withdrawal is not a kill")
	var left := false
	for e in b.take_events(): if e.e == "leave": left = e.ids.size() == 4
	assert_true(left, "the view is told the wing marches off")
	# a saved battle finds the wing again
	var back := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.data.roster, c.data.hero)
	assert_eq((back.scenario as ChapterTunis).wing.size(), 4)
	assert_eq(T.invariants(b), [], "board is sound")

func test_the_second_act_ends_at_carthage() -> void:
	var c := Campaign.create()
	c.data.ch = 6
	c.data.flags.agaHired = 1
	var b := Chapters.make("byrsa").build(c, 1.0, 3)
	var o: Dictionary = b.scenario.outro()
	assert_eq(o.options.size(), 3, "Agathocles can have Carthage if he rides with you")
	var sm := c.win_battle(b, b.scenario.choose(2))
	assert_false(sm.final)
	assert_true(sm.act_end)
	assert_eq(sm.act, 2)
	assert_eq(sm.id, "byrsa")
	assert_true(c.flag("carthAga"))
	assert_gt(Story.act_two_end(c.data.flags).size(), 2)
	for id in ["landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]: assert_gt(Story.interlude(id, {"sacked": 1}).size(), 2, "an evening in camp before %s" % id)
	assert_eq(int(c.data.ch), 7)
	assert_eq(c.chapter_meta().id, "forks")

## a campaign that was over when Carthage was the last battle there was goes on where it stopped
func test_a_finished_campaign_sails_for_italy() -> void:
	var c := Campaign.create()
	c.data.ch = 7
	c.data.flags.carthSpared = 1
	c.data.erase("mended")
	for r: Dictionary in c.data.roster: r.short = 20
	var on := Campaign.from_json(c.to_json())
	assert_eq(on.chapter_meta().id, "forks")
	assert_true(on.data.roster.all(func(r: Dictionary) -> bool: return int(r.short) == 0), "they've had the crossing to mend in")
	on.data.roster[0].short = 9
	assert_eq(int(Campaign.from_json(on.to_json()).data.roster[0].short), 9, "once")
	assert_eq(Roads.of("forks").size(), 2)
	on.bot_camp()
	var b := Chapters.make("forks").build(on, 1.0, 3)
	assert_true(Ring.on(b))

## and one that was over when the Forks was goes on to Luceria
func test_the_last_battle_ends_the_story() -> void:
	var c := Campaign.create()
	c.data.ch = 7
	var f := Chapters.make("forks").build(c, 1.0, 3)
	f.start()
	Army.hit(f, "B", 200.0, "hunger")
	f.check_end()
	assert_true(f.won)
	assert_false(c.win_battle(f, f.scenario.choose(0)).final)
	c = Campaign.from_json(c.to_json())
	assert_eq(c.chapter_meta().id, "luceria")
	var b := Chapters.make("luceria").build(c, 1.0, 3)
	b.start()
	b._finish(true, "")
	var sm := c.win_battle(b, b.scenario.choose(0))
	assert_false(sm.final, "Luceria isn't the end of it any more")
	c = Campaign.from_json(c.to_json())
	assert_eq(c.chapter_meta().id, "vesuvius")
	b = Chapters.make("vesuvius").build(c, 1.0, 3)
	b.start()
	b._finish(true, "")
	sm = c.win_battle(b, b.scenario.choose(0))
	assert_false(sm.final, "nor is Vesuvius")
	c = Campaign.from_json(c.to_json())
	assert_eq(c.chapter_meta().id, "rome")
	b = Chapters.make("rome").build(c, 1.0, 3)
	b.start()
	b._finish(true, "")
	sm = c.win_battle(b, b.scenario.choose(0))
	assert_true(sm.final)
	assert_false(sm.act_end)
	assert_eq(int(c.data.ch), Campaign.CHAPTERS.size())
	var back := Campaign.from_json(c.to_json())
	assert_eq(int(back.data.ch), Campaign.CHAPTERS.size(), "nothing opens it again")

## no town in Italy deals with somebody who killed his prisoners
func test_the_towns_shut_their_gates() -> void:
	for killed: bool in [false, true]:
		var c := Campaign.create()
		c.data.ch = 8
		c.data.talents = 900
		c.data.sup = {}
		c.data.flags["forksKilled" if killed else "forksFreed"] = 1
		c.data.roster[0].short = 9
		assert_eq(c.shut_out(), killed)
		assert_eq(c.fill_all_cost() == 0, killed)
		assert_eq(c.can_buy_sup("wine"), not killed)
		assert_eq(c.fill_all() > 0, not killed)
		assert_eq(c.buy_sup("wine"), not killed)

func test_camp_rules() -> void:
	var c := Campaign.create()
	c.data.talents = 400
	var n: int = c.data.roster.size()
	assert_true(c.can_recruit("hypaspist"))
	assert_false(c.can_recruit("companion"), "not unlocked yet")
	c.recruit("hypaspist")
	assert_eq(c.data.roster.size(), n + 1)
	assert_eq(int(c.data.talents), 280)
	assert_lte(c.deployed(), c.slots(), "never more marching than slots")
	var r: Dictionary = c.data.roster[0]
	r.lvl = 5
	assert_eq(c.promotions(r), ["argyraspid", "agema"])
	c.promote(r, "argyraspid")
	assert_eq(r.t, "argyraspid")
	assert_true(c.buy_sup("wine"))
	c.data.hero.sp = 1
	assert_false(c.can_learn("v2"), "needs Shield Drill first")
	assert_true(c.learn("v1"))
	assert_eq(int(c.data.hero.sp), 0)
