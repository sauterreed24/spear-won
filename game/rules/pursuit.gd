class_name Pursuit
extends RefCounted
## After the enemy's army breaks there is one more turn, and what it goes on is a choice: ride them down, take the
## camp, or let them go. Each is paid for in the battles that follow.
## Battle.pursuit: {} when there is none, else {stage: "ask" or "run", k: "" / "ride" / "camp" / "go", caught,
## struck: [company uids that rode someone down], got: was the camp reached}
## Campaign.data.wake: {fewer: enemy companies that won't be at the next battle against Carthage, let_go: marks}

const FAR := 4                  ## movement: two hexes of open ground
const LIGHT := ["cav", "lcav", "skirm", "missile"]
const PAIR := 2                 ## every so many caught is one company fewer
const FEWER := 2                ## the most that can be missing from the next one
const LEFT := 5                 ## and he is never left with fewer than this
const BLOWN := 80               ## where the companies that did the riding start the next battle
const CAMP_GOLD := 150          ## in tens of drachmae, as in the war chest
const CAMP_SUP := ["kit", "wine"]
const RANSOM := 60
const MARK := 5                 ## what each mark takes off a later enemy army before it begins
const MARKS := 15               ## and the most of that
const PLAIN := ["libyan", "slinger", "numidian", "iberian", "celt", "punicCav"]

static func tidy(o: Dictionary) -> Dictionary:
	if o.is_empty(): return {}
	return {"stage": str(o.stage), "k": str(o.k), "caught": int(o.caught), "struck": o.struck, "got": bool(o.got)}

static func on(b: Battle) -> bool: return not b.pursuit.is_empty()
static func asking(b: Battle) -> bool: return on(b) and b.pursuit.stage == "ask"
static func running(b: Battle) -> bool: return on(b) and b.pursuit.stage == "run"
static func riding(b: Battle) -> bool: return running(b) and b.pursuit.k == "ride"

static func due(b: Battle) -> bool: return b.mode == "story" and b.scenario != null and b.scenario.camp != null and b.scenario.pursued()

# ------------------------------------------------------------------ the choice

## the army has broken: everyone of ours is fresh to go, and nobody goes until it is settled where
static func ask(b: Battle) -> void:
	b.pursuit = {"stage": "ask", "k": "", "caught": 0, "struck": [], "got": false}
	b.turn_side = "A"
	b.phase = "choice"
	b.follow = {}
	for u in b.side_units("A"):
		u.acted = false; u.paid = -1; u.moved_now = false; u.charged = false; u.braced = false; u.buff_atk = 0; u.mv_buff = 0
		u.wall = false; u.ready = 0; u.away = false; u.second = false; u.struck = false; u.pinned = false; u.duped = false; u.taunt = 0; u.charging = 0
		if u.routed:
			u.routed = false; u.mor = maxf(u.mor, 40)
			b.emit("rally", {"id": u.id})
	_clear_camp(b)
	b.emit("pursuit", {"what": "ask"})

## men who are running don't stop in their tents: whoever stands there is out of it before we choose where to go
static func _clear_camp(b: Battle) -> void:
	var c := Army.camp(b, "B")
	var u := b.unit_at(c)
	if u == null or u.side != "B": return
	var ours := b.side_units("A")
	var rg := b.move_range(u)
	var best: Cell = null
	for i: int in rg:
		var h: Cell = rg[i].h
		if h == c: continue
		if best == null or rg[i].c < rg[best.i].c or (rg[i].c == rg[best.i].c and b.nearest_dist(h, ours) > b.nearest_dist(best, ours)): best = h
	if best: b.move_unit(u, best, rg); return
	best = b.free_near(c)
	if best == null: return
	b.place_unit(u, best)
	b.emit("move", {"id": u.id, "path": [[c.q, c.r], [best.q, best.r]], "facing": u.facing})

static func wake(camp: Campaign) -> Dictionary:
	if camp == null: return {"fewer": 0, "let_go": 0}
	if not camp.data.get("wake") is Dictionary: camp.data.wake = {}
	var w: Dictionary = camp.data.wake
	w.fewer = int(w.get("fewer", 0)); w.let_go = int(w.get("let_go", 0))
	return w

