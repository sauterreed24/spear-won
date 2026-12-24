class_name Sea
extends RefCounted
## Armies by sea in War mode. A company in or beside one of its own coastal towns can take ship and come
## ashore anywhere the ships can reach. It spends at least a turn on the water where both sides can see it.
## Enemy towns the ships pass put out galleys, a beach with an enemy company beside it is hard to land on,
## and a company that has landed carries two turns of food and then needs a town.

const SPEED := 8          ## hexes a turn
const PUNIC := 12         ## Carthage's ships
const TURNS := 2          ## the longest voyage
const NEAR := 3           ## closer than this and the men may as well walk
const GALLEY := 2         ## how far out a town's boats row
const BITE := 0.1         ## what one town's boats cost, and each level of its harbour again
const WORST := 0.4
const FOOD := 2
const FARE := {"cav": 30, "lcav": 30, "chariot": 40, "ele": 50, "siege": 50}

static func fare(u: Unit) -> int: return int(FARE.get(u.cls, 20))

static func speed(w: War, side: String) -> int: return PUNIC if w.fac_of(side) == "car" else SPEED

static func ships(w: War, side := "") -> Array:
	return w.state.get("ships", []).filter(func(s: Dictionary) -> bool: return side == "" or s.side == side)

## the coastal town of its own side a company stands in or beside, or an empty dictionary
static func port(w: War, u: Unit) -> Dictionary:
	var here := w.battle.hex_of(u)
	for c: Cell in [here] + w.battle.map.neighbors(here):
		var t := w.town_at(c)
		if not t.is_empty() and t.side == u.side and t.siege.is_empty() and w.is_coast(c): return t
	return {}

## why a company can't take ship now, or "" when it can
static func why_not(w: War, u: Unit) -> String:
	if port(w, u).is_empty(): return "Stand in or beside one of your coastal towns"
	if w.battle.weather == "storm": return "No captain will put out in a storm"
	if Scheme.shut_in(w, u.side): return "He holds the coast"
	if w.battle.in_contact(u): return "The enemy is too close to load the ships"
	if w.gold(u.side) < fare(u): return "Costs %s drachmae" % War.dr(fare(u))
	return ""

## which enemy towns can reach each sea hex with their boats: cell index -> town indexes
static func _watched(w: War, side: String) -> Dictionary:
	var out := {}
	for t: Dictionary in w.state.towns:
		if t.side == side or t.side == "N" or not t.siege.is_empty(): continue
		var c := w.cell(t)
		if not w.is_coast(c): continue
		for h in w.battle.map.within(c, GALLEY):
			if h.t == "sea":
				if not out.has(h.i): out[h.i] = []
				out[h.i].append(War._i(t.i))
	return out

static func _bite(w: War, towns: Array) -> float:
	var x := 0.0
	for i: int in towns: x += BITE * (1 + War._i(w.bld(w.town_at(w.battle.map.cells[i])).get("harbour", 0)))
	return minf(WORST, x)

## the water a company at the harbour of `home` can reach: {best: {cell index: {c, len, prev}}, watched}
static func _water(w: War, side: String, home: Cell) -> Dictionary:
	var map := w.battle.map
	var watched := _watched(w, side)
	var reach := speed(w, side) * TURNS
	# the captains go round a watched shore when the way round is short. rings[c] holds the hexes that cost c to reach
	var best := {}
	var rings: Array = []
	for n in map.neighbors(home):
		if n.t == "sea": _row(best, rings, n, -1, 1 + (WATCHED if watched.has(n.i) else 0), 1)
	var c := 0
	while c < rings.size():
		var at := 0
		while at < rings[c].size():
			var cur: Cell = rings[c][at]
			at += 1
			var e: Dictionary = best[cur.i]
			if e.c != c or e.len >= reach: continue
			for n in map.neighbors(cur):
				if n.t == "sea": _row(best, rings, n, cur.i, c + 1 + (WATCHED if watched.has(n.i) else 0), e.len + 1)
		c += 1
	return {"best": best, "watched": watched}

## everywhere a company can be put ashore: cell index -> {path, turns, loss, towns}. `only`, if given, is the cells to look
## at: his captains care about the shore by a town and no other. `water` is _water, for whoever has worked it out already
static func landings(w: War, u: Unit, only: Variant = null, water := {}) -> Dictionary:
	var out := {}
	var p := port(w, u)
	if p.is_empty(): return out
	var map := w.battle.map
	var home := w.cell(p)
	if water.is_empty(): water = _water(w, u.side, home)
	var best: Dictionary = water.best
	var watched: Dictionary = water.watched
	for h: Cell in map.cells if only == null else only:
		if h.cost() >= 99 or h.t == "town" or HexMap.dist(h, home) <= NEAR or w.battle.unit_at(h): continue
		var from := -1
		for n in map.neighbors(h):
			if n.t == "sea" and best.has(n.i) and (from < 0 or best[n.i].c < best[from].c): from = n.i
		if from < 0: continue
		var path := []
		var seen := []
		var x := from
		while x >= 0:
			path.push_front(x)
			for t: int in watched.get(x, []): if not t in seen: seen.append(t)
			x = best[x].prev
		out[h.i] = {"path": path, "turns": ceili(path.size() / float(speed(w, u.side))), "loss": _bite(w, seen), "towns": seen}
	return out

