extends GutTest
## The enemy general's schemes in War: he prepares in one town, marches as one body, and either it comes off or you ruin it
## by meeting him, by holding a town he wants or by robbing the one he left. Each of the four can go either way on every
## size of island.

const SIZES := ["s", "m", "l"]
const FOES := {"cut": "car", "starve": "rom", "coast": "car", "bleed": "syr"}

func _again(b: Battle) -> Battle:
	var z := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	z.auto = true
	return z

## everybody on the map, as a save has them
func _living(b: Battle) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(b.units.filter(func(u: Unit) -> bool: return u.alive()).map(func(u: Unit) -> Dictionary: return u.to_dict()))), "", true)

func _told(b: Battle, what: String) -> Array: return b.events.filter(func(e: Dictionary) -> bool: return e.e == "scheme" and e.what == what)

func _town(w: War, i: Variant) -> Dictionary: return w.town_at(w.battle.map.cells[int(i)])

func _give(w: War, t: Dictionary, side: String) -> void:
	t.side = side; t.own = w.fac_of(side) if side != "N" else "neu"; t.of = side; t.siege = {}
	w.cell(t).own = t.own
	var u := w.battle.unit_at(w.cell(t))
	if u and u.side != side: w.battle.remove_unit(u)
	Gifts.refresh(w)

## free towns nearest to one of the two seats first
func _near(w: War, side: String) -> Array:
	var c := w.cap_cell(side)
	var L: Array = w.towns_of("N")
	L.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return HexMap.dist(w.cell(x), c) < HexMap.dist(w.cell(y), c) or (HexMap.dist(w.cell(x), c) == HexMap.dist(w.cell(y), c) and x.i < y.i))
	return L

## companies beside a hex
func _raise(b: Battle, kind: String, side: String, c: Cell, n: int, o := {}) -> Array[Unit]:
	var out: Array[Unit] = []
	for k in n:
		var h := b.free_near(c)
		if h == null: h = T._free_cell_near(b, c)
		out.append(b.mk_unit(kind, side, h.q, h.r, o.merged({"fac": b.scenario.fac_of(side)})))
	return out

## a war some way in, where he has men enough and this scheme fits, and he has just settled on it. Our own men are at
## home and none of the towns has a militia to hold anybody up
func _war(kind: String, size: String, seed_v := 5) -> Battle:
	var b := War.create("mac", FOES[kind], size, 1.0, seed_v)
	var w := b.scenario as War
	b.auto = true
	for u in b.units.duplicate(): if u.side == "N": b.remove_unit(u)
	for t: Dictionary in w.state.towns: if not t.cap: w.bld(t).walls = 0
	for u in b.side_units("A"): u.order = "hold"
	_raise(b, "libyan", "B", w.cap_cell("B"), 6)
	var ours := _near(w, "A")
	match kind:
		"cut", "starve":
			# the middle of the island is his and four towns are ours
			for t: Dictionary in ours.slice(0, 4): _give(w, t, "A")
			for t: Dictionary in ours.slice(4, 7): _give(w, t, "B")
			for u in b.side_units("B"): if u.boss == "": b.place_unit(u, T._free_cell_near(b, w.cell(ours[5])))
			# three of ours would be an army, and his would leave the scheme to break it (Fields)
			for u: Unit in b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero).slice(2): b.remove_unit(u)
		"bleed":
			# a town of his a short way from our army, which is out in the field
			_give(w, ours[2], "B")
			var men: Array = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
			var spot: Cell = null
			for h in b.map.within(w.cell(ours[2]), 6):
				if HexMap.dist(h, w.cell(ours[2])) == 6 and not h.edge and h.cost() < 99 and (spot == null or HexMap.dist(h, w.cap_cell("A")) < HexMap.dist(spot, w.cap_cell("A"))): spot = h
			for u: Unit in men: b.place_unit(u, T._free_cell_near(b, spot))
			# and his men are near it
			for u in b.side_units("B"): if u.boss == "": b.place_unit(u, T._free_cell_near(b, w.cell(ours[2])))
			for u in b.side_units("A"): for x in b.side_units("B"): if HexMap.dist(u, x) <= 1: b.place_unit(x, T._free_cell_near(b, w.cap_cell("B")))
	b.start()
	b.turn = Scheme.FIRST
	w.state.scheme.next = kind
	b.events.clear()
	return b

## his turn, with ours let go by
func _let_go(b: Battle, gold := 150) -> void:
	for u in b.side_units("A"): u.order = "hold"; u.acted = true      # nobody of ours strikes
	for side: String in ["A", "B"]: b.scenario.state.gold[side] = gold      # enough for the wages, and too little to raise many
	b.scenario.state.will = Will.fresh()      # and no war ends before its scheme does
	b.scenario.state.erase("hold")
	b.events.clear()
	b.end_player_turn()

