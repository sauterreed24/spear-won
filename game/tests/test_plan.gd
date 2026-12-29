extends GutTest
## The enemy general's plans: he settles on one of several, his companies carry it out together, he looks at the thing
## it hangs on, and it can be read, sprung and broken on every map it is meant for.

const KEYS := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6}

func _built(key := "beach", seed_v := 7) -> Battle:
	seed(7)   # the captains' names and natures come from here
	var c := Campaign.create()
	c.data.ch = KEYS[key]
	return Chapters.make(key).build(c, 1.0, seed_v)

## a battle in which he has settled on this one, about to begin turn 1. null when this seed's armies don't allow it
func _with(key: String, kind: String, seed_v := 7) -> Battle:
	var b := _built(key, seed_v)
	Plan.end(b)
	b.plan.used = []
	var p := Plan.lay(b, kind, 1)
	if p.is_empty(): return null
	Plan.take(b, p)
	b.auto = true
	b.start()
	b.events.clear()
	return b

func _again(b: Battle) -> Battle: return Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
func _ours(b: Battle) -> Array[Unit]: return b.side_units("A").filter(func(u: Unit) -> bool: return Army.counts(u) and not u.hero and u.wing == "")
func _plans(b: Battle, what: String) -> Array: return b.events.filter(func(e: Dictionary) -> bool: return e.e == "plan" and e.what == what)

## nobody is hurt and nobody loses heart, so the plan is the only thing that can end
func _rested(b: Battle) -> void:
	for u in b.units:
		if not u.alive(): continue
		u.hp = u.maxhp; u.mor = u.mor_max; u.routed = false
	b.army.A.ledger = 0.0
	b.army.B.ledger = 0.0

func _way_in(b: Battle) -> void:
	for c in b.map.cells: if c.has_gate() and c.gate_side == "B": c.gate_hp = 0

## the free hex nearest this one, at least `d` from it, that this company can stand on. They stay there
func _put(b: Battle, u: Unit, at: Cell, d := 0) -> void:
	var best: Cell = null
	for c in b.map.cells:
		if HexMap.dist(c, at) < d or b.plan.wood.any(func(i: int) -> bool: return d > 1 and HexMap.dist(c, b.map.cells[i]) < d) or b.unit_at(c) or b.lair.has(c.i) or b.step_cost(u, c) >= 99: continue
		if best == null or HexMap.dist(c, at) < HexMap.dist(best, at): best = c
	b.place_unit(u, best)
	u.acted = true

# ------------------------------------------------------------------ choosing

func test_he_has_three_plans_or_more_for_every_battle() -> void:
	for key: String in KEYS:
		var seen := {}
		for s in 20:
			var b := _built(key, 100 + s)
			assert_true(b.plan.kind in b.scenario.plans(), "%s: one of this chapter's own" % key)
			seen[b.plan.kind] = true
		assert_gte(seen.size(), 3, "%s: %s" % [key, seen.keys()])

func test_every_plan_on_every_table_can_be_laid() -> void:
	for key: String in KEYS:
		for kind: String in _built(key).scenario.plans():
			# (some depend on where the companies happen to be drawn up)
			assert_true(range(12).any(func(s: int) -> bool: return _with(key, kind, 7 + s) != null), "%s, %s" % [key, kind])

func test_he_never_opens_with_what_he_opened_with_last_time() -> void:
	var c := Campaign.create()
	for s in 12:
		var was := str(c.data.get("opened", {}).get("beach", ""))
		var b := Chapters.make("beach").build(c, 1.0, 40 + s)
		assert_ne(b.plan.kind, was)
		b.auto = true
		b.start()
		assert_eq(str(c.data.opened.beach), b.plan.kind, "and it is remembered")
		c = Campaign.from_json(c.to_json())

