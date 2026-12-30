class_name Will
extends RefCounted
## How much of the war each power still has the stomach for. Both start at START and nothing takes them above it. At 0 a
## power signs whatever the other side writes (Peace). The first time a side falls under WIND_AT it gets its second wind:
## three companies and some silver come by sea, and the sails show a turn ahead. From turn WEARY both sides tire a little
## more each turn, so that no war lasts past turn 35.
## War.state.will: {A, B}. War.state.will_log: note_down. War.state.wind: {A: {used: has it been called for, turn: when they land, -1 until the sails are
## seen, port: the town they're making for, as a cell index, -1 once it's over, ids: the companies aboard}, B: ...}

const START := 100
const LOST := -5           ## a town of yours has fallen
const TAKEN := 3           ## you have taken one
const CAPITAL := -30       ## your capital has fallen. It counts instead of LOST
const GENERAL := -12       ## your general has been carried off or taken
const BROKEN := -15        ## an army of yours broke in the field
const DEAD := -2           ## a company of yours has been destroyed. (A town's own militia doesn't count)
const RUINED := -6         ## his scheme was ruined, and what it costs him when you had named it. Finding out what he is up to is what pays
const NAMED := -18
const HURT := -18          ## his scheme came off: what it costs you, and what it gives him
const HURT_NAMED := -9     ## and what it costs you when you had said what it was. Your men had been told
const CAME_OFF := 10
const QUARTERS := -8       ## the other side holds three quarters of the towns as your turn starts
const SENT_AWAY := -5      ## you refused his herald
const GIVEN := 5           ## you gave him a town for a truce
const TRUCE := -10         ## you broke a truce

const LATE := -3           ## his scheme ran out of days and nobody had to stop it, and what that costs him when you had named it
const LATE_NAMED := -6

const WEARY := 22          ## the turn the men start wanting to go home. It costs both sides 1, then 2, then 3
const WIND_AT := 50
const WIND_GOLD := 100
const WIND := {"car": ["libyan", "libyan", "punicCav"], "rom": ["hastati", "hastati", "hastati"], "syr": ["hoplite", "hoplite", "hoplite"], "mac": ["phalanx", "phalanx", "companion"]}
const WIND_FROM := {"car": "Africa", "rom": "Italy", "syr": "Corinth", "mac": "Macedonia"}

## what the bar says about a change. Any other word that Will.add is given is shown as it stands
const WHY := {"field_back": "An old defeat put right", "sacked": "Town burned", "ransom": "Your general was paid for", "plan": "Your plan came off", "plan_late": "Your plan ran out of days", "plan_his": "He went by himself and lost", "lost": "Town lost", "taken": "Town taken", "capital": "Capital lost", "general": "General down", "broken": "Army broken", "dead": "Company lost", "quarters": "Three quarters lost",
	"weary": "Tired of the war", "refused": "Peace refused", "given": "Town given up", "truce": "Truce broken", "ruined": "Scheme ruined", "named": "Scheme named and ruined",
	"late": "Scheme ran out of days", "throw_won": "Last throw won", "throw_theirs": "Lost to a last throw", "throw_lost": "Last throw lost", "throw_late": "Last throw ran out of days",
	"off": "Scheme came off", "king": "The king is dead", "duel": "Beaten man to man", "refused_vow": "The gods refused him", "nobody": "Nobody left", "nowhere": "No town left"}

static func fresh() -> Dictionary: return {"A": START, "B": START}
static func fresh_wind() -> Dictionary: return {"A": {"used": false, "turn": -1, "port": -1, "ids": []}, "B": {"used": false, "turn": -1, "port": -1, "ids": []}}

static func words(why: String) -> String: return WHY.get(why, why)
static func of(w: War, side: String) -> int: return War._i(w.state.will[side])
static func _foe(side: String) -> String: return "B" if side == "A" else "A"

