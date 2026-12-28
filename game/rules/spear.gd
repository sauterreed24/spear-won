class_name KingSpear
extends RefCounted
## The King's Spear: the rule the game is named for. Before turn 1 it is thrown ahead of our line. Whoever gets to
## it first gains by it, and the farther it was thrown the more there is to gain and the harder it is to hold.
## The state is Battle.spear: {on, i: cell index (-1 not thrown yet), own: "" / "A" / "B", d: how far it was
## thrown, left: throws after this one, won: has this throw paid out yet}

const NEAR := 2                 ## the shortest throw
const FAR := 6                  ## and the longest
const LIFT := 20                ## morale the whole army gains when a company of ours reaches it
const DROP := 20                ## and loses when an enemy company ends its turn on it
const ROUND := 2                ## how far from it our companies fight better while it is ours
const HARD := 1.15              ## and how much better
const PER := 2                  ## one momentum for every so many hexes it was thrown
const FOE_MAX := 6
const AGAIN := 2                ## what the enemy general pays to send a company in a second time

static func fresh() -> Dictionary: return {"on": true, "i": -1, "own": "", "d": 0, "left": 1, "won": false}

## a save's numbers come back as fractions
static func tidy(s: Dictionary) -> Dictionary:
	if s.is_empty(): return {}
	return {"on": bool(s.get("on", false)), "i": int(s.get("i", -1)), "own": str(s.get("own", "")), "d": int(s.get("d", 0)),
		"left": int(s.get("left", 0)), "won": bool(s.get("won", false))}

static func on(b: Battle) -> bool: return bool(b.spear.get("on", false))
static func thrown(b: Battle) -> bool: return on(b) and int(b.spear.i) >= 0
static func cell(b: Battle) -> Cell: return b.map.cells[int(b.spear.i)] if thrown(b) else null
static func ours(b: Battle) -> bool: return thrown(b) and b.spear.own == "A"
static func momentum(d: int) -> int: return d / PER
static func whose(b: Battle) -> String: return "The king" if b.mode == "story" and King.unit(b) else b.hero_name

## the companies that can take it: the king threw it for them, and the generals have other work
static func fetches(u: Unit) -> bool:
	return u != null and u.alive() and not u.routed and not u.hero and not u.king and u.cls != "siege"

static func _lands(b: Battle, h: Cell) -> bool:
	return not h.edge and h.cost() < 99 and not h.water() and h.t != "gate" and h.t != "wall" and b.unit_at(h) == null

# ------------------------------------------------------------------ throwing it

## where it can be thrown before the first turn: cell index -> how far that is ahead of our line
static func zone(b: Battle) -> Dictionary:
	var out := {}
	var mine: Array[Unit] = []
	var foes: Array[Unit] = []
	for u in b.units:
		if not u.alive(): continue
		if u.side == "A" and not u.ally: mine.append(u)
		elif u.side == "B": foes.append(u)
	if mine.is_empty() or foes.is_empty(): return out
	var mid := Vector2.ZERO
	for f in foes: mid += Vector2(b.hex_of(f).col, b.hex_of(f).row)
	mid /= foes.size()
	var goal := b.map.at(roundi(mid.x), roundi(mid.y))
	var walk := _reach(b, mine)
	for h in b.map.cells:
		if not walk.has(h.i) or not _lands(b, h): continue
		var d := 99
		var ahead := false
		for u in mine:
			var x := HexMap.dist(h, u)
			d = mini(d, x)
		if d < NEAR or d > FAR: continue
		for u in mine:
			if HexMap.dist(h, u) == d and HexMap.dist(h, goal) < HexMap.dist(u, goal): ahead = true; break
		if ahead: out[h.i] = d
	return out

## ground a man of ours can walk to without going through a gate that is still shut
static func _reach(b: Battle, mine: Array[Unit]) -> Dictionary:
	var seen := {}
	var open: Array[Cell] = []
	for u in mine:
		var h := b.hex_of(u)
		if not seen.has(h.i): seen[h.i] = true; open.append(h)
	while open.size():
		var c: Cell = open.pop_back()
		for n in b.map.neighbors(c):
			if seen.has(n.i) or n.edge or n.cost() >= 99 or (n.has_gate() and n.gate_side != "A"): continue
			seen[n.i] = true
			open.append(n)
	return seen

## how many enemy companies could be standing on that hex, or next to it, after their first turn
static func risk(b: Battle, h: Cell) -> int:
	var n := 0
	for u in b.units:
		if not u.alive() or u.side != "B" or u.routed or u.ai == "watch" or u.guard: continue
		for k: int in b.move_range(u):
			if HexMap.dist(b.map.cells[k], h) <= 1: n += 1; break
	return n

static func throw_at(b: Battle, h: Cell) -> bool:
	if not on(b) or thrown(b) or b.turn_started or h == null: return false
	var z := zone(b)
	if not z.has(h.i): return false
	_land(b, h, int(z[h.i]), b.hero_of("A"))
	b.log_chron("%s threw the spear %d hexes ahead of the line." % [whose(b), int(z[h.i])], "gold")
	return true

