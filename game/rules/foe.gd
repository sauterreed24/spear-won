class_name Foe
extends RefCounted
## What the enemy general has in hand. He has momentum the player can count (Battle.foe_mom, six at most) and commands
## of his own that cost it, one a turn. They have taken the place of everything he used to do for nothing.
##
## Battle.foe: {on, mute: the last turn he can give no command, n: {command: times given}, hit: the turn he last lost
## momentum to a blow from the side, shut: a street hex closed to us or -1, hold: the turn his beasts were steadied, last}
##
## A command that changes what his companies do is settled as his turn begins (early), from what everyone can see, so
## the danger display can work it out as well. The rest are given when they have all moved, or call somebody up.
## War has none of this until R21.

const START := 2
const INCOME := 2
const MAX := 6
const BITE := 12               ## strength lost to javelins and to stones
const NEAR := 2
const WORTH := 8.0             ## what a point of momentum has to buy, in strength, before he parts with it

const LIST := {
	"bostar": ["lock", "beacon", "hold", "marines"],
	"ailymas": ["wheel", "storm", "olives", "riders"],
	"entellos": ["stones", "goat", "bar", "hour"],
	"gisgo": ["whip", "about", "libyans", "ford"],
	"hamilcar": ["watch", "sortie", "sand", "band"],
	"naravas": ["scatter", "storm", "round", "dunes"],
	"hanno": ["close", "drivers", "send", "stampede"],
	"hasdrubal": ["shut", "arm", "vow", "doors"],
	"postumius": ["lock", "hold"],
	"veturius": ["lock", "hold"],
	"papirius": ["lock", "hold"],
	"decius": ["lock", "hold"],
	"": ["lock", "beacon", "hold", "storm"]}
const INFO := {
	"lock": {"n": "Lock Shields", "cost": 1, "d": "Foot within 2 hexes of him stand in a shield wall."},
	"beacon": {"n": "The Beacon", "cost": 2, "d": "One company strikes a second time."},
	"hold": {"n": "Hold the Road", "cost": 2, "d": "One company can't be routed until his next turn."},
	"marines": {"n": "Marines Ashore", "cost": 4, "d": "Two companies of Libyans land. Once."},
	"wheel": {"n": "Wheel", "cost": 1, "d": "A company that has struck rides off 2 hexes."},
	"storm": {"n": "Javelin Storm", "cost": 2, "early": 1, "d": "12 strength from every company of ours within 2 hexes of one of his light companies."},
	"olives": {"n": "Fire the Olives", "cost": 2, "early": 1, "d": "Sets light to the ground under three of our companies. Not in the wet."},
	"riders": {"n": "All Riders to Me", "cost": 3, "d": "Two companies of riders strike the same company of ours again."},
	"stones": {"n": "Stones", "cost": 1, "early": 1, "d": "12 strength from three companies within 3 hexes of him, or beside his walls."},
	"goat": {"n": "The Goat Path", "cost": 2, "early": 1, "d": "A javelin company goes 5 hexes farther."},
	"bar": {"n": "Bar the Gate", "cost": 2, "d": "A gate that still stands gets 30 strength back."},
	"hour": {"n": "The Lady's Hour", "cost": 3, "d": "None of his companies can be routed until his next turn."},
	"whip": {"n": "The Whip", "cost": 1, "early": 1, "d": "Chariots go 2 hexes farther."},
	"about": {"n": "Wheel About", "cost": 2, "d": "A company of chariots turns and strikes again."},
	"libyans": {"n": "Libyans Forward", "cost": 2, "d": "Two companies of Libyans come up. Once."},
	"ford": {"n": "Through the Ford", "cost": 4, "early": 1, "d": "Every chariot charges. They go 2 hexes farther and hit a quarter harder."},
	"watch": {"n": "Change the Watch", "cost": 1, "d": "A fresh company takes a worn one's place in the line."},
	"sortie": {"n": "The Sortie", "cost": 2, "early": 1, "d": "One company comes out, strikes and goes back."},
	"sand": {"n": "Boiling Sand", "cost": 2, "early": 1, "d": "A tenth of the strength of each of our companies beside a wall, and their shields come down."},
	"band": {"n": "Sacred Band to the Breach", "cost": 3, "d": "Two companies of the Sacred Band come down from the citadel. Once."},
	"scatter": {"n": "Scatter", "cost": 1, "d": "His riders can't be struck from the side or behind until his next turn."},
	"round": {"n": "Ride Round", "cost": 2, "early": 1, "d": "One company of riders goes 3 hexes farther."},
	"dunes": {"n": "Down to the Sand", "cost": 3, "d": "Three companies of riders strike the same company of ours again, a quarter harder."},
	"close": {"n": "Close Ranks", "cost": 1, "d": "His foot take 15% less until his next turn."},
	"drivers": {"n": "Drivers Hold", "cost": 2, "d": "His elephants won't run or bolt until his next turn."},
	"send": {"n": "Send to Bomilcar", "cost": 2, "d": "The wing you have hurt leaves its place and comes on."},
	"stampede": {"n": "Stampede", "cost": 4, "early": 1, "d": "Elephants go 2 hexes farther and hit half as hard again."},
	"shut": {"n": "Shut the Quarter", "cost": 1, "d": "One street hex is closed to us for a turn."},
	"arm": {"n": "Arm the Street", "cost": 2, "d": "A company of citizens. He needs the arsenal for it."},
	"vow": {"n": "The Vow", "cost": 2, "d": "The Sacred Band can't be routed until his next turn. He needs the temple for it."},
	"doors": {"n": "Open the Doors", "cost": 4, "d": "An elephant out of the wall. He needs the stables for it."}}