func _settled(b: Battle, kind: String, size: String) -> bool:
	_let_go(b)
	var S: Dictionary = b.scenario.state.scheme
	assert_eq([S.kind, S.stage], [kind, "prepare"], "%s on %s" % [kind, size])
	return S.kind == kind

## on until he marches
func _marched(b: Battle, kind: String, size: String) -> bool:
	if not _settled(b, kind, size): return false
	for i in Scheme.PREPARE + Scheme.WAITS:
		if b.scenario.state.scheme.stage != "prepare": break
		_let_go(b)
	var S: Dictionary = b.scenario.state.scheme
	assert_true(S.kind == kind and S.stage in ["march", "hold"], "%s on %s marches, it is %s with %d men" % [kind, size, S.stage, Scheme.strength(b.scenario)])
	return S.stage in ["march", "hold"]

## one of ours next to this hex, and whoever was there goes home
func _beside(b: Battle, u: Unit, c: Cell) -> void:
	var h: Cell = b.map.neighbors(c).filter(func(x: Cell) -> bool: return x.cost() < 99)[0]
	var o := b.unit_at(h)
	if o: b.place_unit(o, T._free_cell_near(b, b.scenario.cap_cell(o.side)))
	b.place_unit(u, h)

# ------------------------------------------------------------------ all four, both ways, on every size

func test_each_scheme_comes_off_when_nobody_answers_it() -> void:
	for size: String in SIZES: for kind: String in Scheme.KINDS:
		var b := _war(kind, size)
		var w := b.scenario as War
		if not _marched(b, kind, size): continue
		var S: Dictionary = w.state.scheme
		var off := false
		if kind == "bleed":
			# three badly hurt companies walk into it
			var men: Array = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero).slice(0, 3)
			_beside(b, men[0], b.map.cells[int(S.base)])
			for u: Unit in men.slice(1): b.place_unit(u, T._free_cell_near(b, b.hex_of(men[0])))
			for u: Unit in men: u.hp = 4.0
		for i in Scheme.LONGEST[size] + Scheme.SLACK + 1:
			# nor for want of men, when he has killed the few we have
			if kind != "bleed" and Will.army(w, "A") < 2: _raise(b, "hoplite", "A", w.cap_cell("A"), 1)
			_let_go(b)
			if _told(b, "off").size(): off = true; break
			if S.stage == "done" or b.over: break
		assert_true(off, "%s on %s comes off (%s, turn %d, due %d, sprung %d, lost %d, ours %d)" % [kind, size, S.stage, b.turn, int(S.due), int(S.sprung), int(S.lost), b.side_units("A").size()])
		if off and kind != "bleed":
			assert_true(Scheme.prize_on(w, kind))
			for i: int in S.targets: assert_eq(_town(w, i).side, "B")
			assert_eq(float(S.tried[kind]), 1.0)
		assert_eq(T.invariants(b), [])

func test_each_scheme_can_be_ruined_by_breaking_the_men_he_sent() -> void:
	for size: String in SIZES: for kind: String in Scheme.KINDS:
		var b := _war(kind, size)
		var w := b.scenario as War
		if not _marched(b, kind, size): continue
		b.events.clear()
		# all but one of them fall
		var men := Scheme.with_role(w, "strike")
		for s: Dictionary in Sea.ships(w, "B").duplicate(): if w.state.scheme.roles.get(int(s.id), "") == "strike": w.state.ships.erase(s)
		assert_gte(men.size(), 2 if kind != "coast" else 0)
		for u in men.slice(1): u.hp = 0; b.remove_unit(u); w.on_death(u)
		if _told(b, "ruined").is_empty(): _let_go(b)
		var L := _told(b, "ruined")
		assert_eq(L.size(), 1, "%s on %s" % [kind, size])
		if L.size(): assert_eq([L[0].how, L[0].kind], ["met", kind])
		assert_eq(int(w.state.scheme.learn.screen), 1, "he looks farther ahead next time")

