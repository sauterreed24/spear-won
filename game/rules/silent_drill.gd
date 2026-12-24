class_name SilentDrill
extends RefCounted
## Eryx, defended: once in the battle each company of foot that has stood a whole turn without marching or striking can
## shout all together. Horses hate it. Riders within three hexes lose heart, go back two and
## go only half as far on their next turn. It takes the foot their turn.
## (At Pelium the phalanx drilled for the Illyrians without a word and then shouted, and the hills emptied.)
##
## The scenario's state.piece: {done: [ids that have shouted], quiet: [ids that stood still through our last turn],
## blow: {id: the last turn it struck}}

const REACH := 3
const FEAR := 20
const BACK := 2
const WARY := 6.0           ## how much less riders like a hex within reach of a silent company, once they've heard it done

static func fresh() -> Dictionary: return {"done": [], "quiet": [], "blow": {}}

static func tidy(o: Dictionary) -> Dictionary:
	var p := fresh()
	for k: String in ["done", "quiet"]: p[k] = o.get(k, []).map(func(x) -> int: return int(x))
	for id in o.get("blow", {}): p.blow[int(id)] = int(o.blow[id])
	return p

static func of(b: Battle) -> Dictionary:
	if not b.scenario is ChapterEryxA: return {}
	if not b.scenario.state.has("piece"): b.scenario.state.piece = fresh()
	return b.scenario.state.piece

static func rider(u: Unit) -> bool: return u.cls in ["cav", "lcav"]
static func foot(u: Unit) -> bool: return u.side == "A" and u.cls in Battle.INF

static func struck(b: Battle, u: Unit) -> void: if u.side == "A": of(b).blow[u.id] = b.turn

## has it stood in its ranks all this turn, as far as this turn has gone
static func silent(b: Battle, u: Unit) -> bool: return foot(u) and not u.routed and not u.moved_now and int(of(b).blow.get(u.id, 0)) != b.turn

## our turn is over: who stood still for the whole of it
static func note(b: Battle) -> void: of(b).quiet = b.side_units("A").filter(func(u: Unit) -> bool: return silent(b, u)).map(func(u: Unit) -> int: return u.id)

static func why_not(b: Battle, u: Unit) -> String:
	if of(b).is_empty() or u == null or not foot(u): return "Only foot can do this"
	if u.id in of(b).done: return "They've done it once"
	if not b.can_order(u) or u.away or Pursuit.on(b): return "They've had their turn"
	if not u.id in of(b).quiet: return "They have to stand a whole turn first, without marching or striking"
	if u.moved_now: return "They have to stand still for this"
	if effect(b, u).is_empty(): return "No riders within %d hexes" % REACH
	return ""

## what it would do: [{id, mor: what they'd have left, runs, to: cell index they go back to, path: [cell indexes]}], the farthest first
static func effect(b: Battle, u: Unit) -> Array:
	var from := b.hex_of(u)
	var them := b.side_units("B").filter(func(o: Unit) -> bool: return rider(o) and HexMap.dist(o, from) <= REACH)
	them.sort_custom(func(x: Unit, y: Unit) -> bool: return HexMap.dist(x, from) > HexMap.dist(y, from) or (HexMap.dist(x, from) == HexMap.dist(y, from) and x.id < y.id))
	var out := []
	var gone := {}        # hexes left, and hexes taken, by those who go before
	var took := {}
	for o: Unit in them:
		var c := b.hex_of(o)
		var path := []
		var dir := HexMap.axial_to_world(c.q - from.q, c.r - from.r).normalized()
		for i in BACK:
			var next: Cell = null
			var bs := -9.0
			for n in b.map.neighbors(c):
				if HexMap.dist(n, from) <= HexMap.dist(c, from) or took.has(n.i) or n.fire > 0 or n.edge or b.step_cost(o, n) >= 99 or b.lair.has(n.i) or (b.unit_at(n) and not gone.has(n.i)): continue
				var s := HexMap.axial_to_world(n.q - c.q, n.r - c.r).normalized().dot(dir)
				if s > bs + 0.001: bs = s; next = n
			if next == null: break
			c = next
			path.append(c.i)
		if path.size(): gone[b.hex_of(o).i] = true
		took[c.i] = true
		var firm := o.routed or o.firm or o.boss != ""
		out.append({"id": o.id, "mor": maxf(1.0 if firm else 0.0, o.mor - FEAR), "runs": not firm and o.mor <= FEAR, "to": c.i, "path": path})
	return out

static func shout(b: Battle, u: Unit) -> bool:
	if why_not(b, u) != "" or not b.pay(u): return false
	var what := effect(b, u)
	of(b).done.append(u.id)
	b.emit("drill", {"id": u.id, "hits": what})
	b.log_chron("%s shouted all together, and %d compan%s of horse shied away." % [u.name, what.size(), "y" if what.size() == 1 else "ies"], "good")
	for x: Dictionary in what:
		var o := b.unit_by_id(x.id)
		if x.path.size():
			var to: Cell = b.map.cells[x.to]
			b.place_unit(o, to)
			b.emit("ground", {"id": o.id, "q": to.q, "r": to.r, "back": true})
			b.scenario.on_move(o, to)
	for x: Dictionary in what:
		var o := b.unit_by_id(x.id)
		o.mor = x.mor
		o.pinned = true       # and the horses won't be hurried back
		if x.runs: b.apply_damage(o, 0, null)       # nobody is hurt by it, but this is where men who have had enough run
		b.arrived(o, false)
	b.finish_unit(u)
	return true

## once they've heard it, riders keep away from foot who are standing too quietly: cell index -> how much they mind
static func pulls(b: Battle, u: Unit) -> Dictionary:
	var out := {}
	var p := of(b)
	if u.side != "B" or not rider(u) or p.is_empty() or p.done.is_empty(): return out
	for o in b.side_units("A"):
		if o.id in p.done or not silent(b, o): continue
		for c in b.map.within(b.hex_of(o), REACH): out[c.i] = -WARY
	return out

# ------------------------------------------------------------------ the bot

const STILL := 14.0         ## a blow worth less than this can wait for the shout

static func _worth(b: Battle, u: Unit) -> float:
	var s := 0.0
	for x: Dictionary in effect(b, u): s += (45.0 if x.runs else 16.0) + (4.0 if b.in_contact(b.unit_by_id(x.id)) else 0.0)
	return s

static func bot(b: Battle, me: Bot) -> void:
	for u in b.side_units("A").filter(func(o: Unit) -> bool: return foot(o)):
		if b.over or not b.can_order(u) or b.cp < b.cost(u) or u.id in of(b).done: continue
		var blow := me.best_blow(u)
		if why_not(b, u) == "":
			if _worth(b, u) > maxf(20.0, blow): shout(b, u); continue
		# nobody to strike and riders on the way: stand and say nothing
		var near := b.side_units("B").filter(func(o: Unit) -> bool: return rider(o) and not o.routed and HexMap.dist(o, u) <= 7).size()
		if blow <= STILL and near >= 2 and u.order != "hold": b.order_wait(u)
