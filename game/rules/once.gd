class_name Once
extends RefCounted
## What each power can do once in a war, and only once (docs/r27-the-dead-king-rides.md). Macedon sends for the king. A Roman
## consul gives himself to the gods of the dead. Carthage lands three more elephants. Syracuse brings up the engines of Dionysius.
##
## It's called where your general has an army round him, and it is there at once, where everybody can see it. It strikes from
## that side's next turn on, so the other side always has a turn to get out of the way.
##
## A ride goes straight along one of the six lines from where the rider stands, through everybody in it, and nobody strikes back.
## Foot that faces it with a friend right behind them stops it dead (closed). Beasts go over their own men too, and turn on them when they are stopped.
##
## War.state.once: {A: {stage: "" / "here" / "spent", turn: when it was called, ids: the king or the beasts, or the consul, left: [ids that can
## still ride], salvos, mark: cell index or -1, at: where the consul fell, -1, until: the last turn that lasts, end}, B: ...}
## end: "" / "left" / "killed" / "carried" / "given" / "refused" / "fired" / "loosed"
## Event "once": {what: "called" / "arrived" / "goes" / "killed" / "carried" / "given" / "refused" / "mark" / "fall" / "over", side, k, ...}. A ride is
## king_charge, king_hit and king_done, as Alexander's is in the story, with `kind`, and `held`: who stopped it.

const KIND := {"mac": "king", "rom": "vow", "car": "beasts", "syr": "engines"}
const NAME := {"king": "Send for the king", "vow": "Vow yourself to the dead", "beasts": "Bring up the elephants", "engines": "Bring up the engines"}
const FROM := 4                ## the first turn anybody can
const NEED := 3                ## companies the general has round him
const NEAR := 3                ## and how near
const STAYS := 3               ## turns of his own the king has, and a consul has to find somebody
const REACH := {"king": 6, "vow": 6, "beasts": 4}
const BLOW := {"king": 0.45, "vow": 0.45, "beasts": 0.25}      ## of a company's full strength
const LORD := 0.6              ## a general's own guard takes this much of that
const HELD := 0.5              ## and so does whoever stops it
const SHUT := ["sea", "town", "wall", "gate", "mount", "fort"]
const WHOLE := 2.0 / 3.0       ## the strength it takes to stand there
const SHOCK := 30              ## morale each of them loses
const SIGHT := 10              ## and everyone of theirs within two hexes of the line
const CHEER := 15              ## when the king comes: his men, and theirs
const CHEER_AT := 4
const KILLED := -30            ## will, when the king is cut down
const GIVEN := 4               ## how near to where the consul fell his men won't run
const GIVEN_FOR := 3
const HARDER := 1.25
const REFUSED := -15           ## will, when the gods don't take him
const RIDES := 10             ## how far a consul on a horse goes in a turn
const BEASTS := 3
const BEAST_LVL := 4
const SALVOS := 3
const RANGE := 7
const HIT := 45
const ROUND := 22

static func fresh() -> Dictionary: return {"A": _none(), "B": _none()}
static func _none() -> Dictionary: return {"stage": "", "turn": 0, "ids": [], "left": [], "salvos": 0, "mark": -1, "at": -1, "until": 0, "end": ""}

static func of(w: War, side: String) -> Dictionary: return w.state.once[side]
static func kind(w: War, side: String) -> String: return KIND[w.fac_of(side)]
## he gave himself to the dead and they took him: gone from the war, and nobody's prisoner
static func given(w: War, side: String) -> bool: return w.state.get("once", {}).get(side, {}).get("end", "") == "given"
static func here(w: War, side: String) -> bool: return of(w, side).stage == "here"
static func _foe(side: String) -> String: return "B" if side == "A" else "A"
static func _war(b: Battle) -> War: return b.scenario as War if b.mode == "war" else null
static func general(w: War, side: String) -> Unit: return w.battle.hero_of("A") if side == "A" else Scheme.general(w)

## the riders this side has, and whether they have struck yet
static func riders(w: War, side: String) -> Array[Unit]:
	var out: Array[Unit] = []
	if not here(w, side): return out
	for u in w.battle.side_units(side): if u.id in of(w, side).left: out.append(u)
	return out