func test_each_scheme_can_be_ruined_by_running_him_out_of_days() -> void:
	for size: String in SIZES: for kind: String in Scheme.KINDS:
		var b := _war(kind, size)
		var w := b.scenario as War
		if not _marched(b, kind, size): continue
		var S: Dictionary = w.state.scheme
		# somebody sits in the last town he wants, and can't be shifted. In a trap nobody bites
		if kind != "bleed":
			var c: Cell = b.map.cells[int(S.targets[-1])]
			var u := b.unit_at(c)
			if u: b.place_unit(u, T._free_cell_near(b, c))
			_give(w, _town(w, S.targets[-1]), "A")
			_raise(b, "hoplite", "A", w.cap_cell("A"), 2)      # the first two may be dead by now
			u = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
			b.place_unit(u, c)
			# and somebody sits in our capital, or the war is over first
			var guard: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and x != u)[0]
			var home := w.cap_cell("A")
			if b.unit_at(home) and b.unit_at(home) != guard: b.place_unit(b.unit_at(home), T._free_cell_near(b, home))
			b.place_unit(guard, home)
			for x: Unit in [u, guard]: x.maxhp = 90000; x.hp = 90000; x.atk = 0
		var how := ""
		for i in Scheme.LONGEST[size] + Scheme.SLACK + Scheme.WAITS + 1:
			# (nor do they run, however many of his stand round them)
			for x in b.side_units("A"): if x.maxhp == 90000: x.firm = true; x.mor = x.mor_max
			_let_go(b)
			var L := _told(b, "ruined")
			if L.size(): how = L[0].how; break
		assert_eq(how, "held", "%s on %s, %s turn %d of %d" % [kind, size, S.stage, b.turn, int(S.due)] + (", over: %s" % w.state.why if b.over else ""))
		assert_eq(int(S.learn.engine), 1, "he brings something for the wall next time")

func test_each_scheme_but_the_trap_can_be_ruined_by_robbing_the_town_he_left() -> void:
	for size: String in SIZES: for kind: String in ["cut", "starve", "coast"]:
		var b := _war(kind, size)
		var w := b.scenario as War
		if not _marched(b, kind, size): continue
		var S: Dictionary = w.state.scheme
		var base := _town(w, S.base)
		var gold := w.gold("A")
		b.events.clear()
		w.join_town(base, "A")
		var L := _told(b, "ruined")
		assert_eq(L.size(), 1, "%s on %s" % [kind, size])
		if L.size(): assert_eq(L[0].how, "robbed")
		assert_gte(w.gold("A"), gold + Scheme.ROB_GOLD)
		assert_eq(int(S.learn.base), 1, "he leaves two behind next time")

# ------------------------------------------------------------------ how he goes about it

## (changed on purpose: he used to start on turn 2 with five companies, and it always came to nothing)
func test_he_settles_on_the_first_once_he_has_an_army() -> void:
	var b := War.create("car", "rom", "m", 1.0, 21)
	b.auto = true
	b.start()
	b.end_player_turn()
	assert_eq(b.scenario.state.scheme.stage, "rest")
	while b.turn < Scheme.first(b.scenario):
		b.end_player_turn()
		assert_eq(b.scenario.state.scheme.kind, "", "an errand at the most")
	b.events.clear()
	b.end_player_turn()
	var S: Dictionary = b.scenario.state.scheme
	assert_between(int(S.since), Scheme.FIRST, Scheme.SETTLED_BY)
	assert_true(b.scenario.held("B") >= Scheme.SETTLED or int(S.since) == Scheme.SETTLED_BY, "towns come first")
	assert_eq([S.stage, int(S.march)], ["prepare", int(S.since) + Scheme.prepares(S.kind)])
	var L := _told(b, "prepare")
	assert_eq(L.size(), 1)
	assert_eq(L[0].kind, "", "nobody has told the player what it is")
	assert_eq(int(L[0].i), int(S.base))

func test_his_force_keeps_together_and_goes_at_the_pace_of_the_slowest() -> void:
	var b := _war("cut", "l")
	var w := b.scenario as War
	if not _settled(b, "cut", "l"): return
	# a long road: from his seat to the free town farthest from it, with horse and foot together
	for u in b.side_units("A"): b.place_unit(u, T._free_cell_near(b, w.cap_cell("A")))
	var S: Dictionary = w.state.scheme
	var seat := w.cap_cell("B")
	for u in b.side_units("B"): if u.boss == "": b.place_unit(u, T._free_cell_near(b, seat))
	_raise(b, "punicCav", "B", seat, 2)
	var to: Dictionary = _near(w, "B")[-1]
	S.stage = "march"; S.march = b.turn; S.due = b.turn + 20
	S.targets = [int(to.i), int(w.cap_town("A").i)]
	S.roles = {}
	for u in b.side_units("B"): if u.boss == "": S.roles[u.id] = "strike"
	var from := HexMap.dist(seat, w.cell(to))
	assert_gt(from, 12)
	var together := 0
	for i in 5:
		_let_go(b)
		var men: Array = Scheme.with_role(w, "strike")
		var far := 0
		for x: Unit in men: far = maxi(far, b.nearest_dist(x, men.filter(func(y: Unit) -> bool: return y != x)))
		if far <= Scheme.CLOSE: together += 1
		assert_lt(int(S.since), b.turn)
	assert_gte(together, 4, "turns of 5 with nobody more than two hexes from the next")
	assert_lt(HexMap.dist(Scheme.middle(w, Scheme.with_role(w, "strike")), w.cell(to)), from - 6, "and they get on")