func test_war_has_none_of_it() -> void:
	var b := War.create("mac", "car", "m", 1.0, 77, "Menon")
	assert_false(Plan.on(b))
	assert_false(Foe.on(b))
	b.auto = true
	b.start()
	b.end_player_turn()
	for e in b.events: assert_false(e.e in ["plan", "look", "foe_command", "foe_mom", "hide", "reveal"], str(e.e))
	# (the king's word the morning after the landing comes by herald and is nothing to do with a plan)
	for e in b.events: if e.e == "word": assert_true(" sends word. " in e.text, e.text)
	var d := _again(b)
	assert_false(Plan.on(d) or Foe.on(d))

# ------------------------------------------------------------------ the look

func test_the_look_is_always_at_the_hinge_and_never_turns_him() -> void:
	var checked := 0
	for key: String in ["beach", "eryxA", "halycus", "byrsa"]:
		for s in 3:
			var b := _built(key, 60 + s)
			var bot := Bot.new(b)
			b.auto = true
			b.start()
			while not b.over and b.turn < 9:
				var told := -1
				for e in b.take_events(): if e.e == "look": told = e.i; checked += 1
				if told >= 0: assert_eq(told, int(b.plan.look), "the last the screen was told is where he's looking")
				assert_eq(int(b.plan.look), Plan.hinge(b), "%s turn %d" % [key, b.turn])
				var at := Plan.look(b)
				assert_eq(at.i if at else -1, Plan.hinge(b))
				if Plan.live(b) and b.plan.kind in ["retreat", "refuse"]: assert_eq(b.unit_at(at), b.unit_by_id(int(b.plan.who)))
				var g := Plan.general(b)
				var f := g.facing if g else -1
				Plan._look(b)
				if g: assert_eq(g.facing, f, "his company faces where it faced")
				bot.turn()
				if not b.over: b.end_player_turn()
	assert_gt(checked, 10)

# ------------------------------------------------------------------ springing and breaking, on every map

func _spring(b: Battle) -> bool:
	for t in 9:
		if b.over: return false
		_rested(b)
		_way_in(b)
		var men := _ours(b)
		var age: int = b.turn - int(b.plan.n) + 1
		if b.plan.kind == "retreat" and age >= 2:
			for u in men.slice(0, 3): if HexMap.dist(u, b.map.cells[b.plan.ground]) > 2: _put(b, u, b.map.cells[b.plan.ground], 1)
		elif b.plan.kind == "hammer":
			# the rest stay where they are, or somebody left to himself may walk up to the wood and find them
			for u in men: u.acted = true
			if age >= 2: _put(b, men[0], b.map.cells[b.plan.hinge], 3)
		elif b.plan.kind in ["envelop", "refuse"] and age >= 2:
			# our line comes on to meet him
			for u in men.slice(0, 5): if b.nearest_dist(u, b.side_units("B")) > 4: _put(b, u, b.hex_of(b.side_units("B").filter(func(o: Unit) -> bool: return b.plan.roles.get(o.id, "") in ["centre", "deep"])[0]), 3)
		b.events.clear()
		b.end_player_turn()
		if _plans(b, "sprung").size(): return true
		if _plans(b, "broken").size() or _plans(b, "dropped").size(): return false
	return false

func test_every_plan_can_spring_on_every_map_in_its_table() -> void:
	for key: String in KEYS:
		for kind: String in _built(key).scenario.plans():
			var ok := false
			for s in 12:
				var b := _with(key, kind, 7 + s)
				if b and _spring(b):
					ok = true
					assert_true(b.army.A.ledger >= Plan.SHOCK, "%s, %s: it shakes our army" % [key, kind])
					break
			assert_true(ok, "%s, %s springs" % [key, kind])

