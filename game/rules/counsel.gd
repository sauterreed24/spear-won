class_name Counsel
extends RefCounted
## The table. From turn FROM your own people sit down in the evening, each with a plan for your war, and you take one or none. A plan names
## something on this map and a day it has to be done by. While it runs the men hit harder at what it's about. When it comes off the other side loses
## heart and whoever it was hands you what he promised. When it runs out of days your side does, and he isn't at the next table.
## Whoever is passed over twice running goes and does it himself, and takes one of your companies with him. It's on your side and takes no orders,
## until another company of yours stands beside it.
##
## War.state.counsel: {next: the turn the table is laid, table: [plans on it, or empty], plan: the one you took or {}, over: {who: times running
## he was passed over}, out: who isn't at the next one, own: {who, id, plan} he who has gone by himself, went: [those who have], done: [{t, who, k, how}]}
## A plan: {who, k, targets: [towns as cell indexes], ids: [companies], n: what it's about, begun, due, got: [towns already come over], held}
## Event "counsel": {what: "table" / "took" / "off" / "late" / "goes" / "falls_in" / "his_off" / "his_lost" / "got" / "joined" / "short", who, k, n}

const KINDS := ["army", "man", "road", "gates", "seat"]
const FROM := 4
const AGAIN := 2               ## turns after a plan has ended either way
const LAST := 24               ## nobody starts on anything after this
const DAYS := {"army": 7, "man": 7, "road": 9, "gates": 7, "seat": 9}
const WILL := {"army": -8, "man": -8, "road": -10, "gates": -6, "seat": -12}
const LATE := -5
const NEAR := 6                ## the road when it lies this close and nobody of his is on it pays less, and he gives you fewer days for it
const NEAR_WILL := -5
const NEAR_DAYS := 6
const HIT := 1.1
const PURSE := 100             ## what the gates bring, in tens of drachmae
const TOWNS := 2               ## how many the road and the gates are about
const PATIENCE := 2
const SHORT := 1               ## with this many more after this one he says something
const HIS_LOST := -3
const PACE := 4                ## hexes a turn, for reckoning whether it can be done
const PACK := 3                ## companies that make an army worth going for

const TABLE := {"mac": {"craterus": "army", "perdiccas": "man", "seleucus": "road", "ptolemy": "gates"},
	"rom": {"cursor": "army", "rullianus": "road", "philo": "gates"},
	"car": {"hanno": "seat", "bomilcar": "road", "gisco": "gates"},
	"syr": {"agathocles": "man", "heracleides": "seat", "antandros": "army"}}
const NAME := {"craterus": "Craterus", "perdiccas": "Perdiccas", "seleucus": "Seleucus", "ptolemy": "Ptolemy", "cursor": "Papirius Cursor", "rullianus": "Fabius Rullianus", "philo": "Publilius Philo",
	"hanno": "Hanno", "bomilcar": "Bomilcar", "gisco": "Gisco", "agathocles": "Agathocles", "heracleides": "Heracleides", "antandros": "Antandros"}
## who he takes with him when he goes by himself. A man who wanted the gates would only talk to them, so he never does
const TAKES := {"craterus": ["hypaspist", "phalanx"], "perdiccas": ["companion", "thessalian", "prodromoi"], "seleucus": ["phalanx", "hypaspist"], "cursor": ["principes", "hastati"], "rullianus": ["hastati", "principes"],
	"hanno": ["sacred", "libyan"], "bomilcar": ["libyan", "sacred"], "agathocles": ["hoplite"], "heracleides": ["hoplite"], "antandros": ["hoplite"]}
const LEAVES := 3              ## companies you're left with, or he stays

static func fresh() -> Dictionary: return {"next": FROM, "table": [], "plan": {}, "over": {}, "out": "", "own": {}, "went": [], "done": []}
static func of(w: War) -> Dictionary: return w.state.counsel
static func plan(w: War) -> Dictionary: return of(w).plan
static func laid(w: War) -> bool: return of(w).table.size() > 0
static func _whose(who: String) -> String: return NAME[who] + ("'" if NAME[who].ends_with("s") else "'s")

# ------------------------------------------------------------------ what can be done here