const WATCHED := 4        ## hexes the captains will go round to keep clear of a town's boats

## a way to this hex that costs c, if it's better than the one we have
static func _row(best: Dictionary, rings: Array, h: Cell, prev: int, c: int, n: int) -> void:
	if best.has(h.i) and best[h.i].c <= c: return
	best[h.i] = {"c": c, "len": n, "prev": prev}
	while rings.size() <= c: rings.append([])
	rings[c].append(h)

## the town nearest a hex, for telling a player where a shore is
static func near_town(w: War, h: Cell) -> String:
	var best := ""
	var bd := 999
	for t: Dictionary in w.state.towns:
		var d := HexMap.dist(w.cell(t), h)
		if d < bd: bd = d; best = t.name
	return best

## an enemy company standing next to a hex, waiting for whoever lands there
static func held_beach(w: War, h: Cell, side: String) -> Unit:
	for n in w.battle.map.neighbors(h):
		var o := w.battle.unit_at(n)
		if o and o.side != side and o.side != "N" and not o.routed: return o
	return null

static func embark(w: War, u: Unit, to: int, way := {}) -> bool:
	var b := w.battle
	if why_not(w, u) != "": return false
	if way.is_empty(): way = landings(w, u).get(to, {})
	if way.is_empty(): return false
	if u.side == "A" and (not b.can_order(u) or not b.pay(u)): return false
	w.state.gold[u.side] = w.gold(u.side) - fare(u)
	u.acted = true
	u.goal_q = -9999; u.goal_r = -9999
	var from: String = port(w, u).name
	b.occ.erase(b.hex_of(u).i)
	b.units.erase(u)
	if not w.state.has("ships"): w.state.ships = []
	var s := {"id": u.id, "side": u.side, "unit": u.to_dict(), "path": way.path, "turns": way.turns, "left": way.turns, "to": to, "loss": way.loss, "towns": way.towns, "late": false}
	w.state.ships.append(s)
	b.emit("sail", {"id": u.id})
	if u.side == "A":
		b.log_chron("%s took ship at %s for the shore near %s." % [u.name, from, near_town(w, b.map.cells[to])], "gold")
		b.emit("treasury", {})
	return true

## where a ship lies now, along its path
static func at(s: Dictionary) -> int:
	var n: int = s.path.size()
	var t := maxf(1.0, float(s.turns))
	return War._i(s.path[clampi(int(n * (t - float(s.left) + 0.6) / t), 0, n - 1)])

## the side's ships sail on, at the start of its turn. Those that arrive put their men ashore
static func turn(w: War, side: String) -> void:
	var b := w.battle
	for s: Dictionary in ships(w, side):
		if b.weather == "storm" and not s.late:
			s.late = true
			s.loss = minf(WORST, float(s.loss) + BITE)
			b.log_chron("The storm drove %s off course. They'll be a turn late, with some men drowned." % str(s.unit.name), "bad" if side == "A" else "foe")
			b.emit("sail", {"id": War._i(s.id), "storm": true})
			continue
		s.left = War._i(s.left) - 1
		if s.left <= 0 and _land(w, s): continue
		s.left = maxi(1, s.left)
		b.emit("sail", {"id": War._i(s.id)})

static func _land(w: War, s: Dictionary) -> bool:
	var b := w.battle
	var h: Cell = b.map.cells[War._i(s.to)]
	if b.unit_at(h):
		# somebody stands on the beach: the nearest open shore, if there is one
		var alt: Cell = null
		for c: Cell in b.map.cells:
			if c.cost() >= 99 or c.t == "town" or b.unit_at(c) or not w.is_coast(c) or HexMap.dist(c, h) > 3: continue
			if not alt or HexMap.dist(c, h) < HexMap.dist(alt, h): alt = c
		if not alt: return false
		h = alt
	var u := Unit.from_dict(s.unit)
	u.q = h.q; u.r = h.r
	u.acted = false; u.paid = -1; u.moved_now = false; u.charged = false
	var lost := mini(int(u.hp) - 1, Battle.jround(u.hp * float(s.loss)))
	u.hp -= maxi(0, lost)
	u.fat = maxf(u.fat, 30)
	w.state.ships.erase(s)
	b.units.append(u)
	b.occ[h.i] = u
	if not w.state.has("fed"): w.state.fed = {}
	w.state.fed[str(u.id)] = b.turn + FOOD
	b.emit("ashore", b.unit_view(u))
	var mine := u.side == "A"
	var place := near_town(w, h)
	b.log_chron("%s landed near %s%s." % [u.name, place, ", %d strength lost on the way" % lost if lost > 0 else ""], "good" if mine else "bad")
	var foe := held_beach(w, h, u.side)
	if foe:
		u.mor = maxf(1, u.mor - 20)
		u.acted = true
		b.text(u, "Landed under their spears", "warn")
		b.log_chron("%s met them on the beach. They're shaken and can't act this turn." % foe.name, "bad" if mine else "good")
	return true

