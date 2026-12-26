class_name T
## Shared set-up for the tests.

static func beach(diff: float = 1.0, seed_value: int = 7) -> Battle:
	var camp := Campaign.create()
	var b := Chapters.make("beach").build(camp, diff, seed_value)
	b.auto = true
	b.start()
	b.events.clear()
	return b

## every rule the board must keep, whatever happens. Returns a list of problems (empty is good)
static func invariants(b: Battle) -> Array:
	var bad := []
	var seen := {}
	for u in b.units:
		if not u.alive(): continue
		var h := b.hex_of(u)
		if not h: bad.append("%s off the map at %d,%d" % [u.name, u.q, u.r]); continue
		if b.occ.get(h.i) != u: bad.append("occupancy mismatch at %d,%d for %s" % [h.q, h.r, u.name])
		if seen.has(h.i): bad.append("two units on %d,%d" % [h.q, h.r])
		seen[h.i] = u
		for k in ["hp", "mor", "fat"]:
			var v: float = u.get(k)
			if is_nan(v) or is_inf(v): bad.append("%s.%s = %s" % [u.name, k, v])
		if u.hp > u.maxhp + 0.01: bad.append("%s hp %s > %s" % [u.name, u.hp, u.maxhp])
		if u.fat < 0 or u.fat > 100: bad.append("%s fatigue %s" % [u.name, u.fat])
		if h.cost() >= 99 and h.t != "gate" and h.t != "wall": bad.append("%s on impassable %s" % [u.name, h.t])
	for i in b.occ:
		if not b.occ[i].alive(): bad.append("dead %s still holds hex %d" % [b.occ[i].name, i])
	if b.cp < 0: bad.append("command %d" % b.cp)
	if b.mom < 0 or b.mom > 6: bad.append("momentum %d" % b.mom)
	for k in b.sup:
		if b.sup[k] < 0: bad.append("supply %s = %s" % [k, b.sup[k]])
	return bad

## a War set up for the money checks: fixed buildings, a restless town, a besieged one, two treasury
## skills, and one company of every kind each side can raise
static func war_money(pfac: String, foe: String, diff: float) -> Battle:
	var b := War.create(pfac, foe, "m", diff, 1234)
	var w := b.scenario as War
	var A := w.cap_town("A")
	var Bc := w.cap_town("B")
	w.bld(A).market = 2; w.bld(A).harbour = 1; w.bld(A).forum = 1
	w.bld(Bc).market = 1
	var n := 0
	for t in w.state.towns:
		if t.side != "N": continue
		if n == 0: t.side = "A"; t.own = pfac; w.bld(t).hall = 3; t.unrest = 2
		elif n == 1: t.side = "B"; t.own = foe; w.bld(t).market = 1; t.siege = {"side": "A", "left": 1}
		elif n == 2: t.side = "A"; t.own = pfac; t.unrest = 1; t.siege = {"side": "B", "left": 2}
		n += 1
	b.skills = ["t1", "t5", "t4"]
	for side in ["A", "B"]:
		var fac := w.fac_of(side)
		for row in War.UNITS[fac]:
			var h := _free_cell_near(b, w.cap_cell(side))
			b.mk_unit(row[0], side, h.q, h.r, {"fac": fac})
	return b

## the nearest open land hex to `c`, however far
static func _free_cell_near(b: Battle, c: Cell) -> Cell:
	var best: Cell = null
	for h in b.map.cells:
		if h.cost() >= 99 or b.unit_at(h): continue
		if not best or HexMap.dist(h, c) < HexMap.dist(best, c): best = h
	return best

## put a company right beside a hex, whoever was standing there
static func put_beside(b: Battle, u: Unit, c: Cell) -> void:
	for n in b.map.neighbors(c):
		if n.cost() >= 99 or n.t == "town" or b.unit_at(n) == u: continue
		if b.unit_at(n): b.remove_unit(b.unit_at(n))
		b.place_unit(u, n)
		return
