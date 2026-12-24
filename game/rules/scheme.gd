class_name Scheme
extends RefCounted
## What the enemy general is preparing, where, and what it is for. One scheme at a time.
## War.state.scheme: {kind: "" / "cut" / "starve" / "coast" / "bleed", stage: "rest" / "prepare" / "march" / "hold" /
## "done", since, march, due: turns, base: cell index, targets: [cell indexes], roles: {unit id: "strike" / "screen" /
## "garrison"}, posts: {unit id: cell index}, lead: unit id, seen, spied, called: "" / "right" / "wrong", ringed, tried:
## {kind: how near it came, 0 to 1}, learn: {screen, engine, base}, next: kind, prize: {kind, targets}, sprung: turn}
##
## Only the ground of it is laid: he has no schemes yet, and turn() still sends his companies out the way R20 did. That
## old way is the second half of the file, to be deleted when the schemes are in.

static func fresh() -> Dictionary:
	return {"kind": "", "stage": "rest", "since": 0, "march": 0, "due": 0, "base": -1, "targets": [], "roles": {}, "posts": {}, "lead": -1,
		"seen": false, "spied": false, "called": "", "ringed": false, "tried": {}, "learn": {"screen": 0, "engine": 0, "base": 0}, "next": "", "prize": {}, "sprung": 0}

## his council on where everybody goes: a coroutine, with Battle._breath() between one target weighed and the next.
## War.ai_turn awaits it. What it did goes into War.state.ai
static func turn(w: War) -> void:
	var P: Dictionary = War.PERS[w.state.foe]
	_ai_goals(w, P)
	await w.battle._breath()
	await _ai_ships(w, P, w.state.ai)

## where this company of his is sent: {beh, i, leash, face} as Plan's orders, {} to leave it to itself. {} in an open field
static func order(_w: War, _u: Unit) -> Dictionary: return {}
## the player's turn is over: has any company of his ended it near enough to see the square
static func scout(_w: War) -> void: pass
## what stands in the square of his base: {i: cell index, kind: "" / "canvas" / "cut" / "starve" / "coast" / "bleed"}
static func goods(_w: War) -> Dictionary: return {"i": -1, "kind": ""}
## the player says what the scheme is. True when he is right
static func name_it(_w: War, _kind: String) -> bool: return false
## the player pays a spy: {turn: when he marches, n: how many go}
static func spy(_w: War) -> Dictionary: return {}
## the king asks a captured officer "where" or "next"
static func ask(_w: War, _what: String) -> Dictionary: return {}
## the way his army will go, as cell indexes, [] unless the scheme has been named
static func road(_w: War) -> Array: return []
## an army has broken in a field. Fields calls it
static func broke(_w: War, _f: Dictionary, _side: String) -> void: pass
## a town has gone over to a side, by siege, storm or treaty. War calls it
static func took(_w: War, _t: Dictionary, _side: String) -> void: pass
## a truce: he lets it go
static func drop(_w: War) -> void: pass

# ------------------------------------------------------------------ R20's way, until the schemes are in

