class_name RivalMind
extends RefCounted
## How each marshal's companies fight when nobody has borrowed them. plan() is what they will do if the turn ends now and
## act() does exactly that, so the line drawn on the field is the move (Standing does the same for War). Nobody rolls a die to
## make up his mind. They go one after another, and each knows where the ones before it will be standing and what their blows
## are certain to have done.
##
## Whoever they are they leave alone what is yours to take: the spear, his camp, the quarters of a town, and the wood or
## the hollow his hidden men are in.

const NOBODY := {"go": null, "strike": -1, "gate": -1, "back": null}
const KILL := 60.0             ## what making somebody run or finishing him off is worth, in strength. That is what they came for
const WAITS := 3               ## the turn Craterus stops keeping behind you
const WALKS := 2               ## and the one he starts to come up behind your line
const IDLE := 2                ## turns running anybody will let an enemy in reach be. After that he goes at him, whatever his habits
const SPENT := 0.5             ## Perdiccas under this share of his men looks before he goes in
const WITH := 2                ## how near one of yours has to be for the elephants to go
const STEP := 4                ## movement: two hexes of open ground, and Ptolemy is out of it
const TIE := 0.001             ## two choices nearer than this are as good as each other, and the first hex on the map gets it. The sums come out a hair different in a battle that has been saved and opened

