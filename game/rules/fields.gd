class_name Fields
extends RefCounted
## The armies of a War that have met. A blow between two of them with NEED companies or more on each side close by opens a
## field, and from then on that fight keeps its own count of what each side has left in it, by Army's sums. An army can
## break in one field while the war goes on everywhere else.
## War.state.fields: [{id, opened, last: the turn of the last blow, A: SIDE, B: SIDE, broke: "" / "A" / "B", at: cell index
## of the baggage once it has broken, shown: [ours, theirs] as last announced}], SIDE: {ids: {unit id: strength on
## joining, 0 for whoever doesn't count}, ledger, ft, fn: the last turn it was struck from the side and how often, gen:
## the turn its general fell}
## War.state.broken: {unit id: the turn it rallies}. War.state.fought: how many fields there have been
##
## Companies are kept by id. One that is no longer anywhere has been lost, unless it took ship or marched off unhurt.

const NEED := 3                ## companies a side for a fight to be one between armies
const REACH := 3               ## and how near the blow they have to be. Everybody as near as that is in it
const GAP := 2                 ## whoever ends a turn this close to somebody in a field joins it, and two fields this close are one
const AWAY := 5                ## a company farther than this from all of theirs, with nobody of its own between, has left it
const QUIET := 2               ## turns without a blow before everybody gives it up
const LOSS := 110.0            ## what losing all of an army costs it. War has no camps and no spear to take, so more than the story's 70
const WILL := -15              ## what a broken army costs the power it belonged to
const RALLY := 3               ## turns before broken companies are in order again
const RALLY_ROME := 2
const HEART := 40.0            ## and the morale they have then
const HOME := 1                ## they stop running this many steps from a town of their own

# ------------------------------------------------------------------ which fight is it

static func _all(b: Battle) -> Array: return b.scenario.state.get("fields", []) if b.mode == "war" and b.scenario else []
static func open(b: Battle) -> Array: return _all(b).filter(func(f: Dictionary) -> bool: return f.broke == "")
static func any(b: Battle) -> bool: return b.mode == "war" and not open(b).is_empty()
static func by_id(b: Battle, id: int) -> Dictionary:
	for f: Dictionary in _all(b): if int(f.id) == id: return f
	return {}

## the open field a company is in, {} when in none. Every blow anybody thinks of asks this
static func of(b: Battle, u: Unit) -> Dictionary:
	if b.mode != "war" or u.side == "N": return {}
	for f: Dictionary in _all(b): if f.broke == "" and f[u.side].ids.has(u.id): return f
	return {}

## is it in one as far as breath, bolting and blows from a second side go? Not for the blow that brings it in, or that
## blow would do something its forecast never said
static func fights(b: Battle, u: Unit) -> bool: return not b.newly.has(u.id) and not of(b, u).is_empty()

## everybody who belongs to a field that isn't over, the dead with them: {unit id: true}. The save leaves out the rest
## of the dead
static func members(b: Battle) -> Dictionary:
	var out := {}
	if b.scenario == null: return out
	for f: Dictionary in b.scenario.state.get("fields", []):
		for side: String in ["A", "B"]:
			for id: Variant in f[side].ids: out[int(id)] = true
	return out

## the living of one side of it
static func men(b: Battle, f: Dictionary, side: String) -> Array[Unit]: return b.side_units(side).filter(func(u: Unit) -> bool: return f[side].ids.has(u.id))

## a town's own militia stays by its walls whoever holds the town
static func counts(u: Unit) -> bool: return Army.counts(u) and u.t != "militia"
## men who ran when their army broke, and haven't come together again
static func is_broken(b: Battle, u: Unit) -> bool: return b.mode == "war" and b.scenario != null and b.scenario.state.get("broken", {}).has(u.id)
static func may_join(b: Battle, u: Unit) -> bool:
	return u.side != "N" and u.alive() and not u.routed and u.t != "militia" and u.ai != "watch" and not u.unseen and not is_broken(b, u)

## companies that stand within `gap` hexes of the next, as arrays of Unit
static func groups(b: Battle, side: String, gap := 2) -> Array:
	var left: Array[Unit] = b.side_units(side).filter(func(u: Unit) -> bool: return counts(u) and not u.routed)
	var out := []
	while left.size():
		var g: Array[Unit] = [left.pop_back()]
		var at := 0
		while at < g.size():
			for i in range(left.size() - 1, -1, -1): if HexMap.dist(left[i], g[at]) <= gap: g.append(left[i]); left.remove_at(i)
			at += 1
		out.append(g)
	return out

