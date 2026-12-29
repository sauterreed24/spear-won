extends GutTest
## Outside Rome (Halt, ChapterRome): two places that are worth more the longer they're held, an army that can't be broken, who comes
## out of the gates, and the order to stop, which is the only way to win it.

func _camp(flags := []) -> Campaign:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 10
	c.data.talents = 1200
	for r in c.data.roster: r.lvl = 10; r.hp += 50; r.atk += 10; r.def += 8
	for f: String in flags: c.data.flags[f] = 1
	c.bot_camp()
	return c

func _field(flags := [], s := 7, diff := 1.0) -> Battle:
	var b := Chapters.make("rome").build(_camp(flags), diff, s)
	b.auto = true
	return b

func _going(flags := []) -> Battle:
	var b := _field(flags)
	b.start()
	b.take_events()
	return b

func _foot(b: Battle, n := 0) -> Unit:
	return b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in Battle.INF and not u.hero and not u.king and u.wing == "")[n]
func _put(b: Battle, u: Unit, c: Cell) -> void:
	if b.unit_at(c) and b.unit_at(c) != u: b.place_unit(b.unit_at(c), b.free_near(c))
	b.place_unit(u, c)
func _again(b: Battle) -> Battle:
	var c := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	c.scenario.camp = Campaign.from_json(b.scenario.camp.to_json())
	c.scenario.relink()
	return c

func test_the_field() -> void:
	var b := _going()
	assert_true(Halt.on(b))
	assert_null(Plan.general(b), "there's nobody to kill")
	assert_eq(Halt.points(b), 0)
	for d: Array in ChapterRome.DOORS: assert_lt(b.scenario.at(d[2], d[3]).cost(), 99, "a company can stand in front of it")
	for k: String in Halt.PLACES: assert_lt(Halt.cell(b, k).cost(), 99)
	# nobody of ours goes in under the wall
	var u := _foot(b)
	_put(b, u, b.scenario.at(16, 5))
	for i: int in b.move_range(u): assert_lt(b.map.cells[i].col, ChapterRome.WALL)
	assert_eq(T.invariants(b), [])

func test_a_place_goes_up_while_ours_stand_on_it_and_back_to_nothing_when_theirs_do() -> void:
	var b := _going()
	var u := _foot(b)
	_put(b, u, Halt.cell(b, "ford"))
	for i in 5:
		Halt.count(b)
		assert_eq(Halt.held(b, "ford"), mini(i + 1, Halt.MOST))
	assert_eq(Halt.held(b, "gate"), 0)
	b.place_unit(u, b.free_near(b.scenario.at(4, 6)))
	Halt.count(b)
	assert_eq(Halt.held(b, "ford"), Halt.MOST, "an empty ford stays as it was")
	b.take_events()
	_put(b, b.side_units("B")[0], Halt.cell(b, "ford"))
	Halt.count(b)
	assert_eq(Halt.held(b, "ford"), 0)
	assert_true(b.take_events().any(func(e: Dictionary) -> bool: return e.e == "halt" and e.what == "place" and e.lost))

func test_rome_cant_be_broken() -> void:
	var b := _going()
	for u in b.side_units("B"): b.remove_unit(u)
	Army.hit(b, "B", 500.0, "blood")
	assert_false(b.check_end())
	assert_eq(Army.bar(b)[1], 100)
	assert_false(b.over)
	b.turn = 2
	b.end_player_turn()
	assert_false(b.over)
	assert_gt(b.side_units("B").size(), 0, "more have come out")
	# ours can
	Army.hit(b, "A", 500.0, "blood")
	b.check_end()
	assert_true(b.over)
	assert_false(b.won)