func _break(b: Battle) -> bool:
	for t in 6:
		if b.over: return false
		_rested(b)
		_way_in(b)
		var at := Plan.look(b)
		var u := _ours(b).filter(func(x: Unit) -> bool: return x.rng.y <= 1)[0] as Unit
		b.events.clear()
		var age: int = b.turn - int(b.plan.n) + 1
		if b.plan.stage != "wait" and at:
			match b.plan.kind:
				# (two of ours, because one alone between both his wings is run off it before he looks)
				"envelop": if int(b.plan.hinge) >= 0: for x: Unit in _ours(b).filter(func(x: Unit) -> bool: return x.rng.y <= 1).slice(0, 2): _put(b, x, at)
				"hammer": _put(b, u, at, 1)
				"reserve": _put(b, u, at, 2)
				_:
					# round behind the man he is watching, and into his back
					var o := b.unit_at(at)
					_put(b, u, at, 1)
					o.facing = (HexMap.dir_to(at, b.hex_of(u)) + 3) % 6
					u.acted = false
					if o in b.targets_from(u, b.hex_of(u)): b.attack(u, o)
		if age > 1 and _plans(b, "broken").size(): return true
		b.check_end()
		if _plans(b, "broken").size(): return true
		if not b.over: b.end_player_turn()
		if _plans(b, "broken").size(): return true
		if _plans(b, "sprung").size() or _plans(b, "dropped").size(): return false
	return false

func test_every_plan_can_be_broken_on_every_map_in_its_table() -> void:
	for key: String in KEYS:
		for kind: String in _built(key).scenario.plans():
			var ok := false
			for s in 12:
				var b := _with(key, kind, 7 + s)
				if b and _break(b): ok = true; break
			assert_true(ok, "%s, %s can be broken" % [key, kind])

func test_a_broken_plan_costs_him_and_his_men_are_caught() -> void:
	var b := _with("beach", "hammer")
	b.foe_mom = 5
	var hid: Array = b.plan.hid.duplicate()
	assert_eq(hid.size(), Plan.HIDDEN)
	b.ignite_hex(b.map.cells[int(b.plan.wood[0])])
	b.check_end()
	assert_eq(b.plan.stage, "broken")
	assert_eq(b.foe_mom, 5 - Plan.MOM)
	assert_eq(float(b.army.B.ledger), float(Plan.PRICE))
	assert_eq(Foe.opening(b), {}, "he gives no command on his next turn")
	for id: int in hid:
		var u := b.unit_by_id(id)
		assert_true(u.alive(), "they are out")
		assert_true(Plan.caught(b, u))
	var where := hid.map(func(id: int) -> Cell: return b.hex_of(b.unit_by_id(id)))
	b.events.clear()
	b.end_player_turn()
	assert_false(b.events.any(func(e: Dictionary) -> bool: return e.e == "foe_command"))
	for i in 2: assert_false(b.events.any(func(e: Dictionary) -> bool: return e.e == "move" and int(e.id) == hid[i]), "they stood where they were found")
	assert_ne(where[0], where[1])
	assert_ne(b.plan.kind, "hammer", "and he thinks of something else")
	assert_eq(T.invariants(b), [])

func test_a_plan_we_called_costs_more_to_lose_and_less_to_meet() -> void:
	var b := _with("beach", "hammer")
	assert_true(Plan.say(b, "hammer"))
	b.ignite_hex(b.map.cells[int(b.plan.wood[0])])
	b.check_end()
	assert_eq(b.plan.stage, "broken")
	assert_eq(float(b.army.B.ledger), float(Plan.PRICE_READ))

func test_a_blow_from_the_side_while_he_draws_up_doesnt_break_it() -> void:
	var b := _with("beach", "refuse")
	var o := Plan._key(b, b.plan)
	b.plan.stage = "form"
	b.plan_hit = false
	Plan.flanked(b, o)
	assert_false(b.plan_hit, "there is nothing to break yet")
	b.plan.stage = "move"
	Plan.flanked(b, o)
	assert_true(b.plan_hit)

# ------------------------------------------------------------------ what his companies do about it

func test_the_plan_changes_what_his_companies_do() -> void:
	var ends := {}
	for kind: String in ["refuse", "reserve", "hammer", ""]:
		var b := _with("beach", kind) if kind != "" else _built("beach")
		if kind == "": Plan.end(b); b.auto = true; b.start(); b.plan.on = false
		b.end_player_turn()
		var row := []
		for u in b.units: if u.side == "B": row.append([u.id, u.q, u.r])
		ends[str(row)] = kind
	assert_eq(ends.size(), 4, "four different turns from the same field")

