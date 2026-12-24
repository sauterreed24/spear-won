class_name Feint
extends RefCounted
## The Beach: a sixth company is still in a boat. Once a turn it can row five columns along the shore, or land. While it
## rows, his nearest guard company leaves its post and marches down to meet it, and that's a company his line hasn't
## got. The second time is the last time he believes it, and the men it drew off go home.
## (Alexander did it with whole columns for weeks at the Hydaspes, until Porus stopped coming to look.)
##
## The scenario's state.piece: {col: the column it lies off, rows: how often it has rowed, turn: the last turn it did
## anything, pull: the company marching to meet it, to: the hex it is sent to, pulled: [ids], landed: id of the company once ashore}

const STEP := 5
const BELIEVES := 2
const START := 10
const SHORE := 10             ## the row of sand it lands on
const WATER := 11
const MEET := 7               ## as far down as a guard company comes to meet it
const MEN := "hypaspist"
const NAME := "The Men from the Boat"

static func fresh() -> Dictionary: return {"col": START, "rows": 0, "turn": 0, "pull": 0, "to": -1, "pulled": [], "landed": 0}

static func tidy(o: Dictionary) -> Dictionary:
	if o.is_empty(): return {}
	var p := fresh()
	for k: String in p: if o.has(k): p[k] = o[k].map(func(x) -> int: return int(x)) if k == "pulled" else int(o[k])
	return p

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("piece", {}) if b.scenario is ChapterBeach else {}

## is there a boat out there with a company in it
static func afloat(b: Battle) -> bool: return of(b).size() > 0 and int(of(b).landed) == 0

## the water it lies on, or null
static func at(b: Battle) -> Cell: return b.map.at(int(of(b).col), WATER) if afloat(b) else null

static func believed(b: Battle) -> bool: return int(of(b).rows) < BELIEVES

## why it can't do either thing now, or ""
static func why_not(b: Battle) -> String:
	if not afloat(b): return "The boat has landed"
	if b.phase != "player" or b.over or Pursuit.on(b): return "Not now"
	if int(of(b).turn) == b.turn: return "The boat has had its turn"
	return ""

static func _to(b: Battle, dir: int) -> int: return clampi(int(of(b).col) + STEP * signi(dir), 0, b.map.cols - 1)

static func why_not_row(b: Battle, dir: int) -> String:
	var why := why_not(b)
	return why if why != "" else "There's no more beach that way" if _to(b, dir) == int(of(b).col) else ""

## his guards: the men with a post to leave. Those with one of ours on top of them have something better to look at
static func _guard(b: Battle, from: Cell) -> Unit:
	var best: Unit = null
	for u in b.side_units("B"):
		if u.guard <= 0 or u.boss != "" or u.routed or busy(b, u) or Plan.caught(b, u): continue
		if best == null or HexMap.dist(u, from) < HexMap.dist(best, from): best = u
	return best

static func busy(b: Battle, u: Unit) -> bool: return b.nearest_dist(u, b.side_units("A").filter(func(o: Unit) -> bool: return not o.routed)) <= Plan.REACH

static func _meets_at(b: Battle, u: Unit, col: int) -> Cell:
	var best: Cell = null
	var to := b.map.at(col, MEET)
	var near := 999
	for c in b.map.cells:
		if c.row > MEET: break
		var d := HexMap.dist(c, to)
		if d >= near or b.step_cost(u, c) >= 99 or (b.unit_at(c) and b.unit_at(c) != u): continue
		near = d; best = c
	return best

## what rowing that way would do: {i: the water it would lie on, id: the company that would leave its post, or 0, to: where
## it would be making for, or -1}
static func forecast(b: Battle, dir: int) -> Dictionary:
	var c := b.map.at(_to(b, dir), WATER)
	var u := _guard(b, c) if believed(b) else null
	return {"i": c.i, "id": u.id if u else 0, "to": _meets_at(b, u, c.col).i if u else -1}