func test_he_leaves_men_at_his_seat_and_his_base() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _marched(b, "starve", "m"): return
	_let_go(b)
	var S: Dictionary = w.state.scheme
	for i: int in [int(S.base), int(w.state.capB)]:
		assert_true(S.posts.values().any(func(x: Variant) -> bool: return int(x) == i), "somebody is posted to %s" % _town(w, i).name)
	assert_gte(Scheme.with_role(w, "strike").size(), Scheme.LEAST)
	assert_lte(Scheme.with_role(w, "strike").size(), Scheme.MOST)

func test_too_few_men_and_he_puts_it_off_and_then_lets_it_go() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _settled(b, "starve", "m"): return
	var men := Scheme.with_role(w, "strike") + Scheme.with_role(w, "garrison") + Scheme.with_role(w, "screen")
	for u: Unit in men.slice(2): b.remove_unit(u)
	var gone := false
	for i in Scheme.PREPARE + Scheme.WAITS + 1:
		_let_go(b, 0)
		for u in b.side_units("B"): if u.boss == "" and not u in men.slice(0, 2): b.remove_unit(u)
		if _told(b, "dropped").size(): gone = true; break
	assert_true(gone)
	assert_eq(w.state.scheme.kind, "")
	assert_true(_told(b, "march").is_empty())

func test_after_a_ruin_he_stands_idle_a_turn_and_tries_something_else() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _marched(b, "starve", "m"): return
	var S: Dictionary = w.state.scheme
	var ids := {}
	for u in Scheme.with_role(w, "strike"): ids[u.id] = 1.0
	Scheme.broke(w, {"A": {"ids": {}}, "B": {"ids": ids}}, "B")
	assert_eq([S.stage, S.learn.screen], ["done", 1])
	# (men enough round our capital that his reserve can't end the war meanwhile)
	for u in _raise(b, "hoplite", "A", w.cap_cell("A"), 5): u.maxhp = 9000; u.hp = 9000; u.atk = 0
	# (and his men well away from them: whoever has one of ours in front of him is still in a fight, scheme or no scheme)
	var men := Scheme.with_role(w, "strike")
	for u in men: b.place_unit(u, T._free_cell_near(b, w.cap_cell("B")))
	var at := men.map(func(u: Unit) -> int: return b.hex_of(u).i)
	var turn := b.turn
	_let_go(b)
	assert_eq(men.map(func(u: Unit) -> int: return b.hex_of(u).i), at, "nobody in it moved")
	for i in 3:
		if S.stage == "prepare": break
		_let_go(b)
	if S.kind != "": assert_ne(S.kind, "starve", "he picks one he hasn't tried")
	assert_gt(int(S.since), turn)

func test_he_puts_right_whatever_went_wrong_last_time() -> void:
	# met: three ride ahead. Robbed: two stay behind. Held: he buys something for the wall
	for how: String in ["met", "robbed", "held"]:
		var b := _war("starve", "m")
		var w := b.scenario as War
		var S: Dictionary = w.state.scheme
		_raise(b, "punicCav", "B", w.cap_cell("B"), 3)
		# three quarters of them march, so it takes a good many before three can be spared to ride ahead
		_raise(b, "libyan", "B", w.cap_cell("B"), 4)
		S.learn = {"screen": int(how == "met"), "base": int(how == "robbed"), "engine": int(how == "held")}
		_let_go(b, 700)
		if S.stage != "prepare": fail_test("he has settled on nothing"); continue
		var home := Scheme._to_guard(w, int(S.base)).count(int(S.base))
		match how:
			"met": assert_eq(Scheme.with_role(w, "screen").size(), 3)
			"robbed": assert_eq(home, 2)
			"held": assert_true(b.side_units("B").any(func(u: Unit) -> bool: return u.cls == "siege"))
		if how != "robbed": assert_lte(home, 1)

func test_when_nothing_fits_he_takes_a_free_town_and_the_square_is_empty() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	# he has only his seat, and every town but one is ours and shut fast
	for t: Dictionary in w.state.towns:
		if t.cap: continue
		_give(w, t, "A")
		w.bld(t).walls = 3
	var last: Dictionary = w.towns_of("A").filter(func(t: Dictionary) -> bool: return not t.cap).reduce(func(x: Dictionary, y: Dictionary) -> Dictionary: return x if HexMap.dist(w.cell(x), w.cap_cell("B")) <= HexMap.dist(w.cell(y), w.cap_cell("B")) else y)
	_give(w, last, "N")
	w.bld(last).walls = 0
	for t: Dictionary in w.towns_of("A"): w.bld(t).walls = 9
	w.state.scheme.next = ""
	w.state["throw"].B.stage = "late"      # (nor has he a last throw to make)
	_let_go(b)
	var S: Dictionary = w.state.scheme
	assert_eq([S.kind, S.stage, S.targets], ["", "march", [int(last.i)]])
	assert_eq(Scheme.goods(w).kind, "")
	assert_true(_told(b, "prepare").is_empty())
	for i in 6: if last.side != "B": _let_go(b)
	assert_eq(last.side, "B")