## what they shout with it, over their own heads
const CRY := {
	"bostar": {"lock": "Sacred Band! Lock shields and hold.", "marines": "Signal the ships. I want every marine and every rower on this beach!"},
	"ailymas": {"wheel": "Riders, wheel round!", "riders": "To me! Every rider to me! We go through them!"},
	"entellos": {"stones": "Roll the stones down on them!", "hour": "Lady of Eryx, give me one more hour."},
	"gisgo": {"whip": "Whips! Faster!", "libyans": "Libyans, forward! Drive them into the river!", "ford": "Ride them down!"},
	"hamilcar": {"band": "Sacred Band of the citadel, to me. Now!"},
	"naravas": {"round": "Go round them! Find the soft side!", "dunes": "All together this time, brothers!"},
	"hanno": {"send": "Tell Bomilcar he's in it now, so he can fight.", "stampede": "Elephants forward! Through the pikes!"},
	"hasdrubal": {"arm": "Give a spear to anyone who can stand.", "vow": "Sacred Band! Elissa and Melqart!"}}

static func fresh() -> Dictionary: return {"on": true, "mute": 0, "n": {}, "hit": 0, "shut": -1, "hold": 0, "last": ""}
static func on(b: Battle) -> bool: return bool(b.foe.get("on", false))

static func tidy(o: Dictionary) -> Dictionary:
	if o.is_empty(): return {}
	var f := fresh()
	for k: String in ["mute", "hit", "shut", "hold"]: f[k] = int(o.get(k, f[k]))
	f.last = str(o.get("last", ""))
	for k in o.get("n", {}): f.n[k] = int(o.n[k])
	return f

static func known(b: Battle) -> Array:
	var g := Plan.general(b)
	if g == null or not on(b): return []
	return LIST[""] if b.mode == "field" else LIST.get(g.boss, LIST[""])

static func given(b: Battle, k: String) -> int: return int(b.foe.n.get(k, 0))

