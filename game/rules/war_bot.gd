class_name WarBot
extends RefCounted
## A player for War mode, for tests and balance runs. It plays by what a player can see. It lands where the towns are good
## and the enemy isn't near, moves its army as one body to the town that is worth most for the distance, sends a rider to
## look at what he is preparing and answers it: meet him, send two or three companies round to rob the town he left, or put
## men in the town he wants. Its men have the three orders anybody's have (Standing): the army stays with the general and he
## goes where it is wanted, whoever is sent anywhere else is marched there by hand and paid for in command, and garrisons
## hold. It stays away from a square nobody has looked at, and from an open gate. It spends
## the chest, courts free towns, founds a city now and then, and signs a peace that is worth signing. The general's own
## fighting is the battle bot's (Bot). It keeps nothing in its head from one turn to the next, so a war goes on the same after loading.

const BESIDE := 2               ## the body keeps this near its leader
const NEAR_HOME := 5            ## he is this near the capital, so somebody stays in it
const GUARDS := 2               ## the best towns he could be at in two turns get a company each
const BODY := 4                 ## but not if that leaves fewer than this to march
const SCOUTS := 5               ## with fewer companies than this nobody can be spared to look
const MEET := 1.2               ## times his strength before the body goes for his
const EVEN := 0.9               ## and before it stands its ground against him
const CLOSE := 5                ## an army of his this near is dealt with first
const HURT := 0.4               ## companies with less of their men than this go home to heal
const SIGN_UNDER := 60          ## its own will, for signing whatever is offered
const ASK_UNDER := 25
const ASK_BEHIND := 20
const GIVE_UNDER := 45
const STRIKE := 6               ## his seat this near, and his army just broken: no peace yet

var b: Battle
var w: War
var tactics: Bot
var built := 0
var raised := 0
var envoys := 0
## look at his schemes and answer them. Off, it plays as if he had none, to measure what they are worth
var reads := true
## for the probe: the town it goes for before any other, and what it raises: "" what is worth most, "riders" or "foot"
var first := ""
var taste := ""
## for the probe: play as two outsiders did. Most of the army shuts the way out of his seat and sits there, and the rest
## walks round the free towns
var blocks := false
var wall: Array[Cell] = []      # where it's shut, worked out once
var off := {}                   # places nobody stops at this turn: beside a town he may be waiting behind
var leans := {}                 # town -> how much more it's worth to us than usual, with his scheme as it stands
## which answers it gave, for the probe: {answer: turns}
var answers := {}

func _init(battle: Battle) -> void:
	b = battle
	w = battle.scenario
	tactics = Bot.new(battle)

func turn() -> void:
	if str(w.state.get("pending", "")) != "": w.resolve_event(w.bot_event_pick())
	_answer()
	if b.over: return
	_skills()
	_spend()
	if blocks: _shut_him_in()
	else: _campaign()
	_statecraft()
	if b.over: return
	_stake()
	_falls()
	_enter()
	if not b.over: _buy()
	if reads and not blocks and not b.over: _grab()
	if not b.over: _fight()

# ------------------------------------------------------------------ talking

## whatever is waiting for a word from the player before anybody can march
func _answer() -> void:
	if WarPursuit.asking(b): WarPursuit.play(b)
	if b.over: return
	if Peace.offers(w):
		if _finish_him(): Peace.refuse(w)
		else: Peace.sign(w, "A", _terms())
	if b.over: return
	# there is an officer of his at supper, and one thing to ask him
	if str(w.state.officer) != "" and Scheme.live(w) and Scheme.rings(w).is_empty(): Scheme.ask(w, "where")
	var mine := War._i(w.state.will.A)
	if mine < ASK_UNDER and mine + ASK_BEHIND <= War._i(w.state.will.B) and Peace.can_ask(w) == "": Peace.ask(w)

## his army has just been broken and his seat is a march away. There's more to be had than he is offering
func _finish_him() -> bool:
	var S: Dictionary = w.state.scheme
	var cap := w.cap_cell("B")
	if cap == null or War._i(w.state.will.A) < SIGN_UNDER or S.stage != "done" or War._i(S.learn.screen) == 0: return false
	var L := Scheme.packs(w, "A")
	return L.size() > 0 and L[0].size() >= BODY and HexMap.dist(Scheme.middle(w, L[0]), cap) <= STRIKE

## the towns worth most, for as long as the money lasts, then tribute
func _terms() -> Dictionary:
	var left := Peace.budget(w, "A")
	var out := {"towns": [], "tribute": false, "hostages": false, "oath": false}
	for t: Dictionary in Peace.towns(w, "A"):
		var p := Peace.price(w, "A", "town", t)
		if p <= left: out.towns.append(War._i(t.i)); left -= p
	if Peace.price(w, "A", "tribute") <= left: out.tribute = true
	return out

# ------------------------------------------------------------------ the chest

## the general's skills: money first, then the command circle
func _skills() -> void:
	for k in ["t1", "v1", "t3", "c1", "t2", "t4", "v2", "c2", "t5"]:
		if b.sp <= 0: return
		if w.can_learn(k): w.learn(k)

## build and recruit as the web build's war bot did (test/bot.js botWarEconomy): a fixed building plan,
## then the best company it can afford, keeping the army mixed and no more than a third light troops
const PLAN := [["market", 1], ["barracks", 2], ["hall", 2], ["stables", 1], ["market", 2], ["hall", 3], ["barracks", 3], ["stables", 2], ["gymnasion", 1], ["walls", 1]]