## `side`'s will goes up or down by n. `why` is a key of WHY. Once the men are weary nothing gives any back
static func add(w: War, side: String, n: int, why: String) -> void:
	var S: Dictionary = w.state
	if S.why != "" or not side in ["A", "B"]: return
	if n > 0 and (w.battle.turn >= WEARY and why != "throw_won" or of(w, side) == 0): return
	# (he's beaten and only the pursuit is still to come: nothing that happens meanwhile can turn that round)
	if side == "A" and n < 0 and pursuit_first(w) and of(w, "B") == 0: return
	var was: Dictionary = S.will.duplicate()
	# (nobody signs with everything he has on the road)
	S.will[side] = clampi(of(w, side) + n, int(LastThrow.live(w, side)), START)
	if S.will[side] == was[side]: return
	note_down(S.will_log, w.battle.turn, side, why, S.will[side] - was[side])
	if n < 0: WarTale.blow(w, side, War._i(was[side]) - War._i(S.will[side]), why)
	w.battle.emit("will", {"A": S.will.A, "B": S.will.B, "was": was, "side": side, "why": why})
	if of(w, side) < WIND_AT and of(w, side) > 0: S.wind[side].used = true

const TOLD := 8            ## how many of the last changes are kept, for whoever points at the bar

## the last things that moved either side's will: [[turn, side, why, how much], ...], the newest last. The same thing twice
## in a turn is one line
static func note_down(l: Array, turn_: int, side: String, why: String, n: int) -> void:
	for x: Array in l:
		if int(x[0]) == turn_ and x[1] == side and x[2] == why: x[3] = int(x[3]) + n; return
	l.append([turn_, side, why, n])
	if l.size() > TOLD: l.pop_front()

## the start of a side's turn: weariness, three quarters of the towns, the second wind
static func turn(w: War, side: String) -> void:
	if not w.state.landing.is_empty() or w.state.why != "": return
	var b := w.battle
	if side == "A" and b.turn >= WEARY:
		if b.turn == WEARY:
			b.emit("banner", {"text": "The men want to go home", "sub": "Both sides lose will every turn now, and more each time", "kind": "", "big": true})
			WarTalk.say(w, "weary")
			b.log_chron("The men have started talking about home, on both sides. Will drops every turn from now on and nothing gives it back.", "bad")
		for s: String in ["A", "B"]: add(w, s, WEARY - 1 - b.turn, "weary")
	LastThrow.turn(w, side)
	if LastThrow.wears(w, side) < 0:
		add(w, side, QUARTERS, "quarters")
		var T: Dictionary = w.state.talk.get_or_add("quarters", {})
		var told := War._i(T.get(side, 0)) >= b.turn - 1 and T.has(side)
		T[side] = b.turn
		# said once, when it starts
		if told: pass
		elif side == "A": b.log_chron(("%s holds %d of the %d towns, and your men know it. That costs you will every turn" + (" until you make your last throw." if LastThrow.can_call(w) == "" or LastThrow.of(w, "A").stage == "" else ".")) % [War.FAC[w.fac_of("B")].n, w.held("B"), w.state.towns.size()], "bad")
		else: b.log_chron("You hold %d of the %d towns. That costs %s will every turn." % [w.held("A"), w.state.towns.size(), War.FAC[w.fac_of("B")].n], "good")
	_wind(w, side)

# ------------------------------------------------------------------ the second wind

## is this side's relief at sea now
static func sails(w: War, side: String) -> bool: return War._i(w.state.wind[side].port) >= 0

static func _wind(w: War, side: String) -> void:
	var x: Dictionary = w.state.wind[side]
	if not x.used: return
	# (a general who has just called in every company is news enough for one day. The ships are seen tomorrow)
	var t := LastThrow.of(w, side)
	if War._i(x.turn) < 0 and t.stage == "called" and War._i(t.turn) == w.battle.turn: return
	if War._i(x.turn) < 0: _sighted(w, side)
	elif sails(w, side) and w.battle.turn >= War._i(x.turn): _paid(w, side)

## the towns a side's relief could land at: the capital first, then the ones worth most
static func ports(w: War, side: String) -> Array:
	var out: Array = w.towns_of(side).filter(func(t: Dictionary) -> bool: return w.is_coast(w.cell(t)))
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x.cap != y.cap: return x.cap
		var p := w.town_worth(side, x)
		var q := w.town_worth(side, y)
		return p > q or (p == q and War._i(x.i) < War._i(y.i)))
	return out