## can he give this one now
static func can(b: Battle, k: String) -> bool:
	if not k in known(b) or b.foe_mom < int(INFO[k].cost) or b.turn <= int(b.foe.mute): return false
	return not (k in ["marines", "libyans", "band"] and given(b, k) > 0)

# ------------------------------------------------------------------ what he has

## the end of his turn: two more, one fewer while the spear is ours
static func earn(b: Battle) -> void:
	if not on(b): return
	if Plan.general(b) == null: b.foe_mom = 0; return
	b.foe_mom = mini(MAX, b.foe_mom + INCOME - (1 if KingSpear.ours(b) else 0))

## the first blow from the side on his army each turn takes one
static func flanked(b: Battle, d: Unit) -> void:
	if not on(b) or d.side != "B" or int(b.foe.hit) == b.turn or b.foe_mom <= 0: return
	b.foe.hit = b.turn
	b.foe_mom -= 1
	b.emit("foe_mom", {"n": b.foe_mom, "by": -1})

# ------------------------------------------------------------------ choosing. Everything here only looks

static func _his(b: Battle, test: Callable) -> Array[Unit]: return b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and not u.routed and u.ai != "watch" and u.bolt != 1 and test.call(u))
static func _foot(u: Unit) -> bool: return u.cls in Battle.INF
static func _rider(u: Unit) -> bool: return u.cls in ["cav", "lcav"]
static func _men(b: Battle) -> Array[Unit]: return b.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and not u.unseen)

## how good a blow this company could strike, with some more movement to do it: {t, s}
static func _blow(b: Battle, u: Unit, more := 0) -> Dictionary:
	if not b.keep_blows: return _blow_now(b, u, more)
	var key := "%d|%d" % [u.id, more]
	if not b.blows.has(key): b.blows[key] = _blow_now(b, u, more)
	return b.blows[key]

## every such question opening() is going to ask: [[company, more]]. They are its dearest part, so they can be asked one at
## a time beforehand (Battle._mind_slowly)
static func trials(b: Battle) -> Array:
	var out := []
	if not opens(b): return out
	for k: String in known(b):
		if not INFO[k].has("early") or not can(b, k): continue
		var more := 4 if k in ["whip", "ford", "stampede"] else 10 if k == "goat" else 6 if k == "round" else 0
		if more == 0: continue
		var cls: Array = {"stampede": ["ele"], "goat": ["skirm"], "round": ["cav", "lcav"]}.get(k, ["chariot"])
		for u in _his(b, func(x: Unit) -> bool: return x.cls in cls): out.append([u, 0]); out.append([u, more])
	return out

static func _blow_now(b: Battle, u: Unit, more: int) -> Dictionary:
	if Plan.caught(b, u): return {}
	u.mv_buff += more
	b._order = Plan.order(b, u)
	var P = b._ai_pick(u, "advance", -1)
	b._order = {}
	u.mv_buff -= more
	if not P or not P.best or not P.best.has("t"): return {}
	var f := b.forecast(u, P.best.t, P.best.h)
	return {"t": P.best.t, "s": f.a.dmg + f.kill_p * 50 + f.a.flank * 8 - (f.c.dmg * 0.8 if f.c else 0.0)}

static func _strikes_again(b: Battle, list: Array) -> Dictionary:
	var best := {}
	for u: Unit in list:
		if u.fat >= 80 or u.cls == "siege" or Plan.caught(b, u) or b.stepped_back.get(u.id, 0) == b.turn: continue
		for t in b.targets_from(u, b.hex_of(u)):
			var f := b.forecast(u, t)
			var s: float = f.a.dmg + f.kill_p * 50 - (f.c.dmg if f.c else 0.0)
			if best.is_empty() or s > best.v: best = {"v": s, "ids": [u.id], "t": t.id}
	return best