func _spend() -> void:
	var fac: String = w.state.pfac
	var gates := Gifts.gates(w, "A")
	if gates.size() and w.gold("A") >= Gifts.GATE_COST + 60: Gifts.buy_gate(w, "A", gates[0])
	for t in w.towns_of("A"):
		var bb := w.bld(t)
		for row in PLAN:
			var k: String = row[0]
			if not w.bld_allowed(k, fac, w.cell(t)): continue
			var lv := War._i(bb.get(k, 0))
			if lv >= int(row[1]): continue
			if lv >= w.bld_max(k, bb): continue
			if w.gold("A") >= w.bld_cost(k, lv + 1, fac, "A", t) + 120 and w.build_town("A", t, k): built += 1
			break
		var opts := w.recruitable(fac, bb, t, "A").filter(func(k): return DB.unit(k).cls != "siege")
		for made in 2:
			if b.side_units("A").size() >= 16 or w.net_income("A") < -10: break
			var army := b.side_units("A").filter(func(u): return not u.hero and not u.king)
			var nl := army.filter(func(u): return u.cls in ["skirm", "missile"]).size()
			var best := ""
			var bv := -1e9
			for k in opts:
				var c := w.unit_cost(k, fac, bb, "A", t)
				if w.gold("A") < c + 60: continue
				if DB.unit(k).cls in ["skirm", "missile"] and nl >= (army.size() + 1) / 3.0: continue
				var same := army.filter(func(u): return u.t == k).size()
				# what it's worth, not what it costs here: a bargain is a bargain, and a dear one isn't
				var worth := float(DB.unit(k).cost) * (1.0 + 0.1 * Gifts.hire_lvl(w, "A", t, k))
				var v := worth * maxf(0.3, 1.0 - 0.12 * same) * clampf(worth / maxf(1.0, c), 0.5, 1.4)
				if taste != "" and (DB.unit(k).cls in Gifts.RIDERS) != (taste == "riders"): v -= 1000.0
				if v > bv: bv = v; best = k
			if best == "" or not w.recruit("A", t, best): break
			raised += 1

# ------------------------------------------------------------------ the campaign

## a list in the order of what each is worth, the most first, and among equals in the order of the map
func _sort(L: Array, worth: Callable) -> void:
	var v := {}
	for x: Variant in L: v[War._i(x.i)] = worth.call(x)
	L.sort_custom(func(x: Variant, y: Variant) -> bool: return v[War._i(x.i)] > v[War._i(y.i)] or (v[War._i(x.i)] == v[War._i(y.i)] and War._i(x.i) < War._i(y.i)))

static func power(men: Array) -> float:
	var s := 0.0
	for u: Unit in men: s += u.hp * (u.atk + u.def) * 0.01
	return s

func _send(u: Unit, c: Cell) -> void: u.goal_q = c.q; u.goal_r = c.r

func _nearest(men: Array, c: Cell) -> Unit:
	var best: Unit = null
	for u: Unit in men: if best == null or HexMap.dist(u, c) < HexMap.dist(best, c): best = u
	return best

## who does what this turn: somebody in the towns that want it, a rider to look at his base, the hurt going home, and
## everybody else as one body
func _campaign() -> void:
	b.shun = {}
	leans = {}
	off = {}
	tactics.with = [] as Array[Unit]
	lead = null
	towns = {}
	var free: Array[Unit] = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and not u.routed and not w.state.broken.has(u.id))
	var stay: Array[Unit] = []
	for u in free: u.order = "with"
	for u in b.side_units("A"): u.goal_q = -9999; u.goal_r = -9999
	# whoever is besieging a town sits on it
	for u in free.duplicate():
		var t := w.town_at(b.hex_of(u))
		if not t.is_empty() and not t.siege.is_empty() and t.siege.side == "A": stay.append(u); free.erase(u)
	var his := b.side_units("B").filter(func(e: Unit) -> bool: return not e.routed and e.guard == 0)
	# the hurt go home while somebody else does the marching
	for u in free.duplicate():
		if u.hp >= u.maxhp * HURT or free.size() <= BODY: continue
		var home := _home_for(u)
		if home == null: continue
		free.erase(u)
		_post(u, home, stay)
	for t: Dictionary in _worth_guarding(his):
		if free.size() <= BODY and not t.cap or free.is_empty(): break
		var u := _nearest(free, w.cell(t))
		free.erase(u)
		_post(u, w.cell(t), stay)
	var plan := _answer_scheme(free, his, stay) if reads else {}
	if reads: _look(free)
	for u in stay: _sit(u)
	# the army is whoever is with the general. The rest are on their way to him by themselves, but for those who mind a
	# town nobody needs to mind, and those he fetches out. Engines are nobody's idea of a leader
	var h := b.hero_of("A")
	var body: Array = free.filter(func(u: Unit) -> bool: return u.cls != "siege" and (h == null or HexMap.dist(u, h) <= WITH_HIM))
	if body.size() < PARTY and h: body = free.filter(func(u: Unit) -> bool: return u.cls != "siege")
	if body.is_empty(): return
	tactics.with.assign(body)
	var goal: Cell = plan.get("goal")
	# everything it has goes for the one thing, or stands where he has said he's coming
	var all_out: bool = LastThrow.of(w, "A").stage == "out" and LastThrow.at(w, "A") != null
	if all_out: goal = LastThrow.at(w, "A")
	elif goal == null and LastThrow.live(w, "B"): goal = _meet_his(body)
	if goal == null: goal = _danger(body, his)
	if goal == null: goal = _landing_to_meet(body)
	var never: Array = plan.get("not", [])
	if goal == null: goal = _best_town(body, never)
	if goal == null: goal = w.cap_cell("A")
	if goal == null: return
	# more men than the work needs: some of them go for another town
	var party: Array = []
	var other: Cell = _raid(body, party, plan.raid, his) if plan.has("raid") and plan.raid != goal else null
	var raiding := other != null
	var foes := power(his.filter(func(e: Unit) -> bool: return e.cls != "siege"))
	while not all_out and body.size() - party.size() > BODY + (0 if party.size() else PARTY - 1) and party.size() < PARTY and not raiding:
		if other == null: other = _best_town(body, never + [goal.i], true)
		if other == null: break
		var u := _farthest(body.filter(func(x: Unit) -> bool: return not x in party), goal, other)
		if power(body) - power(party) - power([u]) < foes * MEET and party.is_empty(): break
		party.append(u)
	for u: Unit in party: body.erase(u); free.erase(u)
	tactics.with.assign(body)
	lead = _halt(body, goal)
	towns[goal.i] = true
	var at := [lead, goal]
	for u: Unit in free: if Standing.keeps_town(b, u): _send(u, lead)
	if party.size():
		var stop := _halt(party, other)
		towns[other.i] = true
		at += [stop, other]
		# close to it they are told to go at them, and until then somebody has to march them
		for u: Unit in party:
			if HexMap.dist(u, other) <= SET_LOOSE and w.town_at(other).get("side", "") == "N": u.order = "advance"
			else: u.order = "hold"; _send(u, stop)
	# nobody runs off after somebody else's quarrel
	for c in b.map.cells: if not at.any(func(x: Cell) -> bool: return HexMap.dist(c, x) <= LEASH): b.shun[c.i] = true

