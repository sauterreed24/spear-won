extends GutTest
## The Caudine Forks (Ring, ChapterForks): what the consuls see, the trees, what they learn, the shepherds, and how it ends.

const TREES := 0
const MOUTH := 1
const NECK := 2
const TOP := 3
const NAMES := ["trees", "mouth", "neck", "top"]

func _camp(diff := 1.0) -> Campaign:
	seed(7)
	var c := Campaign.create()
	c.data.ch = 7
	c.data.diff = diff
	c.data.talents = 1200
	for r in c.data.roster: r.lvl = 6; r.hp += 30; r.atk += 6; r.def += 4
	c.bot_camp()
	return c

func _forks(diff := 1.0, s := 7, c: Campaign = null) -> Battle:
	var b := Chapters.make("forks").build(c if c else _camp(diff), diff, s)
	b.auto = true
	return b

## ours all sent off the ways to the rim's quiet corners, theirs into the bowl, so that a test can put people where it wants them
func _bare() -> Battle:
	var b := _forks()
	b.start()
	b.events.clear()
	var g := Ring.ground(b)
	var free: Array = g.rim.keys().filter(func(i: int) -> bool: return not g.at.has(i))
	for u in b.side_units("A"):
		if Ring.post(b, u) >= 0:
			for i: int in free: if b.unit_at(b.map.cells[i]) == null: b.place_unit(u, b.map.cells[i]); break
	Ring.of(b).shown = [0, 0, 0, 0, 0, 0]
	return b

func _put(b: Battle, u: Unit, way: int, step: int) -> void: b.place_unit(u, b.map.cells[Ring.ground(b).ways[way][NAMES[step]]])
func _beside(b: Battle, u: Unit, way: int, n := 0) -> void: b.place_unit(u, b.map.cells[Ring.ground(b).beside[way][n]])
func _ours(b: Battle) -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.wing == "")
func _theirs(b: Battle, army := 0) -> Array: return b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and Ring.of(b).armies.find(Ring.army_of(b, u)) == army)
func _consul(b: Battle, k: String) -> Unit: return b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == k)[0]
func _eye(b: Battle, k: String) -> Dictionary: return Ring.eyes(b)[_consul(b, k).id]
func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
func _what(b: Battle, w: String) -> Array: return b.events.filter(func(e: Dictionary) -> bool: return e.e == "ring" and e.what == w)
func _wait(b: Battle) -> void:
	for u in b.side_units("A"): u.acted = true; u.hp = u.maxhp
	b.end_player_turn()

func test_the_ground() -> void:
	var b := _forks()
	var w := Ring.ways(b)
	assert_eq(w.size(), 6)
	for x: Dictionary in w:
		for p in 3: assert_eq(HexMap.dist(b.map.cells[x[NAMES[p]]], b.map.cells[x[NAMES[p + 1]]]), 1, x.n)
		assert_true(x.shown == (x.k in [0, 1, 2, 5]))
		assert_gt(Ring.ground(b).beside[x.k].size(), 1, "room beside every top")
	assert_eq(b.side_units("B").size(), 14)
	assert_eq(Ring.of(b).armies.map(func(a: Dictionary) -> int: return a.ids.size()), [7, 7])
	assert_eq(_consul(b, "postumius").name, "Sp. Postumius")
	assert_eq(b.side_units("A").filter(func(u: Unit) -> bool: return u.t == "samnite" and u.ally).size(), 2)

func test_he_counts_shields_and_the_line_swings() -> void:
	var b := _bare()
	assert_eq(Ring.shields(b, 0), 0)
	var a := _ours(b)
	_put(b, a[0], 0, TOP)
	_beside(b, a[1], 0)
	assert_eq(Ring.shields(b, 0), 0, "they're lying down")
	assert_true(Ring.show(b, 0, true))
	assert_eq(Ring.shields(b, 0), 2 * Ring.COMPANY + Ring.BAND)
	assert_eq(_what(b, "show").size(), 1)
	assert_false(Ring.show(b, 0, true), "they're standing already")
	assert_true(Ring.show(b, 0, false))
	assert_eq(Ring.shields(b, 0), 0)
	# he goes where there are fewest, and the nearer of two
	for w in 6: if w != 3 and Ring.show_why(b, w) == "": Ring.show(b, w, true)
	var shown: Array = Ring.ways(b).filter(func(x: Dictionary) -> bool: return x.shown).map(func(x: Dictionary) -> int: return x.k)
	for k in ["postumius", "veturius"]: assert_false(_eye(b, k).way in shown)
	var was: int = _eye(b, "postumius").way
	_put(b, a[2], was, MOUTH)
	assert_ne(_eye(b, "postumius").way, was, "he can see a company in the path whoever is lying down")

