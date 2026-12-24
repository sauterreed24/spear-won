class_name Will
extends RefCounted
## How much of the war each power still has the stomach for. Both start at START and nothing takes them above it. At 0 a
## power signs whatever the other side writes (Peace). The first time a side falls under WIND_AT it gets its second wind:
## three companies and some silver come by sea, and the sails show a turn ahead. From turn WEARY both sides tire a little
## more each turn, so that no war lasts past turn 35.
## War.state.will: {A, B}. War.state.wind: {A: {used: has it been called for, turn: when they land, -1 until the sails are
## seen, port: the town they're making for, as a cell index, -1 once it's over}, B: ...}

const START := 100
const LOST := -5           ## a town of yours has fallen
const TAKEN := 3           ## you have taken one
const CAPITAL := -30       ## your capital has fallen. It counts instead of LOST
const GENERAL := -10       ## your general has been carried off or taken
const BROKEN := -15        ## an army of yours broke in the field
const RUINED := -8         ## his scheme was ruined, and what it costs him when you had named it
const NAMED := -16
const HURT := -12          ## his scheme came off: what it costs you, and what it gives him
const CAME_OFF := 8
const QUARTERS := -8       ## the other side holds three quarters of the towns as your turn starts
const SENT_AWAY := -5      ## you refused his herald
const GIVEN := 5           ## you gave him a town for a truce
const TRUCE := -10         ## you broke a truce

const WEARY := 22          ## the turn the men start wanting to go home. It costs both sides 1, then 2, then 3
const WIND_AT := 50
const WIND_GOLD := 100
const WIND := {"car": ["libyan", "libyan", "punicCav"], "rom": ["hastati", "hastati", "hastati"], "syr": ["hoplite", "hoplite", "hoplite"], "mac": ["phalanx", "phalanx", "companion"]}
const WIND_FROM := {"car": "Africa", "rom": "Italy", "syr": "Corinth", "mac": "Macedonia"}

## what the bar says about a change. Any other word that Will.add is given is shown as it stands
const WHY := {"lost": "Town lost", "taken": "Town taken", "capital": "Capital lost", "general": "General down", "broken": "Army broken", "quarters": "Three quarters lost",
	"weary": "Tired of the war", "refused": "Peace refused", "given": "Town given up", "truce": "Truce broken", "ruined": "Scheme ruined", "named": "Scheme named and ruined",
	"off": "Scheme came off", "nobody": "Nobody left", "nowhere": "No town left"}

static func fresh() -> Dictionary: return {"A": START, "B": START}
static func fresh_wind() -> Dictionary: return {"A": {"used": false, "turn": -1, "port": -1}, "B": {"used": false, "turn": -1, "port": -1}}

static func words(why: String) -> String: return WHY.get(why, why)
static func of(w: War, side: String) -> int: return War._i(w.state.will[side])
static func _foe(side: String) -> String: return "B" if side == "A" else "A"

## `side`'s will goes up or down by n. `why` is a key of WHY. Once the men are weary nothing gives any back
static func add(w: War, side: String, n: int, why: String) -> void:
	var S: Dictionary = w.state
	if S.why != "" or not side in ["A", "B"]: return
	if n > 0 and w.battle.turn >= WEARY: return
	var was: Dictionary = S.will.duplicate()
	S.will[side] = clampi(of(w, side) + n, 0, START)
	if S.will[side] == was[side]: return
	w.battle.emit("will", {"A": S.will.A, "B": S.will.B, "was": was, "side": side, "why": why})
	if of(w, side) < WIND_AT and of(w, side) > 0: S.wind[side].used = true

## the start of a side's turn: weariness, three quarters of the towns, the second wind
static func turn(w: War, side: String) -> void:
	if not w.state.landing.is_empty() or w.state.why != "": return
	var b := w.battle
	if side == "A" and b.turn >= WEARY:
		if b.turn == WEARY:
			b.emit("banner", {"text": "The men want to go home", "sub": "Both sides lose will every turn now, and more each time", "kind": ""})
			b.log_chron("The men have started talking about home, on both sides. Will drops every turn from now on and nothing gives it back.", "bad")
		for s: String in ["A", "B"]: add(w, s, WEARY - 1 - b.turn, "weary")
	if w.held(_foe(side)) >= w.need():
		add(w, side, QUARTERS, "quarters")
		if side == "A": b.log_chron("%s holds %d of the %d towns, and your men know it. That costs you will every turn." % [War.FAC[w.fac_of("B")].n, w.held("B"), w.state.towns.size()], "bad")
		else: b.log_chron("You hold %d of the %d towns. That costs %s will every turn." % [w.held("A"), w.state.towns.size(), War.FAC[w.fac_of("B")].n], "good")
	_wind(w, side)

# ------------------------------------------------------------------ the second wind

## is this side's relief at sea now
static func sails(w: War, side: String) -> bool: return War._i(w.state.wind[side].port) >= 0

static func _wind(w: War, side: String) -> void:
	var x: Dictionary = w.state.wind[side]
	if not x.used: return
	if War._i(x.turn) < 0: _sighted(w, side)
	elif sails(w, side) and w.battle.turn >= War._i(x.turn): _ashore(w, side)