## with a quarter of the island left it makes its last throw
func _stake() -> void: if LastThrow.can_call(w) == "" and not blocks: LastThrow.stake(w)

# -- the player who sits in the pass

const WALL := [5, 9]            ## how far from his seat the way out is looked for
const WALL_LEAST := 4           ## companies in the pass before anybody goes for a town
const WALL_SHARE := 0.6
const PAIR := 2

## the hexes that shut his seat in: the shortest ring of open ground round it, counted by the way on foot
func _pass() -> Array[Cell]:
	var seat := w.cap_cell("B")
	var far := {seat.i: 0}
	var rings: Array = [[seat]]
	while rings.size() <= WALL[1]:
		var next: Array[Cell] = []
		for c: Cell in rings.back():
			for n in b.map.neighbors(c): if not far.has(n.i) and n.cost() < 99 and not n.edge: far[n.i] = rings.size(); next.append(n)
		if next.is_empty(): break
		rings.append(next)
	var best: Array[Cell] = []
	for d in range(WALL[0], rings.size()): if best.is_empty() or rings[d].size() < best.size(): best.assign(rings[d])
	return best

func _shut_him_in() -> void:
	b.shun = {}; leans = {}; off = {}; towns = {}; lead = null
	tactics.with = [] as Array[Unit]
	if w.cap_cell("B") == null: _campaign(); return
	if wall.is_empty(): wall = _pass()
	var h := b.hero_of("A")
	var stay: Array[Unit] = []
	var free: Array[Unit] = b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and not u.routed and not w.state.broken.has(u.id) and u.cls != "siege")
	for u in b.side_units("A"): u.goal_q = -9999; u.goal_r = -9999
	for u in free.duplicate():
		var t := w.town_at(b.hex_of(u))
		if not t.is_empty() and not t.siege.is_empty() and t.siege.side == "A": _sit(u); free.erase(u)
	var middle := wall[0]
	for c in wall:
		var far := func(x: Cell) -> int: return wall.reduce(func(n: int, y: Cell) -> int: return n + HexMap.dist(x, y), 0)
		if far.call(c) < far.call(middle): middle = c
	# the heavy foot shuts the pass, the nearest first
	var men := free.duplicate()
	_sort_men(men, func(u: Unit) -> int: return HexMap.dist(u, middle) + (0 if u.cls in Battle.INF else 6))
	var n := clampi(roundi(free.size() * WALL_SHARE), mini(WALL_LEAST, free.size()), wall.size() + 3)
	var line: Array = men.slice(0, n)
	var spots := b.map.within(middle, 5).filter(func(c: Cell) -> bool: return c.cost() < 99 and not c.edge and (c.t != "town" or w.town_at(c).side == "A"))
	var gate := wall.map(func(c: Cell) -> int: return c.i)
	spots.sort_custom(func(x: Cell, y: Cell) -> bool:
		var p := HexMap.dist(x, middle) + (0 if x.i in gate else 20)
		var q := HexMap.dist(y, middle) + (0 if y.i in gate else 20)
		return p < q or (p == q and x.i < y.i))
	for c: Cell in spots:
		if line.is_empty(): break
		var u := _nearest(line, c)
		line.erase(u); free.erase(u)
		_post(u, c, stay)
	for u in stay: _sit(u)
	lead = middle
	# and the rest take a town at a time, two by two
	var never := []
	while free.size():
		var one: Unit = free[0]
		var to := _best_town([one], never, true)
		if to == null: break
		never.append(to.i)
		towns[to.i] = true
		for k in PAIR:
			if free.is_empty(): break
			var u := _nearest(free, to)
			free.erase(u)
			if HexMap.dist(u, to) <= SET_LOOSE: u.order = "advance"
			else: u.order = "hold"; _send(u, to)
	for u in free: _post(u, middle, stay)
	var at: Array = [middle] + never.map(func(i: int) -> Cell: return b.map.cells[i])
	for c in b.map.cells: if not at.any(func(x: Cell) -> bool: return HexMap.dist(c, x) <= LEASH + 1): b.shun[c.i] = true
	if h == null: lead = null

