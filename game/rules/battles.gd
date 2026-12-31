class_name Battles
extends RefCounted
## In War every fight between two armies (Fields) has a name, taken from the ground it's fought on, and the war remembers it: who was there, how many,
## and who held the field. The screen says the name as the first blow lands, and the last page counts them up.
## War.state.battles: [{id: field id, n: name, t: turn it began, at: cell index, A, B: companies at the start, won: "" / "A" / "B" / "none", end: turn}]

const SHORE := 1
const NTH := ["", "Second ", "Third ", "Fourth ", "Fifth ", "Sixth "]
const RIVER := ["Simeto", "Himera River", "Halycus", "Belice"]        ## in the order of War.RIVERS

static func all(w: War) -> Array:
	if not w.state.has("battles"): w.state.battles = []
	return w.state.battles
static func of(w: War, id: int) -> Dictionary:
	for x: Dictionary in all(w): if War._i(x.id) == id: return x
	return {}

## two armies have met (Fields.opened)
static func begin(b: Battle, f: Dictionary, at: Cell) -> Dictionary:
	var w := b.scenario as War
	var n := place(w, at)
	var had := all(w).filter(func(x: Dictionary) -> bool: return str(x.n).trim_prefix("The ").ends_with("Battle " + n)).size()
	var x := {"id": f.id, "n": "The %sBattle %s" % [NTH[mini(had, NTH.size() - 1)], n], "t": b.turn, "at": at.i, "A": Fields.came(f, "A"), "B": Fields.came(f, "B"), "won": "", "end": 0}
	all(w).append(x)
	b.log_chron("%s has begun, %d of our companies against %d." % [x.n, x.A, x.B], "gold")
	return x

## "of Himera", "on the Simeto", "under the walls of Akragas"
static func place(w: War, c: Cell) -> String:
	var t := {}
	var far := 99
	for x: Dictionary in w.state.towns:
		var d := HexMap.dist(c, w.cell(x))
		if d < far: far = d; t = x
	if t.is_empty(): return "of the Camp"
	if far <= 1 and War._i(w.bld(t).get("walls", 0)) > 0: return "under the Walls of %s" % t.name
	if far <= 2: return "of %s" % t.name
	var r := _river(w, c)
	if r != "": return "on the %s" % r
	if w.battle.map.within(c, SHORE).any(func(x: Cell) -> bool: return x.t == "sea"): return "on the Shore below %s" % t.name
	if c.t in ["hill", "mount"]: return "of the Heights above %s" % t.name
	if c.t == "forest": return "of the Woods of %s" % t.name
	return "on the Road to %s" % t.name

## the river it's fought beside, if it has a name anybody would know
static func _river(w: War, c: Cell) -> String:
	if not w.battle.map.within(c, 1).any(func(x: Cell) -> bool: return x.t in ["river", "ford"]): return ""
	var g: Vector2 = w.geo(c)
	var best := ""
	var near := 0.35
	for i in War.RIVERS.size():
		for p: Array in War.RIVERS[i]:
			var d := g.distance_to(Vector2(p[0], p[1]))
			if d < near: near = d; best = RIVER[i]
	return best

## it's over: somebody broke, or they marched apart
static func ended(b: Battle, id: int, won: String) -> void:
	var x := of(b.scenario as War, id)
	if x.is_empty() or x.won != "": return
	x.won = won
	x.end = b.turn

## two of them have turned out to be one. The older has the name
static func joined(b: Battle, id: int, into: int) -> void:
	var w := b.scenario as War
	var x := of(w, id)
	var y := of(w, into)
	if x.is_empty() or y.is_empty(): return
	y.A = War._i(y.A) + War._i(x.A)
	y.B = War._i(y.B) + War._i(x.B)
	all(w).erase(x)

## for the last page, "" when there wasn't one
static func told(w: War) -> String:
	var done := all(w).filter(func(x: Dictionary) -> bool: return x.won in ["A", "B"])
	if done.is_empty(): return ""
	var ours := done.filter(func(x: Dictionary) -> bool: return x.won == "A").size()
	var big: Dictionary = done[0]
	for x: Dictionary in done: if War._i(x.A) + War._i(x.B) > War._i(big.A) + War._i(big.B): big = x
	var what := "with %s companies against %s" % [WarTale._num(War._i(big.A)), WarTale._num(War._i(big.B))]
	if done.size() == 1: return "%s, turn %d. You %s it, %s." % [big.n, War._i(big.t), "won" if ours else "lost", what]
	return "Armies broke in %s battles. %s. The biggest was %s, which you %s %s." % [WarTale._num(done.size()),
		"It was his every time" if ours == done.size() else "It was yours every time" if ours == 0 else "%s was yours" % WarTale._num(done.size() - ours).capitalize() if done.size() - ours == 1 else "%s were yours" % WarTale._num(done.size() - ours).capitalize(), str(big.n).replace("The ", "the "), "won" if big.won == "A" else "lost", what]
