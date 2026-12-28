extends GutTest
## His captains in War (rules/war_captains.gd): one for each force that marches on a scheme, how he gets away or doesn't, what
## he learns, the prisoner at the peace table, and the two who are still there when the next war begins.

const TREATY := {"by": "mac", "of": "car", "towns": [], "tribute": false, "hostages": false, "oath": false}

func before_each() -> void:
	Peace.path = "user://test_captain_treaties.json"
	for p: String in [Peace.path, WarCaptains.path()]: DirAccess.remove_absolute(p)
func after_each() -> void:
	for p: String in [Peace.path, WarCaptains.path()]: DirAccess.remove_absolute(p)
	Peace.path = "user://treaties.json"

func _war(seed_v := 31, diff := 1.0, treaty := {}, old := [], foe := "car") -> War:
	var b := War.create("mac", foe, "m", diff, seed_v, "Menon", treaty, old)
	b.auto = true
	b.start()
	b.events.clear()
	return b.scenario as War

func _again(w: War) -> War:
	var b := Battle.from_dict(JSON.parse_string(JSON.stringify(w.battle.to_dict())))
	b.auto = w.battle.auto
	return b.scenario as War

## open ground with room for two rings round it, away from everybody
func _open(w: War) -> Cell:
	var b := w.battle
	for c in b.map.cells:
		var round_ := b.map.within(c, 2)
		if round_.size() < 19 or not round_.all(func(n: Cell) -> bool: return not n.t in ["town", "sea"] and not n.edge and b.unit_at(n) == null): continue
		for n in round_: n.t = "plain"
		return c
	return null

## a captain's company in the open, with a scheme under way that it is marching on
func _led(w: War, c := {}) -> Unit:
	var at := _open(w)
	var u := w.battle.mk_unit("libyan", "B", at.q, at.r, {"fac": w.state.foe, "lvl": 9})
	w.state.scheme.merge({"kind": "cut", "stage": "march", "due": 99, "base": int(w.state.capB), "targets": [int(w.cap_town("A").i)]}, true)
	w.state.scheme.roles = {u.id: "strike"}
	if c.size(): w.state.captains.append(c)
	WarCaptains.lead(w)
	return u

func _ours(w: War, c: Cell, t := "hoplite") -> Unit: return w.battle.mk_unit(t, "A", c.q, c.r, {"fac": "mac", "lvl": 3})
func _man(w: War) -> Dictionary: return w.state.captains[0]

func test_a_force_that_marches_has_one_captain_in_its_best_company() -> void:
	var w := _war()
	var at := _open(w)
	var low := w.battle.mk_unit("libyan", "B", at.q, at.r, {"fac": "car", "lvl": 2})
	var n: Cell = w.battle.map.neighbors(at)[0]
	var high := w.battle.mk_unit("libyan", "B", n.q, n.r, {"fac": "car", "lvl": 5})
	w.state.scheme.roles = {low.id: "strike", high.id: "strike"}
	var was := high.maxhp
	WarCaptains.lead(w)
	WarCaptains.lead(w)
	assert_eq(w.state.captains.size(), 1)
	assert_eq([low.cap, high.cap], ["", _man(w).id])
	assert_eq([high.boss, _man(w).at, int(_man(w).on)], ["", "leads", high.id])
	assert_eq(high.maxhp, Battle.jround(was * 1.15), "a little fuller on Veteran")
	assert_true(_man(w).name in WarTale.CAPTAINS.car)
	assert_ne(_man(w).name, War.SECOND.car, "somebody else has that name already")
	var hard := _war(31, 1.25)
	var u := _led(hard)
	assert_eq(u.maxhp, hard.battle.mk_unit("libyan", "B", 0, 0, {"fac": "car", "lvl": 9}).maxhp, "and no fuller on Companion")

func test_every_power_has_names() -> void:
	for foe: String in ["car", "rom", "syr"]:
		var w := _war(5, 1.0, {}, [], foe)
		for i in 5: assert_false(WarCaptains._new(w).is_empty())
		assert_eq(w.state.captains.map(func(c: Dictionary) -> String: return c.name).size(), 5)
	var b := War.create("car", "mac", "m", 1.0, 5)
	assert_false(WarCaptains._new(b.scenario as War).is_empty())