func _sort_men(L: Array, by: Callable) -> void: L.sort_custom(func(x: Unit, y: Unit) -> bool: return by.call(x) < by.call(y) or (by.call(x) == by.call(y) and x.id < y.id))

## he has named the thing he wants. If the army can be there and is anything like a match for him, that's where it goes
func _meet_his(body: Array) -> Cell:
	var c := LastThrow.at(w, "B")
	if c == null or LastThrow.of(w, "B").k == "general" or HexMap.dist(Scheme.middle(w, body), c) > REACH: return null
	return c if power(body) >= power(Scheme._field(w)) * 0.7 else null

## a town of ours to get well in, with nobody in it
func _home_for(u: Unit) -> Cell:
	var best: Cell = null
	for t: Dictionary in w.towns_of("A"):
		var c := w.cell(t)
		var o := b.unit_at(c)
		if (o and o != u) or not t.siege.is_empty(): continue
		if best == null or HexMap.dist(u, c) < HexMap.dist(u, best): best = c
	return best

## the capital when he is near it, and the best towns he could be at in two turns
func _worth_guarding(his: Array) -> Array:
	var out := []
	var cap := w.cap_town("A")
	if cap.size() and his.any(func(e: Unit) -> bool: return HexMap.dist(e, w.cell(cap)) <= NEAR_HOME): out.append(cap)
	var L: Array = w.towns_of("A").filter(func(t: Dictionary) -> bool: return t != cap and his.any(func(e: Unit) -> bool: return e.cls != "siege" and HexMap.dist(e, w.cell(t)) <= e.mv))
	_sort(L, func(t: Dictionary) -> float: return w.town_worth("A", t))
	return out + L.slice(0, GUARDS)

func _post(u: Unit, c: Cell, stay: Array[Unit]) -> void:
	u.order = "hold"
	if b.hex_of(u) == c: stay.append(u)
	else: _send(u, c)

## somebody who stays where he is, and strikes from there by himself if there's anyone worth striking
func _sit(u: Unit) -> void: u.order = "hold"

## the town worth most for the way there
func _best_town(body: Array, never: Array, free_only := false) -> Cell:
	var at := Scheme.middle(w, body)
	var few := free_only or body.size() < BODY
	var L: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return t.side != "A" and not (t.side == "B" and Peace.truce(w)) and not War._i(t.i) in never and (t.siege.is_empty() or t.siege.side != "A") and (not few or t.side == "N"))
	if L.is_empty() or at == null: return null
	if first != "" and not free_only:
		for t: Dictionary in w.state.towns:
			if t.name == first and t.side == "A": first = ""
			elif t.name == first and t in L: return w.cell(t)
	_sort(L, func(t: Dictionary) -> float:
		var c := w.cell(t)
		var guards := b.side_units("B").filter(func(e: Unit) -> bool: return not e.routed and HexMap.dist(e, c) <= 2)
		return w.town_worth("A", t) * float(leans.get(War._i(t.i), 1.0)) * (1.4 if t.side == "B" else 1.0) / (HexMap.dist(c, at) + WAY + SIEGE * War._i(w.bld(t).get("walls", 0)) + maxf(0.0, power(guards) - power(body) * 0.5) * 0.4))
	return w.cell(L[0])

const WAY := 3.0                ## hexes added to every way, so that a poor town next door doesn't beat a rich one behind it
const SIEGE := 2.0              ## and for every level of wall

## whoever is worth least to the main body's march and most to the other
func _farthest(men: Array, goal: Cell, other: Cell) -> Unit:
	var best: Unit = null
	var far := func(u: Unit) -> int: return HexMap.dist(u, goal) - HexMap.dist(u, other)
	for u: Unit in men: if best == null or far.call(u) > far.call(best): best = u
	return best

const PARTY := 3                ## companies in the second body

## an army of his close by: go for it if we're the better army, and home if he is
func _danger(body: Array, his: Array) -> Cell:
	var at := Scheme.middle(w, body)
	if at == null: return null
	var near: Array = his.filter(func(e: Unit) -> bool: return e.boss == "" and HexMap.dist(e, at) <= CLOSE)
	if near.size() < ARMY: return null
	if power(body) >= power(near) * EVEN: return b.hex_of(_nearest(near, at))
	return _refuge(at)

func _refuge(at: Cell) -> Cell:
	var home := {}
	for t: Dictionary in w.towns_of("A"): if home.is_empty() or HexMap.dist(w.cell(t), at) < HexMap.dist(w.cell(home), at): home = t
	return w.cell(home) if home.size() else null

const ARMY := 3                 ## companies that make one

## his second wind: a company beside the port he is making for turns the ships away
func _landing_to_meet(body: Array) -> Cell:
	var x: Dictionary = w.state.wind.B
	if War._i(x.port) < 0 or War._i(x.turn) < b.turn: return null
	var port: Cell = b.map.cells[War._i(x.port)]
	var u := _nearest(body, port)
	return port if HexMap.dist(u, port) - 1 <= u.mv / 2 else null

## where a body of men making for this place should be by the end of the turn: as far on as most of them can keep up
func _halt(body: Array, goal: Cell) -> Cell:
	var u := Scheme.slowest(body, goal)
	var at := Scheme.step(w, body, u, b.walk_field(u, goal))
	return _off_it(at, u) if off.has(at.i) else at

## the nearest place to this one that isn't beside a town we're keeping away from
func _off_it(c: Cell, u: Unit) -> Cell:
	var best := b.hex_of(u)
	for h in b.map.within(c, LEASH):
		if off.has(h.i) or h.edge or h.cost() >= 99 or h.t == "town" or (b.unit_at(h) and b.unit_at(h) != u): continue
		if off.has(best.i) or HexMap.dist(h, c) * 10 + HexMap.dist(h, u) < HexMap.dist(best, c) * 10 + HexMap.dist(best, u): best = h
	return best