## can it strike yet
static func ready(w: War, side: String) -> bool: return here(w, side) and w.battle.turn > War._i(of(w, side).turn)
static func can_ride(w: War, u: Unit) -> bool: return u != null and u.side in ["A", "B"] and u.id in of(w, u.side).left and here(w, u.side)
## is this the consul with his head covered
static func veiled(w: War, u: Unit) -> bool: return u != null and u.side in ["A", "B"] and kind(w, u.side) == "vow" and can_ride(w, u)
static func vowed(b: Battle, u: Unit) -> bool: return (u.hero or u.boss != "") and b.scenario is War and b.scenario.state.has("once") and veiled(b.scenario as War, u)
## the king, and the beasts that came off the ships: nobody pays them and no plan of campaign counts on them
static func guest(w: War, u: Unit) -> bool: return u.side in ["A", "B"] and kind(w, u.side) != "vow" and u.id in of(w, u.side).ids

## he dies as he meant to
static func well(w: War, u: Unit) -> bool: return u.side in ["A", "B"] and kind(w, u.side) == "vow" and u.id in of(w, u.side).ids and (here(w, u.side) or of(w, u.side).end == "given")

# ------------------------------------------------------------------ calling it

## "" or why this side can't
static func can_call(w: War, side := "A") -> String:
	var b := w.battle
	if w.state.why != "" or not w.state.landing.is_empty(): return "There's no war to win yet"
	if of(w, side).stage != "": return "You've done that once in this war"
	if side == "A" and b.phase != "player": return "Wait for your turn"
	if b.turn < FROM: return "Not before turn %d" % FROM
	if Peace.truce(w): return "There's a truce"
	if Peace.offers(w): return "His herald is here. Answer him first"
	var g := host(w, side)
	if g == null or g.routed: return "Your general has to be on his feet"
	if round_him(w, side) < NEED: return "%s needs %d companies within %d hexes of him" % [g.name, NEED, NEAR]
	if kind(w, side) == "king" and _beside(w, g, 1).is_empty(): return "There's no room for him beside %s" % g.name
	return ""

## who it comes to. Your general sends for his himself. The other side's comes to whichever of his armies is up against yours, but a consul has to do it
## in person
static func host(w: War, side: String) -> Unit:
	if side == "A" or kind(w, side) == "vow": return general(w, side)
	var best: Unit = null
	var most := 0
	for u in w.battle.side_units(side):
		if u.routed or not (Fields.counts(u) or u.boss != "") or u.king: continue
		var round_ := 0
		for o in w.battle.side_units(side): if o != u and Fields.counts(o) and not o.routed and HexMap.dist(o, u) <= NEAR: round_ += 1
		if round_ < NEED: continue
		var s := _facing(w, u, side) * 10 + round_ + (2 if u.boss != "" else 0)
		if s > most: most = s; best = u
	return best

## companies of the other side near enough to matter
static func _facing(w: War, g: Unit, side: String) -> int:
	return w.battle.side_units(_foe(side)).filter(func(u: Unit) -> bool: return Fields.counts(u) and not u.routed and HexMap.dist(u, g) <= SEES).size()

static func round_him(w: War, side: String) -> int:
	var g := host(w, side)
	return 0 if g == null else w.battle.side_units(side).filter(func(u: Unit) -> bool: return u != g and Fields.counts(u) and not u.routed and HexMap.dist(u, g) <= NEAR).size()

## the free hexes nearest the general, behind him rather than in front
static func _beside(w: War, g: Unit, n: int) -> Array[Cell]:
	var b := w.battle
	var foes := b.side_units(_foe(g.side))
	var can: Array[Cell] = b.map.within(b.hex_of(g), 3).filter(func(c: Cell) -> bool: return not c.edge and c.cost() < 99 and not c.water() and c.t != "town" and b.unit_at(c) == null)
	can.sort_custom(func(x: Cell, y: Cell) -> bool:
		var p := HexMap.dist(x, g) * 3.0 - b.nearest_dist(x, foes)
		var q := HexMap.dist(y, g) * 3.0 - b.nearest_dist(y, foes)
		return p < q or (p == q and x.i < y.i))
	return can.slice(0, n)