func test_two_of_them_never_the_same_way() -> void:
	var b := _bare()
	for bits in 64:
		for w in 6: Ring.of(b).shown[w] = bits >> w & 1
		assert_ne(_eye(b, "postumius").way, _eye(b, "veturius").way)
		assert_eq(_eye(b, "postumius").why, "He goes where he sees the fewest shields")

func test_three_bands_of_shepherds() -> void:
	var b := _bare()
	assert_eq(Ring.bands_left(b), 3)
	for w in 3: assert_true(Ring.show(b, w, true)); assert_eq(Ring.shields(b, w), Ring.BAND)
	assert_eq(Ring.bands_left(b), 0)
	assert_ne(Ring.show_why(b, 3), "")
	assert_false(Ring.show(b, 3, true))
	# men of ours come up to one of them, and that band is wanted more somewhere else
	_put(b, _ours(b)[0], 0, TOP)
	assert_true(Ring.show(b, 3, true))
	assert_eq(Ring.shields(b, 0), Ring.COMPANY)
	assert_eq(Ring.shields(b, 3), Ring.BAND)

func test_the_shepherds_are_found_out() -> void:
	var b := _bare()
	Ring.show(b, 0, true)
	_put(b, _theirs(b)[0], 0, NECK)
	Ring.done(b)
	assert_eq(_what(b, "found").size(), 1)
	assert_true(Ring.ways(b)[0].found)
	assert_eq(Ring.shields(b, 0), 0)
	assert_ne(Ring.show_why(b, 0), "", "nobody there would believe it")
	_beside(b, _ours(b)[0], 0)
	assert_eq(Ring.show_why(b, 0), "", "real ones can stand up there")
	Ring.show(b, 0, true)
	assert_eq(Ring.shields(b, 0), Ring.COMPANY)
	# with a company of ours at the top they aren't looked at so closely
	_put(b, _theirs(b)[1], 1, NECK)
	_put(b, _ours(b)[1], 1, TOP)
	Ring.show(b, 1, true)
	Ring.done(b)
	assert_false(Ring.ways(b)[1].found)

func test_the_trees_come_down_behind_them() -> void:
	var b := _bare()
	var t := _theirs(b)
	var a := _ours(b)
	_put(b, a[0], 2, TOP)
	_put(b, t[0], 2, NECK)
	_put(b, t[1], 2, MOUTH)
	assert_eq(Ring.would_shut(b, 2), [t[0].id, t[1].id])
	assert_eq(Ring.fell_why(b, 2), "")
	assert_true(Ring.fell(b, 2))
	var e: Dictionary = _what(b, "fell")[0]
	assert_eq(e.ids, [t[0].id, t[1].id])
	assert_false(e.nobody)
	assert_true(Ring.shut(b, t[0]) and Ring.shut(b, t[1]))
	assert_false(Ring.fell(b, 2), "once for each way")
	assert_eq(_what(b, "learns")[0].stage, 1)
	assert_eq(Ring.of(b).armies.map(func(x: Dictionary) -> int: return x.stage), [1, 0], "each for himself")
	assert_eq(Ring.laid(b), 0, "they have a turn to fight their way out")
	a[0].maxhp = 900; a[0].hp = 900
	var had := Army.morale(b, "B")
	_wait(b)
	assert_eq(Ring.laid(b), 2)
	assert_eq(Ring.out(b), 0)
	assert_false(t[0].alive() or t[1].alive())
	assert_lt(Army.morale(b, "B"), had - 2 * Ring.LAID)
	assert_eq(_what(b, "laid")[0].by, a[0].id)

func test_one_on_the_top_or_two_beside_it() -> void:
	for n in 3:
		var b := _bare()
		var a := _ours(b)
		_put(b, _theirs(b)[0], 1, TOP)
		for i in n: _beside(b, a[i], 1, i)
		assert_eq(Ring.gets_out(b).size(), 1 if n < Ring.HOLD else 0, "%d beside" % n)
		assert_eq(Ring.ways(b)[1].held, n >= Ring.HOLD)
		Ring.done(b)
		assert_eq(Ring.out(b), 1 if n < Ring.HOLD else 0)
		if n == 0: assert_eq(_what(b, "out")[0].way, 1)