## where this rider could strike that company from, among the hexes he could have struck from when the turn began.
## A second blow from anywhere else would come from ground the danger display had called safe
static func _spot(b: Battle, u: Unit, t: Unit) -> Cell:
	var rg := b.move_range(u)
	var had: Dictionary = b.foe_reach.get(u.id, {})
	var best: Cell = null
	var bs := -1e9
	for k: int in rg:
		if not had.has(k) or not t in b.targets_from(u, rg[k].h, [t]): continue
		var f := b.forecast(u, t, rg[k].h)
		var s: float = f.a.dmg - (f.c.dmg * 0.8 if f.c else 0.0) + f.a.flank * 6 + (4 if rg[k].h == b.hex_of(u) else 0)
		if s > bs: bs = s; best = rg[k].h
	return best

## `n` riders who can all strike the same company
static func _together(b: Battle, n: int) -> Dictionary:
	var riders := _his(b, _rider)
	if riders.size() < n: return {}
	var best := {}
	for t in _men(b):
		var row := []
		for u in riders:
			var from := _spot(b, u, t)
			if from == null: continue
			var f := b.forecast(u, t, from)
			row.append([f.a.dmg - (f.c.dmg * 0.6 if f.c else 0.0), u.id])
		if row.size() < n: continue
		row.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or (x[0] == y[0] and x[1] < y[1]))
		var s := 0.0
		for x: Array in row.slice(0, n): s += x[0]
		if t.hp <= s: s += 30.0
		if best.is_empty() or s > best.v: best = {"v": s, "ids": row.slice(0, n).map(func(x: Array) -> int: return x[1]), "t": t.id}
	return best

static func _by_wall(b: Battle, u: Unit, d := 1) -> bool:
	for c in b.map.within(b.hex_of(u), d): if c.t == "wall" or (c.has_gate() and c.gate_side == "B"): return true
	return false

static func _pressed(b: Battle, u: Unit, d := 4) -> bool: return b.nearest_dist(u, _men(b)) <= d