## `at` is where the first salvo goes, for Syracuse
static func call_it(w: War, side := "A", at: Cell = null) -> bool:
	if can_call(w, side) != "": return false
	var k := kind(w, side)
	if k == "engines" and not zone(w, side).has(at.i if at else -1): return false
	var b := w.battle
	var x := of(w, side)
	var g := host(w, side)
	x.stage = "here"; x.turn = b.turn; x.until = b.turn + STAYS
	b.emit("once", {"what": "called", "side": side, "k": k, "id": g.id, "i": b.hex_of(g).i})
	var him := w.leader(side)
	match k:
		"king":
			var c := _beside(w, g, 1)[0]
			var u := b.mk_unit("king", side, c.q, c.r, {"king": true, "name": "Alexander", "fac": "mac", "lvl": 6, "facing": g.facing, "order": "hold"})
			u.acted = true
			x.ids = [u.id]
			for o in b.units:
				if not o.alive() or o == u or o.side == "N" or HexMap.dist(o, u) > CHEER_AT: continue
				if o.side == side: o.lift(CHEER)
				elif not o.routed: o.mor = maxf(1, o.mor - CHEER)
			b.log_chron("Alexander has come up to %s's army himself." % him, "gold" if side == "A" else "bad")
		"vow":
			x.ids = [g.id]
			# he does it from the saddle
			x.mv = g.mv
			g.mv = maxi(g.mv, RIDES); g.mounted = true
			b.log_chron("%s covered his head and gave himself and the other army to the gods of the dead." % him, "gold" if side == "A" else "bad")
		"beasts":
			for c in _beside(w, g, BEASTS):
				var u := b.mk_unit("elephant", side, c.q, c.r, {"fac": "car", "lvl": BEAST_LVL, "facing": g.facing})
				u.acted = true
				x.ids.append(u.id)
			b.log_chron("%s has had %d companies of elephants brought up from the ships." % [him, x.ids.size()], "gold" if side == "A" else "bad")
		"engines":
			x.salvos = SALVOS
			b.log_chron("%s has brought up the engines of Dionysius." % him, "gold" if side == "A" else "bad")
	x.left = x.ids.duplicate()
	# a consul says his piece before he does it
	if k == "vow": OnceTalk.say(w, "call_vow" + ("" if side == "A" else "_his"))
	b.emit("once", {"what": "arrived", "side": side, "k": k, "id": g.id, "i": b.hex_of(g).i, "ids": x.ids.duplicate()})
	if k != "vow": OnceTalk.say(w, "call_" + k + ("" if side == "A" else "_his"))
	if at: mark(w, side, at)
	b._look_again()
	return true

# ------------------------------------------------------------------ the lines

## would this company stop somebody riding at it along `dir`
static func closed(b: Battle, o: Unit, dir: int) -> bool:
	if not o.cls in ["spear", "pike", "heavy"] or o.routed or o.loose or o.hp < o.maxhp * WHOLE: return false
	if HexMap.dir_diff(o.facing, (dir + 3) % 6) > 1: return false
	var c := King._next(b, b.hex_of(o), dir)
	var f := b.unit_at(c) if c else null
	return f != null and f.side == o.side and not f.routed

## every ride there is from here: a number for each -> {to, dir, path: [Cell], hits: [Unit], held: Unit or null, key}. The number is the cell he
## comes out on. With no room beyond the last of them, or somebody who stops him, he pulls up in front, and it's their cell. Only water, walls, towns
## and mountains are in his way. `at` is a hex he hasn't gone to yet
static func lines(b: Battle, u: Unit, at: Cell = null, if_he_could := false) -> Dictionary:
	var w := _war(b)
	var out := {}
	if w == null or not (if_he_could or can_ride(w, u)): return out
	var k := kind(w, u.side)
	var foe := _foe(u.side)
	var from := at if at else b.hex_of(u)
	for dir in 6:
		var path: Array[Cell] = []
		var hits: Array[Unit] = []
		var last: Unit = null      # the last of theirs he has struck since he had anywhere to stop
		var any := false
		var open := 0              # how much of the way he can stop on
		var held: Unit = null
		var c := from
		for step in int(REACH[k]):
			c = King._next(b, c, dir)
			if c == null or c.edge or c.water() or c.t in SHUT or c.fire > 0: break
			var o := b.unit_at(c)
			if o == u: o = null
			if o and o.side == foe and closed(b, o, dir): held = o; hits.append(o); last = o; break
			path.append(c)
			if o == null:
				open = path.size(); last = null
				if any: out[c.i] = {"to": c, "dir": dir, "path": path.duplicate(), "hits": hits.duplicate(), "held": null, "key": c.i}
			elif o.side == foe: hits.append(o); any = true; last = o
			elif k == "beasts" and o.side == u.side: hits.append(o)
		if last: out[b.hex_of(last).i] = {"to": path[open - 1] if open else from, "dir": dir, "path": path.slice(0, open), "hits": hits.duplicate(), "held": held, "key": b.hex_of(last).i}
	return out

