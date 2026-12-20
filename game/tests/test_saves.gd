extends GutTest
## Saves: campaign round trips, old saves, battles saved mid-fight.

func test_campaign_round_trip_keeps_new_fields() -> void:
	# adv 4
	var c := Campaign.create()
	c.data.sup = {"kit": 3, "wine": 1, "pitch": 2}
	c.data.fails = {"landing": 2}
	c.data.roster[0].tr = ["drill", "medic"]
	var back := Campaign.from_json(c.to_json())
	assert_eq(back.data.sup.pitch, 2)
	assert_eq(back.data.fails.landing, 2.0)
	assert_eq(back.data.roster[0].tr, ["drill", "medic"])

func test_old_save_without_new_fields_opens() -> void:
	# adv 5
	var c := Campaign.create()
	var old: Dictionary = JSON.parse_string(c.to_json())
	old.erase("sup"); old.erase("fails")
	for r in old.roster: r.erase("tr")
	var back := Campaign.from_json(JSON.stringify(old))
	assert_not_null(back)
	assert_eq(back.fails_here(), 0)
	assert_true(back.data.sup.has("kit"))
	var b := Chapters.make("beach").build(back, 1.0, 5)
	b.start()
	assert_eq(T.invariants(b), [])

func test_web_build_save_opens_and_plays() -> void:
	# checks/oldsave.js: a real save from the web build (b229860) opens and plays two turns
	var raw := FileAccess.get_file_as_string("res://tests/fixtures/web-save-b229860.json")
	var web: Dictionary = JSON.parse_string(raw)
	var c := Campaign.from_json(JSON.stringify(web.camp))
	assert_not_null(c)
	c.data.ch = 0   # only the Beach is ported so far
	var b := Chapters.make("beach").build(c, 1.0, 11)
	b.auto = true
	b.start()
	var bot := Bot.new(b)
	for i in 2:
		if b.over: break
		bot.turn(); b.end_player_turn()
	assert_eq(T.invariants(b), [])

func test_battle_saved_mid_fight_resumes_identically() -> void:
	# play two turns, save, then play on from both the original and the copy: they must end the same way
	var camp := Campaign.create()
	var b := Chapters.make("beach").build(camp, 1.0, 21)
	b.auto = true
	b.start()
	var bot := Bot.new(b)
	for i in 2:
		bot.turn(); b.end_player_turn()
	var snap := b.to_dict()
	var copy_camp := Campaign.from_json(camp.to_json())
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(snap)), copy_camp.data.roster, copy_camp.data.hero)
	b2.scenario.camp = copy_camp
	b2.auto = true
	var norm := func(d): return JSON.stringify(JSON.parse_string(JSON.stringify(d)))
	assert_eq(norm.call(b2.to_dict()), norm.call(snap), "the save round-trips")
	var r1 := Bot.new(b).play()
	var r2 := Bot.new(b2).play()
	assert_eq(r1.win, r2.win)
	assert_eq(r1.turns, r2.turns)
	assert_eq(r1.slain, r2.slain)
	assert_eq(T.invariants(b2), [])
