class_name LastThrow
extends RefCounted
## The last throw. When the other side holds three quarters of the towns, or the will to fight is down to LOW, a power stops
## losing heart by the day and does something about it: its general takes every company he has and comes for one named thing, the other side's capital, its
## general, or the town that matters most to him. He says so a turn before he marches. Will then swings hard on how it goes.
##
## It is won when he has what he named, and by nothing else. It is lost when his own army breaks or
## is down to a third of what marched, and then he asks for terms. If he simply runs out of days that costs him less. While
## it lasts the lost towns wear nobody down, nobody signs anything (will stops at 1), his men find bread wherever they are, and on the morning they march every one
## of them is fresh. Each side has one, once a war. His general calls it as soon as he can. You call yours yourself
## (can_call, stake). A power that can't or won't goes on losing Will.QUARTERS a turn, so no war stands still.
##
## (Breaking the army that comes to stop him costs the other side what a broken army always costs, and no more.)
##
## War.state.throw: {A: {stage: "" / "called" / "out" / "won" / "lost" / "late" / "off", turn: when that stage began, k:
## "capital" / "general" / "town", i: the town, as a cell index, -1 for a general, name, due: the last turn he has, ids: the
## companies that marched}, B: ...}
## Event "throw": {side, what: the stage, k, i, name, due}.

const LOW := 30                ## will this low is enough, however many towns he has
const LEAST := 4               ## companies it takes
const DAYS := 3                ## turns more than the way there and the siege will take
const DAYS_LEAST := 5
const PACE := 4                ## hexes a turn, for reckoning the way there
const LEFT := 1.0 / 3.0        ## with no more than this share of them left it is lost
const WON := 25                ## will: what he gets back, and what it costs the other side
const WON_FROM := -20
const LOST := -30              ## and what it costs him when he's beaten
const LATE := -15              ## or runs out of days
const LAST_CALL := 28          ## nobody calls one after this turn
const LAST_DAY := 33           ## and by the end of this one it's settled, whoever was still on the road
const LIVES := 4               ## turns after he has won it before lost towns wear him down again

static func fresh() -> Dictionary: return {"A": _none(), "B": _none()}
static func _none() -> Dictionary: return {"stage": "", "turn": -1, "k": "", "i": -1, "name": "", "due": 0, "ids": []}

static func of(w: War, side: String) -> Dictionary: return w.state["throw"][side]
static func _foe(side: String) -> String: return "B" if side == "A" else "A"
static func live(w: War, side: String) -> bool: return of(w, side).stage in ["called", "out"]
static func _men(w: War, side: String) -> Array:
	return w.battle.side_units(side).filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.boss == "" and u.guard == 0 and not u.routed and not w.state.broken.has(u.id) and u.t != "militia")

## what the lost towns cost this side as its turn starts, 0 or Will.QUARTERS. The screen asks too
static func wears(w: War, side: String) -> int:
	if w.held(_foe(side)) < w.need() or live(w, side): return 0
	var x := of(w, side)
	return 0 if x.stage == "won" and w.battle.turn < War._i(x.turn) + LIVES else Will.QUARTERS

# ------------------------------------------------------------------ calling it

## "" or why this side can't
static func can_call(w: War, side := "A") -> String:
	var x := of(w, side)
	if w.state.why != "" or not w.state.landing.is_empty(): return "There's no war to win yet"
	if side == "A" and w.battle.phase != "player": return "Wait for your turn"
	if x.stage != "": return "Your men have done that once in this war" if side == "A" else "done"
	if w.held(_foe(side)) < w.need() and War._i(w.state.will[side]) > LOW: return "Only when %s holds three quarters of the towns, or your will is down to %d" % [War.FAC[w.fac_of(_foe(side))].n, LOW]
	if w.battle.turn > LAST_CALL: return "The men have been out too long. They'd never follow you"
	if Peace.truce(w): return "There's a truce"
	if Peace.offers(w): return "His herald is here. Answer him first"
	if _men(w, side).size() < LEAST: return "It takes %d companies" % LEAST
	return "" if aims(w, side).size() else "There's nothing in reach to go for"