## what it does to each: [{id, dmg, dies, held}], and there's no luck in it
static func forecast(b: Battle, u: Unit, line: Dictionary) -> Array:
	return line.hits.map(func(o: Unit) -> Dictionary:
		var d := cost(b, u, o, o == line.held)
		return {"id": o.id, "dmg": d, "dies": o.hp <= d, "held": o == line.held})

static func cost(b: Battle, u: Unit, o: Unit, held := false) -> int:
	return maxi(1, Battle.jround(o.maxhp * float(BLOW[kind(_war(b), u.side)]) * (LORD if o.hero or o.boss != "" or o.king else 1.0) * (HELD if held else 1.0)))

static func why_not(b: Battle, u: Unit) -> String:
	var w := _war(b)
	if w == null or not can_ride(w, u): return "He has ridden once"
	if not ready(w, u.side): return "Next turn. They've only just come" if kind(w, u.side) != "vow" else "Next turn. He has only just said the words"
	if u.side == "A" and not b.can_order(u): return "They've had their turn"
	return "" if lines(b, u).size() else "Nobody of theirs stands in a straight line from here"

static func ride(b: Battle, u: Unit, key: int) -> bool:
	if why_not(b, u) != "": return false
	var line: Dictionary = lines(b, u).get(key, {})
	if line.is_empty(): return false
	var w := _war(b)
	var k := kind(w, u.side)
	var x := of(w, u.side)
	x.left.erase(u.id)
	var from := b.hex_of(u)
	var way := [[from.q, from.r]]
	for c: Cell in line.path: way.append([c.q, c.r])
	u.facing = int(line.dir)
	var blows := forecast(b, u, line)
	b.emit("king_charge", {"id": u.id, "path": way, "facing": u.facing, "hits": line.hits.map(func(o: Unit) -> int: return o.id), "last": false, "left": 0,
		"kind": k, "side": u.side, "held": line.held.id if line.held else 0})
	b.log_chron({"king": "The king charged.", "vow": "%s rode at them alone." % u.name, "beasts": "%s were let loose." % u.name}[k], "gold" if u.side == "A" else "bad")
	if line.to != from: b.place_unit(u, line.to)
	u.moved_now = true
	for f: Dictionary in blows:
		var o := b.unit_by_id(f.id)
		if not o.alive(): continue
		if o.side != u.side: Fields.opened(b, u, o)
		o.mor -= SHOCK * (HELD if f.held else 1.0)
		b.apply_damage(o, f.dmg, u if o.side != u.side else null)
		b.emit("king_hit", {"id": o.id, "by": u.id, "dmg": f.dmg, "hp": o.hp, "killed": not o.alive()})
		b.log_chron("%s for [b]%d[/b]%s." % [("%s stopped them" if f.held else "Through %s") % b.chron_name(o), f.dmg, "" if o.alive() else ", and they were [b]destroyed[/b]"], "good" if o.side == "B" else "bad")
	for o in b.side_units(_foe(u.side)):
		if o in line.hits or o.routed: continue
		if line.path.any(func(c: Cell) -> bool: return HexMap.dist(o, c) <= 2): o.mor = maxf(1, o.mor - SIGHT)
	b.emit("king_done", {"id": u.id, "last": false})
	b.add_fat(u, 45)
	b.arrived(u)
	b.check_boss_phases()
	if k == "vow": _given(w, u)
	elif k == "beasts" and line.held and u.alive() and u.bolt == 0:
		# they won't face it, and there's nowhere to go but back
		b.bolters.append([u.id, b.hex_of(line.held).i])
	if k == "beasts" and x.left.is_empty(): x.stage = "spent"; x.end = "loosed"
	if not u.alive(): b.after_action()
	elif u.side == "A": b.finish_unit(u)
	else: u.acted = true; b.after_action()
	return true