## driven off it, a company leaves the way open, and whoever drove it off stops on the top
func test_they_drive_somebody_off_the_top() -> void:
	var b := _bare()
	var a: Unit = _ours(b).filter(func(u: Unit) -> bool: return u.cls in ["skirm", "missile"])[0]
	var t: Unit = _theirs(b).filter(func(u: Unit) -> bool: return u.cls == "heavy")[0]
	_put(b, a, 1, TOP)
	_put(b, t, 1, NECK)
	assert_true(Ring.ways(b)[1].held, "one on the top is enough")
	t.shove_now = true
	b.attack(t, a)
	assert_ne(Ring._at(b, a), Ring.ground(b).ways[1].top)
	assert_true(Ground.step_up(b), "he takes the top")
	assert_false(Ring.ways(b)[1].held)
	# and he won't be led on to the rim after them
	a.hp = a.maxhp; t.shove_now = true
	b.attack(t, a)
	assert_null(Ground.who(b))
	Ring.done(b)
	assert_eq(Ring.out(b), 1)

func test_the_goal_line_counts_them() -> void:
	var b := _bare()
	for n in Ring.LOSE + 1:
		var says: String = b.scenario.objective()
		assert_eq("One more" in says, n == Ring.LOSE - 1, says)
		Ring.of(b).gone.append({"id": 0, "n": "x", "t": "hastati", "lvl": 1, "k": ""})

func test_trees_on_nobody() -> void:
	var b := _bare()
	b.army.B.ledger = 40.0
	var had := Army.morale(b, "B")
	assert_true(Ring.fell(b, 0))
	assert_true(_what(b, "fell")[0].nobody)
	assert_almost_eq(Army.morale(b, "B"), had + Ring.EMPTY, 0.01)
	assert_eq(_what(b, "learns").size(), 0, "nobody was shut in, so nobody learns")
	assert_true(Ring.ways(b)[0].spent and not Ring.ways(b)[0].open)
	# they aren't let take heart beyond what they came with
	b.army.B.ledger = 0.0
	Ring.fell(b, 1)
	assert_almost_eq(Army.morale(b, "B"), 100.0, 0.01)

func test_they_cut_through() -> void:
	var b := _bare()
	Ring.fell(b, 0)
	var c := b.map.cells[Ring.ground(b).ways[0].trees]
	assert_true(c.has_gate())
	c.gate_hp = 0
	Ring.cut_through(b, c)
	var w: Dictionary = Ring.ways(b)[0]
	assert_true(w.spent and w.open)
	assert_eq(_what(b, "cut")[0].way, 0)
	assert_ne(Ring.fell_why(b, 0), "", "and it stays open for good")
	assert_false(Ring.closed_off(b, 0))

## he has been caught once: riders or light men go up first and see anybody within a hex of the top
func test_he_sends_somebody_up_to_look() -> void:
	var b := _bare()
	Ring.of(b).armies[0].stage = 1
	for w in 6: Ring.of(b).shown[w] = 0
	var e := _eye(b, "postumius")
	assert_eq(e.how, "scout")
	for i in 2: _beside(b, _ours(b)[i], e.way, i)
	Ring.ending(b)
	var men := Ring._places(b, Ring.of(b).armies[0], e.way, "scout")
	var up: Array = men.keys().filter(func(id: int) -> bool: return men[id][1] == "look")
	assert_eq(up.size(), 1)
	var s := b.unit_by_id(up[0])
	assert_true(s.cls in ["cav", "skirm"])
	_put(b, s, e.way, NECK)
	Ring.done(b)
	assert_eq(_what(b, "scouts")[0].saw, 2)
	assert_false(_what(b, "scouts")[0].clear)
	assert_ne(_eye(b, "postumius").way, e.way, "he knows they're there")
	# and one who has seen nobody says so
	var b2 := _bare()
	Ring.of(b2).armies[0].stage = 1
	var e2 := _eye(b2, "postumius")
	Ring.ending(b2)
	_put(b2, _theirs(b2).filter(func(u: Unit) -> bool: return u.cls == "cav")[0], e2.way, NECK)
	Ring.done(b2)
	assert_true(_what(b2, "scouts")[0].clear)
	assert_eq(_eye(b2, "postumius").way, e2.way)
	assert_eq(_eye(b2, "postumius").how, "march")