## the farthest throw our line can still reach first: what the bot does, and what happens when nobody chooses
static func pick(b: Battle, want := 4) -> Cell:
	var best: Cell = null
	var bs := -1e9
	var z := zone(b)
	for i: int in z:
		var h: Cell = b.map.cells[i]
		var s := -absf(int(z[i]) - want) * 3.0 - risk(b, h) * 2.0 + b.terr_def(h, b.hero_of("A")) * 6.0
		var near := 99
		for u in b.side_units("A"): if fetches(u) and not u.ally: near = mini(near, HexMap.dist(h, u))
		s -= near * 0.5
		if s > bs: bs = s; best = h
	return best

## call when the first turn begins: nobody chose, so the throw is a middling one. No room for it at all, no spear
static func settle(b: Battle) -> void:
	if not on(b) or thrown(b): return
	var h := pick(b)
	if h: _land(b, h, int(zone(b)[h.i]), b.hero_of("A"))
	else: b.spear.on = false

static func _land(b: Battle, h: Cell, d: int, by: Unit) -> void:
	b.spear.i = h.i; b.spear.own = ""; b.spear.d = d; b.spear.won = false
	b.emit("spear", {"what": "thrown", "i": h.i, "d": d, "by": by.id if by else 0})

## the second throw: a company of ours standing at the spear sends it on
static func again_cells(b: Battle) -> Array[Cell]:
	var out: Array[Cell] = []
	var from := cell(b)
	if from == null: return out
	var foes := b.side_units("B")
	if foes.is_empty(): return out
	var here := b.nearest_dist(from, foes)
	var walk := _reach(b, [b.unit_at(from)] as Array[Unit])
	for h in b.map.within(from, FAR):
		var d := HexMap.dist(from, h)
		if d < NEAR or not walk.has(h.i) or not _lands(b, h) or b.nearest_dist(h, foes) >= here: continue
		out.append(h)
	return out

static func why_not_again(b: Battle, u: Unit) -> String:
	if not ours(b) or int(b.spear.left) <= 0 or b.unit_at(cell(b)) != u: return "no"
	return "" if again_cells(b).size() else "There's no open ground ahead of it"

static func throw_again(b: Battle, u: Unit, h: Cell) -> bool:
	if b.phase != "player" or b.over or why_not_again(b, u) != "" or not h in again_cells(b): return false
	var d := HexMap.dist(cell(b), h)
	b.spear.left = int(b.spear.left) - 1
	_land(b, h, d, u)
	b.log_chron("%s pulled the spear out and threw it on, %d hexes." % [u.name, d], "gold")
	return true

# ------------------------------------------------------------------ winning it and losing it

## a company standing at it stays there when it has no orders
static func holds(b: Battle, u: Unit) -> bool: return thrown(b) and b.hex_of(u).i == int(b.spear.i)

## a march ended here, or a step forward. The first to reach it has to be one of the companies: it was thrown for
## them. Anybody of ours can take it back from the enemy
static func on_move(b: Battle, u: Unit) -> void:
	if not Rivals.obeys(b, u): return      # nor does a marshal's man pull it out of the ground
	if not thrown(b) or u.side != "A" or b.spear.own == "A" or not u.alive() or u.routed or b.hex_of(u).i != int(b.spear.i): return
	var back: bool = b.spear.own == "B"
	if not back and not fetches(u):
		b.text(u, "It was thrown for the companies", "warn")
		return
	b.spear.own = "A"
	for o in b.side_units("A"): o.mor = maxf(o.mor, minf(o.mor_max + LIFT, o.mor + LIFT))
	var got := 0
	if not b.spear.won:
		got = mini(6 - b.mom, momentum(int(b.spear.d)))
		b.mom += got
		b.spear.won = true
		Rivals.reached_spear(b, u)
	b.emit("spear", {"what": "won", "i": int(b.spear.i), "by": u.id, "mom": got, "back": back, "d": int(b.spear.d)})
	b.log_chron("%s %s the spear. The whole army took heart." % [u.name, "won back" if back else "reached"], "gold")

## the enemy's turn is over: does one of his companies hold it?
static func foe_holds(b: Battle) -> void:
	if not thrown(b) or b.spear.own == "B": return
	var u := b.unit_at(cell(b))
	if u == null or u.side != "B" or u.routed or not u.alive() or Bolting.out_of_hand(b, u): return
	b.spear.own = "B"
	for o in b.side_units("A"): o.mor = maxf(1.0 if o.mor > 0 else o.mor, o.mor - DROP)
	var got := 0
	if not b.spear.won:
		got = momentum(int(b.spear.d))
		b.foe_mom = mini(FOE_MAX, b.foe_mom + got)
		b.spear.won = true
	b.emit("spear", {"what": "lost", "i": int(b.spear.i), "by": u.id, "mom": got, "d": int(b.spear.d)})
	b.log_chron("%s took the spear. Our men saw it go." % b.chron_name(u), "bad")

