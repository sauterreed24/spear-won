class_name Breakout
extends RefCounted
## What his general does when your army stands in every way out of his country. Before this he marched on the spot behind
## Messana for twenty turns with twenty companies.
##
## He is shut in when nobody in his main body can walk to a town that isn't his without going through your men. Then he puts
## a real force to sea, half of what he has and SAIL at most, for the softest town the ships can reach, and it goes on from
## there a town at a time. Whoever stays behind goes for the weakest place in your line, all of them together, as soon as
## they are a match for the men who hold it. Nobody else is left standing in the queue.
##
## War.state.scheme: shut: turns in a row he has been shut in, party: {ids: [companies that went by sea], town: cell index
## they're after}, burst: the turn everybody goes at your line, burst_at: the cell they go at.

const LEAST := 5           ## companies in the field before it's worth calling him shut in
const FROM := 3            ## not before this turn: until then nobody has gone anywhere
const SAIL := 6            ## the most that go by sea
const SAIL_LEAST := 3
const FIT := 0.5           ## a company with less of its men than this isn't sent
const ODDS := 1.0          ## times the strength of the men in the gap before he goes at them
const PATIENT := 3         ## and after this many turns of it he goes with less
const ODDS_LATE := 0.7
const MUCH := 3            ## this many of yours round a town of yours make it part of the wall
const GAP := 2             ## how near the weakest place your men count as holding it
const HAND := 7            ## how near it his must be to go at it
const FAR := 10            ## a party that has taken its town goes on to one this near

static func _s(w: War) -> Dictionary: return w.state.scheme

## is he shut in: {} when he isn't, else {wall: your companies in the way, front: the open cells beside them that he can
## get to, at: where his main body is}
static func shut_in(w: War) -> Dictionary:
	var b := w.battle
	if w.battle.turn < FROM or w.held("B") == 0: return {}
	var gone := party_ids(w)
	var L: Array = Scheme.packs(w, "B").filter(func(p: Array) -> bool: return not p.all(func(u: Unit) -> bool: return u.id in gone))
	if L.is_empty() or Scheme._field(w).filter(func(u: Unit) -> bool: return not u.id in gone).size() < LEAST: return {}
	var mid := Scheme.middle(w, L[0])
	var first: Unit = L[0][0]
	for u: Unit in L[0]: if HexMap.dist(u, mid) < HexMap.dist(first, mid): first = u
	var start := b.hex_of(first)
	var ours := {}
	var stop := {}
	for u in b.side_units("A"):
		if u.routed: continue
		ours[b.hex_of(u).i] = u
		if not w.state.broken.has(u.id): for n in b.map.neighbors(b.hex_of(u)): stop[n.i] = true
	var seen := {start.i: true}
	var todo: Array[Cell] = [start]
	var wall := {}
	var front := {}
	while todo.size():
		var c: Cell = todo.pop_back()
		for n in b.map.neighbors(c):
			if ours.has(n.i): wall[ours[n.i].id] = ours[n.i]; front[c.i] = c; continue
			if n.t == "town" and _open(w, n): return {}
			if seen.has(n.i) or n.edge or n.cost() >= 99: continue
			seen[n.i] = true
			if not stop.has(n.i) or c == start: todo.append(n)
			else:
				for x in b.map.neighbors(n):
					if ours.has(x.i): wall[ours[x.i].id] = ours[x.i]; front[n.i] = n
					elif x.t == "town" and not seen.has(x.i) and _open(w, x): return {}
	return {"wall": wall.values(), "front": front.values(), "at": start}

## a town he hasn't got and could have: free, or yours with hardly anybody by it
static func _open(w: War, c: Cell) -> bool:
	var t := w.town_at(c)
	if t.is_empty() or t.side == "B": return false
	return t.side == "N" or Scheme._near_us(w, c, GAP) < MUCH

static func party_ids(w: War) -> Array: return _s(w).get("party", {}).get("ids", [])
static func _afloat(w: War) -> bool:
	var ids := party_ids(w)
	return Sea.ships(w, "B").any(func(s: Dictionary) -> bool: return War._i(s.id) in ids)
static func on_land(w: War) -> Array:
	var ids := party_ids(w)
	return Scheme._field(w).filter(func(u: Unit) -> bool: return u.id in ids)
static func turns(w: War) -> int: return War._i(_s(w).get("shut", 0))

## his council has given everybody his place. If he's shut in, this changes some of them. A coroutine, as the rest of it is
static func turn(w: War) -> void:
	var S := _s(w)
	S.erase("burst")
	if Peace.truce(w) or not w.state.landing.is_empty(): S.erase("shut"); return
	_party_goes(w)
	await w.battle._breath()
	var x := shut_in(w)
	if x.is_empty(): S.erase("shut"); return
	S.shut = turns(w) + 1
	await _sail(w, x)
	await w.battle._breath()
	_break(w, x)