# ------------------------------------------------------------------ what each side has left. Army asks

static func joined(f: Dictionary, side: String) -> float:
	var all := 0.0
	for id: int in f[side].ids: all += float(f[side].ids[id])
	return all

## out of a hundred, before it is cut off at either end
static func raw(b: Battle, f: Dictionary, side: String) -> float:
	var ids: Dictionary = f[side].ids
	var stand := 0.0
	for u in b.units: if u.side == side and ids.has(u.id) and u.alive(): stand += float(ids[u.id]) * (1.0 - Army.ROUTED if u.routed else 1.0)
	var all := joined(f, side)
	return 100.0 - float(f[side].ledger) - (LOSS * (all - stand) / all if all > 0.0 else 0.0)

## companies it has had, and those still in order
static func came(f: Dictionary, side: String) -> int:
	var n := 0
	for id: int in f[side].ids: if float(f[side].ids[id]) > 0.0: n += 1
	return n
static func standing(b: Battle, f: Dictionary, side: String) -> int:
	var n := 0
	for u in b.units: if u.side == side and u.alive() and not u.routed and float(f[side].ids.get(u.id, 0.0)) > 0.0: n += 1
	return n

static func morale(b: Battle, f: Dictionary, side: String) -> float: return Army.morale(b, side, f)
## [ours, theirs] in whole numbers
static func bar(b: Battle, f: Dictionary) -> Array: return Army.bar(b, f)

static func note(b: Battle, f: Dictionary) -> void:
	var now := bar(b, f)
	if now == f.shown: return
	var was: Array = f.shown
	f.shown = now
	b.emit("field", {"id": f.id, "what": "bar", "A": now[0], "B": now[1], "was": was})

# ------------------------------------------------------------------ who is in it

static func _side() -> Dictionary: return {"ids": {}, "ledger": 0.0, "ft": 0, "fn": 0, "gen": 0}

static func _join(b: Battle, f: Dictionary, u: Unit) -> void:
	f[u.side].ids[u.id] = maxf(1.0, u.hp) if counts(u) else 0.0

## a blow is about to land between these two. Called from Battle._attack, before anybody is hurt
static func opened(b: Battle, a: Unit, d: Unit) -> void:
	if b.mode != "war" or a.side == d.side or a.side == "N" or d.side == "N" or is_broken(b, a) or is_broken(b, d): return
	var f := _of_two(b, of(b, a), of(b, d))
	if f.is_empty():
		var near: Array[Unit] = []
		var n := {"A": 0, "B": 0}
		for u in b.units:
			if not may_join(b, u) or HexMap.dist(u, d) > REACH: continue
			near.append(u)
			if counts(u): n[u.side] += 1
			f = _of_two(b, f, of(b, u))
		if f.is_empty():
			if n.A < NEED or n.B < NEED: return
			b.scenario.state.fought = int(b.scenario.state.get("fought", 0)) + 1
			f = {"id": b.scenario.state.fought, "opened": b.turn, "last": b.turn, "A": _side(), "B": _side(), "broke": "", "at": -1, "shown": [100, 100]}
			b.scenario.state.fields.append(f)
			for u in near: _enlist(b, f, u)
			b.emit("field", {"id": f.id, "what": "open", "i": b.hex_of(d).i, "A": f.A.ids.keys(), "B": f.B.ids.keys()})
		else: for u in near: _enlist(b, f, u)
	for u: Unit in [a, d]: if may_join(b, u): _enlist(b, f, u)
	f.last = b.turn

## a company is in one field at a time
static func _enlist(b: Battle, f: Dictionary, u: Unit) -> void:
	if of(b, u).size(): return
	_join(b, f, u)
	b.newly[u.id] = true

## the older of two takes the other in, with everything that has been done to either. Either may be {}
static func _of_two(b: Battle, f: Dictionary, g: Dictionary) -> Dictionary:
	if f.is_empty(): return g
	if g.is_empty() or f.id == g.id: return f
	if int(g.id) < int(f.id): var x := f; f = g; g = x
	for s: String in ["A", "B"]:
		var to: Dictionary = f[s]
		var from: Dictionary = g[s]
		to.ids.merge(from.ids)
		to.ledger = float(to.ledger) + float(from.ledger)
		if int(from.ft) > int(to.ft): to.ft = from.ft; to.fn = from.fn
		elif int(from.ft) == int(to.ft): to.fn = mini(Army.FLANK_MAX, int(to.fn) + int(from.fn))
		to.gen = maxi(int(to.gen), int(from.gen))
	f.last = maxi(int(f.last), int(g.last))
	_close(b, g, "merged", {"into": f.id})
	note(b, f)
	return f

