class_name Ring
extends RefCounted
## The Caudine Forks. Two Roman armies stand in a bowl with six ways out of it, and we stand on the rim above. Each consul
## goes for the way out where he sees fewest shields, and the player decides what he sees. Over the path of each way hang
## pines sawn nearly through: bring them down behind a company that is climbing and it has one turn to fight its way out over
## the top, or it lays down its shields.
##
## A way is six hexes in a line: trees, mouth, neck, top and rim, with the bowl below and the path along the rim above.
## steps: 0 trees, 1 mouth, 2 neck, 3 top. A company is AT a way when it stands on the top or on the rim beside it.
##
## scenario.state.ring: {shown: [0 or 1 for each way], fell: [the turn its trees came down, or 0], cut: [has the enemy cut
## through them], found: [have they seen the shepherds there for shepherds], used: [companies shut in there], armies: [{k: "postumius" or
## "veturius", lead: his unit id, ids, stage: times he has been shut in, clear: the way his scouts say is clear or -1, seen: {way: shields' worth of men
## his scouts saw lying there}, go: {way, how, t} what he set out to do when our last turn ended}], struck: {unit id: [way, turn, army]} ours struck
## on a top, up: {unit id: the way it was lying at when it got up to fight}, laid and gone: [{id, n, t, lvl, k}] who sat down and who got out, said: {what has been said once}}
##
## The line never lies: eyes() is what each consul would do if the turn ended now, it is written down when the turn does
## end (ending), and told() sends his companies after it. No dice anywhere.

const COMPANY := 2              ## shields he counts for a company of ours on its feet
const BAND := 1                 ## and for a band of shepherds with spare ones
const BANDS := 3
const TIMBER := 3               ## what fallen trees are to him, in shields
const LAID := 4                 ## morale it costs them when a company lays down its shields, on top of losing it
const EMPTY := 6                ## what trees on nobody give them back
const GOT_OUT := 6              ## and a company that gets out
const BEHIND := 8               ## what it costs us in morale to know they're forming up on the road behind us
const HUNGRY := 8               ## from this turn
const HUNGER := 6               ## each turn
const HOLD := 2                 ## companies of ours beside a top it takes to hold somebody who has climbed on to it
const LOSE := 5                 ## companies out, and it's lost
const TREES := 90               ## strokes of an axe
const COLUMN := 3               ## companies he sends into a path that he believes in
const STORM := 2                ## and into one he doesn't
const PUSH := 0.3               ## how much harder a company strikes up a path for each one of theirs right behind it
const CORNERED := 1.8           ## and one that has been shut in, which has one go at it
const FEAR := 90                ## how he counts an empty way when he no longer believes in one
const STEPS := ["trees", "mouth", "neck", "top"]

# ------------------------------------------------------------------ the state

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("ring", {}) if b and b.scenario else {}
static func on(b: Battle) -> bool: return not of(b).is_empty()

static func fresh(n: int) -> Dictionary:
	var none := []
	none.resize(n); none.fill(0)
	return {"shown": none.duplicate(), "fell": none.duplicate(), "cut": none.duplicate(), "found": none.duplicate(), "used": none.duplicate(), "armies": [], "struck": {}, "up": {}, "laid": [], "gone": [], "said": {}}

static func _ints(a: Array) -> Array: return a.map(func(x: Variant) -> int: return int(x))

## a save's numbers come back as fractions, and its keys as words. The fallen trees are put back where they lay
static func tidy(b: Battle) -> void:
	var r := of(b)
	if r.is_empty(): return
	for k: String in ["shown", "fell", "cut", "found", "used"]: r[k] = _ints(r[k])
	for a: Dictionary in r.armies:
		a.lead = int(a.lead); a.stage = int(a.stage); a.clear = int(a.clear); a.ids = _ints(a.ids)
		var seen := {}
		for w: Variant in a.seen: seen[str(w)] = int(a.seen[w])
		a.seen = seen
		if a.go.size(): a.go = {"way": int(a.go.way), "how": str(a.go.how), "t": int(a.go.t)}
	for id: Variant in r.struck: r.struck[id] = _ints(r.struck[id])
	for d: Dictionary in [r.up, r.said]: for k: Variant in d: d[k] = int(d[k])
	for l: Array in [r.laid, r.gone]: for x: Dictionary in l: x.id = int(x.id); x.lvl = int(x.lvl)
	for w in r.fell.size(): if r.fell[w]: b.map.cells[ground(b).ways[w].trees].t = "gate"

## everybody is on the field: whose company is whose, by where it stands
static func join(b: Battle) -> void:
	var r := fresh(ground(b).ways.size())
	for u in b.units: if u.side == "B" and u.boss != "": r.armies.append({"k": u.boss, "lead": u.id, "ids": [], "stage": 0, "clear": -1, "seen": {}, "go": {}})
	r.shown = (b.scenario as ChapterForks).OPENING.duplicate()
	b.scenario.state.ring = r
	_muster(b)

## a company nobody has claimed goes to the consul nearest it, unless he has more than the other already
static func _muster(b: Battle) -> void:
	var r := of(b)
	for u in b.units:
		if u.side != "B" or not u.alive() or r.armies.any(func(a: Dictionary) -> bool: return u.id in a.ids): continue
		var best: Dictionary = {}
		var bs := 1e9
		for a: Dictionary in r.armies:
			var g := b.unit_by_id(a.lead)
			var s: float = (0.0 if g == u else a.ids.size() * 10.0 + HexMap.dist(u, g))
			if s < bs: bs = s; best = a
		best.ids.append(u.id)

# ------------------------------------------------------------------ the ground, worked out once

## {ways: [{k, n, trees, mouth, neck, top, rim: cell indexes}], step: {cell index: [way, step]}, at: {cell index: way} the tops and the rim beside
## them, beside: [[the rim's cells beside each top]], rim: {cell index: true}, bowl: {the same}, far: [{cell index: how far it is on foot to that way's trees}
## for each way], near: [[the bowl's cells, the nearest to that way first]], none: {cells no Roman may set foot on}, run: {and none who is running}, low: {all the ground below the tops}}
static func ground(b: Battle) -> Dictionary:
	var sc: ChapterForks = b.scenario
	if sc.tables.is_empty(): sc.tables = _survey(b, sc.WAYS)
	return sc.tables