## the three, for the screen and the bot: [{k, n: name, d: what it pays and costs, ok, why: when it is closed}]
static func choices(b: Battle) -> Array:
	var camp_why := ""
	if Army.camp(b, "B") == null: camp_why = "You took it during the battle." if b.army.camps.has("B") else "There is no camp."
	elif near_camp(b).is_empty(): camp_why = "His men are still in it." if b.unit_at(Army.camp(b, "B")) else "Nobody can reach it this turn."
	return [
		{"k": "ride", "n": "Ride them down", "ok": true, "why": "", "d": "Horse and light foot go 2 hexes farther, and any company you strike is gone. Every %d you catch is one company fewer the next time Carthage meets you, %d at most. Whoever strikes starts our next battle at %d morale." % [PAIR, FEWER, BLOWN]},
		{"k": "camp", "n": "Take the camp", "ok": camp_why == "", "why": camp_why, "d": "End a march in it this turn. %s drachmae and %d supplies." % [War.dr(CAMP_GOLD), CAMP_SUP.size()]},
		{"k": "go", "n": "Let them go", "ok": true, "why": "", "d": "%s drachmae in ransom. Word gets round, and every enemy army after this one starts with %d less morale, %d at most." % [War.dr(RANSOM), MARK, MARKS]}]

static func choose(b: Battle, k: String) -> bool:
	if not asking(b) or not choices(b).any(func(x: Dictionary) -> bool: return x.k == k and x.ok): return false
	b.pursuit.k = k
	b.pursuit.stage = "run"
	b.phase = "player"
	b.emit("pursuit", {"what": "start", "k": k})
	b.log_chron({"ride": "%s sent everyone after them.", "camp": "%s sent the men for the camp.", "go": "%s let them go."}[k] % b.hero_name, "gold")
	if k == "ride": _quicken(b, FAR)
	if k == "go": finish(b)
	else: after(b)
	return true

static func _quicken(b: Battle, n: int) -> void:
	for u in b.side_units("A"): if u.cls in LIGHT: u.mv_buff = n