func test_who_comes_out_and_where() -> void:
	var b := _going()
	b.turn = 3
	for u in b.side_units("B"): b.remove_unit(u)
	b.take_events()
	Halt.levy(b)
	var out := b.side_units("B")
	assert_eq(out.size(), Halt.OUT)
	assert_eq(out.map(func(u: Unit) -> String: return u.name), ["City Legion", "City Legion", "Men Past Fifty"])
	var doors := ChapterRome.DOORS.map(func(d: Array) -> Cell: return b.scenario.at(d[0], d[1]))
	for u in out: assert_has(doors, b.hex_of(u))
	# somebody standing in front of a gate keeps it shut
	for u in out: b.remove_unit(u)
	_put(b, _foot(b), Halt.cell(b, "gate"))
	assert_eq(Halt.doors(b).size(), 2)
	Halt.levy(b)
	assert_eq(b.side_units("B").size(), 2)
	assert_false(b.side_units("B").any(func(u: Unit) -> bool: return b.hex_of(u) == doors[0]))
	# and no more than they mean to have
	Halt.of(b).had = 2
	Halt.levy(b)
	assert_eq(b.side_units("B").size(), 2)
	for n in 20: assert_true(Halt.lot(n) in Halt.LOTS)

func test_boys_dont_run_and_nobody_cheers_when_they_fall() -> void:
	var b := _going()
	var c: Cell = b.free_near(b.scenario.at(10, 6))
	var boy := b.mk_unit("militia", "B", c.q, c.r, {"fac": "rom", "name": Halt.BOYS, "lvl": 4})
	assert_true(Halt.never_runs(b, boy))
	boy.firm = false
	Halt.stand_fast(b)
	assert_true(boy.firm)
	var was := Army.morale(b, "A")
	boy.hp = 0
	Halt.fell(b, boy)
	assert_almost_eq(was - Army.morale(b, "A"), float(Halt.PITY), 0.1)
	assert_eq(int(Halt.of(b).boys), 1)

func test_he_can_only_stop_once_there_is_something_to_show_for_it() -> void:
	var b := _going()
	assert_string_contains(Halt.why_not(b), "turn %d" % Halt.FROM)
	b.turn = Halt.FROM
	assert_string_contains(Halt.why_not(b), "too little")
	assert_false(Halt.call_off(b))
	Halt.of(b).ford.n = 3
	Halt.of(b).gate.n = 1
	assert_eq(Halt.why_not(b), "")
	b.phase = "enemy"
	assert_ne(Halt.why_not(b), "")
	b.phase = "player"
	assert_true(Halt.call_off(b))
	assert_true(b.over)
	assert_true(b.won)
	assert_eq(Halt.why_not(b), "Not now")
	var o: Dictionary = b.scenario.outro()
	assert_eq(o.options.size(), 3)
	var f: Dictionary = b.scenario.camp.data.flags
	var got: Dictionary = b.scenario.choose(1)
	assert_true(got.final)
	assert_eq([f.romeFord, f.romeGate, f.haltHim], [3, 1, 1])

func test_a_marshal_under_the_wall_wont_hear_it() -> void:
	var b := _going()
	b.turn = Halt.FROM
	Halt.of(b).ford.n = 3; Halt.of(b).gate.n = 3
	var his: Array = b.side_units("A").filter(func(u: Unit) -> bool: return u.wing != "" and Rivals.his(b, u))
	assert_gt(his.size(), 0)
	assert_eq(Halt.marshal(b), "comes")
	_put(b, his[0], b.scenario.at(15, 7))
	for n in b.map.neighbors(b.hex_of(his[0])): if b.unit_at(n) and b.unit_at(n).side == "A": b.place_unit(b.unit_at(n), b.free_near(b.scenario.at(3, 6)))
	assert_eq(Halt.marshal(b), "deaf")
	assert_string_contains(RomeTalk.call_words(b), "won't hear it")
	var c := _again(b)
	_put(b, _foot(b), b.map.neighbors(b.hex_of(his[0])).filter(func(x: Cell) -> bool: return x.col < ChapterRome.WALL and x.cost() < 99)[0])
	assert_eq(Halt.marshal(b), "fetched")
	Halt.call_off(b)
	assert_true(Halt.of(b).fetched)
	assert_false(Halt.of(b).left)
	c.phase = "player"
	Halt.call_off(c)
	assert_true(Halt.of(c).left, "and he's left there if nobody goes")
	c.scenario.choose(0)
	assert_true(c.scenario.camp.flag("leftHim"))