const WITH_HIM := 6             ## companies this near the general are his army
const SET_LOOSE := 4            ## a party this near its town goes at the militia by itself
var lead: Cell = null           ## where the general wants to be when the turn ends
var towns := {}                 ## the towns somebody is out to take: {cell index: true}

const LEASH := 3                ## nobody strikes farther than this from where the body is going

# ------------------------------------------------------------------ his scheme

## the fastest rider goes and looks at what is under the canvas
func _look(free: Array[Unit]) -> void:
	var g := Scheme.goods(w)
	if g.kind != "canvas" or free.size() < SCOUTS: return
	var base: Cell = b.map.cells[War._i(g.i)]
	var far := Scheme.sight(w)
	if free.any(func(u: Unit) -> bool: return HexMap.dist(u, base) <= far): return
	var men := free.filter(func(u: Unit) -> bool: return u.cls != "siege")
	men.sort_custom(func(x: Unit, y: Unit) -> bool:
		var a := (HexMap.dist(x, base) - far) * 2.0 / x.mv
		var z := (HexMap.dist(y, base) - far) * 2.0 / y.mv
		return a < z or (a == z and x.id < y.id))
	var u: Unit = men[0]
	if (HexMap.dist(u, base) - far) * 2.0 / u.mv > LOOK_TURNS: return
	var rg := b.move_range(u)
	var best: Cell = null
	var bs := 1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		var s := absf(HexMap.dist(h, base) - far) * 4.0 + b.threat_at(u, h) * 3.0 + (0 if HexMap.dist(h, base) <= far else 6)
		if s < bs: bs = s; best = h
	free.erase(u)
	if best and b.can_order(u) and b.cp >= b.cost(u) and best != b.hex_of(u): b.order_move(u, best)
	if b.can_order(u): b.finish_unit(u)

const LOOK_TURNS := 4.0

## what to do about the one he has in hand, from what we know: {goal: where the body goes} or {not: towns to keep out of}
func _answer_scheme(free: Array[Unit], his: Array, stay: Array[Unit]) -> Dictionary:
	var g := Scheme.goods(w)
	# nobody walks into a square he hasn't looked at, with an army of his standing by it that could make him sorry. It may be
	# a trap
	if g.kind == "canvas" and Scheme.rings(w).is_empty() and _traps(free, his, b.map.cells[War._i(g.i)], EVEN):
		_keep_off(b.map.cells[War._i(g.i)])
		return {"not": [War._i(g.i)]}
	if g.kind == "": return {}
	# it names a scheme only once it has seen the square
	if not g.kind in ["", "canvas"] and Scheme.can_name(w): Scheme.name_it(w, g.kind)
	var base: Cell = b.map.cells[War._i(g.i)]
	if g.kind == "bleed" and War._i(w.state.scheme.sprung) == 0:
		if not _traps(free, his, base, Scheme.TRAP_HIT):
			# he's waiting for us with fewer men than it takes
			_count("spring")
			var near := his.filter(func(e: Unit) -> bool: return e.boss == "" and HexMap.dist(e, base) <= CLOSE)
			return {"goal": b.hex_of(_nearest(near, base))} if near.size() >= Scheme.LEAST else {}
		_count("wait")
		_keep_off(base)
		return {"not": [base.i]}
	var men: Array = free.filter(func(u: Unit) -> bool: return u.cls != "siege")
	if men.is_empty(): return {}
	var at := Scheme.middle(w, men)
	var want: Array = Scheme.rings(w).map(func(i: int) -> Cell: return b.map.cells[i])
	# (everybody hears of it when an army marches out of a town. Nobody does when one lies down behind it)
	var gone: bool = Scheme.out(w) and w.state.scheme.kind != "bleed"
	var inside := his.filter(func(e: Unit) -> bool: return e.boss == "" and HexMap.dist(e, base) <= 1).size()
	var L := Scheme.packs(w, "B")
	var army: Array = L[0] if L.size() else []
	var where := Scheme.middle(w, army) if army.size() else null
	if g.kind == "bleed":
		# it has sprung. Stand up to it or get behind a wall
		_count("trap")
		if where == null: return {}
		return {"goal": b.hex_of(_nearest(army, at)) if power(men) >= power(army) * EVEN else _refuge(at)}
	var out := {}
	# the town he left is worth more than it was, if we can be in it before he's done
	if not gone or inside <= THIN: out["raid"] = base
	var guard := power(his.filter(func(e: Unit) -> bool: return e.boss == "" and HexMap.dist(e, base) <= 2))
	var rob: bool = gone and power(men) >= guard * MEET and _turns(HexMap.dist(at, base) - 1, men) <= War._i(w.state.scheme.due) - b.turn + 1
	if rob: leans[base.i] = ROB_LEAN
	# and so is a free town he's after
	for c: Cell in want:
		if w.town_at(c).side == "N": _count("take"); leans[c.i] = TAKE_LEAN
	if where == null or not gone: return out
	# go for his army when it's near and we're the stronger. That ruins the most
	var meet: bool = army.size() >= Scheme.LEAST and power(men) >= power(army) * MEET and HexMap.dist(at, where) <= CLOSE
	# everybody to the town he left, if it's nearer than he is, or there's no catching him
	if rob and (HexMap.dist(at, base) <= HexMap.dist(at, where) or not meet):
		_count("rob")
		return {"goal": base}
	if meet:
		_count("meet")
		out["goal"] = b.hex_of(_nearest(army, at))
		return out
	# two companies in the town of ours he's nearly at, one behind the wall and one beside it
	_sort(want, func(c: Cell) -> float: return -HexMap.dist(where, c))
	for c: Cell in want:
		if w.town_at(c).side != "A": continue
		if HexMap.dist(at, c) > REACH:
			if War._i(w.state.will.A) < GIVE_UNDER and Peace.can_give(w, w.town_at(c)) == "": Peace.give_up(w, w.town_at(c)); return {}
			continue
		if HexMap.dist(where, c) > HOLD_AT: continue
		_count("hold")
		for k in HOLD:
			if men.is_empty(): break
			var u := _nearest(men, c)
			men.erase(u)
			free.erase(u)
			if k == 0: _post(u, c, stay)
			else:
				var beside: Array = b.map.neighbors(c).filter(func(h: Cell) -> bool: return h.cost() < 99 and not h.edge and (b.unit_at(h) == null or b.unit_at(h) == u))
				if beside.size(): _sort(beside, func(h: Cell) -> float: return b.terr_def(h, u) * 10 - HexMap.dist(h, u)); _post(u, beside[0], stay)
		break
	return out

