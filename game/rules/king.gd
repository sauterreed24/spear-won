class_name King
extends RefCounted
## Alexander on the field, with the first squadron of the Companions round him. He takes no orders and costs no
## command. Once a battle he can charge straight through everything in a line of hexes. He has seven charges left
## in him for the whole campaign. An eighth kills him.
## Battle.king: {left: charges before this battle's, used: has he charged today, dead: did he die today, how}
## Campaign.data.king: {charges, alive, spent: [chapter ids he charged in], fell: chapter id, hour: is his death scene still to be shown}

const CHARGES := 7
const REACH := 6                ## how far a charge carries
const EASY := 0.6               ## an ordinary blow of his: they won't let him to the front of a fight he hasn't charged into
const BLOW := 3.0               ## each company he goes through takes this many times an ordinary blow
const BLOW_BOSS := 0.7          ## a general's own guard stands up to it better
const LAST := 1.5               ## the eighth
const SHOCK := 30               ## morale it costs each of them
const SIGHT := 12               ## and everyone of theirs within two hexes of the line
const SCREEN := 0.65            ## the Companions keep missiles off him
const HURT := 2                 ## what being struck down takes out of him. With fewer left than that, it kills him
const GRIEF := 25               ## what his death costs every company of ours that day
const CEILING := 15             ## and how much lower their spirits stand ever after
const STIFF := [1.32, 1.17, 1.08, 1.22, 1.24, 1.04, 1.04]   ## how much fuller the enemy's companies are in each chapter
const LVL := [4, 5, 6, 7, 8, 9, 10]

static func fresh() -> Dictionary: return {"charges": CHARGES, "alive": true, "spent": [], "fell": "", "hour": false}

static func of(camp: Campaign) -> Dictionary:
	if not camp.data.get("king") is Dictionary: camp.data.king = fresh()
	var k: Dictionary = camp.data.king
	k.charges = int(k.get("charges", CHARGES)); k.alive = bool(k.get("alive", true))
	if not k.has("spent"): k.spent = []
	if not k.has("fell"): k.fell = ""
	k.hour = bool(k.get("hour", false))
	return k

static func lives(camp: Campaign) -> bool: return camp == null or bool(of(camp).alive)

static func tidy(k: Dictionary) -> Dictionary:
	if k.is_empty(): return {}
	return {"left": int(k.get("left", 0)), "used": bool(k.get("used", false)), "dead": bool(k.get("dead", false)), "out": bool(k.get("out", false)), "how": str(k.get("how", ""))}

static func unit(b: Battle) -> Unit:
	for u in b.units: if u.king and u.alive(): return u
	return null

## he takes the field beside Menon at the start of a story battle, or the army stands there without him
static func join(b: Battle, camp: Campaign) -> void:
	if camp == null: return
	var k := of(camp)
	if not k.alive:
		b.king = {"left": 0, "used": false, "dead": false, "out": false, "how": ""}
		for u in b.units: if u.side == "A": mourn(u)
		return
	b.king = {"left": k.charges, "used": false, "dead": false, "out": false, "how": ""}
	var h := b.hero_of("A")
	if h == null: return
	var at := _place(b, h)
	if at == null: return
	b.mk_unit("king", "A", at.q, at.r, {"king": true, "name": "Alexander", "fac": "mac", "lvl": LVL[clampi(b.chapter, 0, LVL.size() - 1)], "facing": h.facing, "order": "hold"})
	# they know who is coming, and they have brought more men for it
	if b.chapter < STIFF.size():
		for u in b.units:
			if u.side == "B": u.maxhp = roundi(u.maxhp * STIFF[b.chapter]); u.hp = u.maxhp

static func mourn(u: Unit) -> void:
	u.mor_max = maxf(40, u.mor_max - CEILING)
	u.mor = minf(u.mor, u.mor_max)

## beside Menon, behind the line rather than in front of it
static func _place(b: Battle, h: Unit) -> Cell:
	var best: Cell = null
	var bs := -1e9
	var foes := b.side_units("B")
	for n in b.map.within(b.hex_of(h), 2):
		if n.edge or n.cost() >= 99 or n.water() or n.t in ["gate", "marsh", "forest"] or b.unit_at(n): continue
		var s := b.nearest_dist(n, foes) * 1.0 - HexMap.dist(n, h) * 3.0
		if s > bs: bs = s; best = n
	return best if best else b.free_near(b.hex_of(h))