static func _close(b: Battle, f: Dictionary, how: String, more := {}) -> void:
	b.scenario.state.fields.erase(f)
	b.emit("field", {"id": f.id, "what": "close", "how": how}.merged(more))

## whoever has taken ship or marched off unhurt is out of it and hasn't been lost
static func _strike_off(b: Battle, f: Dictionary) -> void:
	var off := {}
	for s: Dictionary in b.scenario.state.get("ships", []): off[int(s.id)] = true
	for u in b.units: if u.gone and u.hp > 0: off[u.id] = true
	for s: String in ["A", "B"]: for id: int in f[s].ids.keys(): if off.has(id): f[s].ids.erase(id)

## a side's turn is over: who has left the field, who has come up to it, and which two are one now. Then an army with next
## to nothing left breaks, as in the story. Battle.check_end sees to that
static func turn_over(b: Battle, side: String) -> void:
	if not any(b): return
	for f: Dictionary in open(b):
		_strike_off(b, f)
		_leave(b, f, side)
		if came(f, side) == 0 or came(f, Army.other(side)) == 0: _close(b, f, "apart")
	for f: Dictionary in open(b):
		var here := men(b, f, "A") + men(b, f, "B")
		var come := b.side_units(side).filter(func(u: Unit) -> bool: return may_join(b, u) and of(b, u).is_empty() and here.any(func(o: Unit) -> bool: return not o.routed and HexMap.dist(u, o) <= GAP))
		for u: Unit in come: _join(b, f, u)
	var all := open(b)
	for i in all.size(): for j in range(i + 1, all.size()):
		var f := by_id(b, all[i].id)
		var g := by_id(b, all[j].id)
		if f.size() and g.size() and _touch(b, f, g): _of_two(b, f, g)
	for f: Dictionary in open(b): Army.falter(b, f); note(b, f)

static func _touch(b: Battle, f: Dictionary, g: Dictionary) -> bool:
	var ours := men(b, f, "A") + men(b, f, "B")
	var theirs := men(b, g, "A") + men(b, g, "B")
	return ours.any(func(u: Unit) -> bool: return not u.routed and theirs.any(func(o: Unit) -> bool: return not o.routed and HexMap.dist(u, o) <= GAP))

## A company can be marched out of a fight that is going badly. It has left once it is AWAY from all of theirs and there is
## no line of its own men, each GAP from the next, between it and somebody who isn't. If the whole army gets away
## like that nobody has broken
static func _leave(b: Battle, f: Dictionary, side: String) -> void:
	var mine := men(b, f, side).filter(func(u: Unit) -> bool: return not u.routed)
	var foes := men(b, f, Army.other(side)).filter(func(u: Unit) -> bool: return not u.routed)
	var stay: Array = mine.filter(func(u: Unit) -> bool: return b.nearest_dist(u, foes) <= AWAY)
	var at := 0
	while at < stay.size():
		for u: Unit in mine: if not u in stay and HexMap.dist(u, stay[at]) <= GAP: stay.append(u)
		at += 1
	if stay.size() == mine.size() or foes.is_empty(): return
	for u: Unit in mine: if not u in stay: f[side].ids.erase(u.id)
	if standing(b, f, side) == 0: f[side].ids = {}

# ------------------------------------------------------------------ the break

## after every order: who has broken. Called from Battle.check_end
static func settle(b: Battle) -> void:
	if b.scenario == null or b.over: return
	for f: Dictionary in open(b):
		_strike_off(b, f)
		note(b, f)
		var s := _verdict(b, f)
		if s != "": _break(b, f, s)
	WarPursuit.after(b)

## which side of it has broken, "" for neither. When both have, whoever is acting has won, but not with one company
static func _verdict(b: Battle, f: Dictionary) -> String:
	var who := "A" if b.turn_side != "B" else "B"
	var they := Army.other(who)
	if Army.broken(b, they, f) and not (Army.broken(b, who, f) and Army._spent(b, who, f)): return they
	return who if Army.broken(b, who, f) else ""

