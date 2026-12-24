class_name Sea
extends RefCounted
## Armies by sea in War mode. A company in or beside one of its own coastal towns can take ship and come
## ashore anywhere the ships can reach. It spends at least a turn on the water where both sides can see it.
## Enemy towns the ships pass put out galleys, a beach with an enemy company beside it is hard to land on,
## and a company that has landed carries two turns of food and then needs a town. Some towns change this for whoever
## holds them (Gifts): nobody passes Messana, and the harbour of Panormus sends its ships out quicker and for nothing.

const SPEED := 8          ## hexes a turn
const PUNIC := 12         ## Carthage's ships
const TURNS := 2          ## the longest voyage
const NEAR := 3           ## closer than this and the men may as well walk
const GALLEY := 2         ## how far out a town's boats row
const BITE := 0.1         ## what one town's boats cost, and each level of its harbour again
const WORST := 0.4
const FOOD := 2
const FARE := {"cav": 30, "lcav": 30, "chariot": 40, "ele": 50, "siege": 50}

## what the voyage costs. Give the war as well for what it costs from here, since some ports sail free
static func fare(u: Unit, w: War = null) -> int:
	if w:
		var p := port(w, u)
		if _quick(w, u.side, p) or _sickle(w, u.side, p): return 0
	return int(FARE.get(u.cls, 20))

## the harbour of Panormus: one turn to anywhere the ships go
static func _quick(w: War, side: String, p: Dictionary) -> bool: return p.get("name", "") == "Panormus" and Gifts.has(w, side, "Panormus")
## the capital of a Macedon that landed at Drepana puts out in any weather
static func _sickle(w: War, side: String, p: Dictionary) -> bool: return p.get("cap", false) and Gifts.shore(w, side, "drepana")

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
	var p := port(w, u)
	if p.is_empty(): return "Stand in or beside one of your coastal towns"
	if w.battle.weather == "storm" and not _sickle(w, u.side, p): return "No captain will put out in a storm"
	if _ports_lost(w, u.side): return "He holds the ports. Take one of them back first"
	if w.battle.in_contact(u): return "The enemy is too close to load the ships"
	if _shut_in(w, u.side, w.cell(p)): return "Messana has shut the strait"
	if w.gold(u.side) < fare(u, w): return "Costs %s drachmae" % War.dr(fare(u, w))
	return ""

## his scheme for the coast came off, and he still has both ports. You take one back to sail again
static func _ports_lost(w: War, side: String) -> bool:
	var P: Dictionary = w.state.scheme.prize
	return side == "A" and str(P.get("kind", "")) == "coast" and P.get("targets", []).all(func(i: Variant) -> bool: return w.town_at(w.battle.map.cells[War._i(i)]).get("side", "") == "B")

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

## the water Messana shuts to this side's ships: {cell index: true}
static func _shut(w: War, side: String) -> Dictionary:
	var kept: Dictionary = w.memo.get_or_add("shut", {})
	if kept.has(side): return kept[side]
	var out := {}
	var foe := "B" if side == "A" else "A"
	if Gifts.has(w, foe, "Messana"):
		for h in w.battle.map.within(w.battle.map.cells[w.memo.on[foe].Messana], Gifts.STRAIT): if h.t == "sea": out[h.i] = true
	kept[side] = out
	return out

## no ship of this side can leave that town or reach it
static func _shut_in(w: War, side: String, home: Cell) -> bool:
	var shut := _shut(w, side)
	return shut.size() > 0 and not w.battle.map.neighbors(home).any(func(n: Cell) -> bool: return n.t == "sea" and not shut.has(n.i))

## the water a company at the harbour of `home` can reach: {best: {cell index: {c, len, prev}}, watched, beaches: {cell
## index: the sea hex its boats come in from}}. It's kept until a town changes, so each port is worked out once a turn
static func _water(w: War, side: String, home: Cell) -> Dictionary:
	var kept: Dictionary = w.memo.get_or_add("water", {})
	var key := [side, home.i]
	if not kept.has(key): kept[key] = _work_out(w, side, home)
	return kept[key]