## everything the people at this table could want just now, at most one each. Whoever has nothing worth saying doesn't speak
static func offers(w: War) -> Array:
	var out := []
	var T: Dictionary = TABLE[w.state.pfac]
	for who: String in T:
		if of(w).out == who or of(w).own.get("who", "") == who: continue
		var p := lay(w, T[who])
		if p.is_empty(): continue
		p.who = who; p.k = T[who]
		out.append(p)
	return out

static func _men(w: War) -> Array: return w.battle.side_units("A").filter(func(u: Unit) -> bool: return not u.routed and u.guard == 0 and u.t != "militia" and u.wing == "")

## one plan of this kind on the map as it stands, or {} when there isn't one that can be done
static func lay(w: War, k: String) -> Dictionary:
	var b := w.battle
	var ours := Scheme.packs(w, "A")
	var from: Cell = Scheme.middle(w, ours[0]) if ours.size() else w.cap_cell("A")
	if from == null: return {}
	var p := {"targets": [], "ids": [], "n": "", "got": [], "held": 0, "days": DAYS[k], "will": WILL[k]}
	match k:
		"army":
			var L: Array = Scheme.packs(w, "B").filter(func(men: Array) -> bool: return men.size() >= PACK)
			if L.is_empty(): return {}
			L.sort_custom(func(x: Array, y: Array) -> bool: return HexMap.dist(Scheme.middle(w, x), from) < HexMap.dist(Scheme.middle(w, y), from))
			var at := Scheme.middle(w, L[0])
			if _late(at, from, p.days): return {}
			p.ids = L[0].map(func(u: Unit) -> int: return u.id)
			p.n = "his army near " + str(_near(w, at).name)
		"man":
			var g := Scheme.general(w)
			if g == null or War._i(w.state.generalDown.B) != 0 or _late(b.hex_of(g), from, p.days): return {}
			p.ids = [g.id]
			p.n = g.name
		"road":
			var L: Array = w.state.towns.filter(func(t: Dictionary) -> bool: return t.side != "A" and not t.cap and not Fall.friend(t, "A") and not _late(w.cell(t), from, p.days - 2 - Scheme._siege(w, t)))
			var best := -1e9
			for i in L.size():
				for j in range(i + 1, L.size()):
					var a := w.cell(L[i])
					var z := w.cell(L[j])
					# (they're near each other, and one of them at least is somebody's loss)
					var s := w.town_worth("A", L[i]) + w.town_worth("A", L[j]) - 6 * HexMap.dist(a, z) - 5 * mini(HexMap.dist(a, from), HexMap.dist(z, from)) + (45 if L[i].side == "B" else 0) + (45 if L[j].side == "B" else 0) \
						+ (30 if w.state.links.any(func(x: Array) -> bool: return x.has(War._i(L[i].i)) and x.has(War._i(L[j].i))) else 0) + (40 if w.state.pfac == "car" and w.is_coast(a) and w.is_coast(z) else 0)
					# (a town your men are standing in front of already is nobody's idea)
					for c: Cell in [a, z]: if b.side_units("A").any(func(u: Unit) -> bool: return HexMap.dist(u, c) <= 2): s -= 60
					if s > best: best = s; p.targets = [War._i(L[i].i), War._i(L[j].i)]; p.n = "%s and %s" % [L[i].name, L[j].name]
			if p.targets.is_empty(): return {}
			if p.targets.all(func(i: int) -> bool: return w.town_at(b.map.cells[i]).side == "N" and HexMap.dist(b.map.cells[i], from) <= NEAR): p.will = NEAR_WILL; p.days = NEAR_DAYS
		"gates":
			if w.towns_of("N").filter(func(t: Dictionary) -> bool: return not Fall.friend(t, "A")).size() < TOWNS + 1: return {}
			p.n = "two towns that open their gates"
		"seat":
			var t := w.cap_town("B")
			if t.is_empty() or _late(w.cell(t), from, p.days - 1): return {}
			p.targets = [War._i(t.i)]
			p.n = str(t.name)
	return p

static func _late(c: Cell, from: Cell, days: int) -> bool: return days < 1 or ceili(HexMap.dist(c, from) / float(PACE)) > days
static func _near(w: War, c: Cell) -> Dictionary: return w.town_at(w._nearest_towns(c, 1)[0])

# ------------------------------------------------------------------ in words