## after a battle is won: what it cost him is written down. A battle lost and fought again never happened
static func settle(camp: Campaign, b: Battle) -> void:
	var k := of(camp)
	if b.king.is_empty(): return
	if b.king.used:
		k.charges = maxi(0, k.charges - 1)
		k.spent.append(str(camp.chapter_meta().id))
	if b.king.get("out", false):
		for i in HURT:
			if k.charges <= 0: break
			k.charges -= 1
			k.spent.append(str(camp.chapter_meta().id))
	if b.king.dead:
		k.alive = false
		k.fell = str(camp.chapter_meta().id)
		k.hour = true
		camp.data.flags.kingDead = true

## what the last battle took out of him: {charged, struck: was he struck down, cost: charges gone, left}, or {} when it was nothing.
## Read off what was written down, so a campaign saved before this has it too
static func toll(camp: Campaign) -> Dictionary:
	var k := of(camp)
	var ch := int(camp.data.ch) - 1
	if ch < 0 or ch >= Campaign.CHAPTERS.size() or not k.alive: return {}
	var n: int = k.spent.count(str(Campaign.CHAPTERS[ch].id))
	return {} if n == 0 else {"charged": n % 2 == 1, "struck": n >= HURT, "cost": n, "left": int(k.charges)}

## and as a sentence, for the camp
static func toll_words(camp: Campaign) -> String:
	var t := toll(camp)
	if t.is_empty() or not t.struck: return ""
	return "The king was struck down %s and carried off. That took %s charges out of him%s." % [Rivals.PLACES[int(camp.data.ch) - 1], Company._num(HURT), ", and the one he made took another" if t.charged else ""]

## The hour by his bed (view/vase_hour.gd) is owed from the win he died in until it has been seen or skipped, and that
## is saved: closing the game before or during it only puts it off
static func hour_due(camp: Campaign) -> bool: return camp != null and bool(of(camp).hour)
static func hour_seen(camp: Campaign) -> void: of(camp).hour = false

# ------------------------------------------------------------------ the charge

static func why_not(b: Battle) -> String:
	var u := unit(b)
	if u == null or b.king.is_empty(): return "He isn't on the field"
	if b.king.used: return "He has charged once today"
	if Pursuit.on(b): return "The battle is won"
	if not b.can_order(u): return "He has had his turn"
	if lines(b).is_empty(): return "Nobody stands in a straight line from him with room beyond"
	return ""

## a few words for a button that can't be pressed, or ""
static func short_why(b: Battle) -> String:
	var u := unit(b)
	if u == null or b.king.is_empty(): return "He isn't here"
	if b.king.used: return "He has charged today"
	if Pursuit.on(b): return "The battle is won"
	if not b.can_order(u): return "He has had his turn"
	if lines(b).size(): return ""
	return "No line from here. March him first" if runs(b).size() else no_run(b)

## the hexes he could march to this turn and charge from: cell index -> {h: Cell, hits: the most companies one charge from
## there would go through}. The one he stands on is among them when he can charge from it
## Worked out once for the field as it is. Read it, never change it
static func runs(b: Battle) -> Dictionary:
	var now := b.seen_now()
	if b.runs_for != now: b.runs = _all_runs(b); b.runs_for = now
	return b.runs

static func _all_runs(b: Battle) -> Dictionary:
	var out := {}
	var u := unit(b)
	if u == null or b.king.is_empty() or b.king.used or Pursuit.on(b) or not b.can_order(u): return out
	var here := b.hex_of(u)
	var rg := {here.i: {"h": here}} if u.moved_now or u.away else b.move_range(u)
	for i: int in rg:
		var most := 0
		var all := lines(b, rg[i].h)
		for k: int in all: most = maxi(most, all[k].hits.size())
		if most: out[i] = {"h": rg[i].h, "hits": most}
	return out

## why there are none, in a few words, or "" when there are some
static func no_run(b: Battle) -> String:
	var u := unit(b)
	if u == null or b.king.is_empty(): return "He isn't here"
	if b.king.used: return "He has charged today"
	if Pursuit.on(b): return "The battle is won"
	if not b.can_order(u): return "He has had his turn"
	if runs(b).size(): return ""
	return "No line from here, and he has marched" if u.moved_now else "No line he can reach this turn"