static func _survey(b: Battle, list: Array) -> Dictionary:
	var g := {"ways": [], "step": {}, "at": {}, "beside": [], "rim": {}, "bowl": {}, "far": [], "near": [], "none": {}, "run": {}, "low": {}}
	for w in list.size():
		var at: Array = list[w].at.map(func(p: Array) -> int: return b.map.at(p[0], p[1]).i)
		g.ways.append({"k": w, "n": list[w].n, "trees": at[0], "mouth": at[1], "neck": at[2], "top": at[3], "rim": at[4]})
		for s in 4: g.step[at[s]] = [w, s]
	# the bowl is all the ground there is between the trees
	var open: Array[Cell] = []
	for c in b.map.neighbors(b.map.cells[g.ways[0].trees]): if _walks(c) and not g.step.has(c.i): open.append(c)
	while open.size():
		var c: Cell = open.pop_back()
		if g.bowl.has(c.i): continue
		g.bowl[c.i] = true
		for n in b.map.neighbors(c): if _walks(n) and not g.step.has(n.i): open.append(n)
	for c in b.map.cells: if _walks(c) and not g.bowl.has(c.i) and not g.step.has(c.i): g.rim[c.i] = true
	g.none = g.rim.duplicate()
	g.low = g.bowl.duplicate()
	for i: int in g.step: if g.step[i][1] < 3: g.low[i] = true
	g.run = g.rim.duplicate()
	for w: Dictionary in g.ways:
		g.run[w.top] = true
		g.at[w.top] = w.k
		var by := []
		for n in b.map.neighbors(b.map.cells[w.top]): if g.rim.has(n.i): by.append(n.i); g.at[n.i] = w.k
		g.beside.append(by)
		var far := _far(b, g, w.trees)
		g.far.append(far)
		var near: Array = g.bowl.keys()
		near.sort_custom(func(x: int, y: int) -> bool: return far.get(x, 999) < far.get(y, 999) or (far.get(x, 999) == far.get(y, 999) and x < y))
		g.near.append(near)
	return g

static func _walks(c: Cell) -> bool: return c.t != "mount" and c.t != "sea" and c.t != "wall" and not c.edge

## how far it is on foot to these trees from everywhere the Romans can be. Fallen trees don't count: this is the ground, not the day
static func _far(b: Battle, g: Dictionary, from: int) -> Dictionary:
	var out := {from: 0}
	var rings: Array = [[from]]
	var at := 0
	while at < rings.size():
		for i: int in rings[at]:
			if out[i] < at: continue
			for n in b.map.neighbors(b.map.cells[i]):
				if not g.bowl.has(n.i) and not g.step.has(n.i): continue
				var to: int = at + n.cost() if n.t != "gate" else at + 1
				if to >= out.get(n.i, 1 << 20): continue
				out[n.i] = to
				while rings.size() <= to: rings.append([])
				rings[to].append(n.i)
		at += 1
	return out

static func _cell(b: Battle, i: int) -> Cell: return b.map.cells[i]
static func _at(b: Battle, u: Unit) -> int: return b.hex_of(u).i

## which way's path this company stands in and how far up: [way, step], or [-1, -1]
static func stands(b: Battle, u: Unit) -> Array: return ground(b).step.get(_at(b, u), [-1, -1])
## the way it is at, on the top or on the rim beside it, or -1
static func post(b: Battle, u: Unit) -> int: return ground(b).at.get(_at(b, u), -1)

## the trees are down and nobody has cut through them
static func closed_off(b: Battle, w: int) -> bool: return of(b).fell[w] > 0 and of(b).cut[w] == 0

# ------------------------------------------------------------------ what there is to see

## {there: [companies of ours at each way], path: [those of ours in its path, whom anybody can see], bands: [is there a band of shepherds standing there]}
static func count(b: Battle) -> Dictionary:
	var g := ground(b)
	var n: int = g.ways.size()
	var out := {"there": [], "path": [], "bands": []}
	for k: String in out: out[k].resize(n); out[k].fill(0)
	for u in b.units:
		if u.side != "A" or not u.alive() or u.routed: continue
		var i := _at(b, u)
		if g.at.has(i): out.there[g.at[i]] += 1
		elif g.step.has(i): out.path[g.step[i][0]] += 1
	# the shepherds go first where there's nobody else to stand up
	var r := of(b)
	var left := BANDS
	for bare: bool in [true, false]:
		for w in n:
			if left == 0 or r.shown[w] == 0 or r.found[w] or (out.there[w] == 0) != bare: continue
			out.bands[w] = 1
			left -= 1
	return out

static func _shields(b: Battle, c: Dictionary, w: int) -> int:
	return c.path[w] * COMPANY + (c.there[w] * COMPANY + c.bands[w] * BAND if of(b).shown[w] else 0)

## what he counts at a way
static func shields(b: Battle, way: int) -> int: return _shields(b, count(b), way)

## bands of shepherds with nothing to do
static func bands_left(b: Battle) -> int: return BANDS - count(b).bands.count(1)

## for the screen: [{k, n, trees, mouth, neck, top, rim, shown, spent: have its trees come down, open: have they cut through them, found, band: are shepherds standing
## there, there: companies of ours at it, shields, held: are there enough of them to stop somebody, shut: ids of the companies shut in there}]
static func ways(b: Battle) -> Array:
	var r := of(b)
	if r.is_empty(): return []
	var c := count(b)
	return ground(b).ways.map(func(w: Dictionary) -> Dictionary:
		var o := w.duplicate()
		o.merge({"shown": r.shown[w.k] == 1, "spent": r.fell[w.k] > 0, "open": r.cut[w.k] > 0, "found": r.found[w.k] > 0, "band": c.bands[w.k] > 0, "there": c.there[w.k],
			"shields": _shields(b, c, w.k), "held": held(b, w.k), "shut": would_shut(b, w.k) if closed_off(b, w.k) else []})
		return o)

# ------------------------------------------------------------------ the two of them

static func army_of(b: Battle, u: Unit) -> Dictionary:
	for a: Dictionary in of(b).armies: if u.id in a.ids: return a
	return {}

static func _men(b: Battle, a: Dictionary) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in b.units: if u.alive() and u.id in a.ids: out.append(u)
	return out

## who leads an army: its consul, or with him gone the best company it has on its feet. Null when there's nobody
static func lead(b: Battle, a: Dictionary) -> Unit:
	var g := b.unit_by_id(a.lead)
	if g and g.alive() and not shut(b, g): return g
	var best: Unit = null
	for u in _men(b, a): if not u.routed and not shut(b, u) and (best == null or u.lvl > best.lvl or (u.lvl == best.lvl and u.id < best.id)): best = u
	return best