func test_the_heavy_end_comes_and_the_thin_end_hangs_back() -> void:
	var b := _with("beach", "refuse")
	for t in 2: _rested(b); b.end_player_turn()
	var far := func(role: String) -> float:
		var l := Plan._with(b, b.plan, [role])
		return l.reduce(func(s: float, u: Unit) -> float: return s + b.nearest_dist(u, _ours(b)), 0.0) / l.size()
	assert_lt(far.call("deep"), far.call("thin"))

func test_strikers_hit_harder_on_the_turn_it_is_sprung_and_only_then() -> void:
	var b := _with("beach", "refuse")
	var u: Unit = Plan._with(b, b.plan, ["deep"])[0]
	var t := _ours(b)[0]
	var plain: float = b.calc(u, t, null, false, false).dmg
	b.plan.stage = "sprung"
	b.plan.at = b.turn
	assert_almost_eq(float(b.calc(u, t, null, false, false).dmg) / plain, Plan.HIT, 0.06 + 1.0 / plain)   # (blows are whole numbers, and smaller than they were)
	b.plan.at = b.turn - 1
	assert_almost_eq(float(b.calc(u, t, null, false, false).dmg) / plain, 1.0, 0.03)

# ------------------------------------------------------------------ companies nobody can see

func test_hidden_men_are_nowhere_until_we_walk_into_them() -> void:
	var b := _with("beach", "hammer")
	var h := b.unit_by_id(int(b.plan.hid[0]))
	assert_false(h.alive())
	assert_false(h in b.side_units("B"))
	assert_null(b.unit_at(b.hex_of(h)))
	assert_eq(b.lair.size(), 2)
	assert_eq(Army.morale(b, "B"), 100.0, "his army is as strong as it was")
	assert_eq(Plan.sign_of(b).k, "birds")
	# the danger display doesn't give them away
	var near := b.map.neighbors(b.hex_of(h)).filter(func(c: Cell) -> bool: return b.nearest_dist(c, b.side_units("B")) > 8)
	var danger := b.danger_hexes()
	for c: Cell in near: assert_false(danger.has(c.i))
	# straight at them
	var u: Unit = null
	for x in _ours(b): if u == null or x.mv > u.mv: u = x
	_put(b, u, b.hex_of(h), 2)
	u.acted = false
	b.events.clear()
	b.move_unit(u, b.hex_of(h))
	assert_ne(b.hex_of(u), b.hex_of(h), "ours stop short")
	assert_true(h.alive())
	assert_true(b.events.any(func(e: Dictionary) -> bool: return e.e == "reveal" and e.why == "found" and int(e.id) == h.id))
	assert_eq(_plans(b, "broken").size(), 1)
	assert_eq(T.invariants(b), [])

# ------------------------------------------------------------------ calling it

func test_one_guess_and_what_it_pays() -> void:
	var b := _with("halycus", "envelop")
	assert_true(Plan.can_call(b))
	assert_eq(Plan.rings(b), [], "nothing on the ground until he is read")
	var mom := b.mom
	assert_true(Plan.say(b, "envelop"))
	assert_eq(b.mom, mini(6, mom + 1))
	assert_true(Plan.seen(b))
	assert_eq(int(Plan.rings(b)[0].i), Plan.hinge(b))
	assert_false(Plan.say(b, "refuse"), "once for each plan")
	var words := b.events.filter(func(e: Dictionary) -> bool: return e.e == "word").map(func(e: Dictionary) -> String: return e.c)
	assert_eq(words, ["menon", "gisgo"])
	var w := _with("halycus", "retreat")
	var his := w.foe_mom
	assert_true(Plan.say(w, "hammer"))
	assert_eq(w.foe_mom, his + 1)
	assert_eq(Plan.rings(w), [])
	assert_false(w.events.any(func(e: Dictionary) -> bool: return e.e == "call" and int(e.i) >= 0), "a wrong guess gives nothing away")