## what has to be done, in one line
static func task(w: War, p: Dictionary) -> String:
	match str(p.k):
		"army": return "Break an army of his in the field"
		"man": return "Carry %s off the field, or beat him man to man" % p.n
		"road": return "Hold %s together through a full turn" % p.n
		"gates": return "Bring two more towns over without a blow"
		"seat": return "Besiege %s, or take it" % p.n
	return ""
## and what it's worth
static func gain(w: War, p: Dictionary) -> String:
	var him := w.leader("B")
	return {"army": "%s loses %d will on top of the army. Your best company goes up a level.", "man": "%s loses %d will on top of it, and his next scheme waits two turns.", "road": "%s loses %d will. A company joins you from the towns along it.",
		"gates": "%s loses %d will, and they've put " + War.dr(PURSE) + " drachmae together for you.", "seat": "%s loses %d will, and nobody in there is paid that turn."}[p.k] % [him, -worth(p)] + (" %s is with their baggage." % w.battle.hero_name if p.k == "army" and OurMan.held(w) else "")
static func worth(p: Dictionary) -> int: return War._i(p.get("will", WILL[p.k]))
static func left(w: War) -> int: return maxi(0, War._i(plan(w).get("due", 0)) - w.battle.turn)
## how far it has got, "" while there's nothing to count
static func far(w: War) -> String:
	var p := plan(w)
	if p.is_empty(): return ""
	if p.k == "gates": return "%d of %d" % [p.got.size(), TOWNS]
	if p.k == "road":
		var n: int = p.targets.filter(func(i: int) -> bool: return _holds(w, i)).size()
		return "both, now keep them" if n >= TOWNS else "%d of %d" % [n, TOWNS]
	if p.k == "army":
		# the one that's nearest to it, of those he has in a fight
		var best := {}
		for f: Dictionary in Fields.open(w.battle): if best.is_empty() or f.shown[1] < best.shown[1]: best = f
		return "" if best.is_empty() else "the nearest is at %d of 100" % best.shown[1]
	if p.k == "man":
		var u := w.battle.unit_by_id(War._i(p.ids[0]))
		return "" if u == null or u.unseen else "he has %d of %d" % [ceili(u.hp), u.maxhp]
	return ""

# ------------------------------------------------------------------ taking one

static func can_lay(w: War) -> bool:
	var b := w.battle
	return not b.over and w.state.why == "" and w.state.landing.is_empty() and plan(w).is_empty() and not laid(w) and b.turn >= War._i(of(w).next) and b.turn <= LAST \
		and not Peace.truce(w) and not Peace.offers(w) and not LastThrow.live(w, "A") and (w.battle.hero_of("A") != null or OurMan.held(w))

## a turn of yours is starting (War.on_turn)
static func turn(w: War, side: String) -> void:
	if side != "A": return
	_judge(w)
	_his(w)
	if not can_lay(w): return
	var L := offers(w)
	if L.size() < 2: return
	of(w).table = L
	w.battle.emit("counsel", {"what": "table"})

## "" sends them all to bed
static func take(w: War, who := "") -> bool:
	var S := of(w)
	if not laid(w): return false
	var L: Array = S.table
	var got: Array = L.filter(func(p: Dictionary) -> bool: return p.who == who)
	if who != "" and got.is_empty(): return false
	S.table = []
	S.out = ""
	S.next = w.battle.turn + AGAIN + (2 if who == "" else 0)
	if got.size():
		var p: Dictionary = got[0]
		p.begun = w.battle.turn
		p.due = w.battle.turn + War._i(p.days)
		S.plan = p
		S.over[who] = 0
		w.battle.log_chron("%s plan. %s by turn %d." % [_whose(who), task(w, p), p.due], "gold")
		w.battle.emit("counsel", {"what": "took", "who": who, "k": p.k, "n": p.n})
	for p: Dictionary in L:
		if p.who == who: continue
		# (told no by somebody who took nobody's, they only grumble)
		var goes := who != "" and will_go(w, p)
		S.over[p.who] = War._i(S.over.get(p.who, 0)) + 1
		if goes: _goes(w, p)
	return true

## the turn is over and nobody has said anything
static func let_be(w: War) -> void: if laid(w): take(w, "")

# ------------------------------------------------------------------ how it goes