func test_with_a_way_out_he_gets_away_and_shut_in_he_doesnt() -> void:
	for shut: bool in [false, true]:
		var w := _war()
		var b := w.battle
		var u := _led(w)
		var nb := b.map.neighbors(b.hex_of(u))
		var a := _ours(w, nb[0])
		if shut: _ours(w, nb[3])
		assert_eq(Captains.shut_in(b, u), shut, "two on opposite sides do it, and one doesn't")
		u.hp = 1
		var f := b.forecast(a, u)
		var says: Array = b.stakes(a, u, b.hex_of(a), f).says
		assert_eq(says[0].trim_prefix("If they break: ").replace("nowhere", "Nowhere"), ("Nowhere to run. This takes %s." if shut else "%s gets away.") % _man(w).name)
		b.apply_damage(u, 50, a)
		assert_eq(_man(w).at, "yours" if shut else "away")
		assert_eq(WarCaptains.prisoners(w).size(), int(shut))

func test_the_forecast_counts_the_man_who_hasnt_marched_yet() -> void:
	var w := _war()
	var b := w.battle
	var u := _led(w)
	var nb := b.map.neighbors(b.hex_of(u))
	_ours(w, nb[0])
	var far: Cell = b.map.within(nb[3], 1).filter(func(c: Cell) -> bool: return HexMap.dist(c, u) == 2)[0]
	var a := _ours(w, far)
	assert_false(Captains.shut_in(b, u))
	assert_true(Captains.shut_in(b, u, a, nb[3]), "from there he'd be shut in")
	assert_eq(b.hex_of(a), far, "and nobody has moved")

## the forecast's line against what came of it, over many blows
func test_what_the_forecast_says_of_him_is_what_happens() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var said := {}
	var w := _war(77)
	var b := w.battle
	for i in 200:
		for x in b.units.duplicate(): if x.alive() and not x.hero and x.boss == "": b.remove_unit(x)
		b.units = b.units.filter(func(x: Unit) -> bool: return x.alive())
		w.state.captains = []; w.state.fields = []; w.state.broken = {}; w.state.chase = {}; w.state.scheme = Scheme.fresh(); w.state.why = ""; w.state.will = {"A": 100, "B": 100}; b.over = false
		var u := _led(w)
		u.hp = dice.randi_range(5, 90); u.mor = dice.randi_range(3, 60)
		var nb := b.map.neighbors(b.hex_of(u))
		var at := range(6)
		for k in 6: var j := dice.randi_range(0, 5); var t: int = at[k]; at[k] = at[j]; at[j] = t
		var a := _ours(w, nb[at[0]], "phalanx")
		for k in dice.randi_range(0, 2): _ours(w, nb[at[1 + k]])
		var line: String = (b.stakes(a, u, b.hex_of(a), b.forecast(a, u)).says + [""])[0]
		b.attack(a, u)
		var is_: String = _man(w).at
		if is_ == "leads":
			assert_true(line == "" or line.begins_with("If they break: "), line)
			continue
		said[("This takes" in line)] = int(said.get(("This takes" in line), 0)) + 1
		assert_eq(is_, "yours" if ("This takes" in line) else "away", line)
		assert_ne(line, "", "it was said beforehand")
	assert_gt(said.get(true, 0), 15, "taken, %s" % said)
	assert_gt(said.get(false, 0), 15, "got away, %s" % said)

func test_he_learns_from_what_hurt_him_and_comes_back_in_four_turns() -> void:
	for want: String in WarCaptains.TRICKS:
		var w := _war()
		var b := w.battle
		var u := _led(w)
		var c := b.hex_of(u)
		var a := _ours(w, b.map.neighbors(c)[0])
		if want == "missile": b.place_unit(a, b.map.within(c, 2).filter(func(h: Cell) -> bool: return HexMap.dist(h, c) == 2)[0])
		a.charged = want == "charge"
		b.apply_damage(u, 40, a, 1 if want == "flank" else 0)
		a.charged = false
		u.hp = 1
		b.apply_damage(u, 5, a)
		var m := _man(w)
		assert_eq([m.at, m.tricks, int(m.met), int(m.scar)], ["away", [want], 1, 1])
		assert_eq(int(m.back), b.turn + WarCaptains.BACK)
		assert_true(str(m.face).ends_with("|1"), "a scar")
		assert_eq(WarCaptains.learned(m).size(), 1)
		var v := b.mk_unit("libyan", "B", c.q, c.r, {"fac": "car", "lvl": 9}) if b.unit_at(c) == null else null
		if v == null: continue
		w.state.scheme.stage = "prepare"; w.state.scheme.kind = "cut"
		w.state.scheme.roles = {v.id: "strike"}
		WarCaptains.turn(w)
		assert_eq(v.cap, "", "not yet")
		b.turn += WarCaptains.BACK
		WarCaptains.turn(w)
		assert_eq([v.cap, v.trick], [m.id, [want]])
		assert_eq(w.state.captains.size(), 1, "the man due back comes before anybody new")