static func pending(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	if not Rivals.on(b) or not Rivals.of(b).came and int(Rivals.of(b).lent) == 0: return out
	for id: int in Rivals.of(b).ids + [int(Rivals.of(b).lent)]:
		var u := b.unit_by_id(id)
		if u and u.alive() and not u.routed and not u.acted and u.paid < 0 and not Bolting.out_of_hand(b, u): out.append(u)
	return out

static func plan(b: Battle) -> Dictionary:
	var who := pending(b)
	if who.is_empty(): return {}
	var key := hash([b.seen_now(), b.units.map(func(u: Unit) -> int: return u.hit_t), who.map(func(u: Unit) -> int: return u.id)])
	if b.wing_plan.size() and b.wing_plan[0] == key: return b.wing_plan[1]
	var out := {}
	var was := Standing._spots(b, who)
	var ran := {}
	var moved := {}
	for u in who:
		# (what the enemy can reach is kept by where the enemy stands. You've moved since then, and so has the one before him)
		b._threat_key = ""
		out[u.id] = think(b, u)
		var t := b.unit_by_id(out[u.id].strike) if out[u.id].strike >= 0 else null
		if t and u != who[-1]:
			# the next of them goes by what this blow is certain to do: they'll have run, or they'll be a hex farther back
			var f := b.forecast(u, t, out[u.id].go)
			if sure(b, u, t, f): ran[t] = t.hp; t.hp = 0.0
			elif f.ground == "back" and not moved.has(t): moved[t] = b.hex_of(t); b.place_unit(t, Ground.way_out(b, t, out[u.id].go))
		var to: Cell = out[u.id].back if out[u.id].back else out[u.id].go
		if to != was[u]: b.place_unit(u, to)
	for t: Unit in ran: t.hp = ran[t]
	was.merge(moved)
	Standing._back(b, Array(was.keys(), TYPE_OBJECT, &"RefCounted", Unit), was)
	b._threat_key = ""
	b.wing_plan = [key, out]
	return out

## the company goes: what `what` says when that can still be done, and when it can't it thinks again
static func act(b: Battle, u: Unit, what := {}) -> void:
	if not u.alive() or u.routed or u.acted or b.over: return
	var rg := b.move_range(u)
	var here := b.hex_of(u)
	if what.is_empty() or (what.go != here and (not rg.has(what.go.i) or b.unit_at(what.go) != null)) or not _can(b, u, what):
		b._threat_key = ""
		what = think(b, u)
	u.acted = true
	if what.go != here: b.move_unit(u, what.go, rg)
	if not u.alive() or u.routed or b.over: return
	var t := b.unit_by_id(what.strike) if what.strike >= 0 else null
	if what.gate >= 0 and b.map.cells[what.gate] in b.struct_targets(u, b.hex_of(u)): b.attack_gate(u, b.map.cells[what.gate])
	elif t and t.alive() and t in b.targets_from(u, b.hex_of(u)): b.attack(u, t)
	else: b._stand(u, b._foes_of("A"))
	b.follow = {}           # they don't step into the ground they've won: their line was drawn to where they stop
	u.second = false; u.struck = false
	if what.back == null or not u.alive() or u.routed or b.over: return
	u.away = true
	var out := b.move_range(u)
	var to: Cell = what.back if out.has(what.back.i) and b.unit_at(what.back) == null else _step_back(b, u)
	if to != b.hex_of(u): b.move_unit(u, to, out)
	u.away = false

static func _can(b: Battle, u: Unit, what: Dictionary) -> bool:
	if what.strike < 0: return true
	var t := b.unit_by_id(what.strike)
	return t != null and t.alive() and t in b.targets_from(u, what.go, [t])

static func think(b: Battle, u: Unit) -> Dictionary:
	var own: Dictionary = b.scenario.wing_goes(u) if b.scenario else {}
	if own.size(): return own
	match u.wing:
		"perdiccas": return _perdiccas(b, u)
		"craterus": return _craterus(b, u)
		"seleucus": return _seleucus(b, u)
		"ptolemy": return _ptolemy(b, u)
	return _does(b.hex_of(u))

static func _does(go: Cell, strike := -1, gate := -1, back: Cell = null) -> Dictionary: return {"go": go, "strike": strike, "gate": gate, "back": back}

# ------------------------------------------------------------------ what they all go by

static func _foes(b: Battle) -> Array[Unit]: return b._foes_of("A").filter(func(o: Unit) -> bool: return o.ai != "watch" and not (b.scenario and b.scenario.spares(o)))

## the hexes he may stop on: {cell index: Cell}
static func _ground(b: Battle, u: Unit) -> Dictionary:
	var here := b.hex_of(u)
	var no := {}
	if KingSpear.thrown(b): no[int(b.spear.i)] = true
	for s: String in b.army.get("camps", {}): no[int(b.army.camps[s].i)] = true
	if b.scenario:
		for q: Dictionary in b.scenario.quarters_held(): no[int(q.i)] = true
		no.merge(b.scenario.perils(u))
		no.merge(b.scenario.keeps_off(u))
	no.merge(b.falling)
	no.merge(Plan.tender(b))
	# nor the gap he means to close from both ends. It's yours to stand in
	if Plan.on(b) and Plan.live(b) and b.plan.kind == "envelop" and Plan.hinge(b) >= 0: for c in b.map.within(b.map.cells[Plan.hinge(b)], 1): no[c.i] = true
	var out := {}
	var rg := b.move_range(u)
	# in the order they are on the map, so that he makes the same choice of the same field every time he's asked
	var at := rg.keys()
	at.sort()
	for i: int in at:
		var h: Cell = rg[i].h
		if h == here or not no.has(i) and h.fire == 0: out[i] = h
	return out

## every blow he could strike: [[Cell, Unit, forecast]]
static func _blows(b: Battle, u: Unit, ground: Dictionary, foes: Array) -> Array:
	var out := []
	for i: int in ground: for t in b.targets_from(u, ground[i], foes): out.append([ground[i], t, b.forecast(u, t, ground[i])])
	return out

## how good a blow is. `minds`: how much he cares what comes back
static func _worth(b: Battle, u: Unit, x: Array, minds := 0.8) -> float:
	var f: Dictionary = x[2]
	return minf(f.a.dmg, x[1].hp) + _breaks(b, u, x) * KILL - (f.c.dmg * minds if f.c else 0.0) + b.terr_def(x[0], u) * 20.0 + f.a.flank * 8.0 - b.threat_at(u, x[0]) * minds * 2.0 - (0.0 if x[0] == b.hex_of(u) else 0.5)

## how likely the blow is to put them out of the fight
static func _breaks(b: Battle, u: Unit, x: Array) -> float: return breaks(b, u, x[1], x[2])

static func breaks(b: Battle, u: Unit, d: Unit, f: Dictionary) -> float:
	if d.routed or d.boss != "" or d.firm: return f.kill_p
	return 1.0 if d.mor - b.dread(d, f.a.dmg, u, f.a.flank, f.a.press) <= 0.0 else f.kill_p

static func _best(b: Battle, u: Unit, l: Array, minds := 0.8) -> Array:
	var best := []
	var bs := -1e9
	for x: Array in l:
		var s := _worth(b, u, x, minds)
		if s > bs + TIE: bs = s; best = x
	return best

static func _pays(b: Battle, u: Unit, x: Array) -> bool: return Standing.pays(u, x[1], x[2]) or _breaks(b, u, x) >= 0.5

## would the blow break them even at the bottom of its dice
static func sure(b: Battle, u: Unit, d: Unit, f: Dictionary) -> bool:
	if f.vantage: return false
	if f.kill_p >= 0.99: return true
	if d.routed or d.boss != "" or d.firm or b.shielded(d) or KingSpear.stands_by(b, d): return false
	return d.mor - b.dread(d, floorf(f.a.dmg * 0.92), u, f.a.flank, f.a.press) <= 0.0

## is there anybody he could march to and strike this turn
static func in_reach(b: Battle, u: Unit) -> bool:
	var foes := _foes(b)
	var ground := _ground(b, u)
	return ground.keys().any(func(i: int) -> bool: return b.targets_from(u, ground[i], foes).size() > 0)

## he has let them be for long enough
static func _tired_of_it(b: Battle, u: Unit) -> bool: return Rivals.idle(b, u) >= IDLE

## the least bad of the blows, for a man who's tired of waiting
static func _any(b: Battle, u: Unit, l: Array) -> Array: return _best(b, u, l.filter(func(x: Array) -> bool: return x[2].die_p < 0.3))

## toward a hex as far as he can get, over the ground as it is
static func _toward(b: Battle, u: Unit, ground: Dictionary, goal: Cell, threat := 0.0) -> Cell:
	var here := b.hex_of(u)
	var walk := b.walk_field(u, goal)
	var best := here
	var bs := 1e9
	for i: int in ground:
		var s: float = walk.get(i, 60.0 + HexMap.dist(ground[i], goal)) + (b.threat_at(u, ground[i]) * threat if threat > 0.0 else 0.0) - b.terr_def(ground[i], u) * 0.3
		if s < bs - TIE or (absf(s - bs) <= TIE and ground[i] == here): bs = s; best = ground[i]
	return best

## the enemy nearest on foot, and the nearest on the map when there's no way to any of them
static func _nearest(b: Battle, u: Unit, foes: Array) -> Unit:
	var walk := b.walk_field(u, b.hex_of(u))
	var best: Unit = null
	var bd := 1e9
	for o: Unit in foes:
		var d: float = walk.get(b.hex_of(o).i, 1000.0 + HexMap.dist(u, o))
		if d < bd: bd = d; best = o
	return best

## with nobody in reach: a gate in the way is beaten on, and otherwise he goes toward this enemy
static func _go_at(b: Battle, u: Unit, ground: Dictionary, t: Unit) -> Dictionary:
	if t == null: return _does(b.hex_of(u))
	var walk := b.walk_field(u, b.hex_of(t))
	if not walk.has(b.hex_of(u).i):
		var best: Cell = null
		var gate := -1
		for i: int in ground:
			var g := b.struct_targets(u, ground[i])
			if g.size() and (best == null or HexMap.dist(ground[i], u) < HexMap.dist(best, u)): best = ground[i]; gate = g[0].i
		if best: return _does(best, -1, gate)
		var near: Cell = null
		for c in b.map.cells: if c.has_gate() and c.gate_side == "B" and (near == null or HexMap.dist(c, u) < HexMap.dist(near, u)): near = c
		if near: return _does(_toward(b, u, ground, near))
	return _does(_toward(b, u, ground, b.hex_of(t)))

# ------------------------------------------------------------------ the four of them

## the nearest enemy there is, whatever it costs him, unless there's one he can break now
static func _perdiccas(b: Battle, u: Unit) -> Dictionary:
	var ground := _ground(b, u)
	var foes := _foes(b)
	var l := _blows(b, u, ground, foes)
	if l.is_empty(): return _go_at(b, u, ground, _nearest(b, u, foes))
	var can := l.filter(func(x: Array) -> bool: return _breaks(b, u, x) >= 0.6)
	if can.size(): l = can
	elif u.hp < u.maxhp * SPENT: return _careful(b, u, ground, l)
	var t: Unit = l[0][1]
	for x: Array in l:
		var d := HexMap.dist(u, x[1])
		if d < HexMap.dist(u, t) or (d == HexMap.dist(u, t) and x[1].hp < t.hp): t = x[1]
	var best := _best(b, u, l.filter(func(x: Array) -> bool: return x[1] == t), 0.3)
	return _does(best[0], t.id)

## with half his men gone he strikes only where it pays and no more than one of them can get at him. Otherwise he stands with
## yours, out of their reach if he can get there
static func _careful(b: Battle, u: Unit, ground: Dictionary, l: Array) -> Dictionary:
	var best := _best(b, u, l.filter(func(x: Array) -> bool: return _pays(b, u, x) and b.threat_at(u, x[0]) <= 1), 1.5)
	if best.is_empty() and _tired_of_it(b, u): best = _any(b, u, l)
	if best.size(): return _does(best[0], best[1].id)
	var ours := b.side_units("A").filter(func(o: Unit) -> bool: return Rivals.yours(o) and not o.routed)
	var foes := _foes(b)
	var to := b.hex_of(u)
	var bs := -1e9
	for i: int in ground:
		var h: Cell = ground[i]
		var on_him := foes.filter(func(o: Unit) -> bool: return HexMap.dist(h, o) == 1).size()
		var s := -on_him * 3.0 - b.threat_at(u, h) * 2.0 + b.terr_def(h, u) * 4.0 - (b.nearest_dist(h, ours) * 0.7 if ours.size() else 0.0) - (0.0 if h == b.hex_of(u) else 0.5)
		if s > bs + TIE: bs = s; to = h
	return _does(to)

## until he goes he walks up behind your line: a hex farther from the enemy than the first of yours, and where as few of them
## as may be can get at him
static func _behind_you(b: Battle, u: Unit, foes: Array) -> Cell:
	var here := b.hex_of(u)
	var ours := b.side_units("A").filter(func(o: Unit) -> bool: return Rivals.yours(o) and not o.routed)
	if b.turn < WALKS or foes.is_empty() or ours.is_empty() or b.in_contact(u): return here
	var front: int = ours.map(func(o: Unit) -> int: return b.nearest_dist(b.hex_of(o), foes)).min()
	var ground := _ground(b, u)
	for i: int in ground.keys(): if ground[i] != here and b.nearest_dist(ground[i], foes) <= front: ground.erase(i)
	return _toward(b, u, ground, b.hex_of(_nearest(b, u, foes)), 0.3)

## he waits, and then he wants whoever you've started on: struck this turn, or half beaten already
static func _craterus(b: Battle, u: Unit) -> Dictionary:
	var foes := _foes(b)
	if b.turn < WAITS and not Rivals.of(b).woke:
		var here := b.hex_of(u)
		var x := _best(b, u, _blows(b, u, {here.i: here}, foes).filter(func(y: Array) -> bool: return _pays(b, u, y)))
		return _does(here, x[1].id) if x.size() else _does(_behind_you(b, u, foes))
	var ground := _ground(b, u)
	var l := _blows(b, u, ground, foes)
	var begun := l.filter(func(x: Array) -> bool: return x[1].hp < x[1].maxhp * 0.5 or Rivals.opened(b, x[1]))
	var best := _best(b, u, begun) if begun.size() else _best(b, u, l.filter(func(x: Array) -> bool: return _pays(b, u, x)))
	if best.is_empty() and _tired_of_it(b, u): best = _any(b, u, l)
	if best.size(): return _does(best[0], best[1].id)
	if l.size() and b.in_contact(u): return _does(b.hex_of(u))      # he won't turn his back on men he can't yet beat
	if b.turn <= WAITS and not Rivals.of(b).woke: return _does(_behind_you(b, u, foes))      # nobody in reach yet, and he won't march off to look for them till next turn
	var worn := foes.filter(func(o: Unit) -> bool: return o.hp < o.maxhp * 0.5 and HexMap.dist(o, u) <= 8)
	return _go_at(b, u, ground, _nearest(b, u, worn if worn.size() else foes))

## the elephants go where you go. His hypaspists keep beside them
static func _seleucus(b: Battle, u: Unit) -> Dictionary:
	var here := b.hex_of(u)
	var foes := _foes(b)
	var e: Unit = Rivals.men(b)[0]
	var led := e.alive() and not e.routed
	var tired := _tired_of_it(b, u)
	if u == e and not tired:
		if not b.side_units("A").any(func(o: Unit) -> bool: return Rivals.yours(o) and not o.routed and HexMap.dist(o, u) <= WITH):
			var x := _best(b, u, _blows(b, u, {here.i: here}, foes).filter(func(y: Array) -> bool: return _pays(b, u, y)))
			return _does(here, x[1].id if x.size() else -1)
	var ground := _ground(b, u)
	if u != e and led: for i: int in ground.keys(): if HexMap.dist(ground[i], e) > WITH and ground[i] != here: ground.erase(i)
	var l := _blows(b, u, ground, foes)
	var best := _best(b, u, l.filter(func(x: Array) -> bool: return _pays(b, u, x)))
	if best.is_empty() and tired: best = _any(b, u, l)
	if best.size(): return _does(best[0], best[1].id)
	if b.in_contact(u): return _does(here)
	if u != e and led:
		var foe := _nearest(b, u, foes)
		var to := here
		var bs := 1e9
		for i: int in ground:
			var s := HexMap.dist(ground[i], e) * 2.0 + (HexMap.dist(ground[i], foe) * 0.5 if foe else 0.0)
			if s < bs - TIE: bs = s; to = ground[i]
		return _does(to)
	return _go_at(b, u, ground, _nearest(b, u, foes))

## the side or the rear, and out again
static func _ptolemy(b: Battle, u: Unit) -> Dictionary:
	var ground := _ground(b, u)
	var foes := _foes(b)
	var l := _blows(b, u, ground, foes)
	var sides := l.filter(func(x: Array) -> bool: return x[2].a.flank > 0 or x[2].ranged or _breaks(b, u, x) > 0.6)
	var best := _best(b, u, sides)
	if best.is_empty() and _tired_of_it(b, u): best = _any(b, u, l)
	if best.size():
		var here := b.hex_of(u)
		# the way out is the one there'll be after the blow: a man it's certain to drive back may be standing in it by then
		var t: Unit = best[1]
		var stood := b.hex_of(t)
		var f := b.forecast(u, t, best[0])
		var to: Cell = Ground.way_out(b, t, best[0]) if f.ground == "back" and not sure(b, u, t, f) else null
		b.place_unit(u, best[0])
		if to: b.place_unit(t, to); b._threat_key = ""
		var was := [u.away, u.moved_now]
		u.away = true
		var back := _step_back(b, u)
		u.away = was[0]
		b.place_unit(u, here)
		if to: b.place_unit(t, stood); b._threat_key = ""
		return _does(best[0], best[1].id, -1, back if back != best[0] else null)
	if foes.is_empty(): return _does(b.hex_of(u))
	# nobody's side is open: he works round toward the back of the nearest of them, where he can't be got at
	var t := _nearest(b, u, foes)
	var goal := b.hex_of(t)
	var dir: Vector2i = HexMap.DIRS[posmod(t.facing + 3, 6)]
	for n in 3:
		var c := b.map.hex_at(t.q + dir.x * n, t.r + dir.y * n)
		if c and c.cost() < 99 and not c.edge: goal = c
	return _does(_toward(b, u, ground, goal, 1.5))

## the safest ground within two hexes of where he struck
static func _step_back(b: Battle, u: Unit) -> Cell:
	var foes := _foes(b)
	var at := b.hex_of(u)
	var best := at
	var bs := -1e9
	var ground := _ground(b, u)
	for i: int in ground:
		var h: Cell = ground[i]
		var s := mini(b.nearest_dist(h, foes), 4) * 2.0 - b.threat_at(u, h) * 1.5 + b.terr_def(h, u) * 4.0 - (0.0 if h == at else 0.5)
		if s > bs + TIE: bs = s; best = h
	return best