## is an enemy company standing in or beside this port, or does he hold the only way in to it
static func shut(w: War, side: String, t: Dictionary) -> bool:
	var c := w.cell(t)
	var o := w.battle.unit_at(c)
	return (o != null and o.side == _foe(side) and not o.routed) or Sea.held_beach(w, c, side) != null or Sea._shut_in(w, side, c)

## the lookouts see them. Sea has the ships, brings them in at the start of the side's next turn, and settles where, or
## whether, they can land
static func _sighted(w: War, side: String) -> void:
	var b := w.battle
	var x: Dictionary = w.state.wind[side]
	var all := ports(w, side)
	x.turn = b.turn + 1
	var fac := w.fac_of(side)
	if all.is_empty():
		b.log_chron("Help came from %s, and %s has no harbour left for it to put in at." % [WIND_FROM[fac], War.FAC[fac].n], "bad" if side == "A" else "good")
		return
	var free: Array = all.filter(func(t: Dictionary) -> bool: return not shut(w, side, t))
	var t: Dictionary = free[0] if free.size() else all[0]
	x.port = War._i(t.i)
	Sea.reinforce(w, side, WIND[fac].map(func(k: String) -> Array: return [k, w.levy_lvl()]), x.port)
	x.ids = Sea.ships(w, side).filter(func(s: Dictionary) -> bool: return s.get("wind", false)).map(func(s: Dictionary) -> int: return War._i(s.id))
	b.emit("banner", {"text": "Sails making for %s" % t.name, "sub": "Three companies from %s, ashore next turn" % WIND_FROM[fac], "big": true, "kind": "gold" if side == "A" else "red"})
	WarTalk.say(w, "wind_ours" if side == "A" else "wind_his", {"town": t.name})
	b.log_chron("Ships from %s are making for %s with three companies and 1,000 drachmae. %s" % [WIND_FROM[fac], t.name,
		"Keep the enemy away from the harbour." if side == "A" else "They land next turn unless one of your companies stands beside every port they have."], "gold" if side == "A" else "foe")

## the silver comes ashore with the men, or goes home with them
static func _paid(w: War, side: String) -> void:
	var x: Dictionary = w.state.wind[side]
	x.port = -1
	if not w.battle.side_units(side).any(func(u: Unit) -> bool: return u.id in x.ids): return
	w.state.gold[side] = w.gold(side) + WIND_GOLD
	w.battle.emit("treasury", {})
	w.battle.log_chron("The ships from %s brought 1,000 drachmae with them." % WIND_FROM[w.fac_of(side)], "good" if side == "A" else "bad")

# ------------------------------------------------------------------ the end

## "win", "lose" or "" while the war goes on. War.check() asks this after every order
static func verdict(w: War) -> String:
	var S: Dictionary = w.state
	if S.why == "":
		if not S.landing.is_empty(): return ""
		var how := {}
		for side: String in ["A", "B"]:
			if _last_warning(w, side) and nobody(w, side): how[side] = "nobody"
			elif w.held(side) == 0 and Sea.ships(w, side).is_empty(): how[side] = "nowhere"
			if how.has(side): add(w, side, -START, how[side])
		if of(w, "A") > 0 and of(w, "B") > 0: return ""
		var by := winner(w)
		if by == "A" and pursuit_first(w): return ""
		Peace.close(w, by, "army" if how.get(_foe(by), "") == "nobody" else "signed")
	return "win" if S.peace.by == "A" else "lose"

## an army of his has broken and you haven't gone after it yet. Whoever struck the blow, and whenever, the peace table waits
## until you have, or have let them go
static func pursuit_first(w: War) -> bool: return Fields._all(w.battle).any(func(f: Dictionary) -> bool: return f.broke == "B")

## nobody in the field or at sea and no way to raise anyone. A general who has been carried off comes back, so he counts
static func nobody(w: War, side: String) -> bool:
	return w.battle.side_units(side).is_empty() and War._i(w.state.generalDown[side]) <= 0 and Sea.ships(w, side).is_empty() and not w.can_muster(side)