## what each consul would do if the turn ended now: {his unit id: {way, how: "march" / "scout" / "storm" / "back" / "cut", why, stage, army, shields: what he counts
## there, path: [cell indexes, from where he stands to the top]}}. While he is moving, what he set out to do
static func eyes(b: Battle) -> Dictionary:
	var r := of(b)
	var out := {}
	if r.is_empty() or b.over: return out
	var c := count(b)
	var taken := -1
	for n in r.armies.size():
		var a: Dictionary = r.armies[n]
		var g := lead(b, a)
		if g == null: continue
		var x: Dictionary = a.go if _moving(b) and a.go.size() and int(a.go.t) == b.turn else _pick(b, n, g, c, taken)
		taken = x.way
		out[g.id] = {"way": x.way, "how": x.how, "why": ForksTalk.stage_words(a.stage), "stage": a.stage, "army": n, "shields": _shields(b, c, x.way), "path": _path(b, g, x.way)}
	return out

static func _moving(b: Battle) -> bool: return b.phase == "enemy" or b.phase == "drill"

static func _pick(b: Battle, n: int, g: Unit, c: Dictionary, taken: int) -> Dictionary:
	var r := of(b)
	var a: Dictionary = r.armies[n]
	var far: Array = ground(b).far
	var here := _at(b, g)
	var best := {}
	var bs := 1 << 30
	for w in far.size():
		if w == taken: continue
		var how := "march"
		var s := maxi(_shields(b, c, w), int(a.seen.get(str(w), 0)))
		if closed_off(b, w): s += TIMBER; how = "cut"
		elif a.stage > 1 and _backs(b, n, w): s = -1; how = "back"
		# he looks once. If what they saw is still the least there is, he goes at it
		elif a.stage == 1: how = "march" if a.clear == w else "storm" if a.seen.has(str(w)) else "scout"
		elif a.stage > 1:
			# an empty way is what the last two were. One that has no trees left over it is only a path
			how = "storm"
			if s == 0 and r.cut[w] == 0: s = FEAR
		var d: int = s * 10000 + mini(int(far[w].get(here, 900)), 900) * 10 + w
		if d < bs: bs = d; best = {"way": w, "how": how}
	return best

## has he seen a company of ours struck on that top and then off it: this last turn, or while he's still going after it
static func _backs(b: Battle, n: int, w: int) -> bool:
	var r := of(b)
	var top := b.unit_at(_cell(b, ground(b).ways[w].top))
	if top and top.side == "A" or r.shown[w] and count(b).there[w] > 0: return false
	for id: Variant in r.struck:
		var x: Array = r.struck[id]
		if x[0] == w and x[2] == n and b.turn <= x[1] + 1: return true
	var go: Dictionary = r.armies[n].go
	return go.size() > 0 and go.how == "back" and go.way == w and go.t >= b.turn - 1 and _in_path(b, w).any(func(u: Unit) -> bool: return u.id in r.armies[n].ids)

## from where he stands to the top, a hex at a time
static func _path(b: Battle, g: Unit, w: int) -> Array:
	var t := ground(b)
	var far: Dictionary = t.far[w]
	var i := _at(b, g)
	var out := [i]
	var st: Array = t.step.get(i, [-1, -1])
	if st[0] == w: 
		for s in range(st[1] + 1, 4): out.append(t.ways[w][STEPS[s]])
		return out
	while i != t.ways[w].trees and out.size() < 60:
		var best := i
		for n in b.map.neighbors(_cell(b, i)): if far.get(n.i, 1 << 20) < far.get(best, 1 << 20): best = n.i
		if best == i: break
		i = best
		out.append(i)
	for s in range(1, 4): out.append(t.ways[w][STEPS[s]])
	return out

# ------------------------------------------------------------------ standing up and lying down

static func why_not(b: Battle) -> String: return "Not now" if not on(b) or b.phase != "player" or b.over else ""

## before the first turn as well: it's part of drawing up
static func _before(b: Battle) -> bool: return on(b) and not b.turn_started

## why a way can't be changed from showing to lying down or back, or ""
static func show_why(b: Battle, way: int) -> String:
	if why_not(b) != "" and not _before(b): return why_not(b)
	if of(b).shown[way]: return ""
	var c := count(b)
	if c.there[way] > 0: return ""
	if of(b).found[way]: return "They know the shepherds there for shepherds"
	return "" if c.bands.count(1) < BANDS or range(c.bands.size()).any(func(w: int) -> bool: return c.bands[w] and c.there[w] > 0) else "All the shepherds are standing somewhere else"

static func show(b: Battle, way: int, up: bool) -> bool:
	if show_why(b, way) != "" or (of(b).shown[way] == 1) == up: return false
	of(b).shown[way] = 1 if up else 0
	var c := count(b)
	b.emit("ring", {"what": "show", "way": way, "on": up, "ids": _ours_at(b, way).map(func(u: Unit) -> int: return u.id), "band": c.bands[way] > 0, "bands": _which(c.bands), "shields": _shields(b, c, way)})
	var was: Dictionary = (b.scenario as ChapterForks).looked.duplicate()
	looks(b)
	# whoever was going there has seen them and turned round
	var now := eyes(b)
	for id: int in now: if up and was.get(id, {}).get("way", -1) == way and now[id].way != way: once(b, "show", b.unit_by_id(id).boss); break
	b._look_again()
	return true

static func _which(l: Array) -> Array: return range(l.size()).filter(func(i: int) -> bool: return l[i] > 0)
static func _ours_at(b: Battle, w: int) -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and post(b, u) == w)

## the screen is told whenever either consul has changed his mind
static func looks(b: Battle) -> void:
	var sc: ChapterForks = b.scenario
	var now := eyes(b)
	for id: int in now:
		var was: Dictionary = sc.looked.get(id, {})
		if was.get("way", -1) != now[id].way or was.get("how", "") != now[id].how:
			if now[id].how == "back":
				b.emit("ring", {"what": "backs", "id": id, "way": now[id].way})
				_commits(b, b.unit_by_id(id).boss)
			b.emit("ring", {"what": "look", "id": id, "way": now[id].way, "was": was.get("way", -1), "how": now[id].how, "stage": now[id].stage, "why": now[id].why, "path": now[id].path})
	sc.looked = now

# ------------------------------------------------------------------ the trees