static func _break(b: Battle, f: Dictionary, side: String) -> void:
	f.broke = side
	var w := b.scenario as War
	var run := men(b, f, side)
	var g := Army.general(b, side, f)
	f.at = _baggage(b, f, side, g)
	b.emit("break", {"side": side, "field": f.id, "at": f.at, "general": g.id if g else 0, "rings": Army.rings(b, side, f), "name": g.name if g else ""})
	b.log_chron("Their army broke and ran%s." % _near(w, f.at) if side == "B" else "Our army broke and ran%s." % _near(w, f.at), "gold" if side == "B" else "bad")
	var back := b.turn + (RALLY_ROME if w.fac_of(side) == "rom" else RALLY)
	for u in run:
		u.routed = true
		u.wall = false; u.ready = 0; u.braced = false; u.firm = false; u.away = false; u.second = false
		# a general is only ever as lost as the day is. He has himself in hand again by his next turn
		w.state.broken[u.id] = b.turn + 1 if _lord(u) else back
		if not _lord(u): u.mor = 0
	# and whoever had run from them comes back to look
	for u in men(b, f, Army.other(side)): if u.routed: u.routed = false; u.mor = maxf(u.mor, HEART); b.emit("rally", {"id": u.id})
	run.sort_custom(func(x: Unit, y: Unit) -> bool:
		var foes := b._foes_of(side)
		var dx := b.nearest_dist(x, foes)
		var dy := b.nearest_dist(y, foes)
		return dx < dy or (dx == dy and x.id < y.id))
	b.fleeing.append([f, side, run])
	# on his turn they run one at a time, with room for the screen to draw (Battle.run_ai). On ours it can't wait
	if b.phase != "enemy": run_off(b, false)

static func _lord(u: Unit) -> bool: return u.boss != "" or u.hero

static func _near(w: War, i: int) -> String:
	return " near %s" % Sea.near_town(w, w.battle.map.cells[i]) if i >= 0 else ""

## what they leave behind stands where the general stood, or the best company if he wasn't there, or the last of them to
## fall if nobody is left
static func _baggage(b: Battle, f: Dictionary, side: String, g: Unit) -> int:
	if g: return b.hex_of(g).i
	var best: Unit = null
	for u in b.units:
		if u.side != side or not f[side].ids.has(u.id): continue
		if best == null or [u.alive(), u.lvl, u.hp, u.maxhp, -u.id] > [best.alive(), best.lvl, best.hp, best.maxhp, -best.id]: best = u
	return b.hex_of(best).i if best else -1

## the companies of every army that has just broken get their first run. A coroutine when `slow`
static func run_off(b: Battle, slow := true) -> void:
	while b.fleeing.size():
		var x: Array = b.fleeing.pop_front()
		var f: Dictionary = x[0]
		var side: String = x[1]
		var gone: Array[Unit] = []
		for u: Unit in x[2]:
			if slow: await b._breath()
			if not u.alive(): continue
			flee(b, u, gone, u.mv + Army.LIGHTER if Pursuit.quarters(u) > 1 else maxi(2, u.mv / 2))
			gone.append(u)
		_clear(b, f)
		Will.add(b.scenario, side, WILL, "broken")
		Scheme.broke(b.scenario, f, side)

## nobody who is running stops by the wagons
static func _clear(b: Battle, f: Dictionary) -> void:
	if int(f.at) < 0: return
	var c: Cell = b.map.cells[int(f.at)]
	var u := b.unit_at(c)
	if u == null or not is_broken(b, u): return
	var rg := b.move_range(u)
	var best: Cell = null
	for i: int in rg: if rg[i].h != c and (best == null or rg[i].c < rg[best.i].c): best = rg[i].h
	if best: b.move_unit(u, best, rg)

# ------------------------------------------------------------------ the way home

## a broken company makes for the nearest town of its own, round whoever is in the way
static func flee(b: Battle, u: Unit, gone: Array = [], far := -1) -> void:
	u.acted = true
	var home := homeward(b, u.side)
	var here := b.hex_of(u)
	if home.get(here.i, 999.0) <= HOME: return
	var foes := b.side_units(Army.other(u.side)).filter(func(o: Unit) -> bool: return not o.routed)
	var rg := b.move_range(u, far)
	var best := here
	var bs := -1e9
	for i: int in rg:
		var h: Cell = rg[i].h
		var s: float = -home.get(i, 60.0) + mini(b.nearest_dist(h, foes), Army.APART) * 1.5 + minf(Army.APART, b.nearest_dist(h, gone)) * 0.4 - rg[i].c * 0.01
		if s > bs: bs = s; best = h
	if best != here: b.move_unit(u, best, rg)

