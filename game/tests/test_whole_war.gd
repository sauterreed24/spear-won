extends GutTest
## Whole wars with every rule of R21 at once: the landing, the gifts, his schemes, armies that break, the will and the
## peace. What each of them does alone is tested in its own file. Here it is what they do to each other.

const T := preload("res://tests/helpers.gd")
const G := preload("res://tests/field_ground.gd")

func before_each() -> void:
	Landing.by_itself = false
	Peace.path = "user://treaties_whole_war.json"
	# what you've learned about a man in a duel is kept outside the war, and the first of two wars would learn it for both
	for k: String in Duel.HABIT: Duel.learn(k)
func after_each() -> void:
	Landing.by_itself = true
	if FileAccess.file_exists(Peace.path): DirAccess.remove_absolute(Peace.path)
	Peace.path = "user://treaties.json"

static func again(b: Battle) -> Battle:
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	z.auto = b.auto
	z.shun = b.shun.duplicate()      # where the bot has told its companies not to go this turn. That's its own, not the war's
	return z

## the first thing that isn't the same in two saves, "" when they are the same
static func apart(x: Variant, y: Variant, at := "") -> String:
	if x is Dictionary and y is Dictionary:
		for k: Variant in x:
			if not y.has(k): return "%s/%s is only in the first" % [at, k]
			var s := apart(x[k], y[k], "%s/%s" % [at, k])
			if s != "": return s
		for k: Variant in y: if not x.has(k): return "%s/%s is only in the second" % [at, k]
		return ""
	if x is Array and y is Array:
		for i in mini(x.size(), y.size()):
			var s := apart(x[i], y[i], "%s/%d" % [at, i])
			if s != "": return s
		return "" if x.size() == y.size() else "%s has %d and %d" % [at, x.size(), y.size()]
	if x is float and y is float and absf(x - y) < 0.000001: return ""      # a save in words loses the last hair of a fraction
	return "" if x == y else "%s is %s and %s" % [at, x, y]

## what two battles would be saved as, without what is allowed to differ: the dead whom nobody needs any more
static func differ(b: Battle, z: Battle) -> String:
	return apart(JSON.parse_string(JSON.stringify(b.to_dict())), JSON.parse_string(JSON.stringify(z.to_dict())))

func _war(pfac: String, foe: String, size: String, seed_v: int, diff := 1.0) -> Battle:
	var b := War.create(pfac, foe, size, diff, seed_v)
	b.auto = true
	var w := b.scenario as War
	if not w.state.landing.is_empty() and w.state.landing.side == "A": Landing.land(w, Landing.bot_pick(w))
	b.start()
	return b

func _turn(b: Battle) -> void:
	WarBot.new(b).turn()
	if not b.over: b.end_player_turn()

# ------------------------------------------------------------------ from the landing to the peace

func test_a_war_as_each_power_runs_from_the_landing_to_the_peace() -> void:
	for x: Array in [["mac", "car", "s"], ["car", "mac", "s"], ["rom", "mac", "m"], ["syr", "mac", "s"], ["rom", "syr", "s"]]:
		var b := _war(x[0], x[1], x[2], 31)
		var w := b.scenario as War
		var name_ := "%s v %s on %s" % x
		var seen := {}
		while not b.over and b.turn <= 36:
			var t := b.turn
			_turn(b)
			for e: Dictionary in b.events: seen[e.e] = true
			b.events.clear()
			assert_eq(T.invariants(b), [], "%s, turn %d" % [name_, t])
			if not b.over: assert_eq([b.turn, b.phase], [t + 1, "player"], "%s doesn't stall" % name_)
		assert_true(b.over, name_ + " ends")
		assert_true(w.state.landing.is_empty(), name_ + ", nobody is left at sea")
		WarBot.new(b).settle()
		assert_true(w.state.why in ["peace", "signed", "asked", "army"], name_)
		assert_false(w.state.peace.terms.is_empty(), name_ + ", somebody wrote the terms")
		for e: String in ["scheme", "will", "peace"]: assert_true(seen.has(e) or e == "peace", "%s had a %s" % [name_, e])
		gut.p("%s: %s on turn %d, %s" % [name_, "won" if b.won else "lost", b.turn, w.state.why])

