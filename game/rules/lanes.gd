class_name Lanes
extends RefCounted
## The Halycus, and Decius under Vesuvius: a company of foot can open lanes through its ranks. It takes their turn. A chariot that charges them runs
## straight through, hurts nobody, pulls up on the nearest free hex behind with its back to them, and does nothing on
## its next turn. The drivers judge the charge as if the ranks were closed, because by the time they can see it's too late.
## Anyone who comes at open ranks on his feet or on a horse hits them harder. (Gaugamela, against the scythes.)
##
## The scenario's state.piece: {open: [ids of ours with lanes open], stuck: {id of a chariot: the last turn it can do nothing}}

const LOOSE := 1.25            ## what everyone else's blows do to open ranks, hand to hand
const CROWD := 25.0             ## how much further Decius would sooner ride than pull up beside one more of us
const FAR := 3                 ## how far behind them there has to be room

static func fresh() -> Dictionary: return {"open": [], "stuck": {}}

static func tidy(o: Dictionary) -> Dictionary:
	var p := fresh()
	p.open = o.get("open", []).map(func(x) -> int: return int(x))
	for id in o.get("stuck", {}): p.stuck[int(id)] = int(o.stuck[id])
	return p

static func of(b: Battle) -> Dictionary:
	if b.scenario == null or not b.scenario.lanes(): return {}
	if not b.scenario.state.has("piece"): b.scenario.state.piece = fresh()
	return b.scenario.state.piece

static func opened(b: Battle, u: Unit) -> bool: return u.id in of(b).get("open", [])

## our turn begins: ranks closed again
static func close(b: Battle) -> void: of(b).open = []

static func why_not(b: Battle, u: Unit) -> String:
	if of(b).is_empty() or u == null or not (u.cls in Battle.INF or b.scenario.opens(u)): return "Only foot can do this"
	if opened(b, u): return "The lanes are open"
	if not b.can_order(u) or u.away or Pursuit.on(b): return "They've had their turn"
	return ""

## they may march first. The order is what they do when they get there
static func open(b: Battle, u: Unit) -> bool:
	if why_not(b, u) != "" or not b.pay(u): return false
	of(b).open.append(u.id)
	u.braced = false
	u.wall = false
	b.emit("lanes", {"what": "open", "id": u.id, "a": 0, "to": -1})
	b.log_chron("%s opened lanes in their ranks." % u.name)
	b.finish_unit(u)
	return true

static func _runs_on(b: Battle, a: Unit) -> bool: return a.cls == "chariot" or b.scenario.runs_on(a)

## would a blow from this one go through and out the other side
static func through(b: Battle, a: Unit, d: Unit, from: Cell = null) -> bool:
	return a.side == "B" and _runs_on(b, a) and opened(b, d) and not d.routed and HexMap.dist(from if from else b.hex_of(a), d) == 1

## where a chariot coming from here would pull up, or null when there's no room behind and it stops where it is
static func stop(b: Battle, a: Unit, d: Unit, from: Cell) -> Cell:
	var here := b.hex_of(d)
	var way := HexMap.axial_to_world(here.q - from.q, here.r - from.r).normalized()
	var best: Cell = null
	var bs := 1e9
	if Vow.is_he(b, a):
		var shown := Vow._way(b, d, 1)
		if shown != null and (b.unit_at(shown) == null or b.unit_at(shown) == a) and Vow.beside(b, shown).size() < Vow.BESIDE: return shown
	for c in b.map.within(here, FAR):
		if c == here or c == from or b.step_cost(a, c) >= 99 or (b.unit_at(c) and b.unit_at(c) != a) or b.lair.has(c.i) or c.fire > 0: continue
		# horses that have bolted through a line don't stop to rob tents or pick up spears
		if c.i == int(b.spear.get("i", -1)) or c == Army.camp(b, "A"): continue
		var on := HexMap.axial_to_world(c.q - here.q, c.r - here.r).normalized().dot(way)
		if on < 0.4: continue
		var s := HexMap.dist(c, here) * 10.0 - on * 5.0 + c.i * 0.0001
		if Vow.is_he(b, a):
			# he looks where he's going: away from most of us if he can, and never among as many as could hold him
			var by := Vow.beside(b, c).size()
			if by >= Vow.BESIDE: continue
			s += maxi(0, by - 1) * CROWD
		if s < bs: bs = s; best = c
	return best

## a blow is about to land. True when it went through the lanes and there's nothing more to it
static func run_through(b: Battle, a: Unit, d: Unit) -> bool:
	if not through(b, a, d): return false
	var from := b.hex_of(a)
	var here := b.hex_of(d)
	var to := stop(b, a, d, from)
	a.charged = false
	a.acted = true
	a.facing = HexMap.dir_to(from, here)
	if a.cls == "chariot": of(b).stuck[a.id] = b.turn + 1
	b.emit("lanes", {"what": "through", "id": d.id, "a": a.id, "to": to.i if to else -1})
	if to:
		b.place_unit(a, to)
		b.emit("move", {"id": a.id, "path": [[from.q, from.r], [here.q, here.r], [to.q, to.r]], "facing": a.facing})
		b.scenario.on_move(a, to)
	else: b.emit("face", {"id": a.id, "facing": a.facing})
	b.add_fat(a, 16)
	b.log_chron("%s charged down the lanes %s had opened and touched nobody." % [b.chron_name(a), d.name], "good")
	if to: b.arrived(a)
	return true

## can't turn round in time to do anything on his next turn
static func stuck(b: Battle, u: Unit) -> bool: return b.turn <= int(of(b).get("stuck", {}).get(u.id, 0))

## the chariots that mean to charge this company next turn, by the last reading of them, and where each would pull up if the lanes
## were open: [{id, dmg: what the ranks would lose closed, to: cell index or -1}]
static func forecast(b: Battle, u: Unit) -> Array:
	var out := []
	for x: Dictionary in b.intent.list:
		var e := b.unit_by_id(x.e)
		if x.t != u.id or not _runs_on(b, e): continue
		var from := b.map.hex_at(x.q, x.r)
		var to := stop(b, e, u, from)
		out.append({"id": e.id, "dmg": b.forecast(e, u, from).a.dmg, "to": to.i if to else -1})
	return out

static func dmg_mult(b: Battle, a: Unit, d: Unit, ranged: bool, mods: Array) -> float:
	# (a chariot isn't told: its driver works out his blow as if the ranks were closed)
	if ranged or _runs_on(b, a) or not opened(b, d): return 1.0
	mods.append(["Open ranks", LOOSE])
	return LOOSE

# ------------------------------------------------------------------ the bot

static func bot(b: Battle, me: Bot) -> void:
	b.compute_intent()
	for u in b.side_units("A").filter(func(o: Unit) -> bool: return why_not(b, o) == ""):
		if b.over or b.cp < b.cost(u): continue
		var them := forecast(b, u)
		var hurt := 0.0
		for x: Dictionary in them: hurt += x.dmg
		# worth more than what they'd do with the turn themselves, with a chariot stranded for it
		if them.size() and them.any(func(x: Dictionary) -> bool: return x.to >= 0) and hurt + 15.0 * them.size() > me.best_blow(u): open(b, u)