## would going to that hex take the men who stand at our spear away from it
static func leaves(b: Battle, u: Unit, to: Cell) -> bool:
	return u != null and to != null and u.side == "A" and ours(b) and b.hex_of(u) == cell(b) and to != cell(b)

## how many of his companies could march onto it next turn if nobody stood there
static func takers(b: Battle) -> int:
	if not thrown(b): return 0
	var c := cell(b)
	var o := b.unit_at(c)
	b.occ.erase(c.i)
	var n := b.side_units("B").filter(func(u: Unit) -> bool:
		return fetches(u) and u.boss == "" and u.ai != "watch" and u.bolt != 1 and not u.duped and not Plan.caught(b, u) and b.move_range(u).has(c.i)).size()
	if o: b.occ[c.i] = o
	return n

## is this company fighting round a spear that is ours?
static func stands_by(b: Battle, u: Unit, h: Cell = null) -> bool:
	return u != null and u.side == "A" and ours(b) and HexMap.dist(h if h else b.hex_of(u), cell(b)) <= ROUND

# ------------------------------------------------------------------ both sides go for it

## what a hex is worth to a company choosing where to fight from
static func pull(b: Battle, u: Unit, h: Cell) -> float:
	if not thrown(b) or u.side == "N": return 0.0
	var s := 0.0
	if h.i == int(b.spear.i) and fetches(u):
		if b.spear.own != u.side: s += 34.0 if not b.spear.won else 26.0
		else: s += 8.0
	if u.side == "A" and b.spear.own == "A" and HexMap.dist(h, cell(b)) <= ROUND: s += 4.0
	return s

## the two companies nearest to it make for it when they have nobody to strike
static func party(b: Battle, u: Unit) -> bool:
	if not thrown(b) or b.spear.own == u.side or not fetches(u) or u.boss != "" or u.cls == "missile" or u.guard or u.ai != "" or (b.scenario and b.scenario.draws(u)): return false
	var c := cell(b)
	var mine := HexMap.dist(u, c)
	if mine > 12: return false
	var nearer := 0
	for o in b.side_units(u.side):
		if o != u and o.wing == "" and fetches(o) and o.boss == "" and o.cls != "missile" and not o.guard and HexMap.dist(o, c) < mine: nearer += 1
	return nearer < 2

## a company of the party that can get there and has no better fight makes for it
static func goes(b: Battle, u: Unit, P: Dictionary) -> bool:
	if not party(b, u): return false
	var c := cell(b)
	if not P.rg.has(c.i) or b.hex_of(u) == c or b.falling.has(c.i): return false
	if P.best and P.best.h == c: return false       # it is going anyway, and has someone to strike from there
	return not (P.best and P.best.has("t") and b.forecast(u, P.best.t, P.best.h).kill_p > 0.6)

## and whom it would strike from there: {h, t}, or null
static func blow(b: Battle, u: Unit, P: Dictionary):
	var c := cell(b)
	var best = null
	var bs := 0.0
	for t in b.targets_from(u, c, P.foes):
		var f := b.forecast(u, t, c)
		var s: float = f.a.dmg + f.kill_p * 60 - (f.c.dmg * 0.8 if f.c else 0.0)
		if s > bs: bs = s; best = {"h": c, "t": t}
	return best

## it walks onto it and strikes from there if it can. Returns true when it has gone
static func go(b: Battle, u: Unit, P: Dictionary) -> bool:
	if not goes(b, u, P): return false
	b.move_unit(u, cell(b), P.rg)
	if not u.alive() or b.over: return true
	var t = blow(b, u, P)
	if t: b.attack(u, t.t)
	return true

## War only, until R21: the enemy general spends what the spear gave him and a company goes in a second time
static func foe_spends(b: Battle, done: Array) -> void:
	if b.foe_mom < AGAIN or b.over: return
	var g: Unit = null
	for u in b.side_units("B"): if u.boss != "": g = u; break
	if g == null: return
	var best: Unit = null
	var bs := 0.0
	for u: Unit in done:
		if not u.alive() or u.routed or u.boss != "" or u.cls == "siege" or u.fat >= 80 or u.guard or u.ai != "": continue
		var here := b.hex_of(u)
		for t in b.targets_from(u, here):
			var f := b.forecast(u, t, here)
			var s: float = f.a.dmg + f.kill_p * 50 - (f.c.dmg if f.c else 0.0)
			if s > bs: bs = s; best = u
	if best == null: return
	b.foe_mom -= AGAIN
	b.emit("banner", {"text": "%s sends them in again" % g.name, "sub": "%s. He paid for it with the momentum he took" % best.name, "kind": "red"})
	b.log_chron("%s sent %s in a second time." % [g.name, best.name], "bad")
	best.acted = false
	b.ai_unit(best, "advance")