func test_what_each_trick_does_to_a_blow() -> void:
	var w := _war()
	var b := w.battle
	var u := _led(w)
	var c := b.hex_of(u)
	var nb := b.map.neighbors(c)
	u.facing = 0
	var a := _ours(w, nb[2])
	var mods: Callable = func(ranged := false) -> Array: return b.calc(a, u, b.hex_of(a), ranged).mods.map(func(m: Array) -> String: return m[0])
	var plain: int = b.calc(a, u, b.hex_of(a), false).dmg
	assert_true("Flank attack" in mods.call())
	u.trick = ["flank"]
	assert_eq(b.calc(a, u, b.hex_of(a), false).dmg, plain, "nobody stands beside him")
	b.mk_unit("libyan", "B", nb[5].q, nb[5].r, {"fac": "car"})
	assert_true("%s has a friend beside him" % u.cap in mods.call())
	u.trick = []
	var shot: int = b.calc(a, u, b.hex_of(a), true).dmg
	u.trick = ["missile"]
	assert_almost_eq(float(b.calc(a, u, b.hex_of(a), true).dmg), shot * 0.5, 1.0)
	u.trick = []
	var his: int = b.calc(u, a, c, false).dmg
	u.trick = ["grudge"]
	_man(w).by = {"id": a.id, "t": a.t, "n": a.name}
	assert_almost_eq(float(b.calc(u, a, c, false).dmg), his * 1.15, 1.0)
	_man(w).by = {"id": 0, "t": a.t, "n": a.name}
	assert_almost_eq(float(b.calc(u, a, c, false).dmg), his * 1.15, 1.0, "in a later war it's anybody of that kind")
	_man(w).by = {"id": 0, "t": "archer", "n": "Archers"}
	assert_eq(b.calc(u, a, c, false).dmg, his)
	u.trick = ["charge"]; u.braced = false
	WarCaptains.brace(w)
	assert_true(u.braced)

func test_he_can_be_caught_on_the_run() -> void:
	var w := _war()
	var b := w.battle
	var u := _led(w)
	var nb := b.map.neighbors(b.hex_of(u))
	var a := _ours(w, nb[0])
	u.routed = true
	WarCaptains.broke(b, u, a)
	assert_eq(_man(w).at, "away")
	assert_eq(WarCaptains.among(b, [u] as Array[Unit]), [_man(w).name])
	w.state.chase = {"field": 1, "side": "A", "stage": "run", "k": "ride", "caught": 0, "struck": [], "got": false, "spent": []}
	WarCaptains.caught(w, u)
	assert_eq(_man(w).at, "yours")

func test_an_army_that_breaks_takes_its_captain_with_it() -> void:
	var w := _war()
	var b := w.battle
	var u := _led(w)
	_ours(w, b.map.neighbors(b.hex_of(u))[0])
	u.routed = true
	WarCaptains.army_broke(b, [u] as Array[Unit])
	assert_eq([_man(w).at, u.cap], ["away", ""])

func test_a_company_lost_without_a_blow_leaves_him_free() -> void:
	var w := _war()
	var u := _led(w)
	w.battle.withdraw([u], "They went home.")
	WarCaptains.turn(w)
	assert_eq([_man(w).at, int(_man(w).met)], ["away", 0])

# ------------------------------------------------------------------ the peace

func _won() -> War:
	var w := _war()
	var u := _led(w)
	var nb := w.battle.map.neighbors(w.battle.hex_of(u))
	_ours(w, nb[0]); var a := _ours(w, nb[3])
	u.hp = 1
	w.battle.apply_damage(u, 9, a)
	w.battle.auto = false
	w.state.will.B = 0
	w.battle.check_end()
	return w

func test_a_captain_handed_back_is_worth_ten() -> void:
	var w := _won()
	assert_true(Peace.owed(w))
	var had := Peace.budget(w, "A")
	Peace.hand_back(w, _man(w).id)
	assert_eq(Peace.budget(w, "A"), had + Peace.HANDED)
	Peace.hand_back(w, _man(w).id, false)
	assert_eq(Peace.budget(w, "A"), had)
	Peace.hand_back(w, _man(w).id)
	assert_lt(Peace.budget(w, "A"), Peace.table(w, "A"), "and never enough for everything")
	Peace.sign(w, "A", {"tribute": true})
	assert_string_contains(" ".join(Peace.words(w)), "You hand back %s." % _man(w).name)
	assert_eq(WarCaptains.recall("car")[0].name, _man(w).name, "he leads against you again")

