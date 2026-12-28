class_name Climbers
extends RefCounted
## Lilybaeum: the climbers. Alexander took the Sogdian Rock in 327 by sending three hundred men up the back of it at
## night with tent pegs and flax ropes. One in ten fell. When the rest waved linen from the top the garrison gave up.
##
## Before the first turn one company of foot can be sent up the wall. It is away for three turns, loses a tenth of its
## strength on the ropes and comes up in the houses at the north end of the town, where nobody sees it (Unit.unseen).
## From there it can show its flags at once and shake his whole army, or keep hidden, get to the gate and open it.
##
## scenario.state.rope: {id: the company or 0, from: the hex it left, stage, came: the turn it got up}
## Stages: "" nobody sent, "up" on the ropes, "in" over the wall and not seen, "flags", "gate" or "seen" when it's done

const COST := 0.1              ## of its full strength, on the way up
const COMES := 4               ## the turn it is over the wall
const HUSH := 2                ## turns it has to be in there, the first one among them, before it can open a gate
const LIGHT := 8               ## by this turn there's enough light to see it by
const FRIGHT := 25             ## and every company of his within SIGHT hexes of them loses this much of its own
const SIGHT := 4
const BARS := 12                ## and to find its own gate opened behind it, over and above what losing a gate costs
const FLAGS := 15              ## morale it costs his army to see them
const AT := [5, 1]

static func fresh() -> Dictionary: return {"id": 0, "from": -1, "stage": "", "came": 0}

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("rope", {}) if b.scenario else {}
static func on(b: Battle) -> bool: return not of(b).is_empty()

## a save's numbers come back as fractions
static func tidy(s: Dictionary) -> void:
	if s.has("rope"): for k: String in ["id", "from", "came"]: s.rope[k] = int(s.rope[k])

static func company(b: Battle) -> Unit: return b.unit_by_id(int(of(b).id)) if on(b) and int(of(b).id) else null

## the company while it is inside and nobody has seen it, or null
static func inside(b: Battle) -> Unit:
	var u := company(b)
	return u if u and of(b).stage == "in" and u.alive() and u.unseen else null

# ------------------------------------------------------------------ before the first turn

static func can_send(b: Battle, u: Unit) -> bool:
	return on(b) and not b.turn_started and b._ours(u) and not u.hero and not u.king and u.cls in Battle.FOOT and not u.mounted and u.wing == ""

static func who(b: Battle) -> Array: return b.side_units("A").filter(func(u: Unit) -> bool: return can_send(b, u))

## what a company would leave on the rocks
static func fall_of(u: Unit) -> int: return Battle.jround(u.maxhp * COST)

## what the player is told before he sends anybody
static func words(u: Unit) -> String:
	return "%s go up the wall tonight. They lose %d strength on the ropes and get in on turn %d, and nobody sees them. Then show the flags, which costs his army %d morale and shakes everyone near them, or keep hidden and open the gate from inside on turn %d, which costs it %d more than breaking it down." % [u.name, fall_of(u), COMES, FLAGS, COMES + HUSH - 1, BARS]

static func send(b: Battle, u: Unit) -> bool:
	if not can_send(b, u): return false
	b.draw_zone()      # settled from where everyone stands now, before one of them goes
	call_back(b)
	var h := b.hex_of(u)
	b.occ.erase(h.i)
	var s := of(b)
	s.id = u.id; s.from = h.i; s.stage = "up"
	u.hid = true
	b.emit("climb", {"what": "sent", "id": u.id})
	return true

## changed your mind: they go back in the line
static func call_back(b: Battle) -> bool:
	var u := company(b)
	if u == null or b.turn_started or of(b).stage != "up": return false
	var c := b.free_near(b.map.cells[int(of(b).from)])
	u.q = c.q; u.r = c.r; u.hid = false
	b.occ[c.i] = u
	b.scenario.state.rope = fresh()
	var v := b.unit_view(u)
	v.what = "back"
	b.emit("climb", v)
	return true

# ------------------------------------------------------------------ over the wall

## our turn begins
static func turn(b: Battle, t: int) -> void:
	if not on(b): return
	var s := of(b)
	if s.stage == "up" and t >= COMES: _arrive(b, t)
	elif s.stage == "in" and t >= LIGHT and inside(b): seen(b, "light")

static func _arrive(b: Battle, t: int) -> void:
	var s := of(b)
	var u := company(b)
	var want := b.map.at(AT[0], AT[1])
	var best: Cell = null
	for c in b.map.cells:
		if c.t != "town" or c.col > AT[0] or b.unit_at(c) or b.lair.has(c.i): continue
		if best == null or HexMap.dist(c, want) < HexMap.dist(best, want): best = c
	if best == null: return      # every roof has somebody under it: they wait on the ropes
	s.stage = "in"; s.came = t
	u.q = best.q; u.r = best.r
	b.occ[best.i] = u
	u.hid = false; u.unseen = true; u.acted = false; u.paid = -1
	var n := mini(fall_of(u), int(u.hp) - 1)
	u.hp -= n
	var v := b.unit_view(u)
	v.what = "up"; v.lost = n
	b.emit("climb", v)
	b.log_chron("%s got over the wall. They lost %d on the ropes and nobody in the town has seen them." % [u.name, n], "gold")

