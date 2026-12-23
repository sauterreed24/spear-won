extends GutTest
## Story generals command from behind their line: they wait out of reach until they are wounded, their army's
## morale is under 35, or the chapter has a reason of its own; and they won't meet Menon in a duel until then.

func _landing(seed_value := 41) -> Battle:
	var camp := Campaign.create()
	camp.data.ch = 4
	var b := Chapters.make("landing").build(camp, 1.0, seed_value)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _boss(b: Battle) -> Unit:
	for u in b.units: if u.boss != "" and u.side == "B": return u
	return null

func test_a_general_waits_out_of_reach_until_his_turn() -> void:
	var b := _landing()
	var g := _boss(b)
	var home := b.hex_of(g)
	b.end_player_turn()
	if Army.morale(b, "B") >= Battle.LOW and g.ph == 0:
		assert_false(b.boss_out(g), "still behind his line on turn 1")
	assert_lte(HexMap.dist(b.hex_of(g), home), g.mv, "he stays near where he began")
	var b2 := _landing()
	var g2 := _boss(b2)
	b2.turn = 9
	b2.end_player_turn()
	assert_false(b2.boss_out(g2), "no clock brings him out")
	g2.ph = 1
	b2.end_player_turn()
	assert_true(b2.boss_out(g2) or not g2.alive() or b2.over, "a wound does")

func test_breaking_his_line_brings_him_out() -> void:
	var b := _landing()
	var g := _boss(b)
	b.army.B.ledger = Army.morale(b, "B") - Battle.LOW + 1.0
	b.end_player_turn()
	assert_true(b.boss_out(g), "his line broke, so he came on")
	var banner := false
	for e in b.take_events(): if e.e == "banner" and str(e.text).begins_with(g.name): banner = true
	assert_true(banner, "the player is told he has come on")

func test_he_will_not_duel_until_he_comes_on() -> void:
	var b := _landing()
	var g := _boss(b)
	var h := b.hero_of("A")
	for n in b.map.neighbors(b.hex_of(g)):
		if not b.unit_at(n) and n.cost() < 99: b.place_unit(h, n); break
	assert_null(Duel.can_start(b, h), "no duel while he commands from behind his line")
	assert_eq(Duel.refused_by(b, h), g, "the player can see who refused")
	b.scenario.state["out_%d" % g.id] = true
	assert_eq(Duel.can_start(b, h), g, "once he has come on, Menon can call him out")

func test_war_generals_always_fight() -> void:
	var b := War.create("mac", "car", "m", 1.0, 77, "Menon")
	for u in b.units:
		if u.boss != "": assert_true(b.boss_out(u), "%s fights from the start in War" % u.name)

func test_waiting_survives_a_save() -> void:
	var b := _landing()
	var g := _boss(b)
	b.end_player_turn()
	var b2 := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(b2.boss_out(b2.unit_by_id(g.id)), b.boss_out(g))
	assert_eq(int(b2.scenario.state.foes0), int(b.scenario.state.foes0))