## what a command would be worth now, and to whom: {v, ids: [companies it falls on], t}. {} when it's no use
static func worth(b: Battle, k: String) -> Dictionary:
	var g := Plan.general(b)
	match k:
		"lock":
			var l := _his(b, func(u: Unit) -> bool: return _foot(u) and HexMap.dist(u, g) <= NEAR and _pressed(b, u) and not u.wall)
			return {"v": 13.0 * l.size(), "ids": l.map(func(u: Unit) -> int: return u.id)} if l.size() else {}
		"close":
			var l := _his(b, func(u: Unit) -> bool: return _foot(u) and _pressed(b, u))
			return {"v": 6.0 * l.size(), "ids": _his(b, _foot).map(func(u: Unit) -> int: return u.id)} if l.size() else {}
		"scatter":
			var l := _his(b, func(u: Unit) -> bool: return _rider(u) and _pressed(b, u, 3))
			return {"v": 7.0 * l.size(), "ids": _his(b, _rider).map(func(u: Unit) -> int: return u.id)} if l.size() else {}
		"hold", "hour", "vow", "drivers":
			if k == "vow" and not b.scenario.holds("temple"): return {}
			var kind := func(u: Unit) -> bool: return u.t == "sacred" if k == "vow" else u.cls == "ele" if k == "drivers" else true
			var l := _his(b, func(u: Unit) -> bool: return kind.call(u) and (u.mor < 45 or (k == "drivers" and u.bolt == 0 and u.hp < u.maxhp * 0.75)) and _pressed(b, u, 3))
			if l.is_empty(): return {}
			l.sort_custom(func(x: Unit, y: Unit) -> bool: return x.mor < y.mor or (x.mor == y.mor and x.id < y.id))
			return {"v": 28.0 * (1 if k == "hold" else l.size()), "ids": [l[0].id] if k == "hold" else _his(b, kind).map(func(u: Unit) -> int: return u.id)}
		"beacon": return _strikes_again(b, _his(b, func(_u: Unit) -> bool: return true))
		"about": return _strikes_again(b, _his(b, func(u: Unit) -> bool: return u.cls == "chariot"))
		"riders": return _together(b, 2)
		"dunes": return _together(b, 3)
		"wheel":
			var best: Unit = null
			for u in _his(b, _rider): if u.struck and b.threat_at(u, b.hex_of(u)) >= 2 and (best == null or u.hp < best.hp): best = u
			return {"v": 15.0, "ids": [best.id]} if best else {}
		"storm":
			var best := {}
			for u: Unit in _his(b, func(x: Unit) -> bool: return x.cls in ["lcav", "skirm", "missile"]) + ([g] if g.rng.y > 1 else []):
				var l := _men(b).filter(func(o: Unit) -> bool: return HexMap.dist(o, u) <= NEAR)
				var v := _bites(l)
				if l.size() and (best.is_empty() or v > best.v): best = {"v": v, "ids": l.map(func(o: Unit) -> int: return o.id), "from": u.id}
			return best
		"stones":
			var l := _men(b).filter(func(o: Unit) -> bool: return HexMap.dist(o, g) <= 3 or _by_wall(b, o))
			l.sort_custom(func(x: Unit, y: Unit) -> bool: return x.hp < y.hp or (x.hp == y.hp and x.id < y.id))
			l = l.slice(0, 3)
			return {"v": _bites(l), "ids": l.map(func(o: Unit) -> int: return o.id)} if l.size() else {}
		"sand":
			var l := _men(b).filter(func(o: Unit) -> bool: return _by_wall(b, o))
			var v := 0.0
			for o in l: v += o.maxhp * 0.1 + (12.0 if o.wall or o.braced else 0.0)
			return {"v": v, "ids": l.map(func(o: Unit) -> int: return o.id)} if l.size() else {}
		"olives":
			if b.wx_wet(): return {}
			var l := _men(b).filter(func(o: Unit) -> bool: return b.hex_of(o).t in ["forest", "farm", "meadow", "plain"] and Commands.burns(b.hex_of(o)) and not b.hex_of(o).i in b.plan.get("wood", []) and HexMap.dist(o, g) <= 8 and _near_his(b, o) > 1)
			l.sort_custom(func(x: Unit, y: Unit) -> bool: return _near_his(b, x) > _near_his(b, y) or (_near_his(b, x) == _near_his(b, y) and x.id < y.id))
			l = l.slice(0, 3)
			return {"v": _bites(l), "ids": l.map(func(o: Unit) -> int: return o.id)} if l.size() else {}
		"whip", "ford", "stampede":
			var beasts := _his(b, func(u: Unit) -> bool: return u.cls == ("ele" if k == "stampede" else "chariot"))
			var v := 0.0
			for u in beasts:
				var now := _blow(b, u)
				var then := _blow(b, u, 4)
				if then.is_empty(): continue
				if k == "whip": v += maxf(0.0, then.s - now.get("s", 0.0))
				else: v += maxf(0.0, then.s - now.get("s", 0.0) * 0.5) * 1.25
			return {"v": v, "ids": beasts.map(func(u: Unit) -> int: return u.id)} if v > 0.0 else {}
		"goat", "round":
			var best := {}
			for u in _his(b, func(x: Unit) -> bool: return x.cls == "skirm" if k == "goat" else _rider(x)):
				var then := _blow(b, u, 10 if k == "goat" else 6)
				if then.is_empty(): continue
				var v: float = then.s - _blow(b, u).get("s", 0.0)
				if v > 0.0 and (best.is_empty() or v > best.v): best = {"v": v, "ids": [u.id]}
			return best
		"bar":
			for c in b.map.cells:
				if c.has_gate() and c.gate_side == "B" and b.nearest_dist(c, _men(b)) <= 4 and c.gate_hp < 150: return {"v": 30.0, "ids": [], "i": c.i}
			return {}
		"watch":
			for u in _his(b, func(x: Unit) -> bool: return x.hp > x.maxhp * 0.7 and not b.in_contact(x)):
				for o in b.relief_targets(u): if o.hp < o.maxhp * 0.45: return {"v": 20.0, "ids": [u.id, o.id]}
			return {}
		"sortie": return _sortie(b)
		"shut": return _shut(b)
		"send":
			if not b.scenario.state.get("provoked") or b.scenario.state.get("sent"): return {}
			return {"v": 90.0, "ids": b.scenario.state.get("wing", [])}
		"marines": return {"v": 100.0, "ids": []} if b.turn >= 4 or Army.morale(b, "B") < 75 else {}
		"libyans": return {"v": 100.0, "ids": []} if b.turn >= 3 else {}
		"band": return {"v": 100.0, "ids": []} if Plan._way_in(b) or Army.morale(b, "B") < 60 else {}
		"arm": return {"v": 60.0, "ids": []} if b.scenario.holds("arsenal") and b.turn >= 3 and given(b, k) < 5 else {}
		"doors": return {"v": 110.0, "ids": []} if b.scenario.holds("stables") and b.turn >= 4 and given(b, k) < 3 else {}
	return {}