## what he could go for: [{k, i, name}], one of each kind there is
static func aims(w: War, side: String) -> Array:
	var foe := _foe(side)
	var out := []
	var cap := w.cap_town(foe)
	if cap.size(): out.append({"k": "capital", "i": War._i(cap.i), "name": cap.name})
	var g := _general(w, foe)
	if g: out.append({"k": "general", "i": -1, "name": g.name})
	var best := {}
	var bs := -1e9
	for t: Dictionary in w.towns_of(foe):
		if t.cap: continue
		# a town that was his is worth more to him than one that never was
		var s := w.town_worth(side, t) + (40 if t.of == side else 0) + (60 if t.name == War.SEAT.get(w.fac_of(side), "") else 0)
		if s > bs: bs = s; best = t
	if best.size(): out.append({"k": "town", "i": War._i(best.i), "name": best.name})
	return out

static func _general(w: War, side: String) -> Unit: return w.battle.hero_of("A") if side == "A" else Scheme.general(w)

## where the thing he wants is now, null when it's gone from the map
static func at(w: War, side: String) -> Cell:
	var x := of(w, side)
	if x.k == "general":
		var g := _general(w, _foe(side))
		return w.battle.hex_of(g) if g else null
	return w.battle.map.cells[War._i(x.i)] if War._i(x.i) >= 0 else null

## the one his general picks: worth having, and not at the other end of the island behind everybody you've got
static func pick(w: War, side: String) -> Dictionary:
	var men := _men(w, side)
	var from := Scheme.middle(w, men) if men.size() else null
	var best := {}
	var bs := -1e9
	for a: Dictionary in aims(w, side):
		var g := _general(w, _foe(side))
		var c: Cell = w.battle.hex_of(g) if a.k == "general" else w.battle.map.cells[a.i]
		var held := Scheme._might(_men(w, _foe(side)).filter(func(u: Unit) -> bool: return HexMap.dist(u, c) <= 3))
		var s: float = {"capital": 30.0, "general": 18.0, "town": 12.0}[a.k] - (HexMap.dist(c, from) if from else 0) * 2.0 - 15.0 * held / maxf(1.0, Scheme._might(men))
		if a.k != "general": s -= Scheme._siege(w, w.town_at(c)) * 2.0
		if s > bs: bs = s; best = a
	return best

## he says what he is coming for. He marches as his next turn begins
static func stake(w: War, side := "A", k := "") -> bool:
	if can_call(w, side) != "": return false
	var a: Dictionary = pick(w, side)
	for y: Dictionary in aims(w, side): if y.k == k: a = y
	var b := w.battle
	var x := of(w, side)
	x.merge({"stage": "called", "turn": b.turn, "k": a.k, "i": a.i, "name": a.name, "due": 0, "ids": []}, true)
	var him := w.leader(side)
	var what := _what(w, side)
	if side == "B": Scheme.drop(w)
	_tell(w, side)          # first, so that you're looking at it when you hear
	if side == "B":
		b.emit("banner", {"text": "%s is coming for %s" % [him, a.name], "sub": "He's calling in every company he has. They march next turn", "big": true, "kind": "red"})
		b.log_chron("%s has called in every company he has. They march next turn, and they're coming for %s. Stop them and he'll ask for terms." % [him, what], "bad")
		w.state.talk.due = {"m": "to_throw_" + str(a.k), "town": a.name if a.k != "general" else "", "aim": a.name, "turn": b.turn}
		WarTalk.say(w, _line(x, "throw_his"), {"town": a.name})
	else:
		b.log_chron("%s has called in every company. They march next turn for %s, and %s has been told." % [him, what, War.FAC[w.fac_of("B")].n], "gold")
		WarTalk.say(w, _line(x, "throw_ours"), {"town": a.name})
	return true

## a man isn't talked about like a town
static func _line(x: Dictionary, moment: String) -> String: return moment + ("_man" if x.k == "general" else "")