func test_everybody_with_a_plan_has_something_to_say() -> void:
	for key: String in KEYS:
		var g := Plan.general(_built(key))
		assert_true(Plan.SAY.has(g.boss), g.boss)
	for k: String in Plan.SAY: assert_eq(Plan.SAY[k].size(), 3, k)
	for k: String in Plan.KINDS: assert_true(Plan.MENON.has(k) and Plan.NAMES.has(k) and Plan.TELLS.has(k) and Plan.FIGHTS.has(k))

# ------------------------------------------------------------------ the danger display

## what the red beads leave out can't happen while our line stands, but for the men he has hidden and men who weren't
## there yet
func test_nobody_is_struck_where_the_display_showed_no_danger() -> void:
	var blows := 0
	for key: String in ["beach", "eryxA", "eryxB", "halycus", "landing", "tunis"]:
		for s in 3:
			var b := _built(key, 300 + s)
			var bot := Bot.new(b)
			b.auto = true
			b.start()
			while not b.over and b.turn < 7:
				bot.turn()
				if b.over or Pursuit.on(b): break
				# nobody is left to move on standing orders after the display has been read
				for u in b.side_units("A"): u.acted = true
				var danger := b.danger_hexes()
				var stood := {}
				for u in b.side_units("A"): stood[u.id] = b.hex_of(u).i
				var known := {}
				for u in b.side_units("B"): known[u.id] = true
				b.events.clear()
				var turn := b.turn
				b.end_player_turn()
				for e in b.events:
					if e.e == "turn" and e.side == "A": break
					# once one of ours is dead, driven back or running there is a way through that wasn't there before
					if e.e in ["die", "ground", "rout"]: break
					if e.e == "move": stood.erase(int(e.id))
					if e.e != "clash" or not known.has(int(e.a)) or not stood.has(int(e.d)): continue
					blows += 1
					assert_true(danger.has(stood[int(e.d)]), "%s seed %d turn %d: %s was struck by %s, plan %s" % [key, 300 + s, turn, b.unit_by_id(int(e.d)).name, b.unit_by_id(int(e.a)).name, b.plan.used])
	assert_gt(blows, 60)

# ------------------------------------------------------------------ saves

## where two battles differ, with numbers that a save turns into fractions made the same
func _flat(b: Battle) -> Dictionary: return JSON.parse_string(JSON.stringify(b.to_dict()))
func _same(x, y) -> bool:
	if x is float and y is float: return absf(x - y) < 0.001   # a save keeps fourteen figures of a fraction
	if x is Array and y is Array: return x.size() == y.size() and range(x.size()).all(func(i: int) -> bool: return _same(x[i], y[i]))
	if x is Dictionary and y is Dictionary: return x.size() == y.size() and x.keys().all(func(k: String) -> bool: return y.has(k) and _same(x[k], y[k]))
	return typeof(x) == typeof(y) and x == y
func _apart(a: Battle, b: Battle) -> Array:
	var x := _flat(a)
	var y := _flat(b)
	return x.keys().filter(func(k: String) -> bool: return not _same(x[k], y[k]))

func test_a_save_in_the_middle_of_any_plan_plays_on_the_same() -> void:
	for kind: String in Plan.KINDS:
		var key := "halycus" if kind in ["envelop", "retreat"] else "beach"
		for turns in [0, 1, 2]:
			var b := _with(key, kind)
			var bot := Bot.new(b)
			bot.hinges = false
			for t in turns:
				bot.turn()
				if not b.over: b.end_player_turn()
			if b.over: continue
			var d := _again(b)
			d.auto = true
			assert_eq(_apart(d, b), [], "%s after %d turns" % [kind, turns])
			assert_eq(Plan.hinge(d), Plan.hinge(b))
			assert_eq(d.danger_hexes().keys().size(), b.danger_hexes().keys().size())
			for x: Battle in [b, d]:
				var p := Bot.new(x)
				p.turn()
				if not x.over: x.end_player_turn()
			assert_eq(_apart(d, b), [], "%s, played on from turn %d" % [kind, turns])

