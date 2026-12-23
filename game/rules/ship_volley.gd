class_name ShipVolley
extends RefCounted
## Cape Hermaeum: the catapults on the ships. At the Jaxartes in 329 Alexander's engines shot across the water to clear
## the far bank before anyone crossed.
##
## Six volleys, one a turn. We choose a hex near the water, his turn passes, and the stones come down as ours begins, on
## whoever is there. Everyone can see where they'll land, so his men keep off it if they can. That is the choice: a hex
## somebody can't get off, or a road he won't use.
##
## scenario.state.ships: {left: volleys, mark: cell index or -1}. Battle.falling is worked out from it.

const VOLLEYS := 6
const REACH := 6               ## hexes from the water
const HIT := 40
const ROUND := 20              ## on the six hexes round it

static func fresh() -> Dictionary: return {"left": VOLLEYS, "mark": -1}
## War mode keeps its fleets under the same name, in a list
static func of(b: Battle) -> Dictionary:
	var s: Variant = b.scenario.state.get("ships") if b.scenario else null
	return s if s is Dictionary else {}
static func on(b: Battle) -> bool: return not of(b).is_empty()
static func left(b: Battle) -> int: return int(of(b).get("left", 0))
static func marked(b: Battle) -> Cell:
	var i := int(of(b).get("mark", -1))
	return b.map.cells[i] if i >= 0 else null

## after loading, and whenever the mark moves
static func settle(b: Battle) -> void:
	b.falling = {}
	if not on(b): return
	var s := of(b)
	s.left = int(s.left); s.mark = int(s.mark)
	var c := marked(b)
	if c: b.falling = strength(b, c)

## what comes down on each hex: cell index -> strength lost
static func strength(b: Battle, c: Cell) -> Dictionary:
	var out := {}
	for n in b.map.within(c, 1): out[n.i] = HIT if n == c else ROUND
	return out

## the hexes they can reach
static func zone(b: Battle) -> Dictionary:
	var out := {}
	if not on(b): return out
	for w in b.map.cells:
		if w.t != "sea": continue
		for c in b.map.within(w, REACH): if c.t != "sea": out[c.i] = true
	return out

static func why_not(b: Battle, c: Cell = null) -> String:
	if not on(b): return "There are no ships here"
	if b.phase != "player" or b.over or Pursuit.on(b): return "Not now"
	if left(b) <= 0: return "They've nothing left to shoot"
	if c and not zone(b).has(c.i): return "Too far from the water"
	return ""

## choose where the next one lands, or move it. It costs no command, and it can be changed until the turn ends
static func mark(b: Battle, c: Cell) -> bool:
	if c == null or why_not(b, c) != "": return false
	of(b).mark = c.i
	settle(b)
	b.emit("volley", {"what": "mark", "i": c.i, "left": left(b)})
	return true

static func unmark(b: Battle) -> void:
	if marked(b) == null or b.phase != "player": return
	of(b).mark = -1
	settle(b)
	b.emit("volley", {"what": "off", "i": -1, "left": left(b)})

## who would be hit if nobody moved: [{id, dmg, dies}], ours as well as his
static func forecast(b: Battle, c: Cell) -> Array:
	var out := []
	var on_it := strength(b, c)
	for n in b.map.within(c, 1):
		var u := b.unit_at(n)
		if u and u.alive(): out.append({"id": u.id, "dmg": on_it[n.i], "dies": u.hp <= on_it[n.i]})
	return out

static func words(b: Battle) -> String:
	return "%d left. It lands as your next turn begins. %d strength on that hex and %d on the hexes round it, ours too. His men will keep off it if they can." % [left(b), HIT, ROUND]

## our turn begins, and it lands
static func fall(b: Battle) -> void:
	var c := marked(b)
	if c == null: return
	var s := of(b)
	s.left = left(b) - 1
	s.mark = -1
	b.falling = {}
	# men hiding under it don't stay hidden
	if b.map.within(c, 1).any(func(n: Cell) -> bool: return b.lair.has(n.i)): Plan.found(b)
	var hits := forecast(b, c)
	b.emit("volley", {"what": "fall", "i": c.i, "left": left(b), "ids": hits.map(func(x: Dictionary) -> int: return x.id)})
	b.log_chron("The stones from the ships came down%s." % ("" if hits.size() else " on empty ground"), "gold" if hits.size() else "")
	for x: Dictionary in hits:
		var u := b.unit_by_id(x.id)
		if not u.alive(): continue
		b.apply_damage(u, x.dmg, null)
		b.emit("hurt", {"id": u.id, "dmg": x.dmg, "hp": u.hp, "why": "ships"})
	b.check_boss_phases()

## men told to stay where they are don't stay under the stones: the nearest hex that is out of it
static func step_off(b: Battle, u: Unit) -> void:
	var here := b.hex_of(u)
	if not b.falling.has(here.i) or u.boss != "" or u.cls == "siege" or Plan.caught(b, u): return
	var rg := b.move_range(u)
	var best := here
	var bs := INF
	for i: int in rg:
		var c: Cell = rg[i].h
		var s := b.peril(u, c) * 10.0 + HexMap.dist(c, here) * 3.0 + int(rg[i].c) * 0.1 - b.terr_def(c, u) * 4.0
		if s < bs: bs = s; best = c
	if best != here: b.move_unit(u, best, rg)

# ------------------------------------------------------------------ the bot

## when its companies have moved: where his men stand thickest and can't all get away, and none of ours do
static func bot_marks(b: Battle) -> void:
	if why_not(b) != "": return
	var can_go := {}
	for u in b.side_units("B"): can_go[u.id] = b.in_contact(u) or u.cls == "missile"
	var best: Cell = null
	var bs := 12.0
	var plan := Plan.look(b)
	for i: int in zone(b):
		var c: Cell = b.map.cells[i]
		var s := 0.0
		for x: Dictionary in forecast(b, c):
			var u := b.unit_by_id(x.id)
			if u.side == "A": s -= x.dmg * (3.0 if u.hero or u.king else 1.5)
			else: s += minf(x.dmg, u.hp) * (0.9 if can_go[u.id] else 0.4) + (15.0 if x.dies else 0.0)
		# trees he can't stop looking at
		if plan and plan.t == "forest" and HexMap.dist(plan, c) <= 1: s += 30.0
		if s > bs: bs = s; best = c
	if best: mark(b, best)