func test_with_your_letters_in_his_hands_he_goes_for_the_weakest_town() -> void:
	var b := _war("coast", "m")
	var w := b.scenario as War
	var ports: Array = _near(w, "B").filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))
	for t: Dictionary in ports.slice(0, 3): _give(w, t, "A"); w.bld(t).walls = 1
	w.bld(ports[2]).walls = 0
	w.state.looted = b.turn
	_let_go(b)
	var S: Dictionary = w.state.scheme
	assert_eq(S.kind, "coast")
	assert_has(S.targets, int(ports[2].i))
	assert_false(w.state.has("looted"), "once")

func test_when_all_four_are_tried_he_goes_back_to_the_one_that_came_closest() -> void:
	var b := _war("cut", "m")
	var w := b.scenario as War
	w.state.scheme.tried = {"cut": 0.1, "starve": 0.55, "coast": 0.4, "bleed": 0.1}
	w.state.scheme.next = ""
	assert_eq(Scheme._order_of_choice(w), ["starve", "coast", "bleed", "cut"])

func test_no_scheme_goes_on_in_a_truce() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _settled(b, "starve", "m"): return
	Scheme.drop(w)
	assert_eq([w.state.scheme.kind, w.state.scheme.stage], ["", "rest"])
	assert_eq(Scheme.goods(w).kind, "")

## "goes at the pace of the slowest" used to mean waiting for the hindmost, and an army turned round whenever a company was
## raised behind it
func test_an_army_on_the_road_never_turns_back_for_the_men_behind_it() -> void:
	var b := _war("starve", "l")
	var w := b.scenario as War
	var seat := w.cap_cell("B")
	for u in b.side_units("B"): if u.boss == "": b.remove_unit(u)
	var to := w.cell(_near(w, "B")[-1])
	var men := _raise(b, "libyan", "B", b.map.hex_round((seat.q * 2 + to.q) / 3.0, (seat.r * 2 + to.r) / 3.0), 5)
	var walk := b.walk_field(men[0], to)
	var lead := Scheme.slowest(men, to)
	var before := HexMap.dist(Scheme.step(w, men, lead, walk), to)
	men.append_array(_raise(b, "libyan", "B", seat, 5))
	lead = Scheme.slowest(men, to)
	assert_lt(HexMap.dist(lead, to), HexMap.dist(seat, to) - 3, "none of the new ones leads")
	var at := Scheme.step(w, men, lead, walk)
	assert_lte(walk[at.i], walk[b.hex_of(lead).i], "he goes on or he waits")
	assert_lte(absi(HexMap.dist(at, to) - before), 3)

func test_he_goes_round_your_army_where_there_is_a_way_round() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	var u: Unit = Scheme._field(w)[0]
	var to := w.cap_cell("A")
	assert_eq(Scheme._walk(w, u, to, {}), b.walk_field(u, to), "with nobody about it's the ordinary way")
	var far := {"u": u, "from": {to.i: Scheme._walk(w, u, to, {})}, "force": 50.0}
	var road := Scheme._way(w, far, b.hex_of(u).i, to.i)
	assert_eq([(road[0] as Cell).i, (road[-1] as Cell).i], [b.hex_of(u).i, to.i])
	var half: Cell = road[road.size() / 2]
	_raise(b, "hoplite", "A", half, 5)
	assert_true(Scheme._barred(w, far, road), "five companies on the road are too many for him")
	var wary := Scheme._wary(w)
	assert_eq(int(wary[half.i]), Scheme.ROUND_MOST)
	assert_gt(float(Scheme._walk(w, u, to, wary)[b.hex_of(u).i]), float(far.from[to.i][b.hex_of(u).i]))

func test_a_harbour_nobody_would_miss_is_no_scheme() -> void:
	var b := _war("coast", "l")
	var w := b.scenario as War
	var ours := Scheme.packs(w, "A")
	_let_go(b)
	var S: Dictionary = w.state.scheme
	assert_eq(S.kind, "coast")
	assert_true(S.targets.any(func(i: int) -> bool:
		var c: Cell = b.map.cells[i]
		return _town(w, i).side == "A" or HexMap.dist(c, w.cap_cell("A")) <= Scheme.MISSED or HexMap.dist(c, Scheme.middle(w, ours[0])) <= Scheme.MISSED), str(S.targets.map(func(i: int) -> Array: return [_town(w, i).name, _town(w, i).side, HexMap.dist(b.map.cells[i], w.cap_cell("A")), HexMap.dist(b.map.cells[i], Scheme.middle(w, ours[0]))])))