# ------------------------------------------------------------------ saved at any moment

## half a turn for the bot: its orders, or whatever ends the turn. Nothing is settled for it (auto is off), so a war can be
## saved with a herald waiting or a pursuit still to choose
func _step(b: Battle, orders: bool) -> void:
	if b.over: return
	if orders: WarBot.new(b).turn()
	else: b.end_player_turn()
	b.events.clear()

## what is going on in this war right now, by the names the test below wants to have seen
func _going_on(b: Battle) -> Array:
	var w := b.scenario as War
	var S: Dictionary = w.state
	var out := []
	if not S.landing.is_empty(): out.append("at sea")
	if S.scheme.kind != "": out.append("scheme " + S.scheme.stage)
	if Fields.any(b): out.append("field")
	if WarPursuit.asking(b): out.append("pursuit")
	if S.broken.size(): out.append("runaways")
	if Peace.offers(w): out.append("herald")
	if Peace.owed(w): out.append("table")
	if Will.sails(w, "A") or Will.sails(w, "B"): out.append("relief at sea")
	if S.generalDown.A > 0 or S.generalDown.B > 0: out.append("general down")
	return out

## Each war is saved over and over, at the start of a turn and in the middle of it, and every time the saved one is played
## on beside the first for a while. Whatever was going on, the two have to stay the same war to the last man
func test_a_war_saved_at_any_moment_goes_on_the_same() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var pairs := [["mac", "car"], ["car", "mac"], ["mac", "rom"], ["syr", "rom"], ["rom", "mac"], ["mac", "syr"], ["car", "syr"], ["syr", "mac"]]
	var met := {}
	for n in 16:
		var p: Array = pairs[n % pairs.size()]
		var b := _war(p[0], p[1], "s" if n % 3 else "m", 500 + n, [1.0, 1.25, 0.75][n % 3])
		b.auto = false
		var orders := true
		var steps := 0
		while not b.over and steps < 60:
			# the interesting moments always, and the others now and then
			var now := _going_on(b)
			for x: String in now: met[x] = met.get(x, 0) + 1
			var rare := now.any(func(x: String) -> bool: return met[x] <= 2)
			if rare or dice.randf() < 0.04:
				var name_ := "war %d, %s v %s, saved on turn %d %s (%s)" % [n, p[0], p[1], b.turn, "before orders" if orders else "after them", ", ".join(now)]
				var z := again(b)
				var s := differ(b, z)
				var o := orders
				for k in 5:
					if s != "" or b.over: break
					_step(b, o); _step(z, o)
					o = not o; steps += 1
					s = differ(b, z)
				assert_eq(s, "", name_)
				if s != "": break
				orders = o
			else:
				_step(b, orders)
				orders = not orders; steps += 1
		if Peace.owed(b.scenario): met["table"] = met.get("table", 0) + 1
	gut.p(met)
	for x: String in ["at sea", "scheme prepare", "scheme march", "field", "pursuit", "runaways", "herald", "relief at sea", "general down", "table"]: assert_true(met.has(x), "one was saved with this going on: " + x)

# ------------------------------------------------------------------ what one rule does to another

## a war on open ground with 5 a side in a field, as test_war_pursuit has it
func _fight(foe := "car", kind := "") -> Battle:
	Landing.by_itself = true
	var b := G.war(foe)
	G.lines(b, 5, 5)
	var w := b.scenario as War
	b.cp = 5
	if kind != "":
		var base: Cell = w.cap_cell("B")
		var far: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return t.side == "N").map(func(t: Dictionary) -> int: return int(t.i))
		w.state.scheme.merge({"kind": kind, "stage": "march", "since": 2, "march": 2, "due": 9, "base": base.i, "targets": far.slice(0, 2), "seen": true}, true)
		for u in b.side_units("B"): w.state.scheme.roles[u.id] = "strike"
	Fields.opened(b, b.side_units("A")[2], b.side_units("B")[2])
	b.newly = {}
	return b