func test_he_only_believes_our_backs() -> void:
	var b := _bare()
	var r := Ring.of(b)
	r.armies[0].stage = 2
	var a := _ours(b)
	# one way with a real company standing on it, all the rest lying down with nobody there
	_put(b, a[0], 5, TOP)
	Ring.show(b, 5, true)
	assert_eq(_eye(b, "postumius").how, "storm")
	assert_eq(_eye(b, "postumius").way, 5, "an empty way is what the last two were, so he storms the one he can see")
	# the same with two to choose from, and then somebody is struck on the thicker one and steps back off it
	_put(b, a[1], 0, TOP); _beside(b, a[2], 0)
	Ring.show(b, 0, true)
	assert_eq(_eye(b, "postumius").way, 5)
	Ring.struck(b, _theirs(b)[0], a[1])
	assert_eq(_eye(b, "postumius").way, 5, "he's still there")
	_beside(b, a[1], 0, 1)
	Ring.show(b, 0, false)
	assert_eq(_eye(b, "postumius").way, 0)
	assert_eq(_eye(b, "postumius").how, "back")
	assert_gt(_what(b, "backs").size(), 0)
	assert_eq(_eye(b, "postumius").why, "He only goes where he sees your men beaten and running")
	# a man who has been shut in once or not at all doesn't care
	r.armies[0].stage = 1
	assert_ne(_eye(b, "postumius").how, "back")

func test_nobody_waits_for_hunger() -> void:
	for stage in 3:
		var b := _bare()
		for a: Dictionary in Ring.of(b).armies: a.stage = stage
		for w in 6: _put(b, b.side_units("A")[w], w, TOP); Ring.show(b, w, true)
		assert_eq(Ring.eyes(b).size(), 2)
		var at: Dictionary = {}
		for u in b.side_units("B"): at[u.id] = Ring._at(b, u)
		_wait(b)
		if b.over: continue
		assert_true(b.side_units("B").any(func(u: Unit) -> bool: return Ring.stands(b, u)[1] > 0), "somebody has gone up, stage %d" % stage)

func test_hunger_from_the_eighth_turn() -> void:
	var b := _bare()
	b.turn = Ring.HUNGRY - 1
	Ring.done(b)
	assert_eq(_what(b, "hunger").size(), 0)
	b.turn = Ring.HUNGRY
	var had := Army.morale(b, "B")
	Ring.done(b)
	assert_eq(_what(b, "hunger").size(), 1)
	assert_almost_eq(Army.morale(b, "B"), had - Ring.HUNGER, 0.01)