static func _bites(l: Array) -> float:
	var v := 0.0
	for o: Unit in l: v += BITE + (30.0 if o.hp <= BITE else 0.0) + (8.0 if o.hero else 0.0)
	return v

static func _near_his(b: Battle, o: Unit) -> int: return b.nearest_dist(o, b.side_units("B"))

## a company behind a gate and one of ours near the outside of it: {v, ids, t, i: where it strikes from}
static func _sortie(b: Battle) -> Dictionary:
	var best := {}
	for g in b.map.cells:
		if g.t != "gate" or g.gate_side != "B": continue
		for u in _his(b, _foot):
			if HexMap.dist(u, g) > 3 or b.in_contact(u): continue
			for t in _men(b):
				if HexMap.dist(t, g) > 2: continue
				for n in b.map.neighbors(b.hex_of(t)):
					if b.unit_at(n) or b.lair.has(n.i) or b.step_cost(u, n) >= 99 or HexMap.dist(n, g) > 2: continue
					var f := b.forecast(u, t, n)
					var s: float = f.a.dmg + f.kill_p * 50 - (f.c.dmg if f.c else 0.0)
					if best.is_empty() or s > best.v: best = {"v": s, "ids": [u.id], "t": t.id, "i": n.i, "gate": g.i}
	return best

## the empty street hex most of ours are about to walk through
static func _shut(b: Battle) -> Dictionary:
	var g := Plan.general(b)
	var inside := _men(b).filter(func(u: Unit) -> bool: return b.hex_of(u).t in ["road", "town", "gate"])
	if inside.is_empty(): return {}
	var best := {}
	for c in b.map.cells:
		if c.t != "road" or b.unit_at(c) or b.lair.has(c.i): continue
		var n := inside.filter(func(u: Unit) -> bool: return HexMap.dist(u, c) <= 2 and HexMap.dist(c, g) < HexMap.dist(u, g)).size()
		if n and (best.is_empty() or n * 9.0 > best.v): best = {"v": n * 9.0, "ids": [], "i": c.i}
	return best

## the best of these he can pay for and that is worth paying for: {k, v, ids, ...}, or {}
static func _best(b: Battle, early: bool) -> Dictionary:
	var best := {}
	for k: String in known(b):
		if INFO[k].has("early") != early or not can(b, k): continue
		var w := worth(b, k)
		if w.is_empty() or w.v < WORTH * INFO[k].cost: continue
		if best.is_empty() or w.v > best.v: best = w; best.k = k
	return best

## what he is saving for
static func _saving(b: Battle) -> int:
	for k: String in known(b):
		if k in ["marines", "libyans", "band", "doors", "send"] and not can(b, k) and int(INFO[k].cost) > b.foe_mom and not (given(b, k) > 0 and k != "doors") and worth(b, k).size(): return int(INFO[k].cost)
	return 0