static func _in_path(b: Battle, w: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for s in [3, 2, 1]:
		var u := b.unit_at(_cell(b, ground(b).ways[w][STEPS[s]]))
		if u and u.side == "B": out.append(u)
	return out

## the companies the trees would shut in now, the highest first
static func would_shut(b: Battle, way: int) -> Array: return _in_path(b, way).map(func(u: Unit) -> int: return u.id)

static func shut(b: Battle, u: Unit) -> bool:
	if u.side != "B" or not on(b): return false
	var s := stands(b, u)
	return s[1] > 0 and closed_off(b, s[0])

static func fell_why(b: Battle, way: int) -> String:
	if why_not(b) != "": return why_not(b)
	if of(b).fell[way]: return "The trees are down here already"
	var u := b.unit_at(_cell(b, ground(b).ways[way].trees))
	return "%s would be under them" % b.called(u) if u and u.side == "A" else ""

static func fell(b: Battle, way: int) -> bool:
	if fell_why(b, way) != "": return false
	var r := of(b)
	var w: Dictionary = ground(b).ways[way]
	var c := _cell(b, w.trees)
	# whoever is standing right under them jumps back the way he came
	var u := b.unit_at(c)
	if u:
		var to: Cell = null
		for i: int in ground(b).near[way]: if b.unit_at(_cell(b, i)) == null: to = _cell(b, i); break
		if to: b.place_unit(u, to); b.emit("move", {"id": u.id, "path": [[c.q, c.r], [to.q, to.r]], "facing": u.facing})
	c.t = "gate"; c.gate_hp = TREES; c.gate_side = "A"
	r.fell[way] = b.turn
	var ids := would_shut(b, way)
	r.used[way] = ids.size()
	b.emit("ring", {"what": "fell", "way": way, "i": w.trees, "ids": ids, "nobody": ids.is_empty()})
	b._look_again()
	if ids.is_empty():
		_heart(b, EMPTY, "empty")
		b.log_chron("The trees came down across %s with nobody under them, and the Romans cheered." % _name(b, way), "bad")
		var now := eyes(b)
		var who := ""
		for id: int in now: if now[id].way == way: who = b.unit_by_id(id).boss
		once(b, "empty", who)
	else:
		b.log_chron("The trees came down across %s behind %s." % [_name(b, way), _list(b, ids)], "gold")
		once(b, "fell", _whose(b, b.unit_by_id(ids[0])))
		for n in r.armies.size():
			var a: Dictionary = r.armies[n]
			if not ids.any(func(id: int) -> bool: return id in a.ids): continue
			a.stage += 1; a.clear = -1
			var g := lead(b, a)
			b.emit("ring", {"what": "learns", "id": g.id if g else 0, "army": n, "stage": a.stage, "text": ForksTalk.stage_words(a.stage)})
			if g: b.log_chron("%s has learned something. %s." % [g.name, ForksTalk.stage_words(a.stage)], "warn")
	looks(b)
	b.after_action()
	return true

static func _name(b: Battle, w: int) -> String:
	var n: String = ground(b).ways[w].n
	return n.left(1).to_lower() + n.substr(1)

static func _list(b: Battle, ids: Array) -> String:
	var l := ids.map(func(id: int) -> String: var u := b.unit_by_id(id); return ("" if u.boss != "" else "the ") + u.name)
	return l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " and " + l[-1]

## they have cut through them, and that path stays open for good
static func cut_through(b: Battle, c: Cell) -> void:
	var at: Array = ground(b).step.get(c.i, [-1, -1])
	if at[0] < 0 or of(b).cut[at[0]]: return
	of(b).cut[at[0]] = b.turn
	b.emit("ring", {"what": "cut", "way": at[0], "i": c.i})
	b.log_chron("The Romans cut through the trees on %s. That path is open now." % _name(b, at[0]), "bad")

# ------------------------------------------------------------------ what his companies do about it

## our turn is over: he goes where the line went, whatever moves after this
static func ending(b: Battle) -> void:
	_muster(b)
	var now := eyes(b)
	looks(b)
	for a: Dictionary in of(b).armies: a.go = {}
	for id: int in now: of(b).armies[now[id].army].go = {"way": now[id].way, "how": now[id].how, "t": b.turn}
	var posts := {}
	for u in b.units: if u.side == "A" and u.wing != "" and u.alive() and post(b, u) >= 0: posts[u.id] = post(b, u)
	(b.scenario as ChapterForks).posts = posts

## his companies in the order they move: the highest up a path first, so that whoever is behind has room
static func in_order(b: Battle, list: Array[Unit]) -> Array[Unit]:
	var g := ground(b)
	var key := {}
	for u in list:
		var s := stands(b, u)
		var a := army_of(b, u)
		var w: int = a.go.way if a.size() and a.go.size() else -1
		key[u] = 900 if w < 0 and s[1] <= 0 else -s[1] * 1000 if s[0] == w or closed_off(b, s[0]) and s[1] > 0 else int(g.far[maxi(w, 0)].get(_at(b, u), 900))
	var out := list.duplicate()
	out.sort_custom(func(x: Unit, y: Unit) -> bool: return key[x] < key[y] or (key[x] == key[y] and x.id < y.id))
	return out

## what this company of his is sent to do, in the shape of Plan's orders. quiet: it only looks. cuts: it may go at the trees
static func told(b: Battle, u: Unit) -> Dictionary:
	if not on(b) or u.routed: return {}
	var g := ground(b)
	var s := stands(b, u)
	if s[1] > 0 and closed_off(b, s[0]): return _up(b, s)
	var a := army_of(b, u)
	if a.is_empty(): return {}
	var now := eyes(b)
	var x := {}
	for id: int in now: if of(b).armies[now[id].army] == a: x = now[id]
	if x.is_empty(): return {}
	var p: Array = _places(b, a, x.way, x.how).get(u.id, [])
	if p.is_empty(): return {"beh": "advance", "i": _at(b, u), "leash": 0, "face": true, "quiet": false, "cuts": false}
	return {"beh": "advance", "i": _short_of(b, u, p[0]), "leash": 0, "face": true, "quiet": p[1] == "look", "cuts": p[1] == "cut"}

## as near as it can get this turn to where it's going. It doesn't stop under the trees, or in a path that isn't its own
static func _short_of(b: Battle, u: Unit, to: int) -> int:
	var here := _at(b, u)
	if to == here: return here
	var rg := b.move_range(u)
	if rg.has(to): return to
	var g := ground(b)
	var walk := b.walk_field(u, _cell(b, to))
	var best := here
	var bs := 1e9 if g.step.has(here) else float(walk.get(here, 200.0))
	for i: int in rg:
		if g.step.has(i): continue
		var s: float = float(walk.get(i, 200.0)) + i * 0.0001
		if s < bs: bs = s; best = i
	return best

## shut in: up, and over whoever is there
static func _up(b: Battle, s: Array) -> Dictionary:
	var w: Dictionary = ground(b).ways[s[0]]
	var to: int = s[1]
	while to < 3 and b.unit_at(_cell(b, w[STEPS[to + 1]])) == null: to += 1
	return {"beh": "advance", "i": w[STEPS[to]], "leash": 0, "face": true, "quiet": false, "cuts": false}

## where each company of an army is to be when its turn is over: {unit id: [cell index, "path" / "look" / "cut" / "wait"]}. They go up one behind another, nobody
## farther than the neck in one march from the bowl, and the rest stand about below
static func _places(b: Battle, a: Dictionary, w: int, how: String) -> Dictionary:
	var g := ground(b)
	var way: Dictionary = g.ways[w]
	var out := {}
	var boss := lead(b, a)
	var his_go := b.turn_side == "B"
	var men: Array[Unit] = []
	for u in _men(b, a): if not u.routed and not shut(b, u): men.append(u)
	var key := {}
	for u in men:
		var s := stands(b, u)
		var k: int = -s[1] * 1000 if s[0] == w and s[1] > 0 else int(g.far[w].get(_at(b, u), 900)) + (0 if not u.cls in ["skirm", "cav"] else 60 if how == "storm" else 5)
		if how == "scout" and k >= 0: k -= 500 if u.cls == "cav" else 480 if u.cls == "skirm" else 0
		if u == boss and k > -1000: k += 40 if how == "back" else 5000
		key[u] = k
	men.sort_custom(func(x: Unit, y: Unit) -> bool: return key[x] < key[y] or (key[x] == key[y] and x.id < y.id))
	var top := 3
	for s in [1, 2, 3]:
		var o := b.unit_at(_cell(b, way[STEPS[s]]))
		if o and o.side == "A": top = s - 1; break
	var most: int = {"march": COLUMN, "back": COLUMN, "storm": STORM, "scout": 1}.get(how, 0)
	var used := {}
	var rest: Array[Unit] = []
	var n := 0
	var heavies := men.any(func(u: Unit) -> bool: return u != boss and not u.cls in ["cav", "skirm"])
	var light := {}
	for u in men: light[u] = heavies and u.cls in ["cav", "skirm"]
	for u in men:
		var s := stands(b, u)
		var here: int = s[1] if s[0] == w else 0
		if his_go and u.acted:
			used[_at(b, u)] = true
			if here > 0: top = mini(top, here - 1); n += 1
			continue
		# those who only came to look get out of the way of those who are to do it
		if light[u] and here > 0 and how in ["storm", "back"]: rest.append(u); continue
		var to := mini(top, 3 if here > 0 and how != "scout" else 2)
		# a consul goes up himself behind men who have seen our backs, or when there's hardly anybody left to send
		if n < most and to > 0 and (u != boss or how == "back" or men.size() <= most):
			out[u.id] = [way[STEPS[to]], "look" if how == "scout" else "path"]
			top = to - 1
			n += 1
		else: rest.append(u)
	if how == "cut":
		var by := b.map.neighbors(_cell(b, way.trees)).filter(func(c: Cell) -> bool: return g.bowl.has(c.i)).map(func(c: Cell) -> int: return c.i)
		for u: Unit in rest.duplicate():
			var to := -1
			for i: int in by: if not used.has(i) and (to < 0 or HexMap.dist(u, _cell(b, i)) < HexMap.dist(u, _cell(b, to))): to = i
			if to < 0 or u == boss: continue
			out[u.id] = [to, "cut"]
			used[to] = true
			rest.erase(u)
	for u in rest:
		for i: int in g.near[w]:
			if used.has(i): continue
			var o := b.unit_at(_cell(b, i))
			if o and o.side == "A": continue
			out[u.id] = [i, "wait"]
			used[i] = true
			break
	return out

## somebody of ours has come down among them: whoever isn't going up goes for him
static func draws(b: Battle, u: Unit) -> Unit:
	if not on(b) or u.side != "B" or u.boss != "" or stands(b, u)[1] > 0: return null
	var g := ground(b)
	var best: Unit = null
	for o in b.units:
		if o.side != "A" or not o.alive() or not (g.bowl.has(_at(b, o)) or g.step.get(_at(b, o), [0, 9])[1] == 0): continue
		if HexMap.dist(u, o) <= u.mv / 2 + 1 and (best == null or HexMap.dist(u, o) < HexMap.dist(u, best)): best = o
	return best

## hexes this company can't set foot on. The rim is ours: they get there over a top or not at all. Men who have run keep to the bowl
static func bars(b: Battle, u: Unit) -> Dictionary:
	if u.side != "B" or not on(b): return {}
	if not u.routed: return ground(b).none
	var out: Dictionary = ground(b).run
	if stands(b, u)[1] > 0: return out
	out = out.duplicate()
	for w: Dictionary in ground(b).ways: out[w.trees] = true
	return out

# ------------------------------------------------------------------ his turn is over

static func holders(b: Battle, w: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for i: int in [ground(b).ways[w].top] + ground(b).beside[w]:
		var u := b.unit_at(_cell(b, i))
		if u and u.side == "A" and u.alive() and not u.routed: out.append(u)
	return out

static func held(b: Battle, w: int) -> bool:
	var u := b.unit_at(_cell(b, ground(b).ways[w].top))
	return holders(b, w).size() >= (1 if u and u.side == "A" and not u.routed else HOLD)

## one of ours on the top shuts it, and so do HOLD of them beside it. A company of his that is up there with fewer than that beside
## it is out when his turn ends
static func gets_out(b: Battle) -> Array:
	var out := []
	for w: Dictionary in ground(b).ways:
		var u := b.unit_at(_cell(b, w.top))
		if u and u.side == "B" and u.alive() and not u.routed and not held(b, w.k): out.append(u.id)
	return out

static func done(b: Battle) -> void:
	var r := of(b)
	var c := count(b)
	for w: Dictionary in ground(b).ways:
		for s in [3, 2]:
			var u := b.unit_at(_cell(b, w[STEPS[s]]))
			if u == null or u.side != "B" or u.routed: continue
			if c.bands[w.k] and c.there[w.k] == 0 and not r.found[w.k]:
				r.found[w.k] = b.turn; r.shown[w.k] = 0
				b.emit("ring", {"what": "found", "way": w.k, "by": u.id})
				b.log_chron("They've seen who is holding the shields at %s. The shepherds ran." % _name(b, w.k), "bad")
				once(b, "found", _whose(b, u))
			_report(b, w.k, u, c)
	for id: int in gets_out(b): _out(b, b.unit_by_id(id))
	for w: Dictionary in ground(b).ways: if closed_off(b, w.k) and r.fell[w.k] <= b.turn: _lay_down(b, w.k)
	if b.turn >= HUNGRY and not b.over:
		Army.hit(b, "B", HUNGER, "hunger")
		b.emit("ring", {"what": "hunger", "n": HUNGER})
		once(b, "hunger", "postumius")

## what the men he sent up can see from there: anybody within a hex of the top
static func _report(b: Battle, w: int, u: Unit, c: Dictionary) -> void:
	var a := army_of(b, u)
	if a.is_empty() or a.go.get("how", "") != "scout" or a.go.way != w or shut(b, u): return
	var n: int = c.there[w] * COMPANY
	if n: a.seen[str(w)] = n; a.clear = -1
	else: a.clear = w
	b.emit("ring", {"what": "scouts", "way": w, "id": u.id, "saw": c.there[w], "clear": n == 0})
	b.log_chron("%s looked over the top at %s and saw %s." % [b.chron_name(u), _name(b, w), "nobody" if n == 0 else "%d compan%s of ours" % [c.there[w], "y" if c.there[w] == 1 else "ies"]], "good" if n == 0 else "warn")

## they take heart, but never beyond what they came with
static func _heart(b: Battle, n: float, why: String, id := 0) -> void: Army.hit(b, "B", -minf(n, maxf(0.0, 100.0 - Army.morale(b, "B"))), why, id)

static func _line(b: Battle, u: Unit) -> Dictionary:
	var a := army_of(b, u)
	return {"id": u.id, "n": u.name, "t": u.boss if u.boss != "" else u.t, "lvl": u.lvl, "k": a.get("k", "")}

static func _out(b: Battle, u: Unit) -> void:
	var r := of(b)
	var w: int = stands(b, u)[0]
	r.gone.append(_line(b, u))
	b.remove_unit(u)
	b.emit("ring", {"what": "out", "id": u.id, "way": w, "n": r.gone.size(), "name": u.name})
	b.log_chron("%s got out by %s. That's %d." % [b.chron_name(u), _name(b, w), r.gone.size()], "bad")
	_heart(b, GOT_OUT, "out", u.id)
	Army.hit(b, "A", BEHIND, "out", u.id)
	if r.gone.size() == LOSE: b.scenario.say(ForksTalk.lost())
	elif r.gone.size() < LOSE: once(b, "out_near" if r.gone.size() == LOSE - 1 else "out", _whose(b, u))

static func _lay_down(b: Battle, w: int) -> void:
	var r := of(b)
	var list := _in_path(b, w)
	if list.is_empty(): return
	var by := _taker(b, w)
	for u in list:
		r.laid.append(_line(b, u))
		u.hp = 0.0
		b.remove_unit(u)
		b.slain += 1
	b.emit("ring", {"what": "laid", "way": w, "ids": list.map(func(u: Unit) -> int: return u.id), "by": by.id if by else 0})
	b.log_chron("%s laid down their shields at %s." % [_list(b, list.map(func(u: Unit) -> int: return u.id)), _name(b, w)], "gold")
	for u in list:
		Army.hit(b, "B", LAID, "laid", u.id)
		if by:
			by.kills += 1
			Company.feat(by, "kills")
			if u.boss != "" and by.rec is Dictionary: by.st_boss = u.name
			b.gain_xp(by, 30)
			Rivals.broke(b, u, by)
		if u.boss != "": Army.lord_fell(b, u)
	b.mom = mini(6, b.mom + 1)
	Army.note(b)
	once(b, "laid", _whose(b, list[0]))

## whose they are: the company on the top, or the one beside it that has struck last
static func _taker(b: Battle, w: int) -> Unit:
	var best: Unit = null
	for u in holders(b, w):
		if u.king: continue
		if _at(b, u) == ground(b).ways[w].top: return u
		if best == null or u.struck_t > best.struck_t: best = u
	return best

# ------------------------------------------------------------------ how it ends

static func out(b: Battle) -> int: return of(b).gone.size() if on(b) else 0
static func laid(b: Battle) -> int: return of(b).laid.size() if on(b) else 0

## who sat down in the grass and who got out: {sat: [{id, n, t, lvl, k}], out: [the same]}. Called when it is over
static func roll(b: Battle) -> Dictionary:
	var r := of(b)
	var sat: Array = r.laid.duplicate(true)
	for u in b.side_units("B"): sat.append(_line(b, u))
	return {"sat": sat, "out": r.gone.duplicate(true), "hurt": r.armies.filter(func(a: Dictionary) -> bool: return not b.unit_by_id(a.lead).alive() and not sat.any(func(x: Dictionary) -> bool: return x.id == a.lead)).map(func(a: Dictionary) -> String: return a.k)}

static func sit(b: Battle) -> void:
	of(b).names = roll(b)
	b.scenario.state.general = "taken"
	b.emit("ring", {"what": "sit", "rings": Army.rings(b, "B"), "consuls": b.side_units("B").filter(func(u: Unit) -> bool: return u.boss != "").map(func(u: Unit) -> int: return u.id)})
	b.log_chron("The Romans sat down in the grass, a company at a time, and the horns stopped.", "gold")
	once(b, "sit", "postumius")

## something is said over it the first time it happens
## (who: the consul it happened to. If he has gone, the other one speaks for both, and if they've both gone nobody does)
static func once(b: Battle, k: String, who := "") -> void:
	var said: Dictionary = of(b).said
	if said.has(k): return
	said[k] = 1
	var here: Array = b.side_units("B").filter(func(u: Unit) -> bool: return u.boss != "").map(func(u: Unit) -> String: return u.boss)
	if not who in here: who = here[0] if here.size() else ""
	var l := ForksTalk.once(k, Story.now(b.scenario), who if who != "" else "postumius")
	if who == "": l = l.filter(func(x: Dictionary) -> bool: return not x.c in ForksTalk.NAMES)
	if l.size(): b.scenario.say(l)

static func _commits(b: Battle, who: String) -> void:
	if who == "" or of(b).said.has("up " + who): return
	of(b).said["up " + who] = 1
	b.scenario.say(ForksTalk.commit(who))

static func _whose(b: Battle, u: Unit) -> String:
	var a := army_of(b, u)
	return str(a.get("k", ""))

# ------------------------------------------------------------------ hooks

## a blow is about to land. Whoever of ours was lying there is on its feet now, and he remembers who was struck on a top
static func struck(b: Battle, a: Unit, d: Unit) -> void:
	if not on(b): return
	for u: Unit in [a, d]: if lies(b, u): of(b).up[str(u.id)] = post(b, u)
	if a.side != "B" or d.side != "A": return
	var s := stands(b, d)
	if s[1] == 3: of(b).struck[str(d.id)] = [s[0], b.turn, of(b).armies.find(army_of(b, a))]

## is this company of ours flat on its face at a way (or would it be, there). It does nothing until it's told or struck, and its
## first blow comes out of nowhere
static func lies(b: Battle, u: Unit, from: Cell = null) -> bool:
	if not on(b) or u.side != "A" or u.routed: return false
	var w: int = ground(b).at.get((from if from else b.hex_of(u)).i, -1)
	return w >= 0 and of(b).shown[w] == 0 and of(b).fell[w] == 0 and int(of(b).up.get(str(u.id), -1)) != w

## a company nobody has told anything keeps out of the bowl and off the paths into it
static func keeps_off(b: Battle, u: Unit) -> Dictionary:
	if u.side != "A" or not on(b): return {}
	return ground(b).low

static func keeps_post(b: Battle, u: Unit) -> bool: return on(b) and u.side == "A" and not ground(b).low.has(_at(b, u))

## a turn has begun
static func turn(b: Battle, side: String) -> void:
	if not on(b): return
	var sc: ChapterForks = b.scenario
	if side == "A":
		looks(b)
		# what they learned from the trees is said when it's our turn to do something about it
		for a: Dictionary in of(b).armies:
			if a.stage and lead(b, a): once(b, "scouts" if a.stage == 1 else "backs", a.k)
		return
	_muster(b)
	# Craterus has seen somebody he likes the look of
	for id: int in sc.posts:
		var u := b.unit_by_id(id)
		if u.alive() and post(b, u) != sc.posts[id] and _ours_at(b, sc.posts[id]).is_empty(): once(b, "craterus")

## for the outro and the campaign: {sat, out, hurt: the consuls who were cut down fighting}
static func names(b: Battle) -> Dictionary: return of(b).get("names", {"sat": [], "out": [], "hurt": []})

static func note(b: Battle, c: Cell) -> String:
	if not on(b): return ""
	var r := of(b)
	var at: Array = ground(b).step.get(c.i, [-1, -1])
	if at[0] < 0:
		var w: int = ground(b).at.get(c.i, -1)
		return "Beside the top. Two companies here shut the way out." if w >= 0 and (r.fell[w] == 0 or r.cut[w]) else ""
	if at[1] == 3 and (r.fell[at[0]] == 0 or r.cut[at[0]]): return "The top. One company standing on it shuts the way out, or two beside it."
	if r.fell[at[0]] == 0: return "Pines sawn nearly through. Once, on your turn, you can bring them down behind whoever is on this path." if at[1] == 0 else ""
	if r.cut[at[0]]: return "They've cut through the trees here. This way stays open."
	return "The trees are down. The Romans can cut through them in about %d blows." % ceili(c.gate_hp / 18.0) if at[1] == 0 else "Whoever is up here when their turn ends lays down his shield."

# ------------------------------------------------------------------ the bot

## what it does: it shows shields where it isn't and lies down where it is, waits until there are enough of them on a path, drops the
## trees, and walks round to the next one. how: "good", "loose" (the same, and it doesn't care who it puts where), "still" (four ways shown for good and everybody behind the other two) or
## "hold" (every way shown, no trees, wait for hunger). Those two are for the probe
static func bot(me: Bot, when: String, how := "") -> void:
	var b := me.b
	if not on(b) or when != "orders": return
	if how == "": how = str((b.scenario as ChapterForks).bot_how)
	if how == "still": _bot_still(b)
	elif how == "hold": for w in of(b).shown.size(): show(b, w, true)
	else: _bot_good(b)
	if b.over: return
	for u in b.side_units("A"): u.order = "with"

static func _bot_still(b: Battle) -> void:
	for w in of(b).shown.size(): show(b, w, not w in [1, 5])
	var men := _hands(b)
	for w: int in [1, 5]: _send(b, men, w, 9)
	for w: int in [1, 5]: if would_shut(b, w).size() >= 2 or (b.turn > 6 and would_shut(b, w).size()): fell(b, w)

## companies that can still be told something, the general and the king last
static func _hands(b: Battle) -> Array:
	var l: Array = b.side_units("A").filter(func(u: Unit) -> bool: return b.can_order(u) and not u.routed and not u.acted and u.wing == "")
	l.sort_custom(func(x: Unit, y: Unit) -> bool: var p := int(x.hero or x.king); var q := int(y.hero or y.king); return p < q or (p == q and x.id < y.id))
	return l

## up to n more of them go and stand at a way, the nearest first, never the last man off another one that needs him
static func _send(b: Battle, men: Array, w: int, n: int, but: Array = []) -> int:
	var g := ground(b)
	var spots: Array = g.beside[w] + [g.ways[w].top]
	var sent := 0
	var loose: bool = (b.scenario as ChapterForks).bot_how == "loose"
	while sent < n:
		var best := {}
		for u: Unit in men:
			if not b.can_order(u) or u.acted or b.cp < b.cost(u) or post(b, u) == w: continue
			var from := post(b, u)
			if from >= 0 and from in but and _ours_at(b, from).size() < 2: continue
			var rg := b.move_range(u)
			for i: int in spots:
				if not rg.has(i) or b.unit_at(_cell(b, i)): continue
				# foot in good order stands where it's put. The others are easily driven off
				var s: float = rg[i].c + (6 if i == g.ways[w].top else 0) + (20 if u.hero or u.king else 0) + (0 if loose or u.cls in ["heavy", "pike", "spear"] else 6) - u.hp / (30.0 if loose else 15.0)
				if best.is_empty() or s < best.s: best = {"s": s, "u": u, "i": i}
		if best.is_empty(): break
		b.order_move(best.u, _cell(b, best.i))
		if b.can_order(best.u): b.finish_unit(best.u)
		sent += 1
	return sent

## how a set of standing and lying ways would turn out, with everybody where he is now
static func _bot_score(b: Battle, bits: int, c0: Dictionary) -> float:
	var r := of(b)
	var was: Array = r.shown
	r.shown = range(was.size()).map(func(w: int) -> int: return bits >> w & 1)
	var c := count(b)
	var s := 0.0
	var taken := -1
	for n in r.armies.size():
		var a: Dictionary = r.armies[n]
		var g := lead(b, a)
		if g == null: continue
		var x := _pick(b, n, g, c, taken)
		var w: int = x.way
		taken = w
		var inside := _in_path(b, w).filter(func(u: Unit) -> bool: return u.id in a.ids).size()
		if r.fell[w] == 0:
			s += 10.0 + inside * 4.0
			if x.how == "back": s += 8.0
			if c0.there[w] == 0: s -= 7.0 if inside == 0 else 14.0
			elif x.how == "scout" and r.shown[w] == 0: s -= 6.0
			elif r.shown[w] == 0: s += 2.0
			s -= float(ground(b).far[w].get(_at(b, g), 40)) * 0.1
		elif r.cut[w] == 0: s += 6.0
		else: s += -8.0 + mini(3, c0.there[w]) * 3.0
	r.shown = was
	# a way that says what isn't so is worth nothing by itself: fewer changes first
	for w in was.size(): if (bits >> w & 1) != was[w]: s -= 0.05
	return s

static func _bot_shows(b: Battle) -> void:
	var c := count(b)
	var best := -1
	var bs := -1e9
	for bits in 1 << of(b).shown.size():
		var bare := 0
		var bad := false
		for w in c.there.size(): if bits >> w & 1 and c.there[w] == 0: bare += 1; bad = bad or of(b).found[w] > 0
		if bad or bare > BANDS: continue
		var s := _bot_score(b, bits, c)
		if s > bs: bs = s; best = bits
	if best < 0: return
	for up: bool in [false, true]: for w in c.there.size(): if (best >> w & 1 == 1) == up: show(b, w, up)

## somebody of ours has just been struck on a top by a consul who believes in nothing else: he steps back off it, on to the rim, and
## lies down there with whoever is beside him
static func _bot_gives(b: Battle) -> void:
	var r := of(b)
	for id: Variant in r.struck.keys():
		var x: Array = r.struck[id]
		var u := b.unit_by_id(int(id))
		if x[2] < 0 or r.armies[x[2]].stage < 2 or b.turn > x[1] + 1 or r.fell[x[0]] or not u.alive() or u.acted or not b.can_order(u) or _at(b, u) != ground(b).ways[x[0]].top: continue
		if _ours_at(b, x[0]).size() < 2 or b.cp < b.cost(u): continue
		var rg := b.move_range(u)
		var to: Array = ground(b).beside[x[0]].filter(func(i: int) -> bool: return rg.has(i) and b.unit_at(_cell(b, i)) == null)
		if to.is_empty(): continue
		b.order_move(u, _cell(b, to[0]))
		if b.can_order(u): b.finish_unit(u)

static func _bot_good(b: Battle) -> void:
	var r := of(b)
	# the trees first, wherever waiting won't bring anybody more
	for w in r.fell.size():
		var men := would_shut(b, w)
		if r.fell[w] or men.is_empty(): continue
		var top := b.unit_at(_cell(b, ground(b).ways[w].top))
		var boss: bool = men.any(func(id: int) -> bool: return b.unit_by_id(id).boss != "")
		var a := army_of(b, b.unit_by_id(men[0]))
		var full: int = 2 if top and top.side == "A" or a.get("stage", 0) > 1 else 3
		if men.size() < full and not (men.size() >= 2 and boss) and not (men.size() >= 2 and b.turn >= HUNGRY): continue
		if _ours_at(b, w).is_empty() and _send(b, _hands(b), w, 1) == 0: continue
		fell(b, w)
		if b.over: return
	_bot_gives(b)
	_bot_shows(b)
	var loose: bool = (b.scenario as ChapterForks).bot_how == "loose"
	# then somebody to be there when they come, and two or three where there are no trees any more
	var now := eyes(b)
	var need := []
	for id: int in now: need.append(now[id].way)
	var keep := need.duplicate()
	for w in r.fell.size(): if closed_off(b, w) and _in_path(b, w).size(): keep.append(w); need.push_front(w)
	for w: int in need:
		var want := 1 if closed_off(b, w) else 3 if r.fell[w] else 2
		# (one that's nearly done for can't be counted on to hold anything)
		var there := _ours_at(b, w).filter(func(u: Unit) -> bool: return u.hp > 60 or loose).size()
		if there < want: _send(b, _hands(b), w, want - there, keep)
	for w: int in gets_out(b).map(func(id: int) -> int: return stands(b, b.unit_by_id(id))[0]): _send(b, _hands(b), w, 1, keep)
	_bot_shows(b)
	# and whoever has a good blow from where he stands strikes it
	for u: Unit in _hands(b):
		if b.over: return
		if not u.alive() or u.acted or b.cp < b.cost(u) or lies(b, u): continue
		var hit: Unit = null
		var most := 0.0
		for t in b.targets_from(u, b.hex_of(u)):
			var f := b.forecast(u, t)
			var s: float = f.a.dmg + f.kill_p * 40 - (f.c.dmg if f.c else 0.0) * (1.6 if u.hero or u.king else 0.8)
			if s > most: most = s; hit = t
		if hit: b.order_attack(u, hit, b.hex_of(u))

## and when the army was got away and they were left to it: everyone who hadn't sat down already marched out
static func left(b: Battle) -> Dictionary:
	var x := roll(b)
	var down: Array = of(b).laid.map(func(l: Dictionary) -> int: return l.id)
	return {"sat": x.sat.filter(func(l: Dictionary) -> bool: return l.id in down), "out": x.out + x.sat.filter(func(l: Dictionary) -> bool: return not l.id in down), "hurt": x.hurt}

## the ones behind push, and men who are shut in have one go at it. How much harder this blow is for it
static func push(b: Battle, a: Unit) -> float:
	if not on(b) or a.side != "B": return 1.0
	var s := stands(b, a)
	var n := 0
	for k in range(s[1] - 1, 0, -1):
		var u := b.unit_at(_cell(b, ground(b).ways[s[0]][STEPS[k]]))
		if u == null or u.side != "B" or u.routed: break
		n += 1
	return (1.0 + PUSH * n) * (CORNERED if shut(b, a) else 1.0)