func test_a_captain_you_keep_misses_the_next_war() -> void:
	var w := _won()
	Peace.sign(w, "A", {"tribute": true})
	assert_eq(WarCaptains.recall("car"), [])
	assert_string_contains(WarCaptains.told(w), "sits out the next war")

func test_nobody_hands_back_anybody_when_there_is_no_table() -> void:
	var w := _war()
	var u := _led(w)
	WarCaptains._taken(w, _man(w), u)
	Peace.hand_back(w, _man(w).id)
	assert_false(_man(w).freed)
	w.state.peace.herald = true
	Peace.hand_back(w, _man(w).id)
	assert_true(_man(w).freed)
	Peace.refuse(w)
	assert_false(_man(w).freed, "you sent the herald home, so nobody goes with him")

func test_when_you_lose_your_prisoner_goes_home() -> void:
	var w := _war()
	var u := _led(w)
	WarCaptains._taken(w, _man(w), u)
	w.battle.auto = false
	w.state.will.A = 0
	w.battle.check_end()
	assert_false(w.battle.won)
	assert_eq(WarCaptains.recall("car").size(), 1)

# ------------------------------------------------------------------ the next war

const OLD := [{"id": "Himilco", "name": "Himilco", "face": "cap|punic|1|1|0|#9a74ff|1", "scar": 1.0, "tricks": ["flank"], "met": 1.0, "by": {"id": 0.0, "t": "companion", "n": "Hetairoi"}},
	{"id": "Adherbal", "name": "Adherbal", "face": "cap|punic|2|1|0|#9a74ff|0", "scar": 0.0, "tricks": [], "met": 0.0, "by": {}}]

func test_the_file_keeps_two_and_only_for_that_power() -> void:
	var w := _war()
	for i in 4: WarCaptains._new(w)
	for i in 4: w.state.captains[i].met = [0, 2, 1, 3][i]
	WarCaptains.keep(w, "A")
	assert_eq(WarCaptains.recall("car").map(func(c: Dictionary) -> int: return int(c.met)), [3, 2])
	assert_eq(WarCaptains.recall("rom"), [])
	assert_eq(WarCaptains.recall("car").size(), 2, "they stay there until the next war is over")

func test_a_bots_war_leaves_no_captains_behind() -> void:
	var w := _won()
	w.battle.auto = true
	Peace.sign(w, "A", {})
	assert_false(FileAccess.file_exists(WarCaptains.path()))

func test_they_lead_his_first_forces_and_say_so() -> void:
	var w := _war(31, 1.0, {}, OLD)
	assert_eq(w.state.captains.map(func(c: Dictionary) -> String: return c.at), ["waits", "waits"])
	var l := WarCaptains.greeting(w)
	assert_eq([l.n, l.c], ["Himilco", OLD[0].face])
	assert_true(w.battle.chron.any(func(x: Dictionary) -> bool: return "Himilco leads for them again" in x.txt))
	var u := _led(w)
	assert_eq([u.cap, u.trick], ["Himilco", ["flank"]])
	assert_eq(w.state.captains.size(), 2)
	assert_eq(War.tidy(w.state.old_captains), War.tidy(OLD), "for starting it over")
	assert_true(WarCaptains.greeting(_war()).is_empty())

func test_he_wants_his_town_back() -> void:
	var plain := _war(31)
	var town: Dictionary = plain.towns_of("N")[2]
	var T := TREATY.duplicate(); T.towns = [town.name]
	var w := _war(31, 1.0, T, OLD)
	assert_eq(WarCaptains.wants(w).get("name", ""), town.name)
	assert_eq(WarCaptains.greeting(w).t, "You signed for %s. I was born there." % town.name)
	assert_true(WarCaptains.wants(_war(31, 1.0, T)).is_empty(), "nobody to ask for it")
	T.of = "mac"; T.by = "car"
	assert_true(WarCaptains.wants(_war(31, 1.0, T, OLD)).is_empty(), "he took it, he didn't lose it")
	w.state.scheme.n = 1
	assert_true(WarCaptains.wants(w).is_empty(), "the first scheme only")