## every few turns the enemy picks two or three companies, marches them to a harbour and tries a town you
## left open. A trading city does it more often
static func _ai_ships(w: War, P: Dictionary, rep: Dictionary) -> void:
	var b := w.battle
	rep.sailed = 0
	if w.state.has("nosea") or Sea.ships(w, "B").size(): return
	var rd: Dictionary = w.state.get("raid", {})
	if rd.has("ids"):
		var crew: Array = b.side_units("B").filter(func(u): return War._i(u.id) in rd.ids.map(func(x): return War._i(x)) and not u.routed)
		var ready: Array = crew.filter(func(u): return Sea.why_not(w, u) == "")
		if ready.size() < crew.size() and b.turn < War._i(rd.by):
			for u in crew: _set_goal(u, b.map.cells[War._i(rd.port)]); u.ai = ""
			return
		rep.sailed = await Sea.raid(w, "B", ready, 3)
		w.state.raid = {"next": b.turn + (War._i(P.get("sail", 6)) if rep.sailed else 3)}
		return
	if b.turn < War._i(rd.get("next", 4)): return
	var field: Array = b.side_units("B").filter(func(u): return u.boss == "" and not u.routed and u.ai != "hold" and u.cls != "siege" and u.hp >= u.maxhp * 0.6)
	if field.size() < 3: return
	var best: Cell = null
	var bd := 1e9
	for t in w.towns_of("B"):
		var c := w.cell(t)
		if not w.is_coast(c) or not t.siege.is_empty(): continue
		var ds: Array = field.map(func(u): return HexMap.dist(u, c))
		ds.sort()
		if ds[0] + ds[1] < bd: bd = ds[0] + ds[1]; best = c
	if not best or bd > 14: return
	field.sort_custom(func(x, y): return HexMap.dist(x, best) < HexMap.dist(y, best))
	var ids: Array = field.slice(0, 3 if field.size() >= 8 else 2).map(func(u): return u.id)
	w.state.raid = {"ids": ids, "port": best.i, "by": b.turn + 4}
	for u in field:
		if u.id in ids: _set_goal(u, best)

static func _set_goal(u: Unit, h: Cell) -> void:
	if h: u.goal_q = h.q; u.goal_r = h.r
	else: u.goal_q = -9999; u.goal_r = -9999

static func _ai_goals(w: War, P: Dictionary) -> void:
	var b := w.battle
	var targets: Array = w.state.towns.filter(func(t): return t.side != "B")
	var capB := w.cap_cell("B")
	if capB == null: return      # still at sea
	var units := b.side_units("B")
	for u in units:
		if u.boss != "": _set_goal(u, null); continue
		var best: Cell = null
		var bd := 1e9
		for t in targets:
			var c := w.cell(t)
			var d := HexMap.dist(u, c) + (-3 if t.cap else 0) + (-1 if t.side == "N" else 0)
			if d < bd: bd = d; best = c
		_set_goal(u, best)
	var rest: Array = units.filter(func(u): return u.boss == "")
	rest.sort_custom(func(x, y): return HexMap.dist(x, capB) < HexMap.dist(y, capB))
	var guards: Array = rest.slice(0, int(P.guards))
	for g in guards:
		# a guard far from home walks back to the capital
		var home := HexMap.dist(g, capB) <= 2
		_set_goal(g, null if home else capB)
		g.ai = "hold" if home else ""
	# a cautious commander keeps his field army near home until it is big enough, unless his own towns are threatened
	var field: Array = rest.filter(func(u): return not u in guards)
	var threat := false
	for t in w.towns_of("B"):
		for a in b.side_units("A"):
			if HexMap.dist(a, w.cell(t)) <= 3: threat = true
	# the general gathers an army at home before he marches. Until then he fights only whoever comes within his reach
	for u in units:
		if u.boss == "": continue
		if b.turn < War.MUSTER and field.size() < int(P.mass) + 2:
			var home := HexMap.dist(u, capB) <= 1
			_set_goal(u, null if home else capB)
			u.ai = "hold" if home else ""
		elif u.ai == "hold": u.ai = ""
	if int(P.mass) and field.size() < int(P.mass) and not threat and b.turn > 2:
		var neu: Array = w.towns_of("N")
		for u in field:
			var nt: Cell = null
			var nd := 1e9
			for t in neu:
				var d := HexMap.dist(u, w.cell(t))
				if d < nd: nd = d; nt = w.cell(t)
			_set_goal(u, nt)
			if not nt: u.ai = "hold"
	else:
		for u in field:
			if u.ai == "hold": u.ai = ""
	# a company sitting on a besieged town holds it until it falls
	var sieging: Array = w.state.get("sieging", [])
	var now := []
	for u in units:
		var h := b.hex_of(u)
		var t := w.town_at(h)
		if not t.is_empty() and not t.siege.is_empty() and t.siege.side == "B":
			u.ai = "hold"; now.append(u.id)
		elif u.id in sieging or float(u.id) in sieging:
			u.ai = ""
	w.state.sieging = now
