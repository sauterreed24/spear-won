class_name FieldGround
## Open ground in the middle of a war for the tests of its fields and pursuits: a wide level place with nobody on it.

## a war with nobody left on the island but the militia of far towns, and the ground round `mid(b)` made level
static func war(foe := "car", pfac := "mac", seed_v := 7) -> Battle:
	var b := War.create(pfac, foe, "l", 1.0, seed_v)
	b.start()
	b.events.clear()
	var w := b.scenario as War
	for u in b.units.duplicate(): if u.side != "N" or HexMap.dist(u, mid(b)) < 9: b.occ.erase(b.hex_of(u).i); b.units.erase(u)
	for c in b.map.within(mid(b), 8): if c.t != "town" and not c.edge: c.t = "plain"
	w.sync_rows()
	w.state.gold = {"A": 500, "B": 300}
	return b

## the hex with the most land round it that is well away from every town
static func mid(b: Battle) -> Cell:
	if b.has_meta("mid"): return b.map.cells[b.get_meta("mid")]
	var best: Cell = null
	var bs := -1
	for c in b.map.cells:
		if c.t == "sea" or c.edge: continue
		if (b.scenario as War).state.towns.any(func(t: Dictionary) -> bool: return HexMap.dist((b.scenario as War).cell(t), c) < 3): continue
		var n := b.map.within(c, 7).filter(func(x: Cell) -> bool: return x.t not in ["sea", "town"] and not x.edge).size()
		if n > bs: bs = n; best = c
	b.set_meta("mid", best.i)
	return best

## a company so many hexes east and south of the middle. It faces the other side's half
static func put(b: Battle, side: String, dq: int, dr: int, kind := "hoplite", o := {}) -> Unit:
	var m := mid(b)
	var c := b.map.hex_at(m.q + dq, m.r + dr)
	assert(c != null and b.unit_at(c) == null, "somewhere to stand")
	var u := b.mk_unit(kind, side, c.q, c.r, {"fac": (b.scenario as War).fac_of(side)}.merged(o))
	u.order = "hold"
	return u

## two lines facing each other a hex apart, n and m companies long: [[ours], [theirs]]
static func lines(b: Battle, n: int, m: int, kind_a := "hoplite", kind_b := "hoplite", dq := 0) -> Array:
	var ours: Array[Unit] = []
	var theirs: Array[Unit] = []
	for i in n: ours.append(put(b, "A", dq + i - n / 2, 1, kind_a))
	for i in m: theirs.append(put(b, "B", dq + i - m / 2, 0, kind_b))
	for u in ours: u.facing = HexMap.dir_to(b.hex_of(u), b.map.hex_at(u.q, u.r - 1))
	for u in theirs: u.facing = HexMap.dir_to(b.hex_of(u), b.map.hex_at(u.q, u.r + 1))
	return [ours, theirs]

## somebody of theirs on the other side of the island
static func far(b: Battle, side: String) -> Unit:
	var m := mid(b)
	for c in b.map.cells: if c.t == "plain" and HexMap.dist(c, m) > 9 and b.unit_at(c) == null:
		return b.mk_unit("hoplite", side, c.q, c.r, {"fac": (b.scenario as War).fac_of(side)})
	return null

## beside a hex, wherever there's room
static func beside(b: Battle, u: Unit, c: Cell) -> void:
	for n in b.map.neighbors(c): if b.unit_at(n) == null and n.cost() < 99: b.place_unit(u, n); return
	assert(false, "room beside it")

static func kill(b: Battle, u: Unit) -> void: b.apply_damage(u, u.hp + 1, null)
static func again(b: Battle) -> Battle:
	var c := Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	if b.has_meta("mid"): c.set_meta("mid", b.get_meta("mid"))
	return c
static func fields(b: Battle) -> Array: return b.scenario.state.fields
static func has(b: Battle, e: String, what := "") -> bool: return b.events.any(func(x: Dictionary) -> bool: return x.e == e and (what == "" or x.get("what", "") == what))