## has he an army by this town that would be too much for these, if it did `k` times what it usually does
func _traps(men: Array, his: Array, base: Cell, k: float) -> bool:
	return power(men) < power(his.filter(func(e: Unit) -> bool: return e.boss == "" and HexMap.dist(e, base) <= CLOSE)) * k

## nobody stops beside this town or strikes at anything from there
func _keep_off(base: Cell) -> void: for h in b.map.within(base, Scheme.BITES): off[h.i] = true; b.shun[h.i] = true

# ------------------------------------------------------------------ giving the orders

## an open town within reach of somebody's march is worth more than any blow
func _enter() -> void:
	for t: Dictionary in w.state.towns:
		if t.side == "A" or (t.side == "B" and Peace.truce(w)) or not t.siege.is_empty() and t.siege.side == "A": continue
		var c := w.cell(t)
		if b.unit_at(c) != null or off.has(c.i) or (t.side == "N" and not towns.has(c.i) and w.town_worth("A", t) <= 0): continue
		var best: Unit = null
		for u in b.side_units("A"):
			if u.hero or u.king or not b.can_order(u) or b.cp < b.cost(u) or u.cls == "siege" or HexMap.dist(u, c) > u.mv or not Gifts.besieges(w, u, t) or b.in_contact(u): continue
			if Standing.keeps_town(b, u) and w.town_at(b.hex_of(u)).cap: continue
			if not b.move_range(u).has(c.i): continue
			if best == null or b.cost(u) * 100 - u.hp < b.cost(best) * 100 - best.hp: best = u
		if best == null: continue
		b.order_move(best, c)
		if b.over: return
		if b.can_order(best): b.finish_unit(best)

## a militia that would cost too much blood is paid to go home, when there's silver lying idle
func _buy() -> void:
	for t: Dictionary in w.towns_of("N"):
		var c := w.cell(t)
		if not towns.has(c.i) or b.unit_at(c) == null or w.gold("A") < w.pay_cost("A", t) + IDLE or Standing.courted(w, t): continue
		for u in b.side_units("A"):
			if u.hero or u.king or not b.can_order(u) or b.cp < b.cost(u) or w.pay_town(u) != t or w.can_pay(u) != "": continue
			b.pay(u)
			if w.pay_gates(u): return

const IDLE := 200               ## silver it keeps back for wages and men before it buys anybody

## the best blows for the command there is, then the general, then whoever has to be marched somewhere
func _fight() -> void:
	var h := b.hero_of("A")
	if w.gold("A") >= OurMan.PRICE + IDLE: OurMan.pay(w)
	if Counsel.laid(w): Counsel.take(w, Counsel.bot_pick(w))
	Once.bot(w)
	if b.over: return
	tactics._commands(h)
	# he leads the way when there's nobody about to stop him, so that the rest can close up on him as the turn ends
	var alone := h == null or b.nearest_dist(h, b.side_units("B").filter(func(e: Unit) -> bool: return not e.routed)) > FOES
	if alone and h and lead: _ride(h)
	if b.over: return
	_blows()
	if b.over: return
	if h and h.alive() and b.can_order(h) and not h.acted: tactics.hero_turn(h)
	if b.over: return
	if b.mom >= 3 and b.cp < 2 and Commands.why_not(b, "press") == "": Commands.use(b, "press"); _blows()
	if not b.over: _by_hand()
	_falls()

## what to do with the towns that have come to hand, and over the walls where it isn't worth the wait
func _falls() -> void:
	for t: Dictionary in w.state.towns:
		if b.over: return
		if t.siege.is_empty() or t.siege.side != "A" or War._i(t.siege.left) < 2: continue
		var u := b.unit_at(w.cell(t))
		if u and Fall.worth_it(w, u): Fall.carry(w, u)
	while not b.over and not Fall.asking(w).is_empty(): Fall.answer(w, Fall.bot_pick(w, Fall.asking(w)))

const FOES := 6                 ## with one of his this near the general minds himself