static func _work_out(w: War, side: String, home: Cell) -> Dictionary:
	var map := w.battle.map
	var watched := _watched(w, side)
	var shut := _shut(w, side)
	var reach := speed(w, side) * TURNS
	# the captains go round a watched shore when the way round is short. rings[c] holds the hexes that cost c to reach
	var best := {}
	var rings: Array = []
	for n in map.neighbors(home):
		if n.t == "sea" and not shut.has(n.i): _row(best, rings, n, -1, 1 + (WATCHED if watched.has(n.i) else 0), 1)
	var c := 0
	while c < rings.size():
		var at := 0
		while at < rings[c].size():
			var cur: Cell = rings[c][at]
			at += 1
			var e: Dictionary = best[cur.i]
			if e.c != c or e.len >= reach: continue
			for n in map.neighbors(cur):
				if n.t == "sea" and not shut.has(n.i): _row(best, rings, n, cur.i, c + 1 + (WATCHED if watched.has(n.i) else 0), e.len + 1)
		c += 1
	var beaches := {}
	for h: Cell in _coast(w):
		var from := -1
		for n in map.neighbors(h):
			if n.t == "sea" and best.has(n.i) and (from < 0 or best[n.i].c < best[from].c): from = n.i
		if from >= 0: beaches[h.i] = from
	return {"best": best, "watched": watched, "beaches": beaches}

## every hex of shore a boat could be run up on, in the order of the map
static func _coast(w: War) -> Array:
	if not w.memo.has("coast"): w.memo.coast = w.battle.map.cells.filter(func(h: Cell) -> bool: return h.cost() < 99 and w.is_coast(h))
	return w.memo.coast

## everywhere a company can be put ashore: cell index -> {path, turns, loss, towns}. `only`, if given, is the cells to look
## at: his captains care about the shore by a town and no other. `water` is _water()'s answer, if the caller has it already
static func landings(w: War, u: Unit, only: Variant = null, water := {}) -> Dictionary:
	var out := {}
	var p := port(w, u)
	if p.is_empty(): return out
	var map := w.battle.map
	var home := w.cell(p)
	if water.is_empty(): water = _water(w, u.side, home)
	var best: Dictionary = water.best
	var watched: Dictionary = water.watched
	var quick := _quick(w, u.side, p)
	for h: Cell in _coast(w) if only == null else only:
		if not water.beaches.has(h.i) or h.t == "town" or HexMap.dist(h, home) <= NEAR or w.battle.unit_at(h): continue
		var path := []
		var seen := []
		var x: int = water.beaches[h.i]
		while x >= 0:
			path.append(x)
			if watched.has(x): for t: int in watched[x]: if not t in seen: seen.append(t)
			x = best[x].prev
		path.reverse()
		out[h.i] = {"path": path, "turns": 1 if quick else ceili(path.size() / float(speed(w, u.side))), "loss": _bite(w, seen), "towns": seen}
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
	w.state.gold[u.side] = w.gold(u.side) - fare(u, w)
	u.acted = true
	u.goal_q = -9999; u.goal_r = -9999
	var home := port(w, u)
	var from: String = home.name
	b.occ.erase(b.hex_of(u).i)
	b.units.erase(u)
	if not w.state.has("ships"): w.state.ships = []
	var s := {"id": u.id, "side": u.side, "unit": u.to_dict(), "path": way.path, "turns": way.turns, "left": way.turns, "to": to, "loss": way.loss, "towns": way.towns, "late": false,
		"calm": _sickle(w, u.side, home)}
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
	var wind: Array = ships(w, side).filter(func(s: Dictionary) -> bool: return s.get("wind", false))
	if wind.size(): _second_wind(w, side, wind)
	for s: Dictionary in ships(w, side):
		if s.get("wind", false): continue
		if b.weather == "storm" and not s.late and not s.get("calm", false):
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
	elif _under_solus(w, u):
		u.acted = true
		b.text(u, "Solus saw them coming", "warn")
		b.log_chron("The lookouts at Solus saw %s coming in. They can't act this turn." % b.chron_name(u), "bad" if mine else "good")
	return true

static func _under_solus(w: War, u: Unit) -> bool:
	var foe := "B" if u.side == "A" else "A"
	return Gifts.has(w, foe, "Solus") and HexMap.dist(u, w.battle.map.cells[w.memo.on[foe].Solus]) <= Gifts.HEADLAND

## landed companies live off the ships' bread for two turns
static func fed(w: War, u: Unit) -> bool: return War._i(w.state.get("fed", {}).get(str(u.id), 0)) >= w.battle.turn

# ------------------------------------------------------------------ the computer goes to sea