## is there anybody to open his turn with a command, and a plan for it to go with
static func opens(b: Battle) -> bool: return on(b) and Plan.general(b) != null and not known(b).is_empty() and b.plan.get("stage") != "broken"

## the command he will open his turn with, from the field as it stands. The danger display asks the same question
static func opening(b: Battle) -> Dictionary:
	if not opens(b): return {}
	var w := _best(b, true)
	if w.is_empty(): return {}
	var need := _saving(b)
	if need and b.foe_mom - int(INFO[w.k].cost) + INCOME < need and w.v < 50.0: return {}
	# men coming up are worth more than one volley
	for k: String in ["marines", "libyans", "band", "arm", "doors", "send"]: if can(b, k) and worth(b, k).get("v", 0.0) > w.v: return {}
	return w

# ------------------------------------------------------------------ the danger display

## put the opening command on his companies for as long as it takes to work out what they would do. Returns what to put back
static func pose(b: Battle, w: Dictionary) -> Array:
	var undo := []
	if w.is_empty(): return undo
	for id: int in w.ids:
		var u := b.unit_by_id(id)
		undo.append([u, u.mv_buff, u.buff_atk, u.wall, u.braced])
	_ready(b, w)
	return undo

static func unpose(undo: Array) -> void:
	for x: Array in undo: x[0].mv_buff = x[1]; x[0].buff_atk = x[2]; x[0].wall = x[3]; x[0].braced = x[4]

## the part of an opening command that changes how companies move and strike
static func _ready(b: Battle, w: Dictionary) -> void:
	for id: int in w.ids:
		var u := b.unit_by_id(id)
		match w.k:
			"whip": u.mv_buff += 4
			"ford": u.mv_buff += 4; u.buff_atk = 1.25
			"stampede": u.mv_buff += 4; u.buff_atk = 1.5
			"goat": u.mv_buff += 10
			"round": u.mv_buff += 6
			"sand": u.wall = false; u.braced = false

## strength each of ours would lose to it: {unit id: n}
static func bites(b: Battle, w: Dictionary) -> Dictionary:
	var out := {}
	if w.is_empty(): return out
	for id: int in w.ids:
		if w.k in ["storm", "stones", "olives"]: out[id] = BITE
		elif w.k == "sand": out[id] = Battle.jround(b.unit_by_id(id).maxhp * 0.1)
	return out

# ------------------------------------------------------------------ giving it

## his turn begins, and the plan has taken its step
static func open(b: Battle) -> void:
	if not on(b): return
	b.foe.shut = -1
	var w := opening(b)
	if w.size(): give(b, w)
	b.foe_reach = {}
	for u in _his(b, _rider): b.foe_reach[u.id] = Plan.rein(b, Plan.order(b, u), b.move_range(u))

## they have all moved
static func close(b: Battle) -> void:
	if not on(b) or b.over or Plan.general(b) == null or b.foe.last == str(b.turn): return
	var w := _best(b, false)
	if w.size():
		var need := _saving(b)
		if not (need and b.foe_mom - int(INFO[w.k].cost) + INCOME < need and w.v < 50.0): give(b, w)