## half his men put to sea. Whoever is in a harbour goes now, and if there aren't enough of them the next go down to it
static func _sail(w: War, x: Dictionary) -> void:
	var b := w.battle
	var S := _s(w)
	if party_ids(w).size() or w.state.has("nosea"): return
	var busy := {}
	for c: Cell in x.front: var u := b.unit_at(c); if u and u.side == "B": busy[u.id] = true
	var men := Scheme._field(w).filter(func(u: Unit) -> bool: return u.hp >= u.maxhp * FIT and not busy.has(u.id) and not u.acted)
	var most := mini(SAIL, Scheme._field(w).size() / 2)
	if most < SAIL_LEAST: return
	var ports: Array = w.towns_of("B").filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)) and t.siege.is_empty() and not Sea._shut_in(w, "B", w.cell(t)))
	if ports.is_empty(): return
	var home := w.cell(Scheme._nearest(w, ports, x.at))
	# the capital's own garrison stays where it is
	var cap := w.cap_cell("B")
	men = men.filter(func(u: Unit) -> bool: return cap == null or b.hex_of(u) != cap)
	men.sort_custom(func(p: Unit, q: Unit) -> bool:
		var d := HexMap.dist(p, home) + (3 if p.cls in ["missile", "skirm"] else 0)
		var e := HexMap.dist(q, home) + (3 if q.cls in ["missile", "skirm"] else 0)
		return d < e or (d == e and p.id < q.id))
	var ready := men.filter(func(u: Unit) -> bool: return Sea.why_not(w, u) == "")
	if ready.size() >= SAIL_LEAST:
		var was := Sea.ships(w, "B").map(func(s: Dictionary) -> int: return War._i(s.id))
		await Sea.raid(w, "B", ready, most)
		var ids := []
		for s: Dictionary in Sea.ships(w, "B"): if not War._i(s.id) in was: ids.append(War._i(s.id))
		if ids.size():
			S.party = {"ids": ids, "town": -1}
			for id: int in ids: S.roles.erase(id); S.posts.erase(id)
			return
	# they come down to the ships for next turn
	var quay := b.map.within(home, 1).filter(func(c: Cell) -> bool: return c != home and c.cost() < 99 and not c.edge)
	var there := ready.size()
	for u: Unit in men:
		if u in ready or there >= most: continue
		var spot: Array = quay.filter(func(c: Cell) -> bool: return b.unit_at(c) == null)
		S.posts[u.id] = spot[0].i if spot.size() else home.i
		S.roles[u.id] = "garrison"
		if spot.size(): quay.erase(spot[0])
		there += 1

## everybody who is left at the weakest place in your line
static func _break(w: War, x: Dictionary) -> void:
	var b := w.battle
	var S := _s(w)
	var best: Unit = null
	var bs := 1e9
	for u: Unit in x.wall:
		# the more ways to get at him the better, and a man in a town or behind a river is the wrong one to start with
		var ways: int = x.front.filter(func(c: Cell) -> bool: return HexMap.dist(c, u) == 1).size()
		var s: float = held_by(w, b.hex_of(u)) * (1.0 + b.terr_def(b.hex_of(u), u)) / (1.0 + 0.35 * mini(ways, 3))
		if s < bs or (s == bs and u.id < best.id): bs = s; best = u
	if best == null: return
	var at := b.hex_of(best)
	var men := Scheme._field(w).filter(func(u: Unit) -> bool: return not u.id in party_ids(w) and HexMap.dist(u, at) <= HAND and u.hp >= u.maxhp * Scheme.SPENT)
	if Scheme._might(men) < held_by(w, at) * (ODDS if turns(w) < PATIENT else ODDS_LATE): return
	S.burst = b.turn
	S.burst_at = at.i

static func held_by(w: War, at: Cell) -> float:
	return Scheme._might(Scheme._ours(w).filter(func(u: Unit) -> bool: return HexMap.dist(u, at) <= GAP))

## is this one of the men who go at your line this turn
static func goes(w: War, u: Unit) -> bool:
	var S := _s(w)
	if War._i(S.get("burst", 0)) != w.battle.turn or u.boss != "" or u.id in party_ids(w): return false
	var at: Cell = w.battle.map.cells[War._i(S.burst_at)]
	var here := w.battle.hex_of(u)
	# (his seat isn't left empty for it)
	return HexMap.dist(u, at) <= HAND and not (here == w.cap_cell("B") and S.roles.get(u.id, "") == "garrison")

# ------------------------------------------------------------------ the men who went by sea

## once they are ashore they go for a town, take it, leave a company in it and go on to the next
static func _party_goes(w: War) -> void:
	var S := _s(w)
	if party_ids(w).is_empty(): return
	var men := on_land(w)
	var here := men.map(func(u: Unit) -> int: return u.id)
	if not _afloat(w): S.party.ids = here
	if men.is_empty():
		if not _afloat(w): S.erase("party")
		return
	var to: Cell = w.battle.map.cells[War._i(S.party.town)] if War._i(S.party.town) >= 0 else null
	if to == null or w.town_at(to).get("side", "") == "B": to = _next(w, men)
	if to == null: S.erase("party"); return
	S.party.town = to.i
	for u: Unit in men: S.roles[u.id] = "party"
	S.posts.merge(Scheme.places(w, men, to, true), true)

## the town they'd do best to go for from here, null when there's none near enough
static func _next(w: War, men: Array) -> Cell:
	var at := Scheme.middle(w, men)
	if at == null: return null
	var mine := Scheme._might(men)
	var best: Cell = null
	var bs := -1e9
	for t: Dictionary in w.state.towns:
		var c := w.cell(t)
		if t.side == "B" or HexMap.dist(c, at) > FAR: continue
		var held := held_by(w, c)
		if held > mine * Scheme.TOO_MANY: continue
		var s := w.town_worth("B", t) * 0.1 + (12.0 if t.side == "A" else 0.0) + (12.0 if t.cap else 0.0) - HexMap.dist(c, at) * 4.0 - Scheme._taking(w, t) * 4.0 - 20.0 * held / maxf(1.0, mine)
		if s > bs: bs = s; best = c
	return best