## companies of ours that could end a march in his camp this turn
static func near_camp(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	var c := Army.camp(b, "B")
	if c == null: return out
	for u in b.side_units("A"): if Army.takes(u) and not u.acted and b.move_range(u).has(c.i): out.append(u)
	return out

# ------------------------------------------------------------------ the turn

## a broken company that is struck is gone
static func catches(b: Battle, a: Unit, d: Unit) -> bool: return riding(b) and a.side == "A" and d.side == "B" and d.routed

static func catch_up(b: Battle, a: Unit, d: Unit) -> void:
	a.facing = HexMap.dir_to(b.hex_of(a), b.hex_of(d))
	b.emit("face", {"id": a.id, "facing": a.facing})
	b.emit("caught", {"a": a.id, "d": d.id, "ranged": HexMap.dist(a, d) > 1})
	b.pursuit.caught = int(b.pursuit.caught) + 1
	if a.rec is Dictionary and not a.hero and not a.rec.uid in b.pursuit.struck: b.pursuit.struck.append(a.rec.uid)
	d.hp = 0
	b.log_chron("%s caught %s." % [a.name, d.name], "good")
	b.die(d, a)
	b.add_fat(a, 16)

static func reached_camp(b: Battle, u: Unit) -> void:
	if b.pursuit.k != "camp" or b.pursuit.got: return
	b.pursuit.got = true
	b.army.camps.B.lost = true
	b.emit("camp", {"i": int(b.army.camps.B.i), "side": "B", "by": u.id, "gold": CAMP_GOLD})
	b.log_chron("%s took his camp." % u.name, "gold")

## nothing left to do it for: the battle is over without waiting to be told
static func after(b: Battle) -> void:
	if not running(b) or b.over: return
	if b.pursuit.k == "ride" and b.side_units("B").is_empty(): finish(b)
	elif b.pursuit.k == "camp" and b.pursuit.got: finish(b)

static func finish(b: Battle) -> void:
	if b.over: return
	b.emit("pursuit", {"what": "end", "k": b.pursuit.k, "caught": int(b.pursuit.caught), "got": bool(b.pursuit.got)})
	b._finish(true, "")

# ------------------------------------------------------------------ what it does to the battles after

## the battle is won: write it down. Returns {k, gold, caught, fewer, sup: [names], marks} for the summary
static func settle(camp: Campaign, b: Battle) -> Dictionary:
	var w := wake(camp)
	var out := {"k": str(b.pursuit.get("k", "")), "gold": int(b.army.get("purse", 0)), "caught": int(b.pursuit.get("caught", 0)), "fewer": 0, "sup": [], "marks": 0}
	# the ones who were missing today have been counted
	if b.scenario and int(b.scenario.state.get("fewer", 0)) > 0: w.fewer = 0
	match out.k:
		"ride":
			var was: int = w.fewer
			w.fewer = mini(FEWER, w.fewer + out.caught / PAIR)
			out.fewer = w.fewer - was
			for r: Dictionary in camp.data.roster: if r.uid in b.pursuit.struck: r.blown = int(camp.data.ch) + 1
		"camp":
			if b.pursuit.got:
				out.gold += CAMP_GOLD
				for k: String in CAMP_SUP:
					if camp.sup_count() >= Campaign.SUP_MAX: break
					camp.data.sup[k] = int(camp.data.sup.get(k, 0)) + 1
					out.sup.append(DB.data().supplies[k].n)
		"go":
			out.gold += RANSOM
			w.let_go += 1
			out.marks = w.let_go
	camp.data.talents = int(camp.data.talents) + out.gold
	Tale.keep(camp, out.k, out.caught, bool(b.pursuit.get("got", false)))
	return out

## the next battle opens with whatever the last ones left it. Called once, when its field has been set up
static func arrive(sc: Scenario) -> void:
	if sc.camp == null: return
	var b := sc.battle
	var w := wake(sc.camp)
	for u in b.side_units("A"):
		if u.rec is Dictionary and not u.hero and int(u.rec.get("blown", -1)) == int(sc.camp.data.ch): u.mor = minf(u.mor, BLOWN)
	var less := mini(MARKS, w.let_go * MARK)
	if less and Army.on(b): b.army.B.ledger = float(less); b.army.shown = Army.bar(b)
	if w.fewer > 0 and sc.of_carthage():
		var n := 0
		for i in w.fewer:
			var u := _spare(b)
			if u == null: break
			b.occ.erase(b.hex_of(u).i)
			b.units.erase(u)
			n += 1
		if n: sc.state.fewer = n
	for t in news(sc): b.log_chron(t, "good")

## the plainest company he has, and of those the one farthest back
static func _spare(b: Battle) -> Unit:
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	if foes.size() <= LEFT: return null
	var ours := b.side_units("A")
	var kinds := {}
	for u: Unit in foes: kinds[u.t] = int(kinds.get(u.t, 0)) + 1
	var best: Unit = null
	var bs := -1e9
	for u: Unit in foes:
		if not u.t in PLAIN or u.ai == "watch" or u.name != str(u.d.n): continue
		var s: float = kinds[u.t] * 10.0 + b.nearest_dist(u, ours) * 1.0 - u.lvl
		if s > bs: bs = s; best = u
	return best

## what the player is told about it as the battle opens
static func news(sc: Scenario) -> Array:
	var out := []
	var n := int(sc.state.get("fewer", 0))
	if n: out.append("They're %s short. You caught those running last time." % ("one company" if n == 1 else "two companies"))
	var m := mini(MARKS, wake(sc.camp).let_go * MARK)
	if m: out.append("They've heard you let the others go. Their army starts with %d less morale." % m)
	return out

static func arrival(sc: Scenario) -> Array: return news(sc).map(func(t: String) -> Dictionary: return {"c": "scout", "t": t})

# ------------------------------------------------------------------ the bot

## who can strike whom this turn if they ride: [[our unit, their unit, from: Cell]], nobody used twice
static func matches(b: Battle) -> Array:
	var buff := {}
	for u in b.side_units("A"):
		buff[u] = u.mv_buff
		if u.cls in LIGHT: u.mv_buff = FAR
	var can := []
	for u in b.side_units("A"):
		if u.acted or u.cls == "siege": continue
		var mine := {}
		var rg := b.move_range(u)
		for i: int in rg:
			for t in b.targets_from(u, rg[i].h): if t.routed and not mine.has(t): mine[t] = rg[i].h
		if mine.size(): can.append([u, mine])
	for u: Unit in buff: u.mv_buff = buff[u]
	can.sort_custom(func(x: Array, y: Array) -> bool: return x[1].size() < y[1].size() or (x[1].size() == y[1].size() and x[0].id < y[0].id))
	var out := []
	var gone := {}
	for row: Array in can:
		for t: Unit in row[1]:
			if gone.has(t): continue
			gone[t] = true
			out.append([row[0], t, row[1][t]])
			break
	return out

## what a sensible player would do with it
static func best(b: Battle) -> String:
	var w := wake(b.scenario.camp)
	var left := Campaign.CHAPTERS.size() - 1 - int(b.scenario.camp.data.ch)
	var more := mini(FEWER - w.fewer, matches(b).size() / PAIR)
	var s := {"ride": more * 130.0 - more * PAIR * 6.0, "camp": CAMP_GOLD + 30.0, "go": RANSOM + (left * 14.0 if w.let_go * MARK < MARKS else 0.0)}
	var k := "go"
	for x: Dictionary in choices(b): if x.ok and s[x.k] > s[k]: k = x.k
	return k