## they are seen for what they are. why: "struck", "camp" or "light"
static func seen(b: Battle, why: String) -> void:
	var u := inside(b)
	if u == null: return
	u.unseen = false
	of(b).stage = "seen"
	b.emit("climb", {"what": "seen", "id": u.id, "why": why})
	if why == "light": b.log_chron("It was getting light and the garrison saw %s on the roofs." % u.name, "bad")

static func flags_why(b: Battle) -> String:
	var u := inside(b)
	if u == null: return "Nobody is hidden in the town"
	return "" if b.can_order(u) and not Pursuit.on(b) else "They've had their turn"

static func show_flags(b: Battle) -> bool:
	if flags_why(b) != "": return false
	var u := inside(b)
	u.unseen = false
	of(b).stage = "flags"
	b.emit("climb", {"what": "flags", "id": u.id, "i": b.hex_of(u).i})
	b.log_chron("%s waved linen from the roofs. The whole garrison saw it." % u.name, "gold")
	_shake(b, u, "They're on the roofs")
	Army.hit(b, "B", FLAGS, "flags", u.id)
	b.finish_unit(u)
	return true

## every company of his that is near enough to see them where nobody ought to be loses heart
static func _shake(b: Battle, u: Unit, cry: String) -> void:
	for o in b.side_units("B"):
		if o.boss != "" or o.routed or HexMap.dist(o, u) > SIGHT: continue
		o.mor = maxf(minf(o.mor, 5), o.mor - FRIGHT)      # shaken, and nobody runs from that alone
		b.text(o, cry, "warn")

## a gate of his that they are standing beside
static func gate(b: Battle, c: Cell) -> Cell:
	for n in b.map.neighbors(c): if n.has_gate() and n.gate_side == "B": return n
	return null

static func open_why(b: Battle) -> String:
	var u := inside(b)
	if u == null: return "Nobody is hidden in the town"
	if not b.can_order(u) or Pursuit.on(b): return "They've had their turn"
	if gate(b, b.hex_of(u)) == null: return "They have to be beside a gate that is still shut"
	var from := int(of(b).came) + HUSH - 1
	return "" if b.turn >= from else "They need until turn %d to find the bars" % from

static func open_gate(b: Battle) -> bool:
	if open_why(b) != "": return false
	var u := inside(b)
	var g := gate(b, b.hex_of(u))
	u.unseen = false
	of(b).stage = "gate"
	g.gate_hp = 0
	b.emit("climb", {"what": "gate", "id": u.id, "i": g.i})
	b.emit("gate", {"i": g.i, "hp": 0, "by": u.id, "broken": true})
	Company.feat(u, "gate")
	b.log_chron("%s lifted the bars and opened the gate from inside." % u.name, "gold")
	b.scenario.on_gate(g)
	_shake(b, u, "The gate's open")
	Army.hit(b, "B", BARS, "gate", u.id)
	b.finish_unit(u)
	return true

# ------------------------------------------------------------------ the bot

static func bot_sends(b: Battle) -> void:
	# light men first: the line can spare them, and the ropes take a tenth of whoever goes
	var best: Unit = null
	for u: Unit in who(b):
		if best == null or _spared(u) > _spared(best): best = u
	if best: send(b, best)

static func _spared(u: Unit) -> float: return {"skirm": 40.0, "missile": 0.0}.get(u.cls, 20.0) - u.maxhp * 0.1 + u.mv

static func bot_orders(b: Battle) -> void:
	var u := inside(b)
	if u == null or not b.can_order(u): return
	if open_why(b) == "": open_gate(b); return
	# is there still a gate worth getting to? Two good stones from the engines would do the same
	var goal: Cell = null
	for c in b.map.cells: if c.has_gate() and c.gate_side == "B" and c.gate_hp > 100: goal = c; break
	if goal == null or b.turn > COMES + HUSH or Army.morale(b, "B") < Battle.LOW + FLAGS: show_flags(b); return
	var rg := b.move_range(u)
	var best: Cell = null
	for i: int in rg:
		var c: Cell = rg[i].h
		if c.col < goal.col and (best == null or HexMap.dist(c, goal) < HexMap.dist(best, goal)): best = c
	if best and best != b.hex_of(u): b.order_move(u, best)
	if open_why(b) == "": open_gate(b)
	elif b.can_order(u): b.finish_unit(u)