static func _holds(w: War, i: int) -> bool: return w.town_at(w.battle.map.cells[i]).get("side", "") == "A"

static func _judge(w: War) -> void:
	var p := plan(w)
	if p.is_empty(): return
	match str(p.k):
		"road":
			if p.targets.all(func(i: int) -> bool: return _holds(w, i)):
				p.held = War._i(p.held) + 1
				if p.held >= 2: _comes_off(w); return
			else: p.held = 0
		"seat": if _at_the_wall(w, p): _comes_off(w); return
	if w.battle.turn > War._i(p.due): _runs_out(w)
	elif left(w) == SHORT: w.battle.emit("counsel", {"what": "short", "who": p.who, "k": p.k, "n": p.n})

static func _at_the_wall(w: War, p: Dictionary) -> bool:
	var t := w.town_at(w.battle.map.cells[p.targets[0]])
	return t.side == "A" or t.siege.get("side", "") == "A"

static func _end(w: War, how: String) -> void:
	var p := plan(w)
	of(w).done.append({"t": w.battle.turn, "who": p.who, "k": p.k, "n": p.n, "how": how})
	of(w).plan = {}
	of(w).next = w.battle.turn + AGAIN

static func _comes_off(w: War) -> void:
	var p := plan(w)
	_end(w, "off")
	w.battle.log_chron("%s plan came off. %s." % [_whose(p.who), task(w, p)], "gold")
	w.battle.emit("counsel", {"what": "off", "who": p.who, "k": p.k, "n": p.n, "will": -worth(p)})
	_pays(w, p, 1.0)

static func _runs_out(w: War) -> void:
	var p := plan(w)
	_end(w, "late")
	of(w).out = p.who
	Will.add(w, "A", LATE, "plan_late")
	w.battle.log_chron("%s plan ran out of days." % _whose(p.who), "bad")
	w.battle.emit("counsel", {"what": "late", "who": p.who, "k": p.k, "n": p.n})

## what he promised. `share` of it for one that came off behind your back
static func _pays(w: War, p: Dictionary, share: float) -> void:
	var b := w.battle
	Will.add(w, "B", Battle.jround(worth(p) * share), "plan")
	if share < 1.0: return
	match str(p.k):
		"army":
			var L := _men(w).filter(func(u: Unit) -> bool: return not u.hero and not u.king)
			L.sort_custom(func(x: Unit, y: Unit) -> bool: return [x.kills, x.lvl, -x.id] > [y.kills, y.lvl, -y.id])
			if L.size(): b.level_up(L[0])
		"man": w.state.scheme.until = maxi(War._i(w.state.scheme.until), b.turn) + 2
		"road":
			for h in w._spots(b.map.cells[p.targets[0]], 1):
				var kind: String = {"mac": "hoplite", "rom": "hastati", "car": "libyan", "syr": "hoplite"}[w.state.pfac]
				var u := b.mk_unit(kind, "A", h.q, h.r, {"fac": w.state.pfac, "lvl": w.levy_lvl(), "name": "Men of " + str(w.town_at(b.map.cells[p.targets[0]]).name)})
				b.log_chron("The %s have joined you." % u.name, "good")
				b.emit("counsel", {"what": "joined", "who": p.who, "k": p.k, "n": u.name, "id": u.id})
				break
		"gates": w.state.gold.A = w.gold("A") + PURSE; b.emit("treasury", {})
		"seat":
			w.state.gold.B = maxi(0, w.gold("B") - w.town_income(w.cap_town("B"), "B")) if w.cap_town("B").size() else w.gold("B")

# ------------------------------------------------------------------ what the war tells it

## an army has broken (Scheme.broke)
static func broke(w: War, side: String) -> void:
	if side != "B": return
	if plan(w).get("k", "") == "army": _comes_off(w)
	if of(w).own.get("plan", {}).get("k", "") == "army": _his_off(w)
## somebody is gone from the field (War.on_death)
static func fell(w: War, d: Unit) -> void:
	if d.side == "B" and d.boss != "": _beaten(w)
	if d.side == "A" and of(w).own.get("id", -1) == d.id:
		var who: String = of(w).own.who
		of(w).own = {}
		Will.add(w, "A", HIS_LOST, "plan_his")
		w.battle.log_chron("%s went by himself and lost his company." % NAME[who], "bad")
		w.battle.emit("counsel", {"what": "his_lost", "who": who})