func test_more_of_ours_than_his_beside_the_town_he_left_carry_off_the_stores() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _marched(b, "starve", "m"): return
	var S: Dictionary = w.state.scheme
	var base: Cell = b.map.cells[int(S.base)]
	for u in b.side_units("B"): if HexMap.dist(u, base) <= 1: b.place_unit(u, T._free_cell_near(b, w.cap_cell("B")))
	b.place_unit(_raise(b, "libyan", "B", base, 1)[0], base)
	assert_eq(Scheme.robbers(w), 2)
	var men := _raise(b, "prodromoi", "A", w.cap_cell("A"), 2)
	var gold := w.gold("A")
	for k in 2:
		for u: Unit in men.slice(0, k + 1): if HexMap.dist(u, base) > 1:
			b.place_unit(u, b.map.neighbors(base).filter(func(h: Cell) -> bool: return h.cost() < 99 and b.unit_at(h) == null)[0])
		b.events.clear()
		Scheme.scout(w)
		assert_eq(_told(b, "ruined").size(), k, "%d of ours beside it" % (k + 1))
	assert_eq([S.stage, int(S.learn.base)], ["done", 1])
	assert_eq(w.gold("A"), gold + Scheme.ROB_GOLD)
	assert_eq(_town(w, base.i).side, "B", "the town is still his")

func test_a_trap_nobody_walks_into_costs_him_no_more_for_being_guessed() -> void:
	var b := _war("bleed", "m")
	var w := b.scenario as War
	if not _settled(b, "bleed", "m"): return
	assert_true(Scheme.name_it(w, "bleed"))
	w.state.scheme.stage = "march"
	Scheme._ruin(w, "held")
	assert_eq(int(w.state.will.B), Will.START + Will.LATE)

func test_running_out_of_days_costs_him_little_unless_you_kept_him_out() -> void:
	for kept in [false, true]:
		var b := _war("starve", "m")
		var w := b.scenario as War
		if not _settled(b, "starve", "m"): return
		w.state.scheme.stage = "march"
		w.state.scheme.march = b.turn
		var t := _town(w, w.state.scheme.targets[0])
		for u in b.side_units("A"): if HexMap.dist(u, w.cell(t)) <= 1: b.place_unit(u, T._free_cell_near(b, w.cap_cell("A")))
		for i: int in w.state.scheme.targets: if _town(w, i).side == "N": _town(w, i).capT = -9
		if kept:
			_give(w, t, "A")
			t.capT = b.turn
		else:
			for i: int in w.state.scheme.targets: _town(w, i).capT = -9; for u in b.side_units("A"): if HexMap.dist(u, b.map.cells[i]) <= 1: b.remove_unit(u)
		var his: int = w.state.will.B
		Scheme._ruin(w, "held")
		assert_eq(int(w.state.will.B), his + (Scheme.RUINED if kept else Will.LATE))

func test_his_field_army_has_a_limit_and_is_not_all_slingers() -> void:
	var b := War.create("mac", "car", "m", 1.0, 8)
	var w := b.scenario as War
	b.auto = true
	b.start()
	for i in 10:
		w.state.gold.B = 900
		w.state.will = Will.fresh()
		for u in b.side_units("A"): u.order = "hold"
		b.end_player_turn()
		var men := b.side_units("B").filter(func(u: Unit) -> bool: return u.guard == 0)
		assert_lte(b.side_units("B").size(), int(War.HIS_MOST.m) + 6, "turn %d" % b.turn)
		assert_lte(men.filter(func(u: Unit) -> bool: return u.cls in ["missile", "skirm"]).size(), ceili((men.size() + 1) * War.HIS_LIGHT) + 1)

# ------------------------------------------------------------------ finding out

func test_the_canvas_comes_off_when_somebody_ends_a_turn_near_enough() -> void:
	for far: int in [Scheme.SCOUT + 1, Scheme.SCOUT]:
		var b := _war("starve", "m")
		var w := b.scenario as War
		if not _settled(b, "starve", "m"): return
		var base := b.map.cells[int(w.state.scheme.base)] as Cell
		assert_eq(Scheme.goods(w), {"i": base.i, "kind": "canvas"})
		for u in b.side_units("A"): if HexMap.dist(u, base) <= far + 1: b.place_unit(u, T._free_cell_near(b, w.cap_cell("A")))
		var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
		var spots := b.map.within(base, far).filter(func(h: Cell) -> bool: return HexMap.dist(h, base) == far and h.cost() < 99 and b.unit_at(h) == null)
		b.place_unit(u, spots[0])
		_let_go(b)
		assert_eq(Scheme.goods(w).kind, "starve" if far == Scheme.SCOUT else "canvas", "%d hexes off" % far)

func test_what_stands_in_the_square_is_always_the_truth() -> void:
	for kind: String in Scheme.KINDS:
		var b := _war(kind, "m")
		if not _settled(b, kind, "m"): continue
		b.scenario.state.scheme.seen = true
		assert_eq(Scheme.goods(b.scenario).kind, kind)
		assert_true(Scheme.TELLS.has(kind) and Scheme.NAMES.has(kind))