static func give(b: Battle, w: Dictionary) -> void:
	var k: String = w.k
	var g := Plan.general(b)
	b.foe_mom -= int(INFO[k].cost)
	b.foe.n[k] = given(b, k) + 1
	b.foe.last = str(b.turn)
	b.emit("foe_command", {"k": k, "n": INFO[k].n, "d": INFO[k].d, "id": g.id, "name": g.name, "ids": w.ids.duplicate(), "i": int(w.get("i", -1)), "left": b.foe_mom})
	var cry: String = CRY.get(g.boss, {}).get(k, "")
	if cry != "": b.emit("word", {"id": g.id, "c": g.boss, "text": cry})
	b.log_chron("%s gave an order. %s." % [g.name, INFO[k].n], "bad")
	_ready(b, w)
	var u := b.unit_by_id(w.ids[0]) if w.ids.size() else null
	match k:
		"lock": for id: int in w.ids: b.unit_by_id(id).wall = true
		"hold", "hour", "vow": for id: int in w.ids: b.unit_by_id(id).firm = true
		"drivers":
			b.foe.hold = b.turn
			for id: int in w.ids: b.unit_by_id(id).firm = true
		"scatter": for id: int in w.ids: b.unit_by_id(id).loose = true
		"close": for id: int in w.ids: b.unit_by_id(id).close = true
		"storm", "stones", "sand":
			var cut := bites(b, w)
			for id: int in cut:
				var o := b.unit_by_id(id)
				if not o.alive(): continue
				b.apply_damage(o, cut[id], null)
				b.emit("hurt", {"id": id, "dmg": cut[id], "hp": o.hp, "why": k, "by": g.id})
		"olives": for id: int in w.ids: b.ignite_hex(b.hex_of(b.unit_by_id(id)))
		"beacon", "about":
			u.acted = false
			b.attack(u, b.unit_by_id(w.t))
			u.acted = true
		"riders", "dunes":
			var t := b.unit_by_id(w.t)
			for id: int in w.ids:
				var r := b.unit_by_id(id)
				if not t.alive() or not r.alive() or r.routed or b.over: break
				var c := _spot(b, r, t)
				if c == null: continue
				if c != b.hex_of(r): b.move_unit(r, c)
				if not r.alive() or not t in b.targets_from(r, b.hex_of(r)): continue
				r.buff_atk = 1.25 if k == "dunes" else 0.0
				b.attack(r, t)
				r.buff_atk = 0.0
		"wheel": b._fall_back(u, b._foes_of("B"))
		"bar":
			var c: Cell = b.map.cells[int(w.i)]
			c.gate_hp += 30
			b.emit("gate", {"i": c.i, "hp": c.gate_hp, "by": g.id, "broken": false})
		"watch": b._change_places(u, b.unit_by_id(w.ids[1]))
		"sortie": _go_out(b, u, b.unit_by_id(w.t), b.map.cells[int(w.i)], b.map.cells[int(w.gate)])
		"shut": b.foe.shut = int(w.i)
		"marines", "band": b.scenario.reserves(g)
		"libyans", "arm", "doors", "send": b.scenario.called_up(k)
	b.check_boss_phases()

static func _go_out(b: Battle, u: Unit, t: Unit, to: Cell, gate: Cell) -> void:
	var home := b.hex_of(u)
	b.place_unit(u, to)
	u.facing = HexMap.dir_to(to, b.hex_of(t))
	b.emit("move", {"id": u.id, "path": [[home.q, home.r], [gate.q, gate.r], [to.q, to.r]], "facing": u.facing})
	b.arrived(u)
	b.attack(u, t)
	# that was their turn
	u.acted = true
	b.stepped_back[u.id] = b.turn
	if not u.alive() or u.routed or b.unit_at(home) != null: return
	var at := b.hex_of(u)
	b.place_unit(u, home)
	b.emit("move", {"id": u.id, "path": [[at.q, at.r], [gate.q, gate.r], [home.q, home.r]], "facing": u.facing})

## his turn is over: orders that made men hit harder are spent
static func done(b: Battle) -> void:
	if not on(b): return
	for u in b.side_units("B"): u.buff_atk = 0.0; u.mv_buff = 0; u.ambush = false
	earn(b)

## for the screen: everything he can do, what it costs and whether he could pay for it now
static func card(b: Battle) -> Array:
	return known(b).map(func(k: String) -> Dictionary: return {"k": k, "n": INFO[k].n, "cost": INFO[k].cost, "d": INFO[k].d, "ok": can(b, k)})