## would this one kill him?
static func fatal(b: Battle) -> bool: return int(b.king.get("left", 0)) <= 0

## every charge he could make from here: landing cell index -> {to, dir, path: [Cell], hits: [Unit]}.
## He goes through friend and enemy alike and is stopped by trees, walls, rivers and heights. `at` is a hex he hasn't
## marched to yet. Men hidden in his way aren't known about: charge() finds them
static func lines(b: Battle, at: Cell = null) -> Dictionary:
	var out := {}
	var u := unit(b)
	if u == null: return out
	var from := at if at else b.hex_of(u)
	for dir in 6:
		var path: Array[Cell] = []
		var hits: Array[Unit] = []
		var c := from
		for step in REACH:
			c = _next(b, c, dir)
			if c == null or c.edge or c.cost() >= 4 or c.water() or c.t in ["forest", "gate", "wall", "marsh"] or c.fire > 0: break
			path.append(c)
			var o := b.unit_at(c)
			if o == u: o = null
			if o and o.side == "B": hits.append(o)
			if o == null and hits.size(): out[c.i] = {"to": c, "dir": dir, "path": path.duplicate(), "hits": hits.duplicate()}
	return out

static func _next(b: Battle, c: Cell, dir: int) -> Cell:
	return b.map.hex_at(c.q + HexMap.DIRS[dir].x, c.r + HexMap.DIRS[dir].y)

## what it would do: [{id, dmg, kill_p}], and nothing answers back
static func forecast(b: Battle, line: Dictionary) -> Array:
	var u := unit(b)
	return line.hits.map(func(o: Unit) -> Dictionary:
		var d := _blow(b, u, o)
		return {"id": o.id, "dmg": d, "kill_p": Battle.kill_chance(d, 0, o.hp)})

static func _blow(b: Battle, u: Unit, o: Unit) -> int:
	var dir := o.facing
	o.facing = HexMap.dir_to(b.hex_of(o), b.hex_of(u))      # met from the front: the forecast doesn't depend on who turned where
	var c := b.calc(u, o, b.hex_of(u), false, true)
	o.facing = dir
	return maxi(1, Battle.jround(c.dmg * BLOW * (BLOW_BOSS if o.boss != "" else 1.0) * (LAST if fatal(b) else 1.0)))

static func charge(b: Battle, to: Cell) -> bool:
	if why_not(b) != "" or to == null: return false
	var line: Dictionary = lines(b).get(to.i, {})
	if line.is_empty(): return false
	var u := unit(b)
	var last := fatal(b)
	var met := _hidden(b, line)
	if met and line.hits.is_empty(): return _pull_up(b, u, line)
	to = line.to
	b.king.used = true
	var from := b.hex_of(u)
	var path := [[from.q, from.r]]
	for c: Cell in line.path: path.append([c.q, c.r])
	u.facing = int(line.dir)
	b.emit("king_charge", {"id": u.id, "path": path, "facing": u.facing, "hits": line.hits.map(func(o: Unit) -> int: return o.id), "last": last,
		"left": maxi(0, int(b.king.left) - 1)})
	b.log_chron("The king charged.%s" % (" It was the eighth." if last else ""), "gold")
	var dmg := {}
	for o: Unit in line.hits: dmg[o.id] = _blow(b, u, o)
	b.place_unit(u, to)
	u.moved_now = true
	for o: Unit in line.hits:
		if not o.alive(): continue
		o.mor -= SHOCK
		var n := maxi(1, Battle.jround(dmg[o.id] * b.rng.randf_range(0.92, 1.08)))
		b.apply_damage(o, n, u)
		b.emit("king_hit", {"id": o.id, "by": u.id, "dmg": n, "hp": o.hp, "killed": not o.alive()})
		b.log_chron("He went through %s for [b]%d[/b]%s." % [b.chron_name(o), n, "" if o.alive() else ", and they were [b]destroyed[/b]"], "good")
	for o in b.side_units("B"):
		if o in line.hits or o.routed: continue
		for c: Cell in line.path:
			if HexMap.dist(o, c) <= 2: o.mor = maxf(1, o.mor - SIGHT); break
	b.emit("king_done", {"id": u.id, "last": last})
	b.add_fat(u, 45)
	if b.scenario: b.scenario.on_move(u, to)
	if met: Plan.found(b)
	b.arrived(u)
	b.check_boss_phases()
	if last: b.king.how = "eighth"; b.die(u, null)
	else: b.finish_unit(u)
	if last: b.after_action()
	return true