static func _what(w: War, side: String) -> String:
	var x := of(w, side)
	var you := side == "B"
	match str(x.k):
		"capital": return "%s, %s capital" % [x.name, "your" if you else "their"]
		"general": return "%s himself" % x.name
	return str(x.name)

static func _tell(w: War, side: String) -> void:
	var x := of(w, side)
	w.battle.emit("throw", {"side": side, "what": x.stage, "k": x.k, "i": War._i(x.i), "name": x.name, "due": War._i(x.due)})

## how it stands, in a line, "" when neither side has one on
static func about(w: War) -> String:
	for side: String in ["B", "A"]:
		var x := of(w, side)
		if not live(w, side): continue
		var who := "Your army marches" if side == "A" else "%s marches" % w.leader(side)
		if x.stage == "called": return "%s on %s next turn" % [who, x.name]
		return "%s until turn %d to take %s" % ["You have" if side == "A" else "%s has" % w.leader(side), War._i(x.due), x.name]
	return ""

## the way they will come, as cell indexes, for the red road on the map. [] when nobody of theirs is coming
static func road(w: War, side := "B") -> Array:
	if not live(w, side): return []
	var men := _men(w, side)
	var c := at(w, side)
	if men.is_empty() or c == null: return []
	var pack: Array = Scheme.packs(w, side)
	return Scheme.path(w, men, Scheme.middle(w, pack[0]) if pack.size() else Scheme.middle(w, men), [c.i])

# ------------------------------------------------------------------ how it goes

## the start of a side's turn, from Will.turn
static func turn(w: War, side: String) -> void:
	var x := of(w, side)
	# his last day has gone by. You hear it in the morning, and not when he moves again
	var y := of(w, "B")
	if side == "A" and y.stage == "out" and w.battle.turn > War._i(y.due): _end(w, "B", "late")
	if side == "B" and can_call(w, "B") == "": stake(w, "B"); return
	if not live(w, side): return
	if Peace.truce(w): _end(w, side, "off"); return
	if x.stage == "called": _march(w, side); return
	var here := _men(w, side).filter(func(u: Unit) -> bool: return u.id in x.ids).size() + Sea.ships(w, side).size()
	if x.k == "general" and War._i(w.state.generalDown[_foe(side)]) != 0: _end(w, side, "won")
	elif here <= x.ids.size() * LEFT: _end(w, side, "lost")
	elif w.battle.turn > War._i(x.due): _end(w, side, "late")

static func _march(w: War, side: String) -> void:
	var b := w.battle
	var x := of(w, side)
	var c := at(w, side)
	if c == null or (x.k != "general" and w.town_at(c).side == side): _end(w, side, "off"); return
	var men := _men(w, side)
	var from := Scheme.middle(w, men) if men.size() else c
	x.stage = "out"; x.turn = b.turn
	x.ids = men.map(func(u: Unit) -> int: return u.id)
	x.due = mini(LAST_DAY, b.turn + maxi(DAYS_LEAST, ceili(HexMap.dist(from, c) / float(PACE)) + (Scheme._siege(w, w.town_at(c)) if x.k != "general" else 0) + DAYS))
	for u: Unit in men: u.mor = maxf(u.mor, u.mor_max); u.fat = 0; u.cd = {}
	b.log_chron("%s with %d companies. %s until turn %d." % ["%s marched" % w.leader(side), men.size(), "You have" if side == "A" else "He has", x.due], "gold" if side == "A" else "bad")
	_tell(w, side)