## how far it is on foot from every hex to the nearest town of this side's that isn't under siege: {cell index: steps}, {}
## when it has none. Every company that runs asks, so it is kept until a town changes hands
static func homeward(b: Battle, side: String) -> Dictionary:
	var w := b.scenario as War
	var towns := w.towns_of(side)
	var free := towns.filter(func(t: Dictionary) -> bool: return t.siege.is_empty())
	if free.size(): towns = free
	var at := towns.map(func(t: Dictionary) -> int: return int(t.i))
	var had: Array = b.homes.get(side, [[], {}])
	if had[0] == at: return had[1]
	var out := {}
	var rings: Array = [[]]
	for i: int in at: out[i] = 0; rings[0].append(b.map.cells[i])
	var n := 0
	while n < rings.size():
		for c: Cell in rings[n]:
			if out[c.i] != n: continue
			for h in b.map.neighbors(c):
				if h.edge or h.cost() >= 99 or out.get(h.i, 1 << 20) <= n + h.cost(): continue
				out[h.i] = n + h.cost()
				while rings.size() <= out[h.i]: rings.append([])
				rings[out[h.i]].append(h)
		n += 1
	for i: int in out: out[i] = out[i] / 2.0
	b.homes[side] = [at, out]
	return out

# ------------------------------------------------------------------ the turn

## a side's turn begins: its broken companies come together or go home for good, and a general who was carried off is
## back. When it's ours the fights nobody has struck a blow in for QUIET turns are over
static func turn(b: Battle, side: String) -> void:
	var w := b.scenario as War
	if w == null: return
	if side == "A": for f: Dictionary in open(b): if b.turn - int(f.last) > QUIET: _close(b, f, "quiet")
	if side == "B": _general_back(w)
	_rally(w, side)

static func _rally(w: War, side: String) -> void:
	var b := w.battle
	var list: Dictionary = w.state.broken
	if list.is_empty(): return
	var has_home := w.towns_of(side).size() > 0
	var lost: Array[Unit] = []
	var up: Array[Unit] = []
	for id: int in list.keys():
		var u := b.unit_by_id(id)
		if u == null or not u.alive(): list.erase(id); continue
		if u.side != side: continue
		if not has_home and not _lord(u): lost.append(u); list.erase(id); continue
		if b.turn < int(list[id]) or b.side_units(Army.other(side)).any(func(o: Unit) -> bool: return not o.routed and HexMap.dist(o, u) == 1): continue
		list.erase(id)
		u.routed = false
		u.mor = maxf(u.mor, HEART)
		b.emit("rally", {"id": u.id})
		if not _lord(u): up.append(u)
	if lost.size(): b.withdraw(lost, "%s had no town left to run to, and went home." % _so_many(w, side, lost.size()))
	if up.size(): b.log_chron("%s in order again." % (_so_many(w, side, up.size()) + (" is" if up.size() == 1 else " are")), "good" if side == "A" else "foe")

static func _so_many(w: War, side: String, n: int) -> String:
	var whose := "of ours" if side == "A" else "of %s's" % War.FAC[w.fac_of(side)].n
	return "%s %s that broke" % ["One company" if n == 1 else "%d companies" % n, whose]

## A general struck down in a fight is carried off, on either side. Ours comes back in War._turn_start. This is his
static func lord_down(b: Battle, d: Unit) -> void:
	if d.side != "B": return
	b.scenario.state.generalDown.B = War.DOWN + (1 if b.turn_side == "A" else 0)

static func _general_back(w: War) -> void:
	var n := int(w.state.generalDown.B)
	if n <= 0: return
	w.state.generalDown.B = n - 1
	if n > 1: return
	var b := w.battle
	var at := w._muster_cell("B")
	var h := b.free_near(at) if at else null
	if h == null: w.state.generalDown.B = 1; return
	var k: String = War.FAC[w.state.foe].boss
	var u := b.mk_unit(DB.boss(k).base, "B", h.q, h.r, {"boss": k, "fac": w.state.foe})
	b.log_chron("%s is on his feet again." % u.name, "foe")