# ------------------------------------------------------------------ how it ends

## a consul dies of what he does, and his men have seen it
static func _given(w: War, u: Unit) -> void:
	var b := w.battle
	var x := of(w, u.side)
	x.stage = "spent"; x.end = "given"; x.at = b.hex_of(u).i; x.until = b.turn + GIVEN_FOR; x.left = []
	w.state.generalDown[u.side] = -1
	for o in b.side_units(u.side):
		if o == u or HexMap.dist(o, u) > GIVEN: continue
		if o.routed and not Fields.is_broken(b, o): o.routed = false; b.emit("rally", {"id": o.id})
		if not o.routed: o.mor = maxf(o.mor, o.mor_max * 0.8)
	b.emit("once", {"what": "given", "side": u.side, "k": "vow", "id": u.id, "i": x.at})
	b.log_chron("%s is dead, and it's what he wanted. For %d turns nobody of his near that place runs, and they hit a quarter harder." % [u.name, GIVEN_FOR], "gold" if u.side == "A" else "bad")
	OnceTalk.say(w, "given" + ("" if u.side == "A" else "_his"))
	if u.alive(): b.die(u, null)

## somebody has been cut down (War.on_death). True when that was all there is to say about it
static func fell(w: War, d: Unit) -> bool:
	if not d.side in ["A", "B"]: return false
	var x := of(w, d.side)
	if not d.id in x.ids: return false
	var was: bool = d.id in x.left and x.stage == "here"
	x.left.erase(d.id)
	if d.king:
		x.stage = "spent"; x.end = "killed"
		w.battle.emit("once", {"what": "killed", "side": d.side, "k": "king", "id": d.id, "i": w.battle.hex_of(d).i})
		w.battle.log_chron("Alexander is dead. He was cut down on the field, and this time everybody saw it.", "bad" if d.side == "A" else "gold")
		OnceTalk.say(w, "killed" + ("" if d.side == "A" else "_his"))
		Will.add(w, d.side, KILLED, "king")
		return true
	if kind(w, d.side) == "vow":
		if was: _given(w, d)          # it was all he asked for
		return x.end == "given"
	if x.left.is_empty() and x.stage == "here": x.stage = "spent"; x.end = "loosed"
	return false

## the start of a side's turn, and what falls or goes with it
static func turn(w: War, side: String) -> void:
	var b := w.battle
	var x := of(w, side)
	if x.end == "given" and b.turn == War._i(x.until) + 1: b.emit("once", {"what": "over", "side": side, "k": "vow", "i": x.at})
	if x.stage != "here": return
	if Peace.truce(w) and kind(w, side) != "beasts": _go(w, side); return
	match kind(w, side):
		"king": if b.turn > War._i(x.until): _go(w, side)
		"vow": if b.turn > War._i(x.until): _refused(w, side)
		"engines": _fall(w, side)

static func _go(w: War, side: String) -> void:
	var b := w.battle
	var x := of(w, side)
	x.stage = "spent"; x.left = []
	if x.end == "": x.end = "left"
	settle(w)
	var u := b.unit_by_id(x.ids[0]) if x.ids.size() else null
	if u and u.king and u.alive():
		b.emit("once", {"what": "goes", "side": side, "k": "king", "id": u.id, "i": b.hex_of(u).i})
		b.log_chron("The king rode back to his ship.", "")
		if side == "A" and x.end == "left": OnceTalk.say(w, "goes")
		b.remove_unit(u)