func test_a_battle_saved_before_he_had_plans_opens_and_he_thinks_of_one() -> void:
	for b0: Battle in [T.beach(), FieldBattle.create({"field": "beach", "end": 0, "pfac": "mac", "foe": "car", "purse": 1500, "tod": "day", "wx": "clear", "diff": 1.0, "seed": 5, "army": FieldBattle.buy("mac", 1500, 6)})]:
		if b0.phase == "idle": b0.auto = true; b0.start()
		Plan.end(b0)
		var o: Dictionary = JSON.parse_string(JSON.stringify(b0.to_dict()))
		for k in ["plan", "foe", "lair"]: o.erase(k)
		for u: Dictionary in o.units: for k in ["hid", "firm", "loose", "close"]: u.erase(k)
		var b := Battle.from_dict(o)
		b.auto = true
		assert_true(Plan.on(b))
		assert_null(Plan.look(b))
		b.end_player_turn()
		assert_true(b.over or b.plan.kind != "", "he has one by his next turn")
		var r := Bot.new(b).play(40)
		assert_false(r.stall)
		assert_eq(T.invariants(b), [])

# ------------------------------------------------------------------ is it worth reading him

## tools/godot/battle_probe.sh plays this for all eight battles. On Companion, 24 games of each both ways, the bot that
## reads him won 134 of 192 and the one that doesn't 87 (docs/probes/r20-hinges-companion.txt). Halycus is one of the
## battles where it matters most, and it is the one played here. It is played harder than Companion, because since a blow from
## behind bites this old camp wins nineteen in twenty there either way
func test_a_bot_that_goes_for_the_hinge_does_better() -> void:
	var kept := FileAccess.get_file_as_string("res://tests/fixtures/camp-halycus.json")
	var won := {true: 0, false: 0}
	for hinges: bool in won:
		for s in 20:
			var b := Chapters.make("halycus").build(Campaign.from_json(kept), 1.45, 7000 + s)
			var bot := Bot.new(b)
			bot.hinges = hinges
			if bot.play(30).win: won[hinges] += 1
	gut.p("went for the hinge %d of 20, ignored it %d of 20" % [won[true], won[false]])
	assert_gt(won[true], won[false])

## the middle of his line can be the very hex he stands on, and then nobody could tell where he was looking
func test_he_never_looks_at_his_own_feet() -> void:
	var c := Campaign.create()
	for s in 6:
		var b := Chapters.make("beach").build(c, 1.0, 7 + s)
		Plan.end(b); b.plan.used = []
		var p := Plan.lay(b, "envelop", 1)
		if p.is_empty(): continue
		Plan.take(b, p)
		assert_ne(Plan.hinge(b), b.hex_of(Plan.general(b)).i)

# ------------------------------------------------------------------ a plan with a name can be answered

## his heavy end can be on us before any of ours could get round behind him. Named on turn 1, it has to wait for us
func test_a_named_plan_waits_until_somebody_could_have_got_there() -> void:
	var held := 0
	for key: String in ["halycus", "tunis"]:
		for kind: String in _built(key).scenario.plans():
			var b := _with(key, kind)
			if b == null: continue
			for u in _ours(b): u.order = "hold"
			var n := Plan.turns_there(b, Plan._breakers(b, b.plan.stage in ["form", "wait"]))
			var was := Plan.due(b)
			assert_true(Plan.say(b, kind))
			var due := Plan.due(b)
			assert_gte(due, was)
			assert_lte(due, maxi(was, b.turn + Plan.WAITS), "but not for ever")
			if n < Plan.NEVER: assert_gte(due, mini(b.turn + n - 1, b.turn + Plan.WAITS), "%s, %s" % [key, kind])
			# whatever we do, he keeps to it
			var d := _again(b)
			assert_eq(int(d.plan.hold), int(b.plan.hold), "and it's in the save")
			b.plan.hold = 6
			held += 1
			while not b.over and b.turn < 6 and Plan.live(b) and b.plan.kind == kind:
				_rested(b)
				var men := _ours(b)
				if b.turn >= 3 and kind in ["refuse", "envelop"]: for u in men.slice(0, 4): if b.nearest_dist(u, b.side_units("B")) > 3: _put(b, u, b.hex_of(b.side_units("B")[1]), 3)
				b.events.clear()
				b.end_player_turn()
				assert_eq(_plans(b, "sprung"), [], "%s, %s on turn %d" % [key, kind, b.turn - 1])
	assert_gt(held, 4)