## or beaten man to man (Duel.finish)
static func duel(w: War) -> void: _beaten(w)
static func _beaten(w: War) -> void:
	if plan(w).get("k", "") == "man": _comes_off(w)
	if of(w).own.get("plan", {}).get("k", "") == "man": _his_off(w)
## a town has come over to you, and how (War._capture)
static func took(w: War, t: Dictionary, side: String, how: String) -> void:
	if side != "A": return
	var p := plan(w)
	var i := War._i(t.i)
	if p.get("k", "") == "gates" and how in ["paid", "bread"] and not i in p.got:
		p.got.append(i)
		w.battle.emit("counsel", {"what": "got", "who": p.who, "k": p.k, "n": str(t.name)})
		if p.got.size() >= TOWNS: _comes_off(w); return
	elif p.get("k", "") == "road" and i in p.targets: w.battle.emit("counsel", {"what": "got", "who": p.who, "k": p.k, "n": str(t.name)})
	elif p.get("k", "") == "seat" and i in p.targets: _comes_off(w)

## the men hit harder at what it's about (War.dmg_mult)
static func hit(w: War, a: Unit, d: Unit, mods: Array) -> float:
	var p: Dictionary = of(w).own.get("plan", {}) if a.wing != "" else plan(w)
	if a.side != "A" or d.side == "A" or p.is_empty() or not about(w, p, d): return 1.0
	mods.append(["%s plan" % _whose(p.who), HIT])
	return HIT

static func about(w: War, p: Dictionary, d: Unit) -> bool:
	match str(p.k):
		"army", "man": return d.id in p.ids
		"road", "seat": return p.targets.any(func(i: int) -> bool: return not _holds(w, i) and HexMap.dist(d, w.battle.map.cells[i]) <= 1)
	return false

# ------------------------------------------------------------------ the one who went by himself

## the company that would go with him: of the sort he likes, the one that's nearest to where he's going. Null when you haven't one to lose
static func would_take(w: War, p: Dictionary) -> Unit:
	var b := w.battle
	if not TAKES.has(p.get("who", "")): return null
	var L := _men(w).filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.cls != "siege" and w.town_at(b.hex_of(u)).get("siege", {}).is_empty() and u.hp * 2 >= u.maxhp)
	if L.size() <= LEAVES: return null
	var want: Array = TAKES[p.who]
	var to: Cell = null
	if p.ids.size() and b.unit_by_id(int(p.ids[0])): to = b.hex_of(b.unit_by_id(int(p.ids[0])))
	elif p.targets.size(): to = b.map.cells[int(p.targets[0])]
	var best: Unit = null
	var bs := 1e9
	for u: Unit in L:
		var k := want.find(u.t)
		var s := (k if k >= 0 else 6) * 8.0 + (HexMap.dist(u, to) if to else 0) + u.id * 0.001
		if s < bs: bs = s; best = u
	return best

static func will_go(w: War, p: Dictionary) -> bool:
	var S := of(w)
	return War._i(S.over.get(p.who, 0)) >= PATIENCE - 1 and S.own.is_empty() and not p.who in S.went and would_take(w, p) != null

static func _goes(w: War, p: Dictionary) -> void:
	var b := w.battle
	var u := would_take(w, p)
	if u == null: return
	var who: String = p.who
	u.wing = who
	u.order = "with"
	of(w).went.append(who)
	of(w).own = {"who": who, "id": u.id, "plan": p}
	b.log_chron("%s has gone by himself and taken the %s with him. He's after %s." % [NAME[who], u.name, p.n], "bad")
	b.emit("counsel", {"what": "goes", "who": who, "k": p.k, "n": p.n, "id": u.id, "u": u.name})

static func his(w: War) -> Unit: return w.battle.unit_by_id(War._i(of(w).own.get("id", -1))) if of(w).own.size() else null

## your turn is over and he goes where he was going (Battle.end_player_turn)
static func marches(w: War, slow := false) -> void:
	var b := w.battle
	var u := his(w)
	if u == null or u.acted or u.routed or b.over: return
	var to := _his_goal(w)
	if to == null: u.acted = true; return
	u.goal_q = to.q; u.goal_r = to.r
	b.going_alone = true
	await b.ai_unit(u, "advance", -1, slow)
	b.going_alone = false
	u.goal_q = -9999; u.goal_r = -9999