static func _refused(w: War, side: String) -> void:
	var b := w.battle
	var x := of(w, side)
	x.stage = "spent"; x.end = "refused"; x.left = []
	var u := b.unit_by_id(x.ids[0])
	if u: u.mounted = false; u.mv = War._i(x.get("mv", u.mv))
	b.emit("once", {"what": "refused", "side": side, "k": "vow", "id": x.ids[0], "i": -1})
	b.log_chron("%s found nobody to ride at. The gods haven't taken him, and his men know it." % w.leader(side), "bad" if side == "A" else "good")
	OnceTalk.say(w, "refused" + ("" if side == "A" else "_his"))
	Will.add(w, side, REFUSED, "refused_vow")

## his army has broken in a field the king was in: they get him away
static func broke(w: War, f: Dictionary, side: String) -> void:
	var x := of(w, side)
	if kind(w, side) != "king" or x.stage != "here" or not f[side].ids.has(x.ids[0]): return
	x.end = "carried"
	_go(w, side)

# ------------------------------------------------------------------ what a consul's death is worth

static func _held(w: War, side: String) -> bool: return side in ["A", "B"] and of(w, side).end == "given" and w.battle.turn <= War._i(of(w, side).until)
static func _at(w: War, side: String) -> Cell: return w.battle.map.cells[War._i(of(w, side).at)]
## men who won't run, and hit harder
static func fast(b: Battle, u: Unit, at: Cell = null) -> bool:
	var w := _war(b)
	return w != null and w.state.has("once") and _held(w, u.side) and HexMap.dist(at if at else b.hex_of(u), _at(w, u.side)) <= GIVEN
## an army with such men in it can't break
static func stands(b: Battle, f: Dictionary, side: String) -> bool:
	var w := _war(b)
	return w != null and _held(w, side) and Fields.men(b, f, side).any(func(u: Unit) -> bool: return not u.routed and fast(b, u))
static func hit(w: War, a: Unit, mods: Array) -> float:
	if not _held(w, a.side) or not fast(w.battle, a): return 1.0
	mods.append(["Their consul died for this" if a.side == "B" else "Our consul died for this", HARDER])
	return HARDER

# ------------------------------------------------------------------ the engines

static func zone(w: War, side: String) -> Dictionary:
	var out := {}
	var g := host(w, side)
	if g: for c in w.battle.map.within(w.battle.hex_of(g), RANGE): if not c.edge and c.t != "sea": out[c.i] = true
	return out

static func why_no_mark(w: War, side := "A") -> String:
	if not here(w, side) or kind(w, side) != "engines": return "The engines aren't here"
	if side == "A" and (w.battle.phase != "player" or w.battle.over): return "Not now"
	if War._i(of(w, side).salvos) <= 0: return "They've nothing left to shoot"
	return "" if host(w, side) else "Your general has to be on his feet"

static func mark(w: War, side: String, c: Cell) -> bool:
	if c == null or why_no_mark(w, side) != "" or not zone(w, side).has(c.i): return false
	of(w, side).mark = c.i
	settle(w)
	w.battle.emit("once", {"what": "mark", "side": side, "k": "engines", "i": c.i, "left": War._i(of(w, side).salvos)})
	return true

static func strength(b: Battle, c: Cell) -> Dictionary:
	var out := {}
	for n in b.map.within(c, 1): out[n.i] = HIT if n == c else ROUND
	return out

## Battle.falling is worked out from the marks, after loading and whenever they move
static func settle(w: War) -> void:
	w.battle.falling = {}
	for side: String in ["A", "B"]:
		var x := of(w, side)
		if x.stage == "here" and War._i(x.mark) >= 0: w.battle.falling.merge(strength(w.battle, w.battle.map.cells[War._i(x.mark)]))

## who would be hit if nobody moved: [{id, dmg, dies}]
static func under(b: Battle, c: Cell) -> Array:
	var on := strength(b, c)
	var out := []
	for n in b.map.within(c, 1):
		var u := b.unit_at(n)
		if u: out.append({"id": u.id, "dmg": on[n.i], "dies": u.hp <= on[n.i]})
	return out