## there are men hidden in his way: the charge ends on the last free hex before them, and goes through nobody past it.
## Returns true when there were
static func _hidden(b: Battle, line: Dictionary) -> bool:
	var stop := -1
	for i in line.path.size(): if b.lair.has(line.path[i].i): stop = i; break
	if stop < 0: return false
	line.path = line.path.slice(0, stop)
	while line.path.size() and b.unit_at(line.path[-1]) != null: line.path.pop_back()
	line.hits = line.hits.filter(func(o: Unit) -> bool: return b.hex_of(o) in line.path)
	line.to = line.path[-1] if line.path.size() else null
	return true

## he ran into them before he had struck anybody. That was a march and not a charge: it doesn't cost him
## one, and his turn isn't over
static func _pull_up(b: Battle, u: Unit, line: Dictionary) -> bool:
	var here := b.hex_of(u)
	var to: Cell = line.to if line.to else here
	var path := [[here.q, here.r]]
	for c: Cell in line.path: path.append([c.q, c.r])
	b.place_unit(u, to)
	u.moved_now = true
	u.paid = maxi(0, u.paid)       # he has marched, and doesn't get another march for it
	u.facing = int(line.dir)
	b.emit("move", {"id": u.id, "path": path, "facing": u.facing})
	b.log_chron("The king set off, saw men lying in wait ahead of him and pulled up. He can still charge.", "gold")
	if b.scenario: b.scenario.on_move(u, to)
	Plan.found(b)
	b.arrived(u)
	b.after_action()
	return true

## how many he has left once today's is counted
static func now_left(b: Battle) -> int: return maxi(0, int(b.king.get("left", 0)) - (1 if b.king.get("used", false) else 0))

## Struck down with enough left in him, he is got away over a saddle and is out of today's battle. Called from
## Battle.die; true when he lives
static func saved(b: Battle, by: Unit) -> bool:
	if b.king.is_empty() or b.king.get("how", "") == "eighth" or now_left(b) < HURT: return false
	var u := unit_of(b)
	b.king.out = true
	b.remove_unit(u)
	for o in b.side_units("A"): o.mor = maxf(1.0 if o.mor > 0 else o.mor, o.mor - 10)
	b.emit("king_out", {"id": u.id, "by": by.name if by else "", "cost": HURT, "left": now_left(b) - HURT})
	b.log_chron("The king was struck down and his Companions carried him off the field. It took two charges out of him.", "bad")
	return true

static func unit_of(b: Battle) -> Unit:
	for u in b.units: if u.king: return u
	return null

## he is dead: called from Battle.die
static func fell(b: Battle, by: Unit) -> void:
	b.king.dead = true
	if str(b.king.get("how", "")) == "": b.king.how = "cut down"
	for o in b.side_units("A"):
		o.mor = maxf(1.0 if o.mor > 0 else o.mor, o.mor - GRIEF)
		o.mor_max = maxf(40, o.mor_max - CEILING)
	b.emit("king_dead", {"how": b.king.how, "by": by.name if by else ""})
	b.log_chron("Alexander is dead.", "bad")
	Army.lord_fell(b, unit_of(b))

# ------------------------------------------------------------------ the bot

## the best charge from here, or {} when it isn't worth one of the seven
static func best_line(b: Battle) -> Dictionary:
	if why_not(b) != "" or fatal(b): return {}
	var u := unit(b)
	var best := {}
	var bs := 85.0
	var all := lines(b)
	for i: int in all:
		var L: Dictionary = all[i]
		var s := 0.0
		for f: Dictionary in forecast(b, L):
			var o := b.unit_by_id(f.id)
			s += minf(f.dmg, o.hp) + f.kill_p * 30 + (15 if o.boss != "" else 0) + (12 if o.mor - SHOCK - f.dmg * 0.45 <= 0 else 0)
		var near := 0
		for o in b.side_units("B"): if not o in L.hits and HexMap.dist(o, L.to) <= 2: near += 1
		s -= near * 14.0 + (60.0 if u.hp < u.maxhp * 0.5 else 0.0)
		if s > bs: bs = s; best = L
	return best