# -- a side down to its last company. War.state.last: {A: {warned: the turn it was told, -1 when it has more, rose: has its
# capital armed the townsmen already}, B: ...}

static func fresh_last() -> Dictionary: return {"A": {"warned": -1, "rose": false}, "B": {"warned": -1, "rose": false}}

## how many companies this side has, at sea or on land. The general isn't one
static func army(w: War, side: String) -> int:
	return w.battle.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and u.boss == "").size() + Sea.ships(w, side).size()

## what the screen says when a side is down to its last company or has none, "" otherwise
static func warning(w: War, side: String) -> String:
	if w.state.why != "" or not w.state.landing.is_empty(): return ""
	var n := army(w, side)
	if n > 1: return ""
	var who: String = War.FAC[w.fac_of(side)].n
	if n == 1: return "One company left. If it goes, you have no army." if side == "A" else "One company left. If it goes, %s has no army." % who
	if side == "A": return "You have no companies. The war ends with this turn unless you raise one."
	return "%s has no army. If it can't raise one by next turn, the war is over." % who

## has this side had its turn's warning, so that losing the last of its men can end the war. Told once each time it comes to that
static func _last_warning(w: War, side: String) -> bool:
	var x: Dictionary = w.state.last[side]
	var n := army(w, side)
	if n > 1: x.warned = -1; return false
	if War._i(x.warned) < 0:
		x.warned = w.battle.turn
		# (a power that starts small is told nothing before it has fought)
		w.battle.emit("last_company", {"side": side, "text": warning(w, side)})
		w.battle.log_chron(warning(w, side), "bad" if side == "A" else "gold")
		# its next turn that starts from its beginning, counted in half turns
		x.last = _half(w) + (1 if w.battle.turn_side != side else 2)
	# and that one goes by whole before the war can end
	return _half(w) > War._i(x.get("last", 0))

static func _half(w: War) -> int: return w.battle.turn * 2 + int(w.battle.turn_side == "B")

const ROSE := 2            ## companies a capital can arm when there's no army left, once a war
const ROSE_WITH := {"car": "libyan", "rom": "hastati", "syr": "hoplite", "mac": "phalanx"}

## the start of a side's turn: with no army left and the capital still its own, the townsmen take up arms. They're paid
## for with whatever is in the chest
static func rise(w: War, side: String) -> void:
	var x: Dictionary = w.state.last[side]
	var cap := w.cap_town(side)
	if x.rose or not w.state.landing.is_empty() or w.state.why != "" or army(w, side) > 0 or cap.is_empty() or not cap.siege.is_empty(): return
	var b := w.battle
	x.rose = true
	var at := w._spots(w.cell(cap), ROSE)
	if b.unit_at(w.cell(cap)) == null: at.push_front(w.cell(cap))
	var fac := w.fac_of(side)
	for h: Cell in at.slice(0, ROSE):
		var o := b.mk_unit(ROSE_WITH[fac], side, h.q, h.r, {"fac": fac, "lvl": 1})
		w.state.gold[side] = maxi(0, w.gold(side) - w.unit_cost(o.t, fac, w.bld(cap), side, cap))
	x.warned = -1
	b.emit("banner", {"text": "%s takes up arms" % cap.name, "sub": "%s has raised its townsmen" % War.FAC[fac].n, "kind": "gold" if side == "A" else "red"})
	b.log_chron("With no army left, %s armed the men of %s." % [War.FAC[fac].n, cap.name], "good" if side == "A" else "foe")

## who has won when one side's will is gone. If both are, whoever holds more towns, then whoever has more companies left
static func winner(w: War) -> String:
	if of(w, "A") != of(w, "B"): return "A" if of(w, "B") == 0 else "B"
	if w.held("A") != w.held("B"): return "A" if w.held("A") > w.held("B") else "B"
	var men := func(side: String) -> int: return w.battle.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and u.boss == "").size()
	return "A" if men.call("A") >= men.call("B") else "B"