static func _fall(w: War, side: String) -> void:
	var b := w.battle
	var x := of(w, side)
	if War._i(x.mark) < 0:
		if b.turn > War._i(x.turn) + STAYS * 2: _go(w, side)      # nobody has told them what to shoot at
		return
	var c: Cell = b.map.cells[War._i(x.mark)]
	var hits := under(b, c)
	x.salvos = War._i(x.salvos) - 1
	x.mark = -1
	if x.salvos <= 0: x.stage = "spent"; x.end = "fired"
	settle(w)
	b.emit("once", {"what": "fall", "side": side, "k": "engines", "i": c.i, "left": x.salvos, "ids": hits.map(func(h: Dictionary) -> int: return h.id)})
	b.log_chron("The stones came down%s." % ("" if hits.size() else " on empty ground"), "gold" if side == "A" else "bad")
	for h: Dictionary in hits:
		var u := b.unit_by_id(h.id)
		if not u.alive(): continue
		b.apply_damage(u, h.dmg, null)
		b.emit("hurt", {"id": u.id, "dmg": h.dmg, "hp": u.hp, "why": "engines"})
	var t := w.town_at(c)
	if t.size() and t.side != side and War._i(w.bld(t).get("walls", 0)) > 0:
		w.bld(t).walls = War._i(w.bld(t).walls) - 1
		if t.siege.size() and t.siege.side == side: t.siege.left = maxi(1, War._i(t.siege.left) - 1)
		b.emit("cell_text", {"i": c.i, "text": "A wall is down"})
		b.log_chron("The stones knocked a wall down at %s." % t.name, "good" if side == "A" else "bad")
		w.emit_town(t)

# ------------------------------------------------------------------ who thinks of doing it

const WORTH := 60.0            ## strength a ride has to be worth before anybody spends it
const SEES := 6                ## how near his general the other army has to be
const HIS_FROM := [10, 8, 5]    ## and the first turn he thinks of it, on Recruit, Veteran and Companion
const LATE := 14               ## from this turn on he isn't so particular

## what a ride is worth to the side that makes it
static func worth(b: Battle, u: Unit, line: Dictionary) -> float:
	var s := 0.0
	for f: Dictionary in forecast(b, u, line):
		var o := b.unit_by_id(f.id)
		var v: float = minf(f.dmg, o.hp) + (25.0 if f.dies else 0.0) + (12.0 if o.hero or o.boss != "" else 0.0) + (15.0 if o.mor - SHOCK - f.dmg * 0.45 <= 0 and not o.routed else 0.0)
		if o.routed: v *= 0.4
		s += v if o.side != u.side else -v * 1.1
	if line.held: s -= 30.0
	return s

## the one he would make now, {} when none is worth it. The screen draws it during your turn, so nothing here is left to luck
static func next(w: War, u: Unit, at: Cell = null, least := -1.0) -> Dictionary:
	var best := {}
	var bs := least if least >= 0.0 else _least(w, u.side)
	var all := lines(w.battle, u, at)
	for i: int in all:
		var s := worth(w.battle, u, all[i])
		if s > bs: bs = s; best = all[i]
	return best

static func _least(w: War, side: String) -> float:
	# a consul has nothing to lose by it, and a king who is about to go home has nothing to save it for
	if kind(w, side) == "vow": return 5.0
	return WORTH * (0.4 if w.battle.turn >= War._i(of(w, side).until) else 1.0) * (0.45 if kind(w, side) == "beasts" else 1.0)

## his turn opens, and whoever has a line rides it (Battle._open_his_turn)
static func opens(w: War) -> void:
	if not ready(w, "B"): return
	for u in riders(w, "B"):
		if w.battle.over or not u.alive() or u.routed or Bolting.out_of_hand(w.battle, u): continue
		var L := next(w, u)
		if L.size(): ride(w.battle, u, L.key)

## his turn is over: is this the day (War.his_done)
static func thinks(w: War) -> void:
	var b := w.battle
	if here(w, "B") and kind(w, "B") == "engines": _aim(w, "B"); return
	if b.turn < HIS_FROM[w._hard()] or can_call(w, "B") != "": return
	var g := host(w, "B")
	var ours := _facing(w, g, "B")
	var late := b.turn >= LATE
	if ours < (2 if late else 3): return
	match kind(w, "B"):
		"vow":
			var f := Fields.of(b, g)
			var low := War._i(w.state.will.B) < 80 or (f.size() and Fields.morale(b, f, "B") < 80.0)
			if (low or late) and lines(b, g, null, true).size(): call_it(w, "B")
		"engines":
			var c := _best_mark(w, "B")
			if c: call_it(w, "B", c)
		_: call_it(w, "B")