## the general goes on to the next halt, or as near it as he can be without being caught there
func _ride(h: Unit) -> void:
	if not b.can_order(h): return
	var rg := b.move_range(h)
	var walk := b.walk_field(h, lead)
	var best := b.hex_of(h)
	var bs := 1e9
	for i: int in rg:
		var c: Cell = rg[i].h
		if off.has(i) or not walk.has(i) or (c.t == "town" and w.town_at(c).get("side", "") != "A"): continue
		var s: float = walk[i] + b.threat_at(h, c) * 2.0
		if s < bs: bs = s; best = c
	# with a town's militia in reach he can as well strike a blow himself
	if best != b.hex_of(h): b.order_move(h, best)
	if b.over or not b.can_order(h): return
	for d in b.targets_from(h, b.hex_of(h)):
		var f := b.forecast(h, d, b.hex_of(h))
		if d.side == "N" and towns.has(w.cell(Standing.town_of(w, d)).i if Standing.town_of(w, d).size() else -1) and h.hp - (f.c.dmg if f.c else 0.0) > h.maxhp * 0.6: b.order_attack(h, d, b.hex_of(h)); break
	if b.can_order(h): b.finish_unit(h)

## whom a company could strike this turn and what that is worth: {u, d, h, s}, {} when nothing is
func _best_blow(u: Unit) -> Dictionary:
	var out := {}
	if u.hero or u.king or not b.can_order(u) or b.cp < b.cost(u) or u.cls == "siege" and u.moved_now: return out
	var rg: Dictionary = {b.hex_of(u).i: {"h": b.hex_of(u)}} if u.cls == "siege" or Standing.keeps_town(b, u) else b.move_range(u)
	var foes := b._foes_of("A").filter(func(d: Unit) -> bool:
		if d.ai == "watch" or HexMap.dist(u, d) > u.mv + u.rng.y + 1: return false
		if d.side != "N": return not Peace.truce(w)
		var t := Standing.town_of(w, d)
		return t.size() > 0 and towns.has(War._i(t.i)) and not Standing.courted(w, t))
	if foes.is_empty(): return out
	var hot := b.threats(u)
	for i: int in rg:
		if off.has(i) or (b.shun.has(i) and i != b.hex_of(u).i): continue
		var c: Cell = rg[i].h
		for d in b.targets_from(u, c, foes):
			var f := b.forecast_with(u, d, c, {})
			var s: float = Standing.gain(d, f) - (f.c.dmg if f.c else 0.0) * 0.9 + f.a.flank * 8.0 + b.terr_def(c, u) * 20.0 - hot.get(i, 0) * (8.0 if Standing._far(u) else 2.0) - f.die_p * 60.0
			if d.side == "N" and not Standing.pays(u, d, f): s -= 15.0
			if out.is_empty() or s > out.s: out = {"u": u, "d": d, "h": c, "s": s}
	return out

const WORTH_IT := 8.0           ## a blow worth less than this isn't worth the command

func _blows() -> void:
	var all := []
	for u in b.side_units("A"): var x := _best_blow(u); if x.size() and x.s > WORTH_IT: all.append(x)
	while all.size() and b.cp > 0 and not b.over:
		all.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			var p: float = x.s / maxi(1, b.cost(x.u))
			var q: float = y.s / maxi(1, b.cost(y.u))
			return p > q or (p == q and x.u.id < y.u.id))
		var x: Dictionary = all.pop_front()
		# the last blow may have changed it
		var now := _best_blow(x.u)
		if now.is_empty() or now.s <= WORTH_IT: continue
		if now.s < x.s - 1.0 and all.size(): all.append(now); continue
		b.order_attack(now.u, now.d, now.h)

## whoever has somewhere to be and has to be told: the capital first, then the longest way
func _by_hand() -> void:
	var men := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.goal_q != -9999 and b.can_order(u) and not Standing._besieging(b, u))
	var cap := w.cap_cell("A")
	var rank := func(u: Unit) -> int: return (0 if cap and u.goal_q == cap.q and u.goal_r == cap.r else 100 if u.order == "with" else 50) * 10 - HexMap.dist(u, b.map.hex_at(u.goal_q, u.goal_r)) + b.cost(u) * 20
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return rank.call(x) < rank.call(y) or (rank.call(x) == rank.call(y) and x.id < y.id))
	for u: Unit in men:
		if b.cp < b.cost(u): continue
		var goal := b.map.hex_at(u.goal_q, u.goal_r)
		var rg := b.move_range(u)
		var walk := b.walk_field(u, goal)
		var best := b.hex_of(u)
		var bs: float = walk.get(best.i, 200.0) + b.threat_at(u, best) * 0.7
		for i: int in rg:
			var c: Cell = rg[i].h
			if off.has(i) or (c.t == "town" and c != goal): continue
			var s: float = walk.get(i, 200.0) + b.threat_at(u, c) * 0.7
			if s < bs: bs = s; best = c
		if best == b.hex_of(u): continue
		b.order_move(u, best)
		if b.over: return
		if b.can_order(u): b.finish_unit(u)

## his stores lie open and enough of ours can be beside them this turn: they go there, whatever else they were told
func _grab() -> void:
	if not Scheme.out(w) or w.state.scheme.kind == "bleed" or Peace.truce(w): return
	var base: Cell = b.map.cells[War._i(w.state.scheme.base)]
	var need := Scheme.robbers(w)
	var men := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and not u.routed and u.cls != "siege" and not w.state.broken.has(u.id))
	var there := men.filter(func(u: Unit) -> bool: return HexMap.dist(u, base) <= Scheme.ROB_NEAR)
	var stay := there.slice(0, need)
	var go := []
	var taken := {}
	for u: Unit in men:
		if stay.size() + go.size() >= need: break
		if u in there or not b.can_order(u) or b.cp < b.cost(u) or HexMap.dist(u, base) > u.mv + Scheme.ROB_NEAR: continue
		var rg := b.move_range(u)
		var best: Cell = null
		for i: int in rg:
			var h: Cell = rg[i].h
			if HexMap.dist(h, base) > Scheme.ROB_NEAR or taken.has(i) or (b.unit_at(h) and b.unit_at(h) != u): continue
			if best == null or b.threat_at(u, h) < b.threat_at(u, best): best = h
		if best: go.append([u, best]); taken[best.i] = true
	if stay.size() + go.size() < need: return
	_count("grab")
	for u: Unit in stay: _sit(u); u.goal_q = -9999; u.goal_r = -9999
	for x: Array in go:
		if not x[0].alive() or not b.can_order(x[0]) or b.cp < b.cost(x[0]): continue
		b.order_move(x[0], x[1])
		if b.over: return
		if b.can_order(x[0]): b.finish_unit(x[0])