func test_a_wrong_guess_buys_no_time() -> void:
	var b := _with("halycus", "refuse")
	Plan.say(b, "hammer")
	assert_eq(int(b.plan.hold), 0)

func test_the_way_there_is_counted_in_turns() -> void:
	var b := _with("halycus", "refuse")
	var men := _ours(b)
	var u := men[0]
	var here := b.hex_of(u)
	assert_eq(Plan._march_turns(b, u, {here.i: true}, 9), 1)
	for c in b.map.cells:
		if not Plan._walk(c) or b.unit_at(c): continue
		var n := Plan._march_turns(b, u, {c.i: true}, 9)
		if b.move_range(u).has(c.i): assert_eq(n, 1)
		elif n < Plan.NEVER: assert_gt(n * (u.mv + 2), HexMap.dist(u, c), "%d,%d" % [c.col, c.row])
	# the far side of a wall is no distance at all, and can't be got to
	var w := _with("lily", "reserve")
	assert_eq(Plan.turns_there(w, Plan._breakers(w)), Plan.NEVER)

func test_when_nobody_can_get_there_he_is_told_what_to_do_instead() -> void:
	var b := _with("lily", "reserve")
	Plan.say(b, "reserve")
	var x := Plan.advice(b)
	assert_true(x.late)
	assert_string_contains(x.text, "There's no way in")
	_way_in(b)
	for key: String in ["beach", "halycus", "landing", "tunis"]:
		for kind: String in _built(key).scenario.plans():
			var c := _with(key, kind)
			if c == null: continue
			Plan.say(c, kind)
			# they have all gone home, and he has waited for them as long as he will
			for u in Plan._ours(c): if u.cls != "hero": c.remove_unit(u) if Plan._ours(c).size() > 1 else u.set("mv", 1)
			c.turn = 5; c.plan.stage = "poised"
			x = Plan.advice(c)
			if x.is_empty() or not x.late: continue
			assert_true(x.text.begins_with("Nobody can get"), x.text)
			assert_eq(x.text.count("."), 2, x.text)
			assert_false("—" in x.text or "–" in x.text)

func test_a_plan_named_in_the_middle_of_a_turn_is_saved_and_plays_on_the_same() -> void:
	for guess: String in ["refuse", "hammer"]:
		var b := _with("halycus", "refuse")
		var men := _ours(b)
		# somebody has marched, somebody has had his whole turn, and then it's named
		var rg := b.move_range(men[0])
		for i: int in rg: if rg[i].h != b.hex_of(men[0]): b.order_move(men[0], rg[i].h); break
		b.order_wait(men[1])
		b.take_events()
		Plan.say(b, guess)
		var d := _again(b)
		d.auto = true
		assert_eq(d.plan.called, "right" if guess == "refuse" else "wrong")
		assert_false(Plan.can_call(d), "one guess")
		assert_eq(d.mom, b.mom)
		assert_eq(d.foe_mom, b.foe_mom)
		assert_eq(Plan.advice(d), Plan.advice(b))
		assert_eq(_apart(d, b), [])
		for x: Battle in [b, d]:
			var p := Bot.new(x)
			p.turn()
			if not x.over: x.end_player_turn()
		assert_eq(_apart(d, b), [])