static func _aim(w: War, side: String) -> void:
	var c := _best_mark(w, side)
	if c: mark(w, side, c)

## where they stand thickest and can't all get away
static func _best_mark(w: War, side: String) -> Cell:
	var b := w.battle
	var best: Cell = null
	var bs := 30.0 if side == "A" else 40.0       # he keeps the stones till they'll hit something: anybody can see where they're aimed
	if host(w, side) == null: return null
	for i: int in zone(w, side):
		var c: Cell = b.map.cells[i]
		var s := 0.0
		for f: Dictionary in under(b, c):
			var u := b.unit_by_id(f.id)
			if u.side == "N": continue
			if u.side == side: s -= f.dmg * (2.5 if u.hero or u.boss != "" else 1.4)
			else: s += minf(f.dmg, u.hp) * (1.0 if b.in_contact(u) or u.cls == "siege" or w.town_at(b.hex_of(u)).size() else 0.4) + (12.0 if f.dies else 0.0)
		if s > bs: bs = s; best = c
	return best

# -- how the enemy's king and consul spend the rest of a turn (War.goes_alone, own_turn)

static func alone(w: War, u: Unit) -> bool: return u.side == "B" and (u.king or veiled(w, u))

static func own_turn(w: War, u: Unit) -> void:
	var b := w.battle
	u.acted = true
	if can_ride(w, u):
		# somewhere with a line, and not under everybody's spears
		var rg := b.move_range(u)
		var to := b.hex_of(u)
		var bs := -1e9
		var foes := b.side_units("A")
		for i: int in [to.i] + rg.keys():
			var c: Cell = b.map.cells[i]
			var L := next(w, u, c, 0.0)
			var s: float = (worth(b, u, L) if L.size() else 0.0) - (0.0 if kind(w, "B") == "vow" else b.threat_at(u, c) * 9.0) - b.nearest_dist(c, foes) * 2.0
			if s > bs: bs = s; to = c
		if to != b.hex_of(u): b.move_unit(u, to, rg)
		# he looks down the road he means to take
		var L := next(w, u, null, 0.0)
		if L.size() and u.alive(): u.facing = int(L.dir); b.emit("face", {"id": u.id, "facing": u.facing})
		return
	var best: Unit = null
	var most := 0.0
	for d in b.targets_from(u, b.hex_of(u)):
		var f := b.forecast(u, d, b.hex_of(u))
		var s: float = f.a.dmg - (f.c.dmg if f.c else 0.0)
		if d.side == "A" and s > most: most = s; best = d
	if best: b.attack(u, best)

# ------------------------------------------------------------------ the bot

static func bot(w: War) -> void:
	var b := w.battle
	if here(w, "A"):
		if kind(w, "A") == "engines": _aim(w, "A"); return
		if not ready(w, "A"): return
		for u in riders(w, "A"):
			if b.over or not b.can_order(u): continue
			var at := b.hex_of(u)
			var L := next(w, u)
			var bs := worth(b, u, L) if L.size() else 0.0
			var rg := b.move_range(u)
			for i: int in rg:
				var y := next(w, u, rg[i].h)
				if y.size() and worth(b, u, y) > bs + 5.0: bs = worth(b, u, y); L = y; at = rg[i].h
			if L.is_empty(): continue
			if at != b.hex_of(u): b.order_move(u, at)
			if b.can_order(u) and why_not(b, u) == "": ride(b, u, L.key)
		return
	if can_call(w) != "": return
	var g := general(w, "A")
	var his: Array = b.side_units("B").filter(func(u: Unit) -> bool: return Fields.counts(u) and not u.routed and HexMap.dist(u, g) <= CHEER_AT)
	if his.size() < (2 if b.turn >= LATE else 3): return
	match kind(w, "A"):
		"vow":
			var f := Fields.of(b, g)
			if War._i(w.state.will.A) < 45 or (f.size() and Fields.morale(b, f, "A") < 45.0): call_it(w)
		"engines":
			var c := _best_mark(w, "A")
			if c: call_it(w, "A", c)
		_: call_it(w)