func _break(b: Battle, side: String) -> void:
	G.fields(b)[-1][side].ledger = 200.0
	b.check_end()

## he is broken in the field while his scheme is out: that ruins it, once, and riding his men down doesn't do it again
func test_a_broken_strike_force_ruins_the_scheme_once() -> void:
	for named: bool in [false, true]:
		var b := _fight("car", "starve")
		var w := b.scenario as War
		w.state.scheme.called = "right" if named else ""
		_break(b, "B")
		assert_eq([w.state.scheme.stage, w.state.scheme.learn.screen], ["done", 1], "met")
		assert_eq(int(w.state.will.B), 100 + Will.BROKEN + (Will.NAMED if named else Will.RUINED))
		assert_true(WarPursuit.asking(b))
		for u in b.side_units("B").slice(0, 2): G.beside(b, b.side_units("A").filter(func(x: Unit) -> bool: return HexMap.dist(x, u) > 1)[0], b.hex_of(u))
		var was: int = w.state.will.B
		assert_true(WarPursuit.choose(b, "ride"))
		for x: Array in WarPursuit.matches(b).duplicate(): if x[1].alive() and b.can_order(x[0]): b.order_attack(x[0], x[1], x[2])
		var caught := b.events.filter(func(e: Dictionary) -> bool: return e.e == "will" and e.why == "dead").size()
		if WarPursuit.running(b): WarPursuit.done(b)
		# (changed on purpose: every company lost costs a side 1 of its will now, and those ridden down are lost)
		assert_gt(caught, 0)
		assert_eq(int(w.state.will.B), was + caught * Will.DEAD, "the pursuit costs him what those men were worth and nothing for the scheme")
		was = w.state.will.B
		assert_eq(b.events.filter(func(e: Dictionary) -> bool: return e.e == "scheme" and e.what == "ruined").size(), 1)
		Scheme._judge(w)
		assert_eq(int(w.state.will.B), was)

## our army breaks beside the open gate: the trap has come off, and he still goes after us as his turn ends
func test_an_army_that_breaks_in_the_trap_pays_for_both() -> void:
	var b := _fight("car", "bleed")
	var w := b.scenario as War
	w.state.scheme.sprung = b.turn
	_break(b, "A")
	assert_eq(int(w.state.will.A), 100 + Will.BROKEN + Will.HURT)
	assert_eq(w.state.scheme.stage, "done")
	assert_eq(G.fields(b)[0].broke, "A")
	assert_ne(Peace.can_ask(w), "", "nobody talks until he's done with us")
	b.end_player_turn()
	assert_eq([w.state.fields.size(), w.state.chase], [0, {}])
	assert_eq(int(w.state.will.A), 100 + Will.BROKEN + Will.HURT, "no more than that")

## his army breaks on his own turn and takes his will under forty: first we settle what to do with the men who run, and his
## herald comes the turn after
func test_no_herald_while_a_pursuit_is_waiting() -> void:
	var b := _fight()
	var w := b.scenario as War
	w.state.will.B = 45
	b.phase = "enemy"; b.turn_side = "B"
	G.fields(b)[0].B.ledger = 200.0
	b.check_end()
	Fields.run_off(b, false)
	assert_lt(int(w.state.will.B), 40)
	b.turn += 1
	b.start_turn("A")
	assert_true(WarPursuit.asking(b))
	assert_false(Peace.offers(w), "not now")
	assert_true(w.state.peace.asked.has(40), "he hasn't given up on it")
	var z := again(b)
	assert_true(WarPursuit.asking(z))
	assert_true(WarPursuit.choose(b, "go"))
	b.end_player_turn()
	assert_true(b.over or Peace.offers(w), "he comes now")