## landed companies live off the ships' bread for two turns
static func fed(w: War, u: Unit) -> bool: return War._i(w.state.get("fed", {}).get(str(u.id), 0)) >= w.battle.turn

# ------------------------------------------------------------------ the computer goes to sea

## companies that come by sea for a side's second wind, making for its town at `port`: [[kind, level], ...]. The sails show
## a turn before they land. Only the ground of it is laid: nobody comes yet
static func reinforce(_w: War, _side: String, _kinds: Array, _port: int) -> void: pass

## send up to `most` companies at the softest town of the other side that the ships can reach. Returns how many sailed.
## A coroutine: his captains take a breath between one port and the next
static func raid(w: War, side: String, crews: Array, most: int) -> int:
	var b := w.battle
	var foe := "A" if side == "B" else "B"
	var best_t := {}
	var best_p := {}
	var bs := 0.0
	var by_port := {}
	var beaches := {}
	for t: Dictionary in w.towns_of(foe) + w.towns_of("N"):
		if w.is_coast(w.cell(t)): for h in b.map.within(w.cell(t), BESIDE): beaches[h.i] = h
	# in the order of the map, which settles which of two equal beaches is best
	beaches.sort()
	for u: Unit in crews:
		if why_not(w, u) != "" or u.hp < u.maxhp * 0.6 or u.cls == "siege": continue
		var p := port(w, u)
		if not by_port.has(p.name):
			if side == "B": await b._breath()
			var water := _water(w, side, w.cell(p))
			if side == "B": await b._breath()
			by_port[p.name] = {"town": p, "men": [], "ways": landings(w, u, beaches.values(), water)}
		by_port[p.name].men.append(u)
	for k: String in by_port:
		if side == "B": await b._breath()
		var P: Dictionary = by_port[k]
		for t: Dictionary in w.towns_of(foe) + w.towns_of("N"):
			var c := w.cell(t)
			if HexMap.dist(c, w.cell(P.town)) <= 6 or not w.is_coast(c): continue
			var guard := 0
			for o in b.side_units(foe) + b.side_units("N"): if HexMap.dist(o, c) <= 2: guard += 1
			var way := _shore(w, P.ways, c, [], side)
			if way < 0: continue
			var s := (60.0 if t.side == foe else 42.0) + w.town_income(t) + (30 if t.cap else 0) - 22 * guard - 15 * War._i(w.bld(t).get("walls", 0)) - 100 * float(P.ways[way].loss) - 8 * int(P.ways[way].turns)
			if s > bs: bs = s; best_t = t; best_p = P
	if best_t.is_empty(): return 0
	var n := 0
	var used := []
	for u: Unit in best_p.men:
		if n >= most: break
		var to := _shore(w, best_p.ways, w.cell(best_t), used, side)
		if to < 0 or not embark(w, u, to, best_p.ways[to]): break
		used.append(to)
		n += 1
	if n and side == "B":
		b.emit("banner", {"text": "Sails off the coast", "sub": "%d compan%s at sea, making for %s" % [n, "ies" if n > 1 else "y", best_t.name], "kind": "red"})
		b.log_chron("The lookouts count the ships of %d compan%s making for %s." % [n, "ies" if n > 1 else "y", best_t.name], "foe")
	return n

const BESIDE := 2         ## how near a town a raid is put ashore

## the best landing beside a town
static func _shore(w: War, ways: Dictionary, c: Cell, used: Array, side: String) -> int:
	var best := -1
	var bs := 1e9
	for i: int in ways:
		var h: Cell = w.battle.map.cells[i]
		var d := HexMap.dist(h, c)
		if d > BESIDE or i in used: continue
		var s := d * 2.0 + float(ways[i].loss) * 10 + int(ways[i].turns) * 2 + (6 if held_beach(w, h, side) else 0)
		if s < bs: bs = s; best = i
	return best