func test_naming_it_right_rings_the_towns_and_makes_it_cost_him_more() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _settled(b, "starve", "m"): return
	assert_eq([Scheme.rings(w), Scheme.road(w)], [[], []])
	assert_true(Scheme.can_name(w))
	assert_true(Scheme.name_it(w, "starve"))
	assert_false(Scheme.can_name(w), "once a scheme")
	assert_eq(Scheme.rings(w), w.state.scheme.targets)
	var way := Scheme.road(w)
	assert_gt(way.size(), 2)
	for i in range(1, way.size()): assert_eq(HexMap.dist(b.map.cells[way[i - 1]], b.map.cells[way[i]]), 1, "the road has no gaps")
	var his: int = w.state.will.B
	Will.add(w, "B", -1, "ruined")
	if int(w.state.will.B) == his: return      # there is no will to lose yet
	his -= 1
	_give(w, _town(w, w.state.scheme.targets[0]), "A")
	_town(w, w.state.scheme.targets[0]).capT = int(w.state.scheme.march)
	Scheme._ruin(w, "held")
	assert_eq(int(w.state.will.B), his + Scheme.RUINED_NAMED)

func test_naming_it_wrong_gives_him_a_turn() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _settled(b, "starve", "m"): return
	var S: Dictionary = w.state.scheme
	var on := int(S.march)
	assert_false(Scheme.name_it(w, "cut"))
	assert_eq(int(S.march), on - 1, "a turn sooner")
	assert_eq(Scheme.rings(w), [])
	S.called = ""; S.stage = "march"; S.due = b.turn + 4
	assert_false(Scheme.name_it(w, "bleed"))
	assert_eq(int(S.due), b.turn + 5, "or a turn longer")

func test_a_spy_says_when_he_marches_and_how_many_go() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	assert_ne(Scheme.why_no_spy(w), "", "there's nothing to find out yet")
	if not _settled(b, "starve", "m"): return
	w.state.gold.A = Scheme.SPY - 1
	assert_ne(Scheme.why_no_spy(w), "")
	assert_eq(Scheme.spy(w), {})
	w.state.gold.A = Scheme.SPY + 5
	var told := Scheme.spy(w)
	assert_eq(told, {"turn": int(w.state.scheme.march), "n": Scheme.strength(w)})
	assert_eq(w.gold("A"), 5)
	assert_eq(Scheme.spy(w), told, "asked again he says the same for nothing")
	assert_eq(w.gold("A"), 5)

func test_a_captured_officer_answers_one_question() -> void:
	var b := _war("starve", "m")
	var w := b.scenario as War
	if not _settled(b, "starve", "m"): return
	assert_eq(Scheme.ask(w, "where"), {}, "nobody has been captured")
	w.state.officer = "Bomilcar"
	var a := Scheme.ask(w, "where")
	assert_eq(a.targets, w.state.scheme.targets)
	assert_eq(a.names.size(), a.targets.size())
	assert_eq([w.state.officer, Scheme.rings(w)], ["", w.state.scheme.targets])
	w.state.officer = "Hanno"
	var z := Scheme.ask(w, "next")
	assert_true(z.kind in Scheme.KINDS and z.kind != "starve")
	assert_eq(Scheme._order_of_choice(w)[0], z.kind, "and he told the truth")

func test_hostages_from_the_last_war_talk() -> void:
	# ours: we know his first scheme from the start. His: he's a turn quicker with it
	for mine: bool in [true, false]:
		var b := _war("starve", "m")
		var w := b.scenario as War
		w.state.treaty = {"by": "mac" if mine else "rom", "of": "rom" if mine else "mac", "hostages": true}
		if not _settled(b, "starve", "m"): continue
		var S: Dictionary = w.state.scheme
		assert_eq(Scheme.goods(w).kind, "starve" if mine else "canvas")
		assert_eq(int(S.march) - int(S.since), Scheme.prepares(S.kind) - (0 if mine else 1))
		assert_eq(S.called, "right" if mine else "")

# ------------------------------------------------------------------ what it does to you

func test_what_each_of_them_does_lasts_until_you_take_a_town_back() -> void:
	var b := _war("cut", "m")
	var w := b.scenario as War
	var S: Dictionary = w.state.scheme
	var two: Array = w.towns_of("B").filter(func(t: Dictionary) -> bool: return not t.cap).slice(0, 2)
	S.targets = two.map(func(t: Dictionary) -> int: return int(t.i))
	var cap := w.cap_town("A")
	var pays := w.town_income(cap)
	assert_gt(pays, 0)
	S.prize = {"kind": "starve", "targets": S.targets.duplicate()}
	assert_eq(w.town_income(cap), 0)
	var u: Unit = b.side_units("A")[0]
	b.place_unit(u, T._free_cell_near(b, w.cap_cell("A")))
	# (whoever holds Henna goes hungry nowhere, whatever he has done)
	for t: Dictionary in w.state.towns: if t.name == "Henna" and t.side == "A": _give(w, t, "N")
	assert_false(w.supplied(u))
	var port: Dictionary = w.towns_of("B").filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))[0]
	port.unrest = 0
	S.prize = {}
	var was := w.town_income(port)
	S.prize = {"kind": "coast", "targets": S.targets.duplicate()}
	assert_eq(w.town_income(port), was + Scheme.COAST_PAY)
	assert_true(Scheme.shut_in(w, "A"))
	assert_false(Scheme.shut_in(w, "B"))
	w.join_town(two[0], "A")
	assert_eq([S.prize, w.town_income(cap)], [{}, pays])
	assert_false(Scheme.shut_in(w, "A"))

