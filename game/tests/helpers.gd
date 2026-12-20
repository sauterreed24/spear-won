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