func test_five_out_and_its_lost() -> void:
	var b := _bare()
	for i in Ring.LOSE:
		assert_false(b.over)
		assert_eq(b.scenario.check(), "")
		_put(b, b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")[0], i, TOP)
		Ring.done(b)
	assert_eq(Ring.out(b), 5)
	assert_true(b.check_end())
	assert_true(b.over and not b.won)
	assert_string_contains(b.end_text, "ive of their companies")

func test_they_sit_down_when_the_hope_is_gone() -> void:
	var b := _bare()
	Army.hit(b, "B", 200.0, "hunger")
	b.check_end()
	assert_true(b.over and b.won)
	assert_eq(b.phase, "idle")
	assert_false(Pursuit.on(b), "nobody runs")
	assert_eq(_what(b, "sit").size(), 1)
	assert_eq(_what(b, "sit")[0].consuls.size(), 2)
	assert_eq(Ring.names(b).sat.size(), 14)
	assert_eq(Ring.names(b).out, [])

func test_that_night() -> void:
	for i in 3:
		var c := _camp()
		var b := _forks(1.0, 7, c)
		b.start()
		_put(b, _theirs(b)[0], 0, TOP)
		for u in b.side_units("A"): if Ring.post(b, u) == 0: b.remove_unit(u)
		Ring.done(b)
		assert_eq(Ring.out(b), 1)
		Army.hit(b, "B", 200.0, "hunger")
		b.check_end()
		var o: Dictionary = b.scenario.outro()
		assert_eq(o.options.size(), 3)
		assert_true(o.options.all(func(x: Dictionary) -> bool: return x.t != "" and x.s != ""))
		var had := int(c.data.talents)
		var sm := c.win_battle(b, b.scenario.choose(i))
		assert_true(sm.final)
		assert_eq(sm.id, "forks")
		var f: Dictionary = c.data.flags
		assert_eq([f.has("forksFreed"), f.has("forksKilled"), f.has("forksYoke")], [i == 0, i == 1, i == 2])
		assert_eq(f.caudine.sat.size(), 13)
		assert_eq(f.caudine.out.size(), 1)
		for k in ["n", "t", "lvl"]: assert_true(f.caudine.out[0].has(k))
		assert_eq("samnite" in c.data.unlocked, i == 2, "Pontius stays when he has had his way")
		assert_gt(int(c.data.talents) - had, 700 if i == 2 else -1)
		assert_eq(int(c.data.ch), 8)
		var back := Campaign.from_json(c.to_json())
		assert_eq(back.data.flags.caudine.sat.size(), 13)
		assert_eq(int(back.data.ch), 8)

## the whole of it goes into a save and comes out the same, trees and all
func test_the_save() -> void:
	var b := _bare()
	var a := _ours(b)
	_put(b, a[0], 2, TOP)
	_beside(b, a[1], 2)
	_put(b, _theirs(b)[0], 2, NECK)
	Ring.show(b, 0, true)
	Ring.fell(b, 2)
	Ring.struck(b, _theirs(b)[1], a[0])
	var x := _again(b)
	assert_eq(JSON.stringify(Ring.eyes(x)), JSON.stringify(Ring.eyes(b)))
	assert_eq(JSON.stringify(Ring.ways(x)), JSON.stringify(Ring.ways(b)))
	assert_eq(JSON.stringify(Ring.of(x)), JSON.stringify(Ring.of(b)))
	assert_true(x.map.cells[Ring.ground(x).ways[2].trees].has_gate())
	assert_true(Ring.shut(x, x.unit_by_id(_theirs(b)[0].id)))
	for y: Battle in [b, x]: seed(3); _wait(y)
	assert_eq(JSON.stringify(Ring.of(x)), JSON.stringify(Ring.of(b)), "and it goes on the same")
	assert_eq(x.side_units("B").map(func(u: Unit) -> Array: return [u.id, u.q, u.r, u.hp]), b.side_units("B").map(func(u: Unit) -> Array: return [u.id, u.q, u.r, u.hp]))

## whole battles by the bot: every time the turn ends each consul goes where his line went, and it always comes to an end
func test_the_line_never_lies() -> void:
	var went := 0
	for n in 3:
		var b := _forks([0.8, 1.0, 1.25][n], 20 + n, _camp([0.8, 1.0, 1.25][n]))
		var bot := Bot.new(b)
		if n == 2: b.scenario.bot_how = "still"
		bot.before()
		b.start()
		while not b.over and b.turn < 30:
			bot.turn()
			if b.over: break
			var said := Ring.eyes(b)
			var stood := {}
			for u in b.side_units("B"): stood[u.id] = Ring.stands(b, u)
			b.events.clear()
			b.end_player_turn()
			var r := Ring.of(b)
			for id: int in said:
				var a: Dictionary = r.armies[said[id].army]
				assert_eq([a.go.way, a.go.how], [said[id].way, said[id].how])
				# nobody of his has started up any other way
				for m: int in a.ids:
					var u := b.unit_by_id(m)
					if not u.alive() or u.routed or stood[m][1] > 0: continue
					var s := Ring.stands(b, u)
					if s[1] > 0: assert_eq(s[0], said[id].way, "%s went where the line went" % u.name); went += 1
			assert_false(b.side_units("B").any(func(u: Unit) -> bool: return Ring.ground(b).rim.has(Ring._at(b, u))), "no Roman sets foot on the rim")
		assert_true(b.over, "it comes to an end")
	assert_gt(went, 20)

func test_a_company_told_nothing_stays_on_the_rim() -> void:
	var b := _forks()
	b.start()
	for t in 4:
		if b.over: break
		for u in b.side_units("A"): u.order = "with"; u.hp = u.maxhp
		b.end_player_turn()
		for u in b.side_units("A"):
			assert_false(Ring.ground(b).low.has(Ring._at(b, u)) and u.wing == "", "%s, turn %d" % [u.name, b.turn])

func test_lying_down() -> void:
	var b := _bare()
	var a: Unit = _ours(b)[0]
	_put(b, a, 0, TOP)
	assert_true(Ring.lies(b, a))
	assert_true(b.scenario.keeps_still(a), "it does nothing until it's told")
	var t: Unit = _theirs(b)[0]
	_put(b, t, 0, NECK)
	var f := b.forecast(a, t)
	assert_true(f.a.mods.any(func(m: Array) -> bool: return "mbush" in str(m[0])), str(f.a.mods))
	b.order_attack(a, t, b.hex_of(a))
	assert_false(Ring.lies(b, a), "and now it's on its feet")
	# he counts what stands up, so on its feet or not the way still says nothing until it's told to show
	assert_eq(Ring.shields(b, 0), 0)

func test_nobody_is_stuck_on_the_trees() -> void:
	var b := _bare()
	var u: Unit = _theirs(b)[0]
	_put(b, u, 3, TREES)
	Ring.fell(b, 3)
	assert_true(Ring.ground(b).bowl.has(Ring._at(b, u)), "he jumps back")
	var a: Unit = _ours(b)[0]
	_put(b, a, 4, TREES)
	assert_ne(Ring.fell_why(b, 4), "", "not on our own")

func test_the_roads_there() -> void:
	for i in 2:
		var c := _camp()
		Roads.take(c, "forks", i)
		var b := _forks(1.0, 7, c)
		assert_eq(b.side_units("B").size(), 15 if i == 0 else 12)
		var ids := []
		for a: Dictionary in Ring.of(b).armies: ids.append_array(a.ids)
		assert_eq(ids.size(), b.side_units("B").size(), "a consul for everybody")
		if i == 1:
			b.start()
			while b.turn < 4 and not b.over: _wait(b)
			assert_eq(b.side_units("B").size() + Ring.out(b), 14)
			for u in b.side_units("B"): assert_false(Ring.army_of(b, u).is_empty(), "the late ones as well")

func test_nobody_leaves_his_post_unasked() -> void:
	var b := _forks()
	b.start()
	assert_gt(b.on_their_own().size(), 5)
	assert_eq(b.may_go().size(), 0, "End turn promises no marching")
	var was := {}
	for u in b.on_their_own(): was[u] = b.hex_of(u)
	for u: Unit in was: assert_eq(Standing.will_do(b, u).go, was[u])
	var u: Unit = was.keys()[0]
	var low: int = Ring.ground(b).low.keys().filter(func(i: int) -> bool: return b.unit_at(b.map.cells[i]) == null)[0]
	b.place_unit(u, b.map.cells[low])
	assert_eq(b.may_go(), [u] as Array[Unit], "one who has gone down there may")

func test_lost_with_nobody_shut_in() -> void:
	for some: bool in [false, true]:
		var c := _camp()
		c.data.last_retreat = -1
		var b := _forks(1.0, 7, c)
		b.start()
		if some:
			var u: Unit = b.side_units("B")[2]
			Ring.of(b).laid.append(Ring._line(b, u))
			b.units.erase(u)
		b._finish(false, "")
		var price := " ".join(Retreat.page(b).price)
		var got := Retreat.sound(c, b, "")
		var said: String = price + " ".join(got.lines.map(func(l: Dictionary) -> String: return l.t)) + got.log + " ".join(Story.act_three_so_far(c.data.flags))
		for x: String in ["sat down", "shut in", "let the prisoners", "sent the ones who hadn't", "with their swords"]: assert_eq(x in said, some, "%s: %s" % [x, said])
		assert_false("got out over the top" in said)

func test_the_retreat() -> void:
	var c := _camp()
	c.data.last_retreat = -1
	var b := _forks(1.0, 7, c)
	b.start()
	b._finish(false, "")
	assert_true(Retreat.offered(b))
	var got := Retreat.sound(c, b, "")
	assert_true(got.final)
	assert_gt(got.lines.size(), 2)
	assert_true(c.data.flags.has("forksFreed") and c.data.flags.has("lost_forks"))
	assert_eq(c.data.flags.caudine.sat, [])
	assert_eq(c.data.flags.caudine.out.size(), 14)
	assert_eq(int(c.data.ch), 8)