## the towns a side's relief could land at: the capital first, then the ones worth most
static func ports(w: War, side: String) -> Array:
	var out: Array = w.towns_of(side).filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x.cap != y.cap: return x.cap
		var p := w.town_worth(side, x)
		var q := w.town_worth(side, y)
		return p > q or (p == q and War._i(x.i) < War._i(y.i)))
	return out

## is an enemy company standing in or beside this port
static func shut(w: War, side: String, t: Dictionary) -> bool:
	var c := w.cell(t)
	var o := w.battle.unit_at(c)
	return (o != null and o.side == _foe(side) and not o.routed) or Sea.held_beach(w, c, side) != null

static func _sighted(w: War, side: String) -> void:
	var b := w.battle
	var x: Dictionary = w.state.wind[side]
	var all := ports(w, side)
	x.turn = b.turn + 1
	if all.is_empty():
		b.log_chron("Help came from %s, and %s has no harbour left for it to put in at." % [WIND_FROM[w.fac_of(side)], War.FAC[w.fac_of(side)].n], "bad" if side == "A" else "good")
		return
	var free: Array = all.filter(func(t: Dictionary) -> bool: return not shut(w, side, t))
	var t: Dictionary = free[0] if free.size() else all[0]
	x.port = War._i(t.i)
	b.emit("sails", {"i": x.port, "what": "wind", "side": side})
	b.emit("banner", {"text": "Sails making for %s" % t.name, "sub": "Three companies from %s, ashore next turn" % WIND_FROM[w.fac_of(side)], "kind": "gold" if side == "A" else "red"})
	b.log_chron("Ships from %s are making for %s with three companies and 1,000 drachmae. %s" % [WIND_FROM[w.fac_of(side)], t.name,
		"Keep the enemy away from the harbour." if side == "A" else "They land next turn unless one of your companies stands beside every port he has."], "gold" if side == "A" else "foe")

## they put in where they meant to, or at the next port nobody is standing beside
static func _ashore(w: War, side: String) -> void:
	var b := w.battle
	var x: Dictionary = w.state.wind[side]
	var meant: Dictionary = w.town_at(b.map.cells[War._i(x.port)])
	var mine := side == "A"
	x.port = -1
	var free: Array = ports(w, side).filter(func(t: Dictionary) -> bool: return not shut(w, side, t))
	if free.is_empty():
		b.emit("banner", {"text": "The ships turn back", "sub": "There was an enemy at every port", "kind": "red" if mine else "gold"})
		b.log_chron("The ships from %s found an enemy at every port and turned for home." % WIND_FROM[w.fac_of(side)], "bad" if mine else "good")
		return
	var t: Dictionary = meant if meant in free else free[0]
	w.state.gold[side] = w.gold(side) + WIND_GOLD
	var men: Array = WIND[w.fac_of(side)]
	var at := w._spots(w.cell(t), men.size())
	for i in mini(men.size(), at.size()):
		b.mk_unit(men[i], side, at[i].q, at[i].r, {"lvl": w.levy_lvl(), "fac": w.fac_of(side)})
	b.emit("treasury", {})
	b.emit("banner", {"text": "Three companies land at %s" % t.name, "sub": "" if t == meant else "%s was shut to them" % meant.name, "kind": "gold" if mine else "red"})
	b.log_chron("Three companies from %s came ashore at %s with 1,000 drachmae." % [WIND_FROM[w.fac_of(side)], t.name], "good" if mine else "bad")

# ------------------------------------------------------------------ the end

## "win", "lose" or "" while the war goes on. War.check() asks this after every order
static func verdict(w: War) -> String:
	var S: Dictionary = w.state
	if S.why == "":
		if not S.landing.is_empty(): return ""
		var how := {}
		for side: String in ["A", "B"]:
			if nobody(w, side): how[side] = "nobody"
			elif w.held(side) == 0 and Sea.ships(w, side).is_empty(): how[side] = "nowhere"
			if how.has(side): add(w, side, -START, how[side])
		if of(w, "A") > 0 and of(w, "B") > 0: return ""
		var by := winner(w)
		Peace.close(w, by, "army" if how.get(_foe(by), "") == "nobody" else "signed")
	return "win" if S.peace.by == "A" else "lose"

## nobody in the field or at sea and no way to raise anyone. A general who has been carried off comes back, so he counts
static func nobody(w: War, side: String) -> bool:
	return w.battle.side_units(side).is_empty() and War._i(w.state.generalDown[side]) <= 0 and Sea.ships(w, side).is_empty() and not w.can_muster(side)

## who has won when one side's will is gone. If both are, whoever holds more towns, then whoever has more companies left
static func winner(w: War) -> String:
	if of(w, "A") != of(w, "B"): return "A" if of(w, "B") == 0 else "B"
	if w.held("A") != w.held("B"): return "A" if w.held("A") > w.held("B") else "B"
	var men := func(side: String) -> int: return w.battle.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and u.boss == "").size()
	return "A" if men.call("A") >= men.call("B") else "B"