## the same wars with and without a town to win back: with one, his first scheme goes for it more often
func test_his_first_scheme_leans_that_way() -> void:
	var hit := [0, 0]
	for s in 12:
		for lean in 2:
			var plain := _war(400 + s)
			var home := plain.cap_cell("A")
			var L: Array = plain.towns_of("N")
			L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(plain.cell(x), home) < HexMap.dist(plain.cell(y), home))
			var T := TREATY.duplicate(); T.towns = [L[1].name]
			var w := _war(400 + s, 1.0, T, OLD if lean else [])
			# (he sits still until his third turn, and we leave the towns alone)
			for i in 9:
				if w.battle.over or int(w.state.scheme.n) > 0: break
				w.battle.end_player_turn()
			if int(w.state.scheme.n) and int(L[1].i) in w.state.scheme.targets: hit[lean] += 1
	gut.p("aimed at the town: %d of 12 without, %d with" % hit)
	assert_gte(hit[1], hit[0])

# ------------------------------------------------------------------ saves

func test_a_save_keeps_them() -> void:
	var w := _war(31, 1.0, {}, OLD)
	var u := _led(w)
	u.hurt = {"flank": 12.5}
	var x := _again(w)
	assert_eq(x.state.captains, w.state.captains)
	assert_eq(typeof(x.state.captains[0].met), TYPE_INT)
	var v := x.battle.unit_by_id(u.id)
	assert_eq([v.cap, v.trick, v.hurt], [u.cap, u.trick, u.hurt])
	assert_eq(x.battle.world_hash(), w.battle.world_hash())
	for n in x.battle.map.within(x.battle.hex_of(v), 2): n.t = "plain"      # (the ground comes from the seed)
	var a := _ours(x, x.battle.map.neighbors(x.battle.hex_of(v))[0])
	v.hp = 1
	x.battle.apply_damage(v, 9, a)
	assert_eq(x.state.captains[0].at, "away")
	assert_eq(x.state.captains[0].tricks, ["flank", "grudge"], "and he learns a second thing")

func test_a_war_from_before_the_captains_opens_and_his_next_scheme_brings_one() -> void:
	for f: String in ["war-r20-macedon", "war-r20-rome"]:
		_open_old(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/%s.json" % f)), f)
	# and one of R21, half played, which had everything but these
	var w := _war(9)
	for i in 4: WarBot.new(w.battle).turn(); w.battle.end_player_turn()
	var o: Dictionary = JSON.parse_string(JSON.stringify(w.battle.to_dict()))
	_strip(o)
	_open_old({"battle": o}, "r21")

## what R22 added, taken out of a save again
func _strip(o: Variant) -> void:
	if o is Array: for x: Variant in o: _strip(x)
	elif o is Dictionary:
		if o.has("maxhp"): for k: String in ["wing", "cap", "leaves", "counted", "his_t", "hit_t", "struck_t", "hurt", "hit_by", "trick"]: o.erase(k)
		elif o.has("pfac"): o.erase("captains"); o.erase("old_captains")
		for k: Variant in o: _strip(o[k])

func _open_old(o: Dictionary, name_: String) -> void:
	var b := Battle.from_dict(o.battle if o.has("battle") else o)
	var w := b.scenario as War
	assert_eq([w.state.captains, w.state.old_captains], [[], []], name_)
	b.auto = true
	for i in 14:
		if b.over or w.state.captains.size(): break
		WarBot.new(b).turn()
		if not b.over: b.end_player_turn()
	assert_true(b.over or w.state.captains.size() > 0, name_ + ", his next scheme has a captain")

func test_a_broken_file_never_stops_a_war() -> void:
	for t: String in ["", "{", "null", "[]", "{\"car\": 5}", "{\"car\": [5, null, {}, {\"name\": 3}]}", "{\"car\": [{\"name\": \"Hanno\"}, {\"name\": \"Hanno\"}]}",
			"{\"car\": [{\"name\": \"Hanno\", \"tricks\": null, \"by\": 4, \"face\": null, \"met\": \"x\", \"scar\": 9}]}", "{\"car\": [{\"name\": \"Hanno\", \"tricks\": [\"flank\", 7, \"gone\", \"flank\"], \"by\": {\"id\": 0}, \"face\": \"cap\", \"met\": 2.0}]}"]:
		var f := FileAccess.open(WarCaptains.path(), FileAccess.WRITE)
		f.store_string(t)
		f.close()
		var old := WarCaptains.recall("car")
		assert_eq(old.size(), 1 if "Hanno" in t else 0, t)
		for c: Dictionary in old:
			assert_eq(c.face.split("|").size(), 7, t)
			assert_eq(c.tricks, ["flank"] if "flank" in t else [], t)
		var w := _war(31, 1.0, {}, old)
		WarCaptains.greeting(w)
		if old.size(): assert_eq(_led(w).cap, "Hanno", t)
		WarCaptains.keep(w, "A")