## a truce holds against everything he could do to us without marching: his general's javelins, the gate at Thermae, and the
## bot, which gave a town for it
func test_a_truce_binds_every_rule_and_the_bot() -> void:
	Landing.by_itself = true
	for boss: String in ["car", "rom", "mac", "syr"]:
		var b := G.war(boss, "mac" if boss != "mac" else "car")
		var w := b.scenario as War
		b.auto = true
		var x := G.lines(b, 2, 2)
		var g := G.put(b, "B", 0, -1, "hoplite", {"boss": War.FAC[boss].boss})
		G.beside(b, x[0][0], b.hex_of(g))
		w.state.peace.truce = 4
		for i in 2: b.boss_turn(g)
		for u: Unit in x[0]: assert_eq(u.hp, float(u.maxhp), "%s leaves ours alone" % g.name)
		assert_eq(b.targets_from(x[0][0], b.hex_of(x[0][0])), [] as Array[Unit], "and the bot leaves his")
		b.auto = false
		assert_gt(b.targets_from(x[0][0], b.hex_of(x[0][0])).size(), 0, "a player may break it")
	for n in 3:
		var b := _war("mac", ["car", "rom", "syr"][n], "s", 60 + n)
		var w := b.scenario as War
		while not b.over and b.turn < 9: _turn(b)
		if b.over: continue
		w.state.fields = []; w.state.chase = {}
		w.state.peace.truce = 4
		Scheme.drop(w)
		var will: int = w.state.will.A
		var held: Array = w.towns_of("A").map(func(t: Dictionary) -> String: return t.name)
		b.events.clear()
		for i in 4:
			if b.over: break
			_turn(b)
			assert_eq(T.invariants(b), [])
			assert_eq(int(w.state.peace.truce), 3 - i, "nobody broke it")
		assert_false(b.events.any(func(e: Dictionary) -> bool: return e.e == "will" and e.why == "truce"), "from %d" % will)
		for e: Dictionary in b.events:
			if e.e != "clash": continue
			var p := b.unit_by_id(int(e.a))
			var q := b.unit_by_id(int(e.d))
			if p and q: assert_true("N" in [p.side, q.side], "%s struck %s in the truce" % [p.name, q.name])
		for t: String in held: assert_ne(w.state.towns.filter(func(y: Dictionary) -> bool: return y.name == t)[0].side, "B", "he took %s" % t)

## a town that is given away takes its own company and its wine with it
func test_a_town_given_up_takes_its_gift_along() -> void:
	var b := _war("mac", "car", "m", 5)
	var w := b.scenario as War
	var t: Dictionary = w.towns_of("N")[0]
	t.name = "Halicyae"
	var u := b.unit_at(w.cell(t))
	if u: b.remove_unit(u)
	t.side = "A"; t.of = "A"; t.unrest = 0
	w.state.gifts.men = b.side_units("A")[1].id
	w.state.links.append([mini(int(t.i), int(w.state.capB)), maxi(int(t.i), int(w.state.capB))])
	Gifts.refresh(w)
	w.state.scheme.merge({"stage": "prepare", "kind": "starve", "targets": [int(t.i)]}, true)
	Peace.give_up(w, t)
	assert_eq(t.side, "B")
	assert_eq(int(w.state.gifts.men), -1, "it has nothing to do with ours any more")
	assert_true(Gifts.has(w, "B", "Halicyae"))

## the relief makes for a port Messana hasn't shut, and one that is shut on the way in sends it to the next
func test_the_second_wind_and_the_strait() -> void:
	var b := _war("mac", "rom", "m", 5)
	var w := b.scenario as War
	for t: Dictionary in w.state.towns:
		if t.name == "Messana" or w.is_coast(w.cell(t)): assert_false(Sea._shut_in(w, "B", w.cell(t)), "%s, before anybody has taken it from him" % t.name)
	var port: Dictionary = w.towns_of("N").filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))[0]
	var water := {}
	for n in b.map.neighbors(w.cell(port)): if n.t == "sea": water[n.i] = true
	port.side = "B"
	var u := b.unit_at(w.cell(port))
	if u: b.remove_unit(u)
	Gifts.refresh(w)
	assert_false(Will.shut(w, "B", port))
	w.memo.shut = {"B": water}
	assert_true(Will.shut(w, "B", port), "no way in for his ships")
	assert_ne(Sea._open_port(w, "B", w.cell(port)).get("name", ""), port.name)