## companies that come by sea for a side's second wind, making for its town at `port`: [[kind, level], ...]. The other side
## has a whole turn to see the sails. They come in with the side's own turn: at the capital, or when an enemy stands beside
## it at the next own port, and when there's an enemy beside every one of them they turn back and are lost
static func reinforce(w: War, side: String, kinds: Array, port_i: int) -> void:
	var b := w.battle
	var path := _from_afar(w, side, b.map.cells[port_i])
	var out: Cell = b.map.cells[path[0]]
	var left := 1 if (b.phase == "player") == (side == "A") else 2
	for k: Array in kinds:
		# made up as any company is, and then nobody has seen it yet
		var u := b.mk_unit(str(k[0]), side, out.q, out.r, {"lvl": War._i(k[1]), "fac": w.fac_of(side)})
		b.occ.erase(out.i)
		b.units.erase(u)
		b.events.pop_back()
		w.state.get_or_add("ships", []).append({"id": u.id, "side": side, "unit": u.to_dict(), "path": path, "turns": left, "left": left, "to": port_i, "loss": 0.0, "towns": [], "late": false, "wind": true})
		b.emit("sail", {"id": u.id})
	b.emit("sails", {"i": port_i, "what": "wind"})

## the way in to a town from the edge of the map, round any water that's shut: cell indexes, the edge first
static func _from_afar(w: War, side: String, to: Cell) -> Array:
	var map := w.battle.map
	var shut := _shut(w, side)
	var next := {}
	var todo: Array[Cell] = []
	for pass_n in 2:
		# a port that is shut in is still where they were making for: they stand off it
		for n in map.neighbors(to): if n.t == "sea" and (pass_n or not shut.has(n.i)): next[n.i] = -1; todo.append(n)
		if todo.size(): break
	var at := 0
	while at < todo.size():
		var cur := todo[at]
		at += 1
		if cur.col == 0 or cur.row == 0 or cur.col == map.cols - 1 or cur.row == map.rows - 1:
			var path := []
			var x := cur.i
			while x >= 0: path.append(x); x = next[x]
			return path
		for n in map.neighbors(cur):
			if n.t == "sea" and not next.has(n.i) and not shut.has(n.i): next[n.i] = cur.i; todo.append(n)
	return [todo[0].i] if todo.size() else [0]

## where the second wind can come in now: the capital first, then the port nearest the one they were making for. {} for none
static func _open_port(w: War, side: String, wanted: Cell) -> Dictionary:
	var ports: Array = w.towns_of(side).filter(func(t: Dictionary) -> bool:
		var c := w.cell(t)
		var o := w.battle.unit_at(c)
		return w.is_coast(c) and t.siege.is_empty() and not _shut_in(w, side, c) and held_beach(w, c, side) == null and (o == null or o.side == side) and w.battle.free_near(c) != null)
	ports.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x.cap != y.cap: return x.cap
		return HexMap.dist(w.cell(x), wanted) < HexMap.dist(w.cell(y), wanted))
	return ports[0] if ports.size() else {}

static func _second_wind(w: War, side: String, coming: Array) -> void:
	var b := w.battle
	var mine := side == "A"
	var at := {}
	for s: Dictionary in coming:
		s.left = War._i(s.left) - 1
		if s.left > 0: b.emit("sail", {"id": War._i(s.id)}); continue
		var t := _open_port(w, side, b.map.cells[War._i(s.to)])
		w.state.ships.erase(s)
		if t.is_empty():
			b.emit("sail", {"id": War._i(s.id)})
			b.log_chron("Every port had an enemy beside it. %s turned back, and they won't try again." % str(s.unit.name), "bad" if mine else "good")
			continue
		var h := b.free_near(w.cell(t))
		var u := Unit.from_dict(s.unit)
		u.q = h.q; u.r = h.r
		b.units.append(u)
		b.occ[h.i] = u
		at[t.name] = at.get(t.name, 0) + 1
		b.emit("ashore", b.unit_view(u))
	for n: String in at:
		b.log_chron("%d compan%s landed at %s to join %s." % [at[n], "ies" if at[n] > 1 else "y", n, "you" if mine else War.FAC[w.fac_of(side)].n], "good" if mine else "bad")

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
			_water(w, side, w.cell(p))
			if side == "B": await b._breath()
			by_port[p.name] = {"town": p, "men": [], "ways": landings(w, u, beaches.values())}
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
