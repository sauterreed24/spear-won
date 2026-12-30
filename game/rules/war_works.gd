class_name WarWorks
extends RefCounted
## Taking back a building. What was ordered this turn can be called off again and the whole price comes back, until the turn
## ends or something has come to depend on it.
## War.state.bought: [{i: the town, k: the building, lv: the level it was raised to, cost, side, turn, used: "" or why it stays}]

const FOR_MEN := ["barracks", "stables", "gymnasion", "workshop", "mercs", "arsenal"]      ## what raising a company makes use of

## War.build_town has just built this
static func note(w: War, side: String, t: Dictionary, k: String, cost: int) -> void:
	w.state.bought = _today(w)
	w.state.bought.append({"i": War._i(t.i), "k": k, "lv": War._i(w.bld(t)[k]), "cost": cost, "side": side, "turn": w.battle.turn, "used": ""})

## a company has just been raised, and can be sent home for its price while it hasn't been used
static func raised(w: War, side: String, t: Dictionary, k: String, cost: int, u: Unit) -> void:
	w.state.bought = _today(w)
	w.state.bought.append({"i": War._i(t.i), "k": "men:" + k, "lv": 0, "cost": cost, "side": side, "turn": w.battle.turn, "used": "", "id": u.id, "hp": u.hp})

## those of this kind raised here this turn who can still be sent home, the last one last
static func levy(w: War, side: String, t: Dictionary, k: String) -> Array:
	if w.battle.over or w.battle.turn_side != side: return []
	return _today(w).filter(func(x: Dictionary) -> bool:
		if War._i(x.i) != War._i(t.i) or x.k != "men:" + k or x.side != side: return false
		var u := w.battle.unit_by_id(War._i(x.id))
		return u != null and u.alive() and u.acted and u.hp >= float(x.hp) and w.battle.map.hex_at(u.q, u.r) != null)

static func send_home(w: War, side: String, t: Dictionary, k: String) -> bool:
	var L := levy(w, side, t, k)
	if L.is_empty(): return false
	var x: Dictionary = L.back()
	w.state.gold[side] = w.gold(side) + War._i(x.cost)
	w.state.bought.erase(x)
	w.battle.withdraw([w.battle.unit_by_id(War._i(x.id))], "%s: you sent the new company home and got %s drachmae back." % [t.name, War.dr(War._i(x.cost))])
	if side == "A": w.battle.emit("treasury", {})
	return true

## something in this town has just been used: "raise" a company, or "buy" supplies
static func used(w: War, t: Dictionary, what: String) -> void:
	for x: Dictionary in _today(w):
		if War._i(x.i) != War._i(t.i): continue
		if what == "raise" and x.k in FOR_MEN: x.used = "A company was raised here since"
		if what == "buy" and x.k == "market": x.used = "You've bought supplies here since"

static func _today(w: War) -> Array: return w.state.get("bought", []).filter(func(x: Dictionary) -> bool: return War._i(x.turn) == w.battle.turn)

## the last level of this building ordered here this turn, or {}
static func last(w: War, side: String, t: Dictionary, k: String) -> Dictionary:
	var l := _today(w).filter(func(x: Dictionary) -> bool: return War._i(x.i) == War._i(t.i) and x.k == k and x.side == side and War._i(x.lv) == War._i(w.bld(t).get(k, 0)))
	return l.back() if l.size() else {}

## "" when it can be taken back, or why not. "-" when there is nothing to take back
static func why_not(w: War, side: String, t: Dictionary, k: String) -> String:
	var x := last(w, side, t, k)
	if x.is_empty() or t.side != side or w.battle.over or w.battle.turn_side != side: return "-"
	if x.used != "": return x.used
	if k == "hall":
		for y: Dictionary in _today(w):
			if War._i(y.i) == War._i(t.i) and War.BLD[y.k].has("cap") and War._i(y.lv) >= War._i(x.lv): return "The %s needs it. Take that back first" % w.bld_name(y.k, w.fac_of(side)).to_lower()
	if k == "walls":
		var u := w.battle.unit_at(w.cell(t))
		if u and u.side == side and u.struck: return "Your men have fought behind them"
	return ""

static func take_back(w: War, side: String, t: Dictionary, k: String) -> bool:
	if why_not(w, side, t, k) != "": return false
	var x := last(w, side, t, k)
	w.bld(t)[k] = War._i(x.lv) - 1
	w.state.gold[side] = w.gold(side) + War._i(x.cost)
	w.state.bought = _today(w)
	w.state.bought.erase(x)
	if side == "A":
		w.battle.log_chron("%s: you called off the %s and got %s drachmae back." % [t.name, w.bld_name(k, w.fac_of(side)).to_lower(), War.dr(War._i(x.cost))], "gold")
		w.battle.emit("treasury", {})
	w.emit_town(t)
	return true