## some of the body to take the town he prepared in while his army is out of it. Until he marches they wait a little way off.
## Fills `party` and gives back where it goes, null when it isn't worth it or nobody can be spared
func _raid(body: Array, party: Array, base: Cell, his: Array) -> Cell:
	var n := mini(RAID, body.size() - BODY)
	if n < RAID_LEAST: return null
	var gone := Scheme.out(w)
	var men := body.filter(func(u: Unit) -> bool: return u.cls != "missile" and u.cls != "skirm")
	var late := func(u: Unit) -> float: return HexMap.dist(u, base) * 2.0 / u.mv
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return late.call(x) < late.call(y) or (late.call(x) == late.call(y) and x.id < y.id))
	var left := War._i(w.state.scheme.due) - b.turn if gone else Scheme.deadline(w)
	men = men.slice(0, n).filter(func(u: Unit) -> bool: return late.call(u) <= left)
	if men.size() < RAID_LEAST: return null
	var to := base
	# they don't wait for him to march if hardly anybody is there now
	var about := his.filter(func(e: Unit) -> bool: return e.boss == "" and HexMap.dist(e, base) <= 2).size()
	if not gone and about > THIN:
		var bs := 1e9
		var at := Scheme.middle(w, men)
		for h in b.map.within(base, LURK):
			if HexMap.dist(h, base) != LURK or h.edge or h.cost() >= 99 or h.t == "town": continue
			var s := HexMap.dist(h, at) + 3.0 * his.filter(func(e: Unit) -> bool: return HexMap.dist(e, h) <= 3).size()
			if s < bs: bs = s; to = h
		if to == base: return null
	_count("raid" if gone else "lurk")
	party.append_array(men)
	return to

const RAID := 3                 ## companies that go for the town he left
const RAID_LEAST := 2
const LURK := 6                 ## how far from it they wait for him to go
const HOLD := 2                 ## companies in the town he's nearly at
const HOLD_AT := 5              ## and this near it is nearly at it
const THIN := 2                 ## companies of his by his base that don't put it off
const ROB_LEAN := 2.5           ## how much more his base is worth to us while he's out
const TAKE_LEAN := 1.5          ## and a free town he's after

## how long these take for so many hexes, at the pace of the slowest
static func _turns(way: int, men: Array) -> int: return ceili(way * 2.0 / men.reduce(func(n: int, u: Unit) -> int: return mini(n, u.mv), 99))

const REACH := 9                ## an army of his farther off than this is let go

func _count(what: String) -> void: answers[what] = answers.get(what, 0) + 1

# ------------------------------------------------------------------ the general's own time

## gifts to a free town in reach, and a new city on good ground
func _statecraft() -> void:
	var h := b.hero_of("A")
	if not h or not b.can_order(h): return
	if Gifts.settles(w, "A") and _settle_them(h): return
	var hx := b.hex_of(h)
	if War._i(w.state.founded) < 2 and w.can_found_at(hx) and w.gold("A") >= (w.found_cost("A") + 400 if w.found_cost("A") else 0):
		if w.order_found(h): return
	for t in w.envoy_towns(h):
		if w.gold("A") > w.envoy_cost(t) + 150:
			if w.send_envoys(h, t):
				envoys += 1
				return

## the settlers from Kale Akte want land. The general rides to the best of it he can reach and gives it to them there
func _settle_them(h: Unit) -> bool:
	var rg := b.move_range(h)
	var best: Cell = null
	var bs := -1e9
	for i: int in rg:
		var c: Cell = rg[i].h
		if not w.can_found_at(c) or b.threat_at(h, c) > 0: continue
		var s := b.map.neighbors(c).filter(func(n: Cell) -> bool: return n.t in ["plain", "meadow", "farm"]).size() + (2 if w.is_coast(c) else 0)
		if s > bs: bs = s; best = c
	if best == null: return false
	if best != b.hex_of(h): b.order_move(h, best)
	return not b.over and w.order_found(h)

## a war it has won is over, and the terms are still to be written
func settle() -> void:
	if Peace.owed(w): Peace.sign(w, "A", _terms())

## play the war out. Returns {win, over, stall, turns, towns, units, gold}
func play(max_turns: int = 40) -> Dictionary:
	b.auto = true
	if not w.state.landing.is_empty() and w.state.landing.side == "A": Landing.land(w, Landing.bot_pick(w))
	if b.phase == "idle" and not b.over: b.start()
	var stall := false
	while not b.over and b.turn <= max_turns:
		var t0 := b.turn
		turn()
		b.events.clear()
		if not b.over: b.end_player_turn()
		b.events.clear()
		if not b.over and (b.turn != t0 + 1 or b.phase != "player"): stall = true; break
	settle()
	return {"win": b.won, "over": b.over, "stall": stall, "turns": b.turn, "towns": w.held("A"), "foe_towns": w.held("B"), "of": w.state.towns.size(),
		"units": b.side_units("A").size(), "foe_units": b.side_units("B").size(), "gold": w.gold("A"), "why": w.state.why, "text": b.end_text}