func test_a_town_beyond_the_cut_pays_half_and_raises_nobody() -> void:
	var b := _war("cut", "m")
	var w := b.scenario as War
	# he takes the first two towns that leave somebody of ours on the far side
	var L: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return not t.cap)
	for i in L.size():
		for j in range(i + 1, L.size()):
			if Scheme.prize_on(w): break
			var was := [L[i].side, L[j].side]
			_give(w, L[i], "B"); _give(w, L[j], "B")
			if w.towns_of("A").any(w.cut_off): w.state.scheme.prize = {"kind": "cut", "targets": [int(L[i].i), int(L[j].i)]}
			else: _give(w, L[i], was[0]); _give(w, L[j], was[1])
	assert_true(Scheme.prize_on(w, "cut"))
	var far: Array = w.towns_of("A").filter(func(t: Dictionary) -> bool: return Scheme.beyond(w, t))
	assert_gt(far.size(), 0, "somebody is cut off")
	for t: Dictionary in far:
		assert_false(t.cap)
		assert_eq(Scheme.income_k(w, t), Scheme.CUT_PAY)
		assert_eq(w.recruitable("mac", w.bld(t), t, "A"), [])

func test_the_trap_springs_and_his_men_hit_harder_for_a_turn() -> void:
	var b := _war("bleed", "m")
	var w := b.scenario as War
	if not _settled(b, "bleed", "m"): return
	var S: Dictionary = w.state.scheme
	var base: Cell = b.map.cells[int(S.base)]
	assert_eq(S.targets, [base.i])
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero)[0]
	_beside(b, u, base)
	Scheme.scout(w)
	assert_eq([int(S.sprung), S.stage], [b.turn, "march"])
	assert_eq(_told(b, "sprung").size(), 1)
	var a := Scheme.with_role(w, "strike")[0]
	b.turn_side = "B"
	var mods := []
	assert_eq(Scheme.hit(w, a, mods), Scheme.TRAP_HIT)
	assert_eq(mods.size(), 1)
	b.turn += 1
	assert_eq(Scheme.hit(w, a, []), 1.0, "one turn and no more")

# ------------------------------------------------------------------ saves and time

func test_a_war_saved_in_any_stage_goes_on_the_same() -> void:
	for kind: String in Scheme.KINDS:
		var b := _war(kind, "m")
		if not _settled(b, kind, "m"): continue
		for i in 7:
			if b.over: break
			var z := _again(b)
			_let_go(b); _let_go(z)
			var one := JSON.stringify(JSON.parse_string(JSON.stringify(b.scenario.state)), "", true)
			var two := JSON.stringify(JSON.parse_string(JSON.stringify(z.scenario.state)), "", true)
			assert_eq(two, one, "%s, turn %d, stage %s" % [kind, b.turn, b.scenario.state.scheme.stage])
			assert_eq(_living(z), _living(b))
			if one != two: break

## nothing his council does may hold the picture up. The piece is timed on this machine, so the limit here is loose: what is
## held to is that every long search is cut up, and that cutting it up changes nothing
func test_his_council_breathes_and_decides_the_same() -> void:
	var a := _war("coast", "m", 6)
	var z := _war("coast", "m", 6)
	var tree := get_tree()
	var worst := [0, Time.get_ticks_usec(), 0]
	z.breathe = func() -> void:
		worst[0] = maxi(worst[0], Time.get_ticks_usec() - worst[1])
		worst[2] += 1
		await tree.process_frame
		worst[1] = Time.get_ticks_usec()
	for i in 6:
		for b: Battle in [a, z]:
			for u in b.side_units("A"): u.order = "hold"
			b.events.clear()
		a.end_player_turn()
		worst[1] = Time.get_ticks_usec()
		await z.end_player_turn()
	gut.p("%d breaths, the longest piece %.1f ms" % [worst[2], worst[0] / 1000.0])
	assert_eq(JSON.stringify(z.scenario.state), JSON.stringify(a.scenario.state))
	assert_eq(z.to_dict().units, a.to_dict().units)
	z.breathe = Callable()
