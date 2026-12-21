extends GutTest
## The bot plays Act I as a campaign: camp spending between battles, every story choice both ways, and
## each chapter must be winnable on Veteran within three tries (src/../tools/campaign.sh in the web build).

## play chapters until Act I ends; picks: one digit per choice (eryx road, Bostar, treasury, Agathocles, Lilybaeum)
func _campaign(diff: float, picks: String, seed0: int) -> Dictionary:
	var c := Campaign.create()
	var log := []
	var pi := [0]   # lambdas capture locals by value, so the cursor lives in an array
	var pick := func() -> int:
		var v := int(picks[pi[0]]) if pi[0] < picks.length() else 0
		pi[0] += 1
		return v
	var s := seed0
	while int(c.data.ch) < 4:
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
				c.win_battle(b, b.scenario.choose(i))
				won = true
				break
			c.data.fails[id] = int(c.data.fails.get(id, 0)) + 1
		if not won: return {"ok": false, "log": log, "camp": c}
		# the save survives the round trip between battles
		var back := Campaign.from_json(c.to_json())
		assert_eq(back.data.roster.size(), c.data.roster.size())
		c = back
	return {"ok": true, "log": log, "camp": c}

func test_act_one_defend_spare_hire() -> void:
	var r := _campaign(1.0, "00000", 100)
	gut.p("\n".join(r.log))
	assert_true(r.ok, "Act I won: defend Eryx, spare Bostar, hire Agathocles")
	assert_true(r.camp.flag("elyAlly"))
	assert_true(r.camp.flag("agaHired"))

func test_act_one_storm_execute_loot_betray() -> void:
	var r := _campaign(1.0, "11111", 200)
	gut.p("\n".join(r.log))
	assert_true(r.ok, "Act I won: storm Eryx, execute Bostar, loot, hand Agathocles over")
	assert_true(r.camp.flag("looted"))
	assert_true(r.camp.flag("agaBetrayed"))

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