static func row(b: Battle, dir: int) -> bool:
	if why_not_row(b, dir) != "": return false
	var p := of(b)
	var f := forecast(b, dir)
	var from := at(b).i
	p.col = _to(b, dir); p.rows = int(p.rows) + 1; p.turn = b.turn; p.pull = f.id; p.to = f.to
	if f.id and not f.id in p.pulled: p.pulled.append(f.id)
	b.emit("boat", {"what": "row", "from": from, "i": f.i, "id": f.id, "to": f.to})
	b.log_chron("The boat rowed along the shore.%s" % (" %s went to meet it." % b.chron_name(b.unit_by_id(f.id)) if f.id else ""), "good" if f.id else "")
	return true

## the sand they'd come ashore on, or null when there's none free
static func room(b: Battle) -> Cell: return b.free_near(b.map.at(int(of(b).col), SHORE)) if afloat(b) else null

## where they'd come ashore and how many of his could strike them there next turn: {i, near}, or {} when there's no room
static func landing(b: Battle) -> Dictionary:
	var c := room(b)
	if c == null: return {}
	return {"i": c.i, "near": b.threat_at(b.side_units("A")[0], c)}

## ashore and formed up. They can be given orders next turn
static func land(b: Battle) -> bool:
	if why_not(b) != "": return false
	var l := landing(b)
	if l.is_empty(): return false
	var p := of(b)
	var from := at(b).i
	var c: Cell = b.map.cells[int(l.i)]
	b.emit("boat", {"what": "land", "from": from, "i": c.i, "id": 0, "to": -1})
	var u := b.mk_unit(MEN, "A", c.q, c.r, {"ally": true, "lvl": 1, "name": NAME, "order": "advance"})
	u.acted = true
	p.landed = u.id; p.turn = b.turn; p.pull = 0
	b.log_chron("The sixth company came ashore.", "good")
	b.arrived(u)
	b.after_action()
	return true

## his turn is over. After the second feint nobody goes to look any more
static func turn(b: Battle) -> void:
	if not afloat(b): return
	var p := of(b)
	if int(p.rows) == BELIEVES and int(p.turn) == b.turn - 1 and int(p.pull):
		var g := Plan.general(b)
		b.emit("boat", {"what": "doubt", "from": -1, "i": at(b).i, "id": int(p.pull), "to": -1})
		if g: b.emit("word", {"id": g.id, "c": g.boss, "text": "It's the same boat. Get back to your posts."})
	if int(p.turn) < b.turn: p.pull = 0

## what the boat makes this company of his do, or {}
static func told(b: Battle, u: Unit) -> Dictionary:
	var p := of(b)
	if p.is_empty() or u.routed or not u.id in p.pulled or busy(b, u): return {}
	var to := -1
	if int(p.pull) == u.id and int(p.turn) == b.turn: to = int(p.to)
	elif int(p.rows) >= BELIEVES and int(p.pull) != u.id:
		var home := b.map.hex_at(u.home.x, u.home.y)
		if HexMap.dist(u, home) > 1: to = home.i
	if to < 0: return {}
	return {"beh": "skirmish" if u.cls in ["missile", "skirm"] else "advance", "i": to, "leash": 1, "face": true}

# ------------------------------------------------------------------ the bot

## twice along the shore, whichever way brings his men nearest ours and farthest from their posts, and then in
static func bot(b: Battle) -> void:
	if why_not(b) != "": return
	if believed(b) and b.turn <= BELIEVES:
		var ours := b.side_units("A")
		var best := 0
		var bs := 0.0
		for dir: int in [-1, 1]:
			if why_not_row(b, dir) != "": continue
			var f := forecast(b, dir)
			if not f.id: continue
			var u := b.unit_by_id(f.id)
			var s: float = HexMap.dist(b.map.hex_at(u.home.x, u.home.y), b.map.cells[f.to]) * 2.0 - b.nearest_dist(b.map.cells[f.to], ours)
			if best == 0 or s > bs: bs = s; best = dir
		if best and row(b, best): return
	var l := landing(b)
	if l.is_empty(): return
	if int(l.near) >= 3 and why_not_row(b, 1) == "" and row(b, 1): return
	land(b)