static func _his_goal(w: War) -> Cell:
	var p: Dictionary = of(w).own.plan
	var b := w.battle
	if p.k in ["army", "man"]:
		var near: Unit = null
		for d in b.side_units("B"):
			if d.unseen or not (d.id in p.ids): continue
			if near == null or HexMap.dist(d, his(w)) < HexMap.dist(near, his(w)): near = d
		if near == null: near = Scheme.general(w)
		return b.hex_of(near) if near else null
	for i: int in p.targets: if not _holds(w, i): return b.map.cells[i]
	return null

## a turn of yours starts: has he got there, or has somebody come to him
static func _his(w: War) -> void:
	var u := his(w)
	if u == null: return
	var p: Dictionary = of(w).own.plan
	if p.k == "road" and p.targets.all(func(i: int) -> bool: return _holds(w, i)) or p.k == "seat" and _at_the_wall(w, p): _his_off(w); return
	if w.battle.side_units("A").any(func(o: Unit) -> bool: return o != u and not o.king and not o.routed and HexMap.dist(o, u) <= 1): _falls_in(w)

## a company of yours has had its orders and stands next to him (Battle.finish_unit)
static func beside(w: War, u: Unit) -> void:
	var h := his(w)
	if h and u != h and u.side == "A" and u.alive() and not u.routed and not u.king and w.battle.phase == "player" and HexMap.dist(u, h) <= 1: _falls_in(w)

static func _falls_in(w: War, tell := true) -> void:
	var u := his(w)
	var who: String = of(w).own.who
	of(w).own = {}
	of(w).over[who] = 0
	if u: u.wing = ""; u.order = "with"
	if not tell: return
	w.battle.log_chron("%s has fallen in with the army, and the company is yours again." % NAME[who], "good")
	w.battle.emit("counsel", {"what": "falls_in", "who": who, "id": u.id if u else -1})

static func _his_off(w: War) -> void:
	var o: Dictionary = of(w).own
	_falls_in(w, false)
	_pays(w, o.plan, 0.5)
	of(w).done.append({"t": w.battle.turn, "who": o.who, "k": o.plan.k, "n": o.plan.n, "how": "alone"})
	w.battle.log_chron("%s did it without you. %s." % [NAME[o.who], task(w, o.plan)], "gold")
	w.battle.emit("counsel", {"what": "his_off", "who": o.who, "k": o.plan.k, "n": o.plan.n, "will": -Battle.jround(worth(o.plan) * 0.5)})

# ------------------------------------------------------------------ what a bot would do, and the last page

## the one that's nearest to being done
static func bot_pick(w: War) -> String:
	var best := ""
	var bs := -1e9
	var ours := Scheme.packs(w, "A")
	var from: Cell = Scheme.middle(w, ours[0]) if ours.size() else w.cap_cell("A")
	for p: Dictionary in of(w).table:
		var c: Cell = w.battle.hex_of(w.battle.unit_by_id(p.ids[0])) if p.ids.size() else w.battle.map.cells[p.targets[0]] if p.targets.size() else null
		var s: float = -worth(p) - (HexMap.dist(c, from) * 0.8 if c and from else 6.0) - 3.0 * War._i(of(w).done.filter(func(x: Dictionary) -> bool: return x.k == p.k and x.how == "late").size())
		if s > bs: bs = s; best = p.who
	return best

## whose plan it was that won it: the last one to come off
static func told(w: War) -> String:
	var L: Array = of(w).done.filter(func(x: Dictionary) -> bool: return x.how != "late")
	if L.is_empty(): return ""
	var x: Dictionary = L.back()
	if x.how == "alone": return "%s went by himself %s and did it. He'll never stop talking about it." % [NAME[x.who], {"army": "after an army", "man": "after " + str(x.n), "road": "for " + str(x.n), "seat": "to " + str(x.n), "gates": ""}[x.k]]
	return "%s said how to do it, and on turn %d it was done." % [NAME[x.who], War._i(x.t)] if L.size() == 1 else "You took %s plans that came off. The last was %s, on turn %d." % [WarTale._num(L.size()), _whose(x.who), War._i(x.t)]