## Gela has been talking people round since 424
func test_whoever_holds_gela_has_more_to_spend() -> void:
	var b := _war("mac", "car", "l", 5)
	var w := b.scenario as War
	var t: Dictionary = w.towns_of("N")[0]
	t.name = "Gela"
	w.state.will.B = 40
	assert_eq(Peace.budget(w, "A"), 60)
	t.side = "A"; t.unrest = 0
	w.state.links.append([mini(int(t.i), int(w.state.capA)), maxi(int(t.i), int(w.state.capA))])
	Gifts.refresh(w)
	assert_eq(Peace.budget(w, "A"), 60 + Peace.CONGRESS)

## his general is away for three turns by one count and not by two, through turns played to the end
func test_a_general_is_away_for_three_whole_turns() -> void:
	Landing.by_itself = true
	for side: String in ["A", "B"]:
		var b := G.war()
		var w := b.scenario as War
		G.put(b, "A", -5, 3); G.put(b, "B", 5, -3)
		var g := G.put(b, side, 0, 4, "hero", {"hero": true, "name": "Menon"}) if side == "A" else G.put(b, side, 0, -4, "hoplite", {"boss": "hamilcar"})
		b.auto = true
		G.kill(b, g)
		var away := 0
		while away < 8 and not b.side_units(side).any(func(u: Unit) -> bool: return u.hero or u.boss != ""):
			b.end_player_turn()
			away += 1
		# struck down on our own turn: ours misses this one and the next two of his own
		assert_eq(away, 3 if side == "A" else 4, side)
		assert_eq(int(w.state.generalDown[side]), 0)

## a move in a pursuit, or one that changes who holds what, can't be taken back. One that changes nothing can
func test_what_can_be_taken_back() -> void:
	Landing.by_itself = true
	var b := G.war()
	var w := b.scenario as War
	var u := G.put(b, "A", 0, 0, "companion")
	b.start_turn("A")
	b.cp = 5
	var from := b.hex_of(u)
	var rg := b.move_range(u)
	var to: Cell = null
	for i: int in rg: if rg[i].h.t == "plain" and rg[i].h != from and w.town_at(rg[i].h).is_empty(): to = rg[i].h; break
	assert_true(b.order_move(u, to))
	b.order_undo(u, from)
	assert_eq(b.hex_of(u), from)
	# an open town of his, in a truce: walking in takes it and breaks the truce, and there is no going back on that
	var t: Dictionary = w.towns_of("N").filter(func(x: Dictionary) -> bool: return w.bld(x).get("walls", 0) == 0)[0]
	var o := b.unit_at(w.cell(t))
	if o: b.remove_unit(o)
	t.side = "B"; t.own = "car"; t.of = "B"
	w.state.peace.truce = 3
	Gifts.refresh(w)
	G.beside(b, u, w.cell(t))
	assert_false(b.order_move(u, w.cell(t)))
	assert_eq([t.side, int(w.state.peace.truce)], ["A", 0])

# ------------------------------------------------------------------ in small pieces

## what he means to do, worked out a few blows at a time, is what he'd have settled on in one go. And a whole turn of his
## with a breath between one thing and the next ends where it would have ended without
func test_a_war_thought_out_in_pieces_is_the_same_war() -> void:
	for x: Array in [["mac", "car", 6], ["rom", "syr", 8]]:
		var b := _war(x[0], x[1], "m", x[2])
		var z := _war(x[0], x[1], "m", x[2])
		var breaths := [0]
		for t in 14:
			if b.over: break
			WarBot.new(b).turn(); WarBot.new(z).turn()
			if not b.over:
				b.compute_intent()
				var straight := JSON.stringify(b.intent)
				b.breathe = func() -> void: breaths[0] += 1
				b.intent = Battle._no_intent()
				assert_true(await b.compute_intent_slowly(func() -> bool: return false))
				assert_eq(JSON.stringify(b.intent), straight, "%s v %s, turn %d" % [x[0], x[1], b.turn])
				await b.end_player_turn(); z.end_player_turn()
				b.breathe = Callable()
			b.events.clear(); z.events.clear()
			var s := differ(b, z)
			assert_eq(s, "", "%s v %s, turn %d" % [x[0], x[1], b.turn])
			if s != "": break
		assert_gt(breaths[0], 500)