static func _end(w: War, side: String, how: String) -> void:
	var b := w.battle
	var x := of(w, side)
	x.stage = how; x.turn = b.turn
	_tell(w, side)
	if side == "B": Scheme._rest(w); w.state.scheme.until = b.turn + 1
	var him := w.leader(side)
	var good := side == "A"
	match how:
		"won":
			Will.add(w, _foe(side), WON_FROM, "throw_theirs")
			Will.add(w, side, WON, "throw_won")
			b.emit("banner", {"text": "%s is back in the war" % him if side == "B" else "You're back in the war", "sub": "%s went for %s, and it paid" % ["He" if side == "B" else "You", x.name], "big": true, "kind": "gold" if good else "red"})
			b.log_chron("%s staked everything on %s and won. His men have their hearts back." % [him, x.name], "good" if good else "bad")
			WarTalk.say(w, _line(x, "throw_ours_won") if good else "throw_win", {"town": x.name})
		"lost":
			b.emit("banner", {"text": "%s has nothing left to throw" % him, "sub": "The men who came for %s are beaten" % x.name, "big": true, "kind": "red" if good else "gold"})
			b.log_chron("%s staked everything on %s and lost it." % [him, x.name], "bad" if good else "good")
			WarTalk.say(w, "throw_ours_lost" if good else "throw_fail", {"town": x.name})
			Will.add(w, side, LOST, "throw_lost")
		"off":
			b.log_chron("%s called off the march on %s." % [him, x.name], "" if good else "foe")
		"late":
			b.emit("banner", {"text": "%s never got to %s" % [him, x.name], "sub": "Out of days. The men are going back to their towns", "big": true, "kind": "red" if good else "gold"})
			b.log_chron("%s never got to %s. The men are going back to their towns." % [him, x.name], "bad" if good else "good")
			Will.add(w, side, LATE, "throw_late")

## the start of your turn: a general who has thrown everything he had and lost it comes to ask for terms
static func asks(w: War) -> bool:
	var x := of(w, "B")
	if x.stage != "lost" or x.get("asked", false): return false
	x.asked = true
	return true

## an army has broken in a field, on this side (Scheme.broke). If a third of those who marched were in it, that was the throw
static func broke(w: War, f: Dictionary, side: String) -> void:
	var x := of(w, side)
	if x.stage != "out" or x.ids.is_empty(): return
	if x.ids.filter(func(i: int) -> bool: return f[side].ids.has(i)).size() * 3 >= x.ids.size(): _end(w, side, "lost")

## a town has changed hands (Scheme.took)
static func took(w: War, t: Dictionary, side: String) -> void:
	var x := of(w, side)
	if x.stage == "out" and x.k != "general" and War._i(t.i) == War._i(x.i): _end(w, side, "won")

## somebody has been struck down (Scheme.fell)
static func fell(w: War, d: Unit) -> void:
	for s: String in ["A", "B"]:
		var x := of(w, s)
		if x.stage != "out": continue
		if d.side == _foe(s) and (d.hero or d.boss != "") and x.k == "general": _end(w, s, "won")
		elif d.side == s and d.id in x.ids:
			var left := _men(w, s).filter(func(u: Unit) -> bool: return u != d and u.id in x.ids).size() + Sea.ships(w, s).size()
			if left <= x.ids.size() * LEFT: _end(w, s, "lost")

## his men eat while they're on the way to it
static func feeds(w: War, u: Unit) -> bool: return of(w, u.side).stage == "out" if u.side in ["A", "B"] else false

# ------------------------------------------------------------------ his council

## with one on, nobody plans anything else. True when it has set the parts (Scheme.turn)
static func council(w: War) -> bool:
	if not live(w, "B"): return false
	var S: Dictionary = w.state.scheme
	var c := at(w, "B")
	if c == null: return false
	var gone := Breakout.party_ids(w)
	var men := Scheme._field(w).filter(func(u: Unit) -> bool: return not u.id in gone)
	var x := of(w, "B")
	S.roles = {}
	for u: Unit in men: S.roles[u.id] = "strike"
	S.kind = ""; S.targets = [c.i]
	if x.stage == "called":
		S.stage = "prepare"; S.march = w.battle.turn + 1
		var pack: Array = Scheme.packs(w, "B")
		var near := Scheme._nearest(w, w.towns_of("B"), Scheme.middle(w, pack[0]) if pack.size() else c)
		if near.size(): S.base = War._i(near.i)
	else:
		S.stage = "march"; S.due = War._i(x.due)
	return true