func test_every_turn_too_many_costs_us() -> void:
	var b := _going()
	for u in b.side_units("B"): b.remove_unit(u)
	Halt.of(b).had = 0
	while b.turn < Halt.FROM: b.end_player_turn()
	var was := Army.morale(b, "A")
	b.take_events()
	b.end_player_turn()
	var weary: Array = b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "ledger" and e.why == "weary")
	assert_eq(weary.size(), 1)
	assert_almost_eq(was - Army.morale(b, "A"), float(Halt.TOLL), 0.1)

func test_what_was_done_before_is_paid_for_here() -> void:
	var plain := _going()
	var n := plain.side_units("B").size()
	assert_eq(_going(["forksFreed"]).side_units("B").size(), n - 1)
	assert_eq(_going(["deciusHome"]).side_units("B").size(), n - 1)
	var grim := _going(["forksKilled"])
	assert_eq(grim.side_units("B").size(), n - 1)
	for u in grim.side_units("B"): assert_true(u.firm, u.name)
	assert_eq(Halt.of(_going(["papiriusOwes"])).from, 5)
	assert_eq(Halt.of(_going(["papiriusHeld"])).from, 4)
	var fab := _going(["fabiusJoined"])
	assert_eq(Halt.held(fab, "gate"), 1)
	assert_true(fab.side_units("A").any(func(u: Unit) -> bool: return u.name == "Fabius' Horse"))

func test_a_save_keeps_all_of_it() -> void:
	var b := _going(["forksKilled"])
	Halt.of(b).ford.n = 2
	b.end_player_turn()
	var c := _again(b)
	assert_eq(JSON.stringify(Halt.of(c)), JSON.stringify(Halt.of(b)))
	assert_true((c.scenario as ChapterRome).grim)
	assert_true(Army.stands(c, "B"))

## (whether it wins is measured with armies out of whole stories: tools/rome_probe.gd)
func test_whole_battles_end_and_break_no_rules() -> void:
	for how: String in ["good", "once", "never", "blind"]:
		var b := _field([], 21, 0.8)
		b.scenario.bot_how = how
		b.start()
		while not b.over and b.turn < 31:
			Bot.new(b).turn()
			assert_eq(T.invariants(b), [], how)
			if not b.over: b.end_player_turn()
			assert_eq(T.invariants(b), [], how)
		assert_true(b.over, how)
		assert_eq(b.won, Halt.called(b), how)
		if how == "never": assert_false(b.won)

func test_the_card_the_strip_and_the_button_say_the_same_thing() -> void:
	var b := _going()
	b.turn = Halt.FROM + 1
	Halt.of(b).gate.n = 1
	assert_ne(Halt.why_not(b), "")
	assert_false("before yours does" in RomeTalk.objective(b), "nothing tells him to stop when he can't")
	assert_string_contains(HaltCard.words(b), "[b]1[/b]")
	assert_false("from turn" in HaltCard.words(b))
	Halt.of(b).ford.n = 3
	assert_eq(Halt.why_not(b), "")
	assert_string_contains(RomeTalk.objective(b), "before yours does")

func test_what_another_turn_would_add_and_what_it_costs() -> void:
	var b := _going()
	var foot: Array = b.side_units("A").filter(func(u: Unit) -> bool: return u.cls in Battle.INF and not u.hero and not u.king and u.wing == "")
	for u in b.units.duplicate(): if b.hex_of(u) == Halt.cell(b, "ford") and u.side == "B": b.remove_unit(u)
	b.place_unit(foot[0], Halt.cell(b, "ford"))
	Halt.of(b).ford.n = 2
	assert_string_contains(RomeTalk.more_words(b), "a treaty with Etruria")
	Halt.of(b).ford.n = 3
	assert_false("Etruria" in RomeTalk.more_words(b))
	assert_string_contains(RomeTalk.cost_words(b), str(Halt.TOLL))

func test_the_evening_starts_at_the_fence_and_goes_indoors_for_the_question() -> void:
	var b := _going()
	b.turn = Halt.FROM; Halt.of(b).ford.n = 3; Halt.of(b).gate.n = 3
	assert_true(Halt.call_off(b))
	var o: Dictionary = b.scenario.outro()
	assert_gt(int(o.tent), 2)
	assert_eq(str(o.lines[int(o.tent)].c), "perdiccas")
	assert_true(o.lines.slice(0, int(o.tent)).all(func(l: Dictionary) -> bool: return str(l.c) != "alexander"))
