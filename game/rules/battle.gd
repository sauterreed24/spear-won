class_name Battle
extends RefCounted
## The rules of one battle, with no drawing in it. Ported from src/50-rules.js, 55-depth.js and 56-terrain.js.
##
## Everything here runs synchronously. Whatever a player should see (a march, a blow, a rout, a line of
## dialogue) is appended to `events`, and the view plays those back at its own pace. The bot and the tests
## never draw anything, so a whole battle resolves in milliseconds.

const AI_TUNE := {"threatB": 8.0, "hunt": 1.0, "withdraw": 1.0}
const INF := ["heavy", "spear", "pike"]
const FOOT := ["heavy", "spear", "pike", "skirm", "missile", "hero"]
const MOUNTED_CLS := ["cav", "lcav", "ele", "chariot"]
const VET_NAMES := ["the Unbroken", "the Hammer", "the Old Shields", "the Grey Wolves", "the Bronze Wall", "the Hydaspes Men"]
const SUP_MAX := 8
## Every blow in a battle where the enemy has a plan does this much of what it does in War. Armies that were finished in
## four turns gave him no time to carry one out, or us to see it and stop him
const PACE := 0.34

var map: HexMap
var units: Array[Unit] = []
var occ: Dictionary = {}          ## cell index -> Unit
var turn := 1
var turn_side := "A"
var phase := "idle"               ## idle | player | enemy | drill
var cp := 0
var cp_max := 3
var mom := 1                      ## momentum
var diff := 1.0                   ## 0.8 Recruit, 1 Veteran, 1.25 Companion
var mode := "story"
var chapter := 0                  ## story chapter index (the first battle bites a little less)
var weather := "clear"
var over := false
var won := false
var end_text := ""
var skills: Array = []            ## Menon's skills
var sp := 0                       ## unspent skill points
var hero_name := "Menon"
var next_uid := 1
var rng := RandomNumberGenerator.new()
var events: Array = []
var scenario = null               ## Scenario
var sup: Dictionary = {}          ## supplies: kit, wine, pitch
var lost := 0
var lost_own := 0
var slain := 0
var auto := false                 ## the bot plays: doctrines are picked without asking
var pending_traits: Array = []    ## [{id, options}] for the view to ask about
var boss_queue: Array = []         ## [general, phase] waiting to be played
var duel_used := {}
var sallied := {}
var cmd_used := {}          ## the general's commands: which, and the turn it was last given
var flank_mom := 0          ## the turn a flank attack last earned momentum
var follow := {}            ## {id, i}: the company that may step into the ground it won, and which hex
var no_ground := false       ## measuring only: play without giving ground
var no_charge_told := false
var spear := {}              ## the King's Spear (KingSpear): empty when this battle has none
var king := {}               ## Alexander's part in this battle (King): empty when he isn't in it
var foe_mom := 0             ## the enemy general's momentum
var plan := {}               ## what he is trying to do (Plan): empty where he has no plans, as in War
var foe := {}                ## the commands he can give for that momentum (Foe): empty in the same places
var plan_hit := false        ## a blow has just landed that the plan can't survive (Plan.flanked)
var foe_reach := {}          ## his riders' ids -> the hexes they could strike from as this turn of his began
var lair := {}               ## cell index -> a company of his hidden there. Nobody else knows
var army := {}               ## what each army has left in it (Army): empty where nobody keeps count, as in War
var falling := {}            ## cell index -> strength anyone there loses as our next turn begins (ShipVolley)
var newly := {}              ## unit ids that this blow has brought into a fight between armies (Fields)
var fleeing: Array = []      ## armies that have just broken in War and have yet to run: [field, side, [Unit]] (Fields)
var homes := {}              ## Fields.homeward for each side, and the towns it was worked out for
var bolters: Array = []      ## elephants that will run when this blow is over (Bolting)
var pursuit := {}            ## the turn after the enemy breaks (Pursuit): empty until then
var intent := {"list": [], "hits": {}, "lethal": false, "hero_dmg": 0}
var chron: Array = []             ## the battle chronicle: [{t, side, ph, txt, cls}]
var _threat_key := ""
var _strikes := {}         ## unit id -> [the ground it was worked out for, the hexes that company could strike]
var _threats := {}         ## side -> [the field it was worked out for, threats()]
var _shouted := []
var blow := []            ## [attacker, defender] of the last blow, until it's known whether it broke an army
var first_blow := false   ## has anyone of ours struck yet
var _threat_map: Dictionary = {}

# ------------------------------------------------------------------ basics

static func jround(x: float) -> int:
	return int(floor(x + 0.5))

## In War: everything between his turn and ours is settled in one go, and the news of it is told as one (BattleView). Never saved
var dawn := false

func emit(e: String, data: Dictionary = {}) -> void:
	data.e = e
	if dawn and e == "banner": data.dawn = true
	events.append(data)

func take_events() -> Array:
	var out := events
	events = []
	return out

func hex_of(u: Unit) -> Cell: return map.hex_at(u.q, u.r)
func unit_at(h: Cell) -> Unit: return occ.get(h.i) if h else null
func unit_by_id(id: int) -> Unit:
	for u in units:
		if u.id == id: return u
	return null
func side_units(s: String) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in units:
		if u.side == s and u.alive(): out.append(u)
	return out
func hero_of(s: String) -> Unit:
	for u in units:
		if u.side == s and u.hero and u.alive(): return u
	return null
func has_skill(k: String) -> bool: return k in skills
func hero_rank(lvl: int) -> Dictionary:
	var rk: Dictionary = DB.data().ranks[0]
	for k in DB.data().ranks:
		if lvl >= int(k.lvl): rk = k
	return rk
func cmd_radius() -> int:
	var h := hero_of("A")
	if not h: return 0
	return int(hero_rank(h.lvl).rad) + (1 if has_skill("c1") else 0)
func cp_max_now() -> int:
	var h := hero_of("A")
	if not h: return 2
	return int(hero_rank(h.lvl).cp) + (1 if has_skill("c4") else 0)
func in_radius(u: Unit) -> bool:
	var h := hero_of(u.side)
	if not h: return false
	return HexMap.dist(u, h) <= (cmd_radius() if u.side == "A" else 3)

func log_chron(txt: String, cls: String = "") -> void:
	if txt.is_empty(): return
	txt = txt[0].to_upper() + txt.substr(1)
	chron.append({"t": turn, "side": turn_side, "ph": phase, "txt": txt, "cls": cls})
	if chron.size() > 400: chron = chron.slice(chron.size() - 400)
	emit("chron", {"txt": txt, "cls": cls})

func chron_name(u: Unit) -> String:
	return called(u) if u.side == "A" else ("" if Tale.one_man(u) else "the " if u.side == "N" else "the enemy ") + u.name

## The screen numbers companies of one kind and hangs its own way of naming them here, so the chronicle says which it was
var naming := Callable()
func called(u: Unit) -> String: return str(naming.call(u)) if naming.is_valid() and u.side == "A" else u.name

## a captain says something, at most one of them each side's turn and each thing once a battle
func shout(u: Unit, kind: String) -> bool:
	if not u.alive() or u.side != "A" or u.nature() == "" or u.feats.has(kind + "_said") or _shouted == [turn, turn_side]: return false
	_shouted = [turn, turn_side]
	u.feats[kind + "_said"] = 1
	emit("shout", {"id": u.id, "face": Company.face(u.rec), "n": u.rec.cap.n, "text": Company.shout(kind, int(u.rec.cap.s) + turn)})
	return true

func text(u: Unit, s: String, kind: String = "") -> void:
	emit("text", {"id": u.id, "text": s, "kind": kind})

# ------------------------------------------------------------------ units

func mk_unit(t: String, side: String, q: int, r: int, o: Dictionary = {}) -> Unit:
	var B: Dictionary = DB.boss(o.boss) if o.has("boss") else {}
	var dt: String = B.base if B else t
	var d := DB.unit(dt)
	var rec = o.get("rec", null)
	var u := Unit.new()
	u.id = next_uid; next_uid += 1
	u.t = dt; u.d = d; u.side = side
	u.fac = o.get("fac", B.fac if B else d.get("f", "mac"))
	u.name = o.get("name", B.n if B else d.n)
	u.title = B.title if B else ""
	u.cls = d.cls; u.m = o.get("m", B.m if B else d.m); u.a = int(d.a)
	u.N = int(o.get("N", B.N if B else d.N))
	u.boss = o.get("boss", ""); u.hero = o.get("hero", false); u.king = o.get("king", false); u.ally = o.get("ally", false)
	u.rec = rec
	u.lvl = int(rec.lvl) if rec else int(o.get("lvl", 1))
	u.xp = int(rec.xp) if rec else 0
	u.q = q; u.r = r
	u.mor = float(d.mor); u.mor_max = float(d.mor)
	u.facing = int(o.get("facing", 2 if side == "A" else 5))
	u.order = o.get("order", rec.get("order", "") if rec else "")
	if side == "A" and not u.hero and u.order != "hold": u.order = "with"
	elif u.order == "": u.order = default_order(d)
	u.kills = int(rec.get("kills", 0)) if rec else 0
	u.guard = int(o.get("guard", 0)); u.home = Vector2i(q, r); u.ai = o.get("ai", "")
	if rec:
		u.maxhp = int(rec.hp); u.atk = int(rec.atk); u.def = int(rec.def)
	elif B:
		u.maxhp = jround(float(B.hp) * (0.6 + 0.4 * diff)); u.atk = int(B.atk); u.def = int(B.def)
	else:
		var L := u.lvl - 1
		var gr: Array = d.gr
		u.maxhp = jround(float(d.hp) + L * (4 + float(gr[0]) / 25.0))
		u.atk = jround(float(d.atk) + L * (0.6 + float(gr[1]) / 100.0))
		u.def = jround(float(d.def) + L * (0.4 + float(gr[2]) / 120.0))
	if o.has("scale"):
		u.maxhp = jround(u.maxhp * float(o.scale)); u.atk = jround(u.atk * (0.5 + float(o.scale) / 2.0))
	u.hp = float(mini(int(o.hp), u.maxhp)) if o.has("hp") else float(u.maxhp)
	if rec and int(rec.get("short", 0)) > 0: u.hp = maxf(1.0, u.maxhp - int(rec.short))
	u.mv = int(B.mv) if B else int(d.mv)
	var rr: Array = B.get("r", d.r) if B else d.r
	u.rng = Vector2i(int(rr[0]), int(rr[1]))
	if u.hero and side == "A":
		# another power's general in War keeps his own figure
		if hero_rank(u.lvl).has("mounted") and not o.has("m"): u.m = "heroM"; u.mv = 12
		if has_skill("v1"): u.def += 3
	u.mounted = u.m in DB.MOUNTED_MODELS
	units.append(u)
	occ[hex_of(u).i] = u
	# enemy veterans have doctrines of their own
	if side != "A" and not u.boss and not u.hero and u.lvl >= 5:
		var n := clampi(int(floor((u.lvl - 1) / 4.0)) + (1 if diff > 1.1 else 0) - (1 if diff < 0.9 else 0) - (1 if mode == "story" else 0), 0, 2)
		for i in n:
			var c := tr_choices(u)
			if c.size(): u.doct.append(c[rng.randi_range(0, c.size() - 1)])
	emit("spawn", unit_view(u))
	return u

static func default_order(d: Dictionary) -> String:
	match d.cls:
		"missile", "skirm": return "skirmish"
		"siege", "cav", "lcav": return "advance"
	return "follow"

## what the view needs to draw a company
func unit_view(u: Unit) -> Dictionary:
	return {"id": u.id, "t": u.t, "side": u.side, "fac": u.fac, "name": u.name, "title": u.title, "cls": u.cls, "m": u.m,
		"N": u.N, "q": u.q, "r": u.r, "facing": u.facing, "hp": u.hp, "maxhp": u.maxhp, "boss": u.boss, "hero": u.hero, "king": u.king, "veiled": Vow.is_he(self, u) and str(Vow.of(self).stage) != "before",
		"ally": u.ally, "mounted": u.mounted, "vow": mode == "war" and Once.vowed(self, u), "lvl": u.lvl, "wr": u.rec.get("wr", []).size() if u.rec is Dictionary else 0}

func place_unit(u: Unit, h: Cell) -> void:
	occ.erase(hex_of(u).i)
	u.q = h.q; u.r = h.r
	occ[h.i] = u

func remove_unit(u: Unit) -> void:
	u.gone = true
	var h := hex_of(u)
	if h and occ.get(h.i) == u: occ.erase(h.i)

## companies march off the field on a script (Bomilcar's wing at Tunis): gone, but neither slain nor lost
func withdraw(list: Array, note: String = "") -> void:
	var ids := []
	for u in list:
		if u is Unit and u.alive():
			ids.append(u.id)
			remove_unit(u)
	if ids.size():
		emit("leave", {"ids": ids})
		log_chron(note, "warn")

func free_near(h: Cell) -> Cell:
	if not unit_at(h) and not lair.has(h.i): return h
	for n in map.neighbors(h):
		if not unit_at(n) and not lair.has(n.i) and n.cost() < 99: return n
	for n in map.neighbors(h):
		for m2 in map.neighbors(n):
			if not unit_at(m2) and not lair.has(m2.i) and m2.cost() < 99: return m2
	return null

# ------------------------------------------------------------------ weather and ground

func wx_miss() -> float: return float(DB.weather(weather).miss)
func wx_wet() -> bool: return DB.weather(weather).has("wet")

func ground_class(u: Unit) -> String:
	if u.cls == "hero": return "cav" if u.mounted else "heavy"
	return u.cls

func ground_of(u: Unit, h: Cell) -> Dictionary:
	var a := 1.0
	var d := 1.0
	var why: Array[String] = []
	var e := DB.ground(ground_class(u), h.t)
	if e.size():
		a *= float(e[0]); d *= float(e[1]); why.append(e[2])
	if wx_wet() and DB.is_mud(h.t) and ground_class(u) in MOUNTED_CLS:
		a *= 0.85 if weather == "storm" else 0.9
		why.append("Mud underfoot")
	if u.cls == "hero" and e.size():
		a = 1.0 - (1.0 - a) * 0.6; d = 1.0 - (1.0 - d) * 0.6
	return {"a": a, "d": d, "why": ", ".join(why)}

func formed_ground(h: Cell) -> bool: return DB.is_open(h.t) or h.t == "fort" or h.t == "gate"
func ground_score(u: Unit, h: Cell) -> float:
	var g := ground_of(u, h)
	return (g.a - 1.0) + (g.d - 1.0)
func ground_pref(u: Unit, h: Cell) -> float: return ground_score(u, h) * 4.0

func terr_def(h: Cell, u: Unit) -> float:
	var t := float(h.ter().def)
	if u.cls == "chariot" or u.cls == "ele": t = minf(t, 0.05)
	if scenario: t += scenario.def_bonus(h, u)
	return t

# ------------------------------------------------------------------ movement

func step_cost(u: Unit, h: Cell) -> int:
	var c := h.cost()
	if h.t == "gate" and h.gate_hp <= 0 and h.gate_side != "": c = 2
	if c >= 99: return 99
	if u.d.has("forest") and h.t == "forest": c = 2
	if u.cls == "chariot" and (h.t == "forest" or h.t == "hill" or h.t == "marsh"): c = 99
	if (u.cls == "ele" or u.cls == "siege") and h.t == "marsh": c = 99
	if h.fire > 0: c += 2
	if mode == "war": c = Gifts.step(scenario, u, h, c)
	if c > 1 and c < 99 and (h.t == "forest" or h.t == "hill") and u.has_tr("surefoot"): c -= 1
	# rain swells the rivers
	if c < 99 and wx_wet():
		if h.t == "river": c += 3 if weather == "storm" else 2
		elif h.t == "ford" or h.t == "marsh": c += 1
	return c

func in_zoc(u: Unit, h: Cell) -> bool:
	if u.cls == "lcav": return false
	for n in map.neighbors(h):
		var o := unit_at(n)
		if o and o.side != u.side and not o.routed: return true
	return false

## every hex the company can reach this turn: cell index -> {c, prev, h}
## `shared`: count the hexes where men of his own side stand, for by the time he goes they may have left them
func move_range(u: Unit, mv_override: int = -1, shared := false) -> Dictionary:
	var start := hex_of(u)
	var mv := (mv_override if mv_override >= 0 else u.mv) + (2 if u.side == "A" and has_skill("s1") and u.start_in_rad else 0) + u.mv_buff + (2 if u.has_tr("scouts") else 0)
	if u.pinned: mv = maxi(2, mv / 2)
	if u.away: mv = 4
	var best := {start.i: {"c": 0, "prev": null, "h": start}}
	if u.charging > 0 and u.charging == turn and not u.away: return best
	# hexes an enemy holds, and the ones beside him where a march has to stop
	var held := {}
	var stop := {}
	for i: int in occ:
		var o: Unit = occ[i]
		if o == null or o.side == u.side: continue
		held[i] = true
		if u.cls == "lcav" or o.routed or o.unseen or u.unseen: continue
		for n in map.neighbors(map.cells[i]): stop[n.i] = true
	if mode == "war": stop.merge(Gifts.stops(scenario, u.side))
	if mode == "war": held.merge(Peace.closed(scenario, u))
	var shut: int = int(foe.get("shut", -1)) if u.side == "A" else -1
	if scenario and u.side == "A" and scenario.shut() >= 0: held[scenario.shut()] = true
	if scenario: held.merge(scenario.bars(u))
	var by_ter := {}       # what a step into each kind of ground costs this company
	# hexes to look at next, by how far they are: the nearest first, and among those the first found
	var rings: Array = []
	rings.resize(maxi(mv, 0) + 1)
	rings[0] = [start]
	for cc in rings.size():
		if rings[cc] == null: continue
		var ring: Array = rings[cc]
		var at := 0
		while at < ring.size():
			var cur: Cell = ring[at]
			at += 1
			if best[cur.i].c != cc: continue      # a shorter way was found since
			if cur != start and stop.has(cur.i): continue
			for n in map.neighbors(cur):
				if n.edge or held.has(n.i) or n.i == shut: continue
				var sc: int
				if n.fire > 0 or n.gate_side != "": sc = step_cost(u, n)
				elif by_ter.has(n.t): sc = by_ter[n.t]
				else:
					sc = step_cost(u, n)
					by_ter[n.t] = sc
				if sc >= 99: continue
				var nc := cc + sc
				if nc > mv: continue
				if not best.has(n.i) or nc < best[n.i].c:
					best[n.i] = {"c": nc, "prev": cur, "h": n}
					if rings[nc] == null: rings[nc] = [n]
					else: rings[nc].append(n)
	for k in best.keys():
		var o2 = occ.get(k)
		if o2 and o2 != u and not (shared and o2.side == u.side and not o2.routed): best.erase(k)
	# his own men know where the hidden ones are. Ours find out by walking into them
	if u.side == "B":
		for i: int in lair: best.erase(i)
	return best

func path_to(rg: Dictionary, h: Cell) -> Array[Cell]:
	var out: Array[Cell] = []
	if not rg.has(h.i): return out
	var x: Cell = h
	while x:
		out.push_front(x)
		var e = rg.get(x.i)
		x = e.prev if e else null
	return out

func range_of(u: Unit, from: Cell = null) -> Vector2i:
	var h := from if from else hex_of(u)
	var mx := u.rng.y
	if mx > 1 and h.high(): mx += 1
	if u.cls == "siege" and u.side == "A" and has_skill("s3"): mx += 1
	return Vector2i(u.rng.x, mx)

func targets_from(u: Unit, h: Cell, list = null) -> Array[Unit]:
	var rg := range_of(u, h)
	var out: Array[Unit] = []
	if mode == "war": list = Scheme.in_reach(scenario, u, Peace.in_reach(scenario, u, list))
	for o in (list if list != null else units):
		if not o.alive() or o.side == u.side or (o.unseen and u.side == "B"): continue
		if u.cls == "siege" and u.moved_now and u.side != "": continue
		var dd := HexMap.dist(h, o)
		if dd >= rg.x and dd <= rg.y and not map.los_blocked(h, hex_of(o), u.cls == "siege") and (mode != "war" or Gifts.strikes_into(scenario, u, h, hex_of(o))): out.append(o)
	return out

func struct_targets(u: Unit, h: Cell) -> Array[Cell]:
	var rg := range_of(u, h)
	var out: Array[Cell] = []
	for g in map.within(h, rg.y):
		if g.has_gate() and g.gate_side != u.side:
			var dd := HexMap.dist(h, g)
			if dd >= rg.x and dd <= rg.y: out.append(g)
	return out

func move_unit(u: Unit, h: Cell, rg = null) -> void:
	if rg == null: rg = move_range(u)
	var p := path_to(rg, h)
	if p.is_empty(): return
	# a company that walks into men it couldn't see stops short of them
	var met := false
	if u.side != "B" and lair.size():
		for i in range(1, p.size()):
			if not lair.has(p[i].i): continue
			met = true
			p = p.slice(0, i)
			while p.size() > 1 and unit_at(p[-1]) != null: p.pop_back()
			h = p[-1]
			break
	place_unit(u, h)
	u.moved_now = p.size() > 1
	if u.d.has("charge") and p.size() >= 4 and not u.pinned: u.charged = true
	if p.size() > 1: u.facing = HexMap.dir_to(p[p.size() - 2], p[p.size() - 1])
	var path := []
	for c in p: path.append([c.q, c.r])
	emit("move", {"id": u.id, "path": path, "facing": u.facing})
	if scenario: scenario.on_move(u, h)
	if met: Plan.found(self)
	arrived(u)
	# a charge needs room: no charge bonus on broken ground
	if u.charged and not DB.is_open(hex_of(u).t):
		u.charged = false
		if u.side == "A" and not auto and not no_charge_told:
			no_charge_told = true
			text(u, "No room to charge here", "warn")
	if p.size() > 1: _ready_fire(u)

## a march or a step ended here: the spear and the camps notice who came. Men who were driven here, and beasts nobody
## could hold, take neither
func arrived(u: Unit, chose := true) -> void:
	if u.side != "B" and lair.has(hex_of(u).i): Plan.found(self)
	if not chose: return
	if mode == "war": WarPursuit.reached(self, u); OldField.came(scenario as War, u)
	KingSpear.on_move(self, u)
	Army.on_move(self, u)

## companies standing ready shoot whoever comes into their range
func _ready_fire(u: Unit) -> void:
	if u.side == "N" or concealed(u): return
	for o in units:
		if not u.alive(): return
		if o.ready <= 0 or (o.side == "A" and scenario and scenario.spares(u)) or not o.alive() or o.routed or o.side == u.side or o.side == "N" or targets_from(o, hex_of(o), [u]).is_empty(): continue
		o.ready -= 1
		var a_hex := hex_of(o)
		o.facing = HexMap.dir_to(a_hex, hex_of(u))
		var c := calc(o, u, a_hex, true)
		var dmg := maxi(1, jround(c.dmg * 0.85 * rng.randf_range(0.92, 1.08)))
		emit("clash", {"a": o.id, "d": u.id, "ranged": true})
		text(o, "They were waiting", "warn")
		apply_damage(u, dmg, o)
		emit("strike", {"a": o.id, "d": u.id, "dmg": dmg, "crit": false, "flank": 0, "ranged": true, "counter": false, "hp": u.hp, "killed": not u.alive()})
		gain_xp(o, dmg * 0.45)
		add_fat(o, 6)
		log_chron("%s were waiting and shot %s for [b]%d[/b]%s." % [chron_name(o), chron_name(u), dmg, "" if u.alive() else ", and they were [b]destroyed[/b]"], "good" if o.side == "A" else "bad")
	check_boss_phases()

# ------------------------------------------------------------------ fatigue, doctrines, concealment

func fat_state(u: Unit) -> int:
	return 2 if u.fat >= 80 else 1 if u.fat >= 50 else 0

func add_fat(u: Unit, n: float) -> void:
	if not u or not u.alive(): return
	if u.has_tr("iron"): n *= 0.5
	if u.nature() == "tireless": n *= 0.75
	if u.hero or u.boss: n *= 0.55
	if u.cls == "siege": n *= 0.3
	u.fat = clampf(u.fat + n, 0, 100)

func in_contact(u: Unit) -> bool:
	for n in map.neighbors(hex_of(u)):
		var o := unit_at(n)
		if o and o.alive() and o.side != u.side and not o.routed and not o.unseen: return true
	return false

## the pair of doctrines a company picks from next: one pair for each trait level, from its class's own tree
func tr_choices(u: Unit) -> Array:
	var tree := DB.drills(u.cls)
	var have := u.traits().size()
	var pool := []
	# companies from older saves learned at random: they carry on from the first pair they haven't touched
	for i in tree.size():
		var pair: Array = tree[(have + i) % tree.size()]
		if pair.any(func(k: String) -> bool: return u.has_tr(k)): continue
		pool = pair.duplicate()
		break
	return pool

func give_tr(u: Unit, k: String) -> void:
	if u.rec is Dictionary:
		if not u.rec.has("tr"): u.rec.tr = []
		if not k in u.rec.tr: u.rec.tr.append(k)
	elif not k in u.doct: u.doct.append(k)
	log_chron("%s learned %s." % [u.name, DB.trait_def(k).n], "gold")
	text(u, DB.trait_def(k).n, "crit")

## woods hide foot soldiers from the enemy until they strike or someone stands next to them
func concealed(u: Unit) -> bool:
	if not u or u.side != "A" or u.revealed or not u.cls in FOOT or u.mounted: return false
	var h := hex_of(u)
	if h.t != "forest": return false
	for n in map.neighbors(h):
		var o := unit_at(n)
		if o and o.side != u.side and o.alive(): return false
	return true

# ------------------------------------------------------------------ combat maths

func calc(a: Unit, d: Unit, a_hex: Cell, ranged: bool, counter: bool = false) -> Dictionary:
	if a_hex == null: a_hex = hex_of(a)
	var d_hex := hex_of(d)
	var mods: Array = []
	var mult := 1.0
	var tri := DB.counter(a.cls, d.cls)
	if tri != 1.0:
		mult *= tri
		mods.append([("%s %s %s" % [DB.cls_name(a.cls), "beats" if a.cls in ["heavy", "pike", "cav", "lcav", "siege", "hero"] else "beat", DB.cls_name(d.cls).to_lower()]) if tri > 1 else "Bad match-up", tri])
	if ranged and wx_miss() < 1.0:
		mult *= wx_miss(); mods.append([DB.weather(weather).n, wx_miss()])
	var flank := 0
	var fd := HexMap.dir_diff(HexMap.dir_to(d_hex, a_hex), d.facing)
	var front := d.d.has("front")
	if not ranged and not counter:
		if d.wall or d.loose: fd = 0
		if fd >= 2:
			flank = fd - 1
			var k := side_worth(d, flank)
			mult *= k; mods.append([["Flank attack", "Attack from the rear"][flank - 1], k])
	var press := pressed(d, a_hex) if not ranged and not counter else 0
	if press: mult *= 1.0 + PRESS * press; mods.append([PRESSED[press], 1.0 + PRESS * press])
	if a.d.has("charge") and a.charged and not counter and not (front and fd <= 1):
		mult *= 1.3; mods.append(["Charge", 1.3])
	if a_hex.high() and not d_hex.high(): mult *= 1.1; mods.append(["High ground", 1.1])
	if a.mor < 30: mult *= 0.8; mods.append(["Wavering", 0.8])
	if a.buff_atk: mult *= a.buff_atk; mods.append(["Paean", a.buff_atk])
	if a.ambush or (scenario and not counter and scenario.surprises(a, a_hex)): mult *= 1.3; mods.append(["Ambush", 1.3])
	if a.rush_now: mult *= 1.2; mods.append(["Shield rush", 1.2])
	if a.wedge_now and not counter: mult *= 1.35; mods.append(["Wedge charge, no counter", 1.35])
	if a.pin_now and not counter: mult *= 0.7; mods.append(["Pinning shots", 0.7])
	if d.wall and ranged: mult *= 0.6; mods.append(["Shield wall", 0.6])
	if Plan.strikes(self, a) and not counter: mult *= Plan.hit(self); mods.append(["As he planned it", Plan.hit(self)])
	# knowing the plan is no help to a man with somebody behind him
	var guard := flank == 0 and press == 0 and Plan.steadies(self, d)
	if guard: mult *= Plan.steady(self); mods.append(["Their general has a plan", Plan.steady(self)])
	if d.close: mult *= 0.85; mods.append(["Close ranks", 0.85])
	if shielded(d): mult *= 0.8; mods.append(["%s is beside them" % hero_name, 0.8])
	if a.trample_now and not counter: mult *= 1.15; mods.append(["Trample", 1.15])
	if a.side == "A" and (a.cls == "cav" or a.cls == "lcav") and has_skill("c5"):
		for n in map.neighbors(d_hex):
			var o := unit_at(n)
			if o and o.side == "A" and o != a and o.cls in INF:
				mult *= 1.4; mods.append(["Hammer and anvil", 1.4]); break
	if d.routed: mult *= 1.5; mods.append(["Routed enemy", 1.5])
	mult *= depth_atk(a, d, a_hex, d_hex, ranged, counter, flank, mods)
	mult *= Rivals.hits(self, a, d, counter, mods, flank)
	if a.cap != "" or d.cap != "": mult *= WarCaptains.hits(self, a, d, ranged, counter, flank, mods) if mode == "war" else Captains.hits(self, a, d, ranged, counter, flank, mods)
	if scenario: mult *= scenario.dmg_mult(a, d, ranged, mods)
	if scenario and not counter: mult *= scenario.blow_mult(a, d, ranged, flank, mods)
	if mode == "war" and not counter: mult *= Gifts.hit(scenario, a, d, a_hex, mods)
	if mode == "war": mult *= OldField.hits(scenario as War, a, a_hex, mods)
	if ranged and d.hero and d.side == "A": mult *= 0.75; mods.append(["Shield-bearers", 0.75])
	if a.king and not counter: mult *= King.EASY; mods.append(["The Companions keep him back", King.EASY])
	if ranged and d.king: mult *= King.SCREEN; mods.append(["The Companions cover him", King.SCREEN])
	if KingSpear.stands_by(self, a, a_hex): mult *= KingSpear.HARD; mods.append(["The king's spear" if mode == "story" else "The spear is ours", KingSpear.HARD])
	var td := terr_def(d_hex, d)
	var def := d.def * (1.0 + td)
	if td: mods.append([d_hex.ter().n + " cover", 1.0 / (1.0 + td)])
	if front and fd <= 1 and not ranged and formed_ground(d_hex): def *= 1.3; mods.append(["Sarissa wall", 1.0 / 1.3])
	if not ranged and not d.routed:
		var sup_n := 0
		for n in map.neighbors(d_hex):
			var o := unit_at(n)
			if o and o != d and o.side == d.side and not o.routed: sup_n += 1
		if sup_n:
			var k := 1.0 + 0.06 * mini(2, sup_n)
			def *= k; mods.append(["Shoulder to shoulder" if sup_n > 1 else "Supported", 1.0 / k])
	if d.wall: def *= 1.35; mods.append(["Shield wall", 1.0 / 1.35])
	if d.braced and fd <= 1 and (d.cls != "pike" or formed_ground(d_hex)): def *= 1.3
	def *= depth_def(d, a, d_hex, ranged, mods)
	var nat := d.nature()
	if (nat == "dogged" and d.hp < d.maxhp * 0.5) or (nat == "watchful" and flank):
		mult *= 0.86; mods.append(["Captain %s is %s" % [d.rec.cap.n, nat], 0.86])
	if d.def_buff: def *= d.def_buff
	if a.hero and a.side == "A" and has_skill("v5"): def *= 0.5
	var hf := 0.55 + 0.45 * a.hp / a.maxhp
	var dmg := a.atk * 2.2 * hf * mult * 30.0 / (30.0 + def * 1.4)
	if a.side == "B": dmg *= (0.32 + 0.6 * diff if Plan.on(self) else 0.2 + 0.6 * diff) * ((0.97 if diff > 1.1 else 0.9) if mode == "story" and chapter == 0 else 1.0)
	if d.cls == "siege" and a.cls != "siege": dmg *= 1.2
	if Plan.on(self): dmg *= PACE
	var crit := clampi(jround(4 + a.lvl * 1.5 + (6 if a.hero else 0) + (4 if a.boss else 0) + flank * 5), 0, 40)
	var w := _wound(d)
	if w: dmg = w; crit = 0; mods = [["One wound, whoever strikes him", 1.0]]
	return {"dmg": maxi(1, jround(dmg)), "crit": crit, "mods": mods, "flank": flank, "press": press, "right": tri > 1.0, "guard": guard}

## what any blow takes from this one, or 0 (Scenario.wound)
func _wound(d: Unit) -> float: return scenario.wound(d) if scenario and d.boss != "" else 0.0

## What a blow from the side and one from the rear are worth, against anybody and against pikes. Men in a line trade blows
## slowly in a battle where the enemy has a plan (PACE), so going round them is worth more there than in War, where every blow
## is a big one
const SIDE := [[1.25, 1.5], [1.45, 1.8]]
const WHEEL := [[1.6, 2.25], [1.85, 2.7]]
## the same four figures for the player to read: from the side and from behind, then the two for pikes
static func sides_said(b: Battle) -> Array:
	var out := []
	for p: Array in SIDE if b and not Plan.on(b) else WHEEL: for k: float in p: out.append(roundi((k - 1.0) * 100))
	return out
func side_worth(d: Unit, flank: int) -> float: return (WHEEL if Plan.on(self) else SIDE)[1 if d.d.has("front") else 0][flank - 1]

## Men struck hand to hand from a second side in the same turn give way, and from a third more so: PRESS harder and
## PRESS_HEART more out of them for each side they have already been struck from. Locked shields and open ranks have no
## sides. It is the same for both armies, in every story and single battle and in War's fights between armies, and it is what massing on one company is for
const PRESS := 0.4
const PRESS_HEART := 30.0
const OPENS := 8.0             ## what it is worth to a company that thinks for itself to open the way for another
const PRESSED := ["", "Struck from two sides", "Struck from three sides"]

## how many other sides this company has been struck from this turn, two at most, for somebody about to strike it from here
func pressed(d: Unit, from: Cell) -> int:
	if d.sides == 0 or d.wall or d.loose or not (Army.on(self) or Fields.fights(self, d)): return 0
	var rest := d.sides & ~(1 << HexMap.dir_to(hex_of(d), from))
	var n := 0
	while rest: n += rest & 1; rest >>= 1
	return mini(2, n)

const NERVE := 0.4
## how hard it is on men to be struck from the side, to be ridden at, and to see their neighbours go
func nerve() -> float: return NERVE if Plan.on(self) else 1.0

## companies beside the general, when he has learned to stand in the line with them
func shielded(u: Unit) -> bool:
	if u.side != "A" or u.hero or not has_skill("v8"): return false
	var h := hero_of("A")
	return h != null and HexMap.dist(u, h) == 1

func depth_atk(a: Unit, d: Unit, a_hex: Cell, d_hex: Cell, ranged: bool, counter: bool, flank: int, mods: Array) -> float:
	var k := 1.0
	var g := ground_of(a, a_hex)
	if absf(g.a - 1.0) > 0.001: k *= g.a; mods.append([g.why, g.a])
	if not ranged:
		if a_hex.water() and not d_hex.water() and a.cls != "siege": k *= 0.85; mods.append(["Fighting up the bank", 0.85])
		if d_hex.high() and not a_hex.high(): k *= 0.88; mods.append(["Attacking uphill", 0.88])
	var fs := fat_state(a)
	if fs: k *= 0.78 if fs == 2 else 0.9; mods.append(["Exhausted" if fs == 2 else "Tired", 0.78 if fs == 2 else 0.9])
	if a.pitch and not counter: k *= 1.2; mods.append(["Pitch and tow", 1.2])
	if a.has_tr("hunters") and d.hp < d.maxhp * 0.5: k *= 1.2; mods.append(["Blood in the water", 1.2])
	if a.has_tr("pursuit") and (d.routed or d.mor < 30): k *= 1.35; mods.append(["Pursuers", 1.35])
	if a.has_tr("flankers") and flank: k *= 1.15; mods.append(["Flankers", 1.15])
	if a.has_tr("thunder") and a.charged and not counter: k *= 1.2; mods.append(["Thunder of hooves", 1.2])
	if a.has_tr("marksmen") and ranged: k *= 1.15; mods.append(["Marksmen", 1.15])
	if a.has_tr("bulwark") and counter: k *= 1.25; mods.append(["Bulwark", 1.25])
	match a.nature():
		"bold": if not counter: k *= 1.08; mods.append(["Captain %s is bold" % a.rec.cap.n, 1.08])
		"grim": if counter: k *= 1.14; mods.append(["Captain %s is grim" % a.rec.cap.n, 1.14])
		"grudge": if lost_own > 0: k *= 1.14; mods.append(["Captain %s has a grudge" % a.rec.cap.n, 1.14])
		"horsemen": if d.cls in MOUNTED_CLS or d.mounted: k *= 1.14; mods.append(["Captain %s hates cavalry" % a.rec.cap.n, 1.14])
	return k

func depth_def(d: Unit, a: Unit, d_hex: Cell, ranged: bool, mods: Array) -> float:
	var k := 1.0
	var g := ground_of(d, d_hex)
	if absf(g.d - 1.0) > 0.001:
		k *= g.d
		var why: String = g.why
		mods.append([("" if d.side == a.side else "Defender: ") + why[0].to_lower() + why.substr(1), 1.0 / g.d])
	var fs := fat_state(d)
	if fs:
		var v := 0.86 if fs == 2 else 0.93
		k *= v; mods.append(["Defender exhausted" if fs == 2 else "Defender tired", 1.0 / v])
	if d.has_tr("drill"):
		for n in map.neighbors(d_hex):
			var o := unit_at(n)
			if o and o != d and o.side == d.side and not o.routed:
				k *= 1.12; mods.append(["Shield drill", 1.0 / 1.12]); break
	if d.has_tr("loose") and ranged: k *= 1.25; mods.append(["Open order", 1.0 / 1.25])
	if a.has_tr("marksmen") and ranged:
		var t := terr_def(d_hex, d)
		if t > 0: k *= 1.0 / (1.0 + t); mods.append(["Cover ignored", 1.0 + t])
	return k

func can_counter(d: Unit, a: Unit, a_hex: Cell) -> bool:
	if not d.alive() or d.routed or d.d.has("noCounter") or a.wedge_now: return false
	# a marshal's men don't strike back at somebody who is wanted alive
	if d.wing != "" and scenario and scenario.spares(a): return false
	var dist := HexMap.dist(a_hex, hex_of(d))
	var rg := range_of(d)
	return dist >= rg.x and dist <= rg.y

## A strike rolls 92% to 108% of its forecast, and a critical multiplies by 1.6. Kill chance is worked out from those rolls.
static func kill_chance(dmg: float, crit: float, hp: float) -> float:
	var p := func(D: float) -> float: return clampf((1.08 - (hp - 0.5) / maxf(0.01, D)) / 0.16, 0, 1)
	var c := clampf(crit / 100.0, 0, 1)
	return (1 - c) * p.call(dmg) + c * p.call(dmg * 1.6)

## how hard they strike back, when the scenario has something to say about that (Tablet): [how many times as hard, why], or []
func answer(a: Unit, d: Unit, ranged: bool, flank: int) -> Array: return scenario.answer(a, d, ranged, flank) if scenario else []
static func _answered(r: Dictionary, k: Array) -> void:
	if k.is_empty(): return
	r.dmg = maxi(1, jround(r.dmg * k[0]))
	r.mods.append([k[1], k[0]])

func forecast(a: Unit, d: Unit, a_hex: Cell = null) -> Dictionary:
	if a_hex == null: a_hex = hex_of(a)
	var ranged := HexMap.dist(a_hex, hex_of(d)) > 1
	var f := calc(a, d, a_hex, ranged)
	if Pursuit.catches(self, a, d):
		f.dmg = maxi(f.dmg, ceili(d.hp / 0.9))
		return {"a": f, "c": null, "ranged": ranged, "vantage": false, "d_hp": 0.0, "kill_p": 1.0, "die_p": 0.0, "lo": ceili(d.hp), "hi": ceili(d.hp), "ground": ""}
	var d_hp := maxf(0, d.hp - f.dmg)
	var c = null
	if d_hp > 0 and can_counter(d, a, a_hex):
		var tmp := d.hp
		d.hp = d_hp
		c = calc(d, a, hex_of(d), ranged, true)
		d.hp = tmp
		_answered(c, answer(a, d, ranged, f.flank))
	var vantage := (d.hero and d.side == "A" and has_skill("v2") and not ranged) or (d.braced and a.cls in ["cav", "lcav", "chariot"] and not ranged)
	if vantage and can_counter(d, a, a_hex): c = calc(d, a, hex_of(d), ranged, true); _answered(c, answer(a, d, ranged, f.flank))
	# (one who takes a wound from every blow is dead when he has had the last of them, and not before)
	var sure := _wound(d) > 0.0
	var kill_p := kill_chance(f.dmg, f.crit, d.hp) if not sure else 1.0 if d_hp <= 0 else 0.0
	var die_p := 0.0 if c == null else (1.0 - kill_p) * (kill_chance(c.dmg, c.crit, a.hp) if _wound(a) == 0.0 else 1.0 if _wound(a) >= a.hp - 0.5 else 0.0)
	var out := {"a": f, "c": c, "ranged": ranged, "vantage": vantage, "d_hp": d_hp, "kill_p": kill_p, "die_p": die_p,
		"lo": f.dmg if sure else jround(f.dmg * 0.92), "hi": f.dmg if sure else jround(f.dmg * 1.08)}
	out["ground"] = Ground.outcome(self, a, d, a_hex, out)
	return out

## what else would come of the blow in this forecast, for the screen (the companies' own thinking doesn't need it):
## {army: what it would do to the other army (Army.toll), leaves_spear: does it take our men off the spear,
## spear_risk: how many of his companies could then march onto it next turn, says: [the line under the forecast, and whatever
## else there is to say in its hover]}
func stakes(a: Unit, d: Unit, from: Cell, f: Dictionary) -> Dictionary:
	var off := KingSpear.leaves(self, a, from)
	# what it means to the captain in front of us comes first, and to the marshal beside us after it
	var says := [WarCaptains.words(self, a, d, f, from) if mode == "war" else Captains.words(self, a, d, f, from), Rivals.words(self, a, d, f, from), Vow.words(self, d, f)].filter(func(t: String) -> bool: return t != "")
	return {"army": Army.toll(self, a, d, f), "says": says, "leaves_spear": off, "spear_risk": KingSpear.takers(self) if off else 0}

const FLAGS := {"rush": "rush_now", "wedge": "wedge_now", "trample": "trample_now", "pin": "pin_now", "shove": "shove_now"}

## the forecast for a special order: exactly what order_attack would do with the same opts
func forecast_with(a: Unit, d: Unit, a_hex: Cell, opts: Dictionary) -> Dictionary:
	var saved := {}
	for k: String in FLAGS: saved[k] = a.get(FLAGS[k]); a.set(FLAGS[k], bool(opts.get(k, false)))
	var was := a.charged
	if will_charge(a, a_hex): a.charged = true
	var f := forecast(a, d, a_hex)
	a.charged = was
	for k: String in FLAGS: a.set(FLAGS[k], saved[k])
	return f

## would marching to this hex give them the run-up for a charge?
func will_charge(u: Unit, to: Cell) -> bool:
	if not u.d.has("charge") or u.pinned or to == null or to == hex_of(u) or not DB.is_open(to.t): return false
	return path_to(move_range(u), to).size() >= 4

# ------------------------------------------------------------------ damage, morale, death, experience

## what a blow takes out of a company's morale, besides its strength
func dread(d: Unit, dmg: float, src: Unit, flank: int = 0, press: int = 0) -> float:
	var shock := src != null and src.d.has("shock") and not src.shocked
	return (dmg * 0.45 / d.heart + ((8 if flank == 1 else 16 if flank == 2 else 0) + (15 if shock else 0)) * nerve() + press * PRESS_HEART) * (0.65 if d.has_tr("steady") else 1.0)

func apply_damage(d: Unit, dmg: float, src: Unit, flank: int = 0, press: int = 0) -> void:
	if dmg > 0 and _wound(d): dmg = _wound(d)
	d.hp = maxf(0, d.hp - dmg)
	if d.hp < 0.5 and _wound(d): d.hp = 0
	d.mor -= dread(d, dmg, src, flank, press)
	if d.boss != "" and src and dmg > 0 and src.side != d.side: d.struck_by = src.id
	if src and src.d.has("shock"): src.shocked = true
	if d.cap != "" and mode == "war": WarCaptains.hurt(self, d, dmg, src, flank)
	elif d.cap != "": Captains.hurt(self, d, dmg, src, flank)
	if d.hp <= 0:
		die(d, src)
		return
	if src and d.hp < d.maxhp * 0.4 and not d.feats.has("thin_said"): shout(d, "thin")
	elif d.mor < 30 and d.mor > 0 and not d.feats.has("waver_said"): shout(d, "waver")
	if d.mor <= 0 and (d.firm or Once.fast(self, d) or shielded(d) or KingSpear.stands_by(self, d)): d.mor = 1
	if d.mor <= 0 and not d.routed and not d.boss and not d.hero and not d.king:
		d.routed = true; d.mor = 0
		emit("rout", {"id": d.id})
		log_chron("%s broke and ran" % d.name, "bad" if d.side == "A" else "good")
		if d.cap != "" and mode == "war": WarCaptains.broke(self, d, src)
		elif d.cap != "": Captains.broke(self, d, src)
		Rivals.broke(self, d, src)
		if scenario: scenario.on_broke(d, src)
		for n in map.neighbors(hex_of(d)):
			var o := unit_at(n)
			if o and o.side == d.side and not o.routed: o.mor -= 12 * nerve()
	if d.cls == "ele": Bolting.hurt(self, d, src)
	Army.note(self)

func die(d: Unit, src: Unit) -> void:
	if d.king and King.saved(self, src): return
	# (in War he comes back, and War.on_death says when)
	if mode == "war" and (d.boss != "" or d.hero and d.side == "A"): pass
	elif d.hero and d.side == "A": log_chron("%s fell." % d.name, "bad")
	elif d.boss: log_chron("%s fell." % d.name, "gold")
	remove_unit(d)
	emit("die", {"id": d.id, "boss": d.boss != "", "by": src.id if src else 0})
	if d.king and mode != "war": King.fell(self, src)
	if d.nature() != "" and d.side == "A":
		d.cap_fell = rng.randf() < Company.CAP_DIES
		var who := Company.title(d.rec)
		if d.cap_fell:
			log_chron("Captain %s was killed with %s." % [who, d.name], "bad")
			emit("captain", {"face": Company.face(d.rec), "n": who, "of": d.name})
		else: log_chron("Captain %s got away with what was left of %s." % [who, d.name], "bad")
		for n in map.neighbors(hex_of(d)):
			var o := unit_at(n)
			if o and o.side == "A" and not o.routed and shout(o, "friend"): break
	# in War it is felt by the men he was fighting beside, and not in every corner of the island
	var war_lord := mode == "war" and (d.boss != "" or d.hero)
	var beside := Fields.of(self, d) if war_lord else {}
	var well: bool = scenario != null and scenario.dies_well(d)
	var lord := not well and (war_lord or (d.boss != "" and Army.on(self)))
	for o in units:
		if o.alive() and o.side == d.side and not well and HexMap.dist(o, d) <= 2: o.mor -= Army.LORD_NEAR if lord else 10 * nerve()
	if (d.boss or beside.size()) and not well:
		for o in units:
			if not o.alive() or o.side != d.side: continue
			if not lord: o.mor -= 35
			elif HexMap.dist(o, d) > 2 and (not war_lord or (beside.size() and beside[d.side].ids.has(o.id))): o.mor -= Army.LORD_FAR
	# (in War he's carried off, and War.on_death says so)
	if d.boss and not war_lord and not well: emit("banner", {"text": d.name + " has fallen", "kind": "gold"})
	if src and src.alive() and src.rec is Dictionary and not src.hero and d.boss and not src.rec.has("epi"):
		src.rec.epi = "Bane of " + DB.boss(d.boss).n
		src.rec.name = str(src.rec.get("name", src.d.n)) + ", " + src.rec.epi
		src.name = src.rec.name
		text(src, src.rec.epi, "crit")
	if src and src.alive():
		src.kills += 1
		Company.feat(src, "kills")
		if d.boss and src.rec is Dictionary: src.st_boss = d.name
		if src.feats.get("kills", 0) == 1 and not well: shout(src, "kill")
		if src.rec is Dictionary and not src.hero and src.kills >= 6 and not src.rec.has("vet") and not src.rec.has("epi"):
			src.rec.vet = 1
			var e: String = VET_NAMES[rng.randi_range(0, VET_NAMES.size() - 1)]
			src.rec.name = str(src.rec.get("name", src.d.n)) + ", " + e
			src.name = src.rec.name
			text(src, "Now called " + e, "crit")
		gain_xp(src, 100 if d.boss else 30)
		src.lift(10)
		if src.side == "A":
			mom = mini(6, mom + 1)
			if src.hero and has_skill("v5"):
				for o in units:
					if o.alive() and o.side == "A" and HexMap.dist(o, src) <= 2: o.lift(20)
	if d.side == "A" and not d.hero and not d.king: lost += 1
	if d.side == "A" and d.rec is Dictionary and not d.hero: lost_own += 1
	if d.side == "B": slain += 1
	if d.cap != "" and mode == "war": WarCaptains.broke(self, d, src)
	elif d.cap != "": Captains.broke(self, d, src)
	Rivals.broke(self, d, src)
	if scenario: scenario.on_broke(d, src)
	if lord: Army.lord_fell(self, d)
	Army.note(self)
	if scenario: scenario.on_death(d)

func gain_xp(u: Unit, n: float) -> void:
	if u.side == "A" and not u.hero and has_skill("t4") and mode == "story": n *= 1.15
	if u.nature() == "teacher": n *= 1.25
	if u.side != "A" or u.lvl >= 15 or u.king: return
	u.xp += jround(n)
	while u.xp >= 100 and u.lvl < 15:
		u.xp -= 100
		level_up(u)

func level_up(u: Unit) -> void:
	var g: Array = u.d.get("gr", [50, 50, 40])
	var gains := {
		"hp": 4 + (4 if rng.randf() * 100 < float(g[0]) else 0),
		"atk": (1 if rng.randf() * 100 < float(g[1]) else 0) + (1 if u.lvl % 2 else 0),
		"def": (1 if rng.randf() * 100 < float(g[2]) else 0) + (1 if u.lvl % 3 == 2 else 0)}
	if u.hero: gains.hp += 3; gains.atk += 1
	u.lvl += 1; u.maxhp += gains.hp; u.hp += gains.hp; u.atk += gains.atk; u.def += gains.def
	u.mor_max = minf(110, u.mor_max + 2)
	emit("level", {"id": u.id, "lvl": u.lvl, "gains": gains})
	log_chron("%s reached level %d." % [u.name, u.lvl], "gold")
	if u.hero:
		sp += 1
		if hero_rank(u.lvl) != hero_rank(u.lvl - 1): emit("rank", {"id": u.id, "rank": hero_rank(u.lvl).n})
	if u.side == "A" and not u.hero and u.lvl in DB.data().trait_levels:
		var ch := tr_choices(u)
		if ch.size():
			if auto: give_tr(u, ch[rng.randi_range(0, ch.size() - 1)])
			else: pending_traits.append({"id": u.id, "options": ch})

# ------------------------------------------------------------------ the strike

## one company attacks another, with the counter-blow. opts: rush, wedge, trample, volley, fire
func attack(a: Unit, d: Unit, opts: Dictionary = {}) -> void:
	if not a.alive() or not d.alive(): return
	blow = [a.id, d.id]
	if Pursuit.catches(self, a, d):
		Pursuit.catch_up(self, a, d)
		return
	# woods: a hidden company's first blow is an ambush, and striking gives it away
	var up: bool = scenario != null and not a.ambush and scenario.surprises(a, hex_of(a))
	if scenario: scenario.on_attack(a, d)
	if scenario and scenario.meets(a, d): return
	var amb: bool = up or (concealed(a) and not a.ambush)
	if up:
		a.ambush = true
		log_chron("%s got up out of the grass." % chron_name(a), "good")
	elif amb:
		a.ambush = true
		log_chron("%s attacked from the woods." % a.name, "good")
	var ranged := HexMap.dist(a, d) > 1
	var ahp := a.hp
	var dhp := d.hp
	var pitch := a.pitch
	if pitch: opts = opts.duplicate(); opts.fire = true
	_attack(a, d, opts)
	a.pitch = false
	add_fat(a, 8 if ranged else 16)
	if not ranged: add_fat(d, 10 if d.alive() and a.hp < ahp else 6)
	var dealt := jround(dhp - maxf(0, d.hp))
	var took := jround(ahp - maxf(0, a.hp))
	var ab := "wedge-charged" if opts.get("wedge") else "trampled" if opts.get("trample") else "loosed a javelin storm at" if opts.get("volley") else "pinned down" if opts.get("pin") else "put the pikes to" if opts.get("shove") else "shield-rushed" if opts.get("rush") else ("loosed fire on" if ranged else "set fire to") if (opts.get("fire") or pitch) else "shot at" if ranged else "struck"
	var t := "%s %s %s for [b]%d[/b]" % [chron_name(a), ab, chron_name(d), dealt]
	if not d.alive(): t += ", and they were [b]destroyed[/b]"
	if took > 0: t += ". %s for [b]%d[/b]" % ["They shot back" if ranged else "They struck back", took]
	if not a.alive(): t += ", and %s were destroyed" % a.name
	log_chron(t + ".", ("bad" if d.side == "A" else "good") if not d.alive() else ("bad" if a.side == "A" else "good") if not a.alive() else ("" if a.side == "A" else "foe"))
	if amb: a.ambush = false
	a.revealed = true
	Bolting.settle(self)
	newly = {}

func _attack(a: Unit, d: Unit, opts: Dictionary) -> void:
	var a_hex := hex_of(a)
	var ranged := HexMap.dist(a_hex, hex_of(d)) > 1
	a.facing = HexMap.dir_to(a_hex, hex_of(d))
	emit("face", {"id": a.id, "facing": a.facing})
	# the defender turns to meet the attacker only once the blow has landed, so a flank attack gets the bonus the forecast showed
	var d_turn := -1 if ranged else HexMap.dir_to(hex_of(d), a_hex)
	var fc := forecast(a, d)
	if mode == "war": Fields.opened(self, a, d)
	_answer = answer(a, d, ranged, fc.a.flank)
	emit("clash", {"a": a.id, "d": d.id, "ranged": ranged})
	if opts.get("rush"): a.rush_now = true
	if opts.get("wedge"): a.wedge_now = true
	if opts.get("trample"): a.trample_now = true
	if opts.get("pin"): a.pin_now = true
	if opts.get("shove"): a.shove_now = true
	var ran := d.routed
	var ground: String = forecast(a, d).ground if not no_ground else ""
	if fc.vantage and can_counter(d, a, a_hex):
		_strike(d, a, true, ranged, a, d, d_turn, opts)
		_strike(a, d, false, ranged, a, d, d_turn, opts)
	else:
		_strike(a, d, false, ranged, a, d, d_turn, opts)
		if d.alive() and can_counter(d, a, a_hex): _strike(d, a, true, ranged, a, d, d_turn, opts)
	if d_turn >= 0 and d.alive(): d.facing = d_turn; emit("face", {"id": d.id, "facing": d.facing})
	a.rush_now = false; a.wedge_now = false; a.trample_now = false; a.pin_now = false; a.shove_now = false
	if opts.get("pin") and d.alive(): d.pinned = true; text(d, "Pinned", "warn")
	# a company ridden down, or destroyed by the general himself, leaves them time for one more
	var beaten := not d.alive() or (d.routed and not ran)
	if a.alive() and beaten and a.again != turn and (a.has_tr("ride") or (a.hero and a.side == "A" and has_skill("v3") and not d.alive())): a.second = true
	a.struck = true
	if opts.get("rush"): d.mor -= 10
	if opts.get("wedge"): d.mor -= 15
	# splash: the javelin storm falls around the target, the elephant tramples everything beside it
	if (opts.get("volley") or opts.get("trample")) and a.alive():
		var c0 := hex_of(d) if opts.get("volley") else hex_of(a)
		var k := 0.4 if opts.get("volley") else 0.3
		var hit: Array[Unit] = []
		for n in map.neighbors(c0):
			var o := unit_at(n)
			if o and o.alive() and o.side != a.side and o != d: hit.append(o)
		for o in hit:
			var dm := maxi(4, jround((a.last_dmg if a.last_dmg else 10) * k))
			apply_damage(o, dm, a)
			emit("hurt", {"id": o.id, "dmg": dm, "hp": o.hp, "why": "volley" if opts.get("volley") else "trample"})
		if hit.size(): text(a, "Javelin storm" if opts.get("volley") else "Trample", "warn")
	if a.d.has("charge"): a.charged = false
	var was := hex_of(d)
	Ground.settle(self, a, d, ground)
	if hex_of(d) != was: Rivals.drove(self, a, d, was)      # a blow that drives them off a marshal's men has saved him
	check_boss_phases()

var _answer := []                ## how hard the blow back is in the exchange going on
func _strike(x: Unit, y: Unit, is_counter: bool, ranged: bool, a: Unit, d: Unit, d_turn: int, opts: Dictionary) -> void:
	if not x.alive() or not y.alive(): return
	var r := calc(x, y, hex_of(x), ranged, is_counter)
	if is_counter: _answered(r, _answer)
	var dmg := jround(r.dmg * rng.randf_range(0.92, 1.08))
	var crit: bool = rng.randf() * 100 < r.crit
	if crit: dmg = jround(dmg * 1.6)
	if _wound(y): dmg = r.dmg
	if x == a and not is_counter:
		a.last_dmg = dmg
		if d_turn >= 0: d.facing = d_turn
	Company.feat(x, "dealt", dmg)
	if x.side == "A" and not first_blow:
		first_blow = true
		x.feats["first"] = 1
	if x.side == "A" and r.flank and not is_counter and flank_mom != turn:
		flank_mom = turn
		mom = mini(6, mom + 1)
		text(x, "+1 momentum", "crit")
	if not is_counter:
		Company.feat(y, "stood")
		if r.flank:
			Company.feat(x, "flank")
			Army.flanked(self, y)
			Foe.flanked(self, y)
			Plan.flanked(self, y)
	if not is_counter: Tablet.strikes(self, x, y, ranged, r.flank, dmg)
	apply_damage(y, dmg, x, r.flank, r.press)
	Rivals.struck(self, x, y, is_counter)
	if not is_counter and not ranged: y.sides |= 1 << HexMap.dir_to(hex_of(y), hex_of(x))
	if r.flank == 2 and y.alive(): shout(y, "rear")
	emit("strike", {"a": x.id, "d": y.id, "dmg": dmg, "crit": crit, "flank": r.flank, "press": r.press, "right": r.right, "guard": r.guard, "ranged": ranged, "counter": is_counter, "hp": y.hp, "killed": not y.alive(), "fire": bool(opts.get("fire", false)) and x == a and not is_counter})
	gain_xp(x, dmg * 0.45 * clampf(1 + (y.lvl - x.lvl) * 0.15, 0.5, 2) + (10 if x.side == "A" and y.boss else 0))
	if opts.get("fire") and x == a: ignite_hex(hex_of(y))

func attack_gate(a: Unit, g: Cell) -> void:
	# nobody hammers on a gate from inside without being heard
	if a.unseen: Climbers.seen(self, "struck")
	a.facing = HexMap.dir_to(hex_of(a), g)
	var hp0 := g.gate_hp
	if a.has_tr("sappers"): g.gate_hp -= jround(float(a.d.get("struct", 0.6)) * a.atk * 1.4 * 0.5)
	var k := float(a.d.get("struct", 0.6)) * (2.0 if a.side == "A" and has_skill("s3") else 1.0)
	var dmg := jround(a.atk * 1.4 * k)
	g.gate_hp -= dmg
	emit("gate", {"i": g.i, "hp": maxi(0, g.gate_hp), "by": a.id, "broken": g.gate_hp <= 0})
	if g.gate_hp <= 0:
		g.gate_hp = 0
		Company.feat(a, "gate")
		if scenario: scenario.on_gate(g)
	gain_xp(a, 15)
	add_fat(a, 10)
	log_chron("%s hit the gate for %d%s." % [chron_name(a), maxi(0, hp0 - maxi(0, g.gate_hp)), ". It broke" if g.gate_hp <= 0 else ""], "gold" if g.gate_hp <= 0 else "")

func ignite_hex(h: Cell) -> void:
	if not h or h.water() or h.t == "sand" or h.t == "mount": return
	if wx_wet():
		emit("cell_text", {"i": h.i, "text": "Too wet to burn"})
		return
	h.fire = 3
	emit("fire", {"i": h.i, "fire": 3})
	if lair.has(h.i): Plan.found(self)

func fire_tick(side: String) -> void:
	if side != "A": return
	for h in map.cells:
		if h.fire <= 0: continue
		h.fire -= 1
		emit("fire", {"i": h.i, "fire": h.fire})
		var u := unit_at(h)
		if u:
			apply_damage(u, 12, null)
			emit("hurt", {"id": u.id, "dmg": 12, "hp": u.hp, "why": "fire"})
		if h.fire > 0:
			for n in map.neighbors(h):
				if (n.t == "forest" or n.t == "farm" or n.t == "meadow") and not n.fire and rng.randf() < 0.3:
					n.fire = 3
					emit("fire", {"i": n.i, "fire": 3})

# ------------------------------------------------------------------ drawing up the line, before turn 1

const DRAW_CLEAR := 4            ## nobody starts closer to an enemy than this

## the player's own companies: allies choose their own ground
func _ours(u: Unit) -> bool: return u != null and u.alive() and u.side == "A" and not u.ally

## where the army may be drawn up: the ground the chapter gives it and one hex round it, short of the enemy.
## Worked out once, from the first positions, so it doesn't creep forward as companies are moved.
func draw_zone() -> Dictionary:
	if not _zone.is_empty(): return _zone
	for u in units:
		if not _ours(u): continue
		var h := hex_of(u)
		_zone[h.i] = true
		for n in map.neighbors(h):
			if n.edge or n.cost() >= 99 or n.t in ["gate", "river", "ford"]: continue
			var clear := true
			for e in units:
				if e.alive() and e.side == "B" and HexMap.dist(n, e) < DRAW_CLEAR: clear = false; break
			if clear: _zone[n.i] = true
	return _zone
var _zone: Dictionary = {}

func can_draw_up(u: Unit, h: Cell) -> bool:
	if turn_started or not _ours(u) or h == null or not draw_zone().has(h.i) or h == hex_of(u): return false
	if step_cost(u, h) >= 99: return false
	var o := unit_at(h)
	return o == null or (_ours(o) and step_cost(o, hex_of(u)) < 99)

## put a company on a hex of the zone, changing places with whoever stands there
func draw_up(u: Unit, h: Cell) -> bool:
	if not can_draw_up(u, h): return false
	var from := hex_of(u)
	var o := unit_at(h)
	occ.erase(from.i); occ.erase(h.i)
	u.q = h.q; u.r = h.r; occ[h.i] = u
	emit("place", {"id": u.id})
	if o:
		o.q = from.q; o.r = from.r; occ[from.i] = o
		emit("place", {"id": o.id})
	return true

# ------------------------------------------------------------------ turn flow

var turn_started := false        ## the first turn has begun: the line can't be redrawn

## call once the scenario has set up the field
func start() -> void:
	over = false
	KingSpear.settle(self)
	turn_started = true
	Plan.start(self)
	await start_turn("A")

func start_turn(side: String) -> void:
	turn_side = side
	_look_again()
	var hero := hero_of(side)
	var rad := cmd_radius() if side == "A" else 3
	# what we did to the other side lasts for their turn and no longer
	for u in units:
		if u.side != side: u.pinned = false; u.duped = false; u.taunt = 0
		u.sides = 0
	for u in side_units(side):
		if u.has_tr("terror"):
			for n in map.neighbors(hex_of(u)):
				var o := unit_at(n)
				if o and o.side != u.side and not o.hero and o.boss == "" and not o.routed: o.mor = maxf(minf(o.mor, 5), o.mor - 10); text(o, "Terror", "warn")
		u.acted = false; u.paid = -1; u.moved_now = false; u.charged = false; u.braced = false; u.buff_atk = 0; u.mv_buff = 0
		u.wall = false; u.firm = false; u.loose = false; u.close = false; u.ready = 0; u.away = false; u.second = false; u.struck = false
		if u.bolt == 1 and side == "A": u.bolt = 2; u.wild = turn; u.acted = true; text(u, "Out of hand", "warn")
		u.ambush = side == "A" and has_skill("s4") and hex_of(u).t == "forest"
		u.start_in_rad = hero != null and HexMap.dist(u, hero) <= rad
		for k in u.cd.keys():
			if u.cd[k] > 0: u.cd[k] -= 1
		if u.def_buff_t > 0:
			u.def_buff_t -= 1
			if not u.def_buff_t: u.def_buff = 0
		u.lift(8 + (10 if u.start_in_rad and not u.hero else 0))
		var h := hex_of(u)
		var heal: int = (scenario.cell_heal(u, h) if scenario else h.heal()) + (10 if side == "A" and has_skill("s2") and u.start_in_rad else 0)
		_depth_turn(u)
		if heal and u.hp < u.maxhp:
			var v := mini(heal, int(u.maxhp - u.hp))
			u.hp += v
			emit("heal", {"id": u.id, "v": v, "hp": u.hp})
		if u.routed and u.mor >= (25 if u.has_tr("rally") else 40) and not Fields.is_broken(self, u):
			u.routed = false
			emit("rally", {"id": u.id}); Rivals.rallied(self, u)
		if u.boss and "favor" in DB.boss(u.boss).abil and h.t == "temple" and u.hp < u.maxhp:
			var v2 := mini(15, int(u.maxhp - u.hp))
			u.hp += v2
			emit("heal", {"id": u.id, "v": v2, "hp": u.hp, "why": "Aphrodite's favour"})
	fire_tick(side)
	if side == "A":
		cp_max = cp_max_now(); cp = cp_max; phase = "player"
		if mode == "war": Fields.turn(self, "A")
		dawn = mode == "war"
		Rivals.turn(self, side)
		Captains.turn(self)
		if scenario: await scenario.on_turn(turn, "A")
		dawn = false
		if over or check_end(): return
		emit("turn", {"side": "A", "n": turn})
		await routed_flee("A")
	else:
		phase = "enemy"
		if scenario:
			Roads.turn(scenario, turn, "B")
			if mode == "war": Fields.turn(self, "B")
			await scenario.on_turn(turn, "B")
		if over: return
		emit("turn", {"side": "B", "n": turn, "name": scenario.enemy_name() if scenario else "The enemy moves"})
		run_boss_queue()
		await _open_his_turn()
		if over or check_end(): return
		await run_ai("B")
		if over or check_end(): return
		if mode == "war":
			FreeTowns.answer(scenario as War, "B")
			Fields.turn_over(self, "B")
			if await _settled(): return
			await WarPursuit.his(self)
			await _breath()
			if over or check_end(): return
		if scenario: scenario.his_done()
		if over or check_end(): return
		KingSpear.foe_holds(self)
		Army.stood(self, "B")
		Foe.done(self)
		Army.falter(self)
		if check_end(): return
		if scenario and scenario.turn_done() == "win": _finish(true, ""); return
		Plan.finish(self)
		turn += 1
		await _breath()
		await start_turn("A")

func _depth_turn(u: Unit) -> void:
	var c := in_contact(u)
	u.fat = maxf(0, u.fat - (8 if c else 24) - (10 if hex_of(u).heal() else 0))
	if fat_state(u) == 2: u.mor -= 4
	if u.has_tr("medic") and u.hp < u.maxhp:
		var v := mini(8, int(u.maxhp - u.hp))
		u.hp += v
		emit("heal", {"id": u.id, "v": v, "hp": u.hp})
	if u.side == "A" and not c and has_skill("t7") and u.hp < u.maxhp:
		var v := mini(6, int(u.maxhp - u.hp))
		u.hp += v
		emit("heal", {"id": u.id, "v": v, "hp": u.hp})
	Breath.take(self, u)
	if u.has_tr("rally"): u.lift(6)
	if u.nature() == "loved": u.lift(5)
	if u.side == "A": u.revealed = false

func routed_flee(side: String) -> void:
	for u in side_units(side):
		if not u.routed: continue
		if side == "B": await _breath()
		if Fields.is_broken(self, u): Fields.flee(self, u); continue
		var rg := move_range(u)
		var best: Cell = null
		var bs := -1e9
		var foes := _foes_of(side)
		for k in rg:
			var v: Dictionary = rg[k]
			var mn := 99
			for f in foes: mn = mini(mn, HexMap.dist(v.h, f))
			if mn > bs: bs = mn; best = v.h
		if best and best != hex_of(u): move_unit(u, best, rg)
		u.acted = true

func _foes_of(side: String) -> Array[Unit]:
	var out: Array[Unit] = []
	for o in units:
		if o.alive() and o.side != side and not (o.unseen and side == "B"): out.append(o)
	return out

## The screen sets this to a coroutine that waits for the next picture when the thinking has gone on long enough,
## so a whole side's turn never holds the game still. Unset (tests, the bot) everything runs straight through.
var breathe := Callable()

func _breath() -> void:
	if breathe.is_valid(): await breathe.call()

## the player is done: companies with standing orders act, then the enemy moves, then the next turn begins
func end_player_turn() -> void:
	follow = {}
	_look_again()
	if Pursuit.on(self) and not over:
		# the turn after the break is the last one. Nobody chose: they are let go
		if Pursuit.asking(self): Pursuit.choose(self, "go")
		else: Pursuit.finish(self)
		return
	if phase != "player" or over: return
	if scenario: scenario.turn_ending()
	if mode == "war":
		Fall.let_be(scenario as War)
		Counsel.let_be(scenario as War)
		# the free turn after a break in War ends with this one. Nobody chose: they are let go
		while WarPursuit.asking(self) or WarPursuit.running(self):
			if WarPursuit.asking(self): WarPursuit.choose(self, "go")
			else: WarPursuit.done(self)
			if check_end(): return
	# the marshal on the wing goes first, as his lines said he would
	if Rivals.on(self) and await Rivals.move(self): return
	if mode == "war":
		await Counsel.marches(scenario as War, breathe.is_valid())
		if check_end(): return
	await compute_intent_slowly(func() -> bool: return false)
	var pend: Array[Unit] = []
	for u in side_units("A"):
		if u.paid >= 0: u.acted = true
		elif not u.acted and not u.hero and not u.king and not u.routed and not u.unseen and u.wing == "": pend.append(u)
	if pend.size():
		# what the screen showed they would do is what they do
		await Standing.plan_slowly(self)
		var going := Standing.plan(self)
		# in the order they were thought of, so that nobody finds another still standing where he was to stop
		var after := pend.filter(func(u: Unit) -> bool: return not going.has(u.id))
		pend.assign(going.keys().map(func(id: int) -> Unit: return unit_by_id(id)) + after)
		phase = "drill"
		emit("banner", {"text": "Standing orders", "sub": "%d compan%s on standing orders" % [pend.size(), "ies" if pend.size() > 1 else "y"]})
		for u in pend:
			if over: break
			if not u.alive() or (mode == "war" and WarPursuit.owed(self, u)): continue
			await _breath()
			if Standing.rules(self, u): await Standing.act(self, u, going.get(u.id, {}), true)
			else: await ai_unit(u, "hold" if KingSpear.holds(self, u) or Army.holds(self, u) else u.order, -1, true)
			if mode == "war":
				if await _settled(): return
			elif Army.on(self) and check_end(): return
	if mode == "war" and not over:
		# an army of his that breaks as our turn ends is ours to go after before he moves. While it runs nobody has the turn
		phase = "drill"
		FreeTowns.answer(scenario as War, "A")
		if await _settled(): return
		Fields.turn_over(self, "A")
		if await _settled(): return
		phase = "player"
		if check_end() or WarPursuit.asking(self): return
	mom = mini(6, mom + cp); cp = 0
	if not over: Army.stood(self, "A"); Army.falter(self)
	if over or check_end(): return
	await _breath()
	await start_turn("B")

## a garrison that outnumbers what's left of the attack two to one comes out to finish it
func _sallies(side: String) -> bool:
	if mode == "war" or turn <= 8: return false
	var mine := 0.0
	var theirs := 0.0
	for u in units:
		if not u.alive() or u.routed: continue
		if u.side == side: mine += u.hp
		else: theirs += u.hp
	return theirs * 2.0 < mine

## how a company goes about its turn when nobody has told it anything
func _habit(u: Unit, sally: bool) -> String:
	return u.ai if u.ai != "" else "guard" if u.guard and not sally else "skirmish" if (u.cls == "missile" or u.cls == "skirm") else "advance"

## check_end on his turn, and while ours go by their standing orders: an army that has just broken runs before anything else
## happens
func _settled() -> bool:
	if check_end(): return true
	if fleeing.is_empty(): return false
	await Fields.run_off(self)
	return over or check_end()

func run_ai(side: String) -> void:
	await routed_flee(side)
	var list: Array[Unit] = []
	for u in side_units(side):
		if not u.routed: list.append(u)
	var sally := _sallies(side)
	if sally and not sallied.get(side, false):
		sallied[side] = true
		var walls: bool = side == "B" and scenario != null and scenario.id() in ["lily", "byrsa"]
		emit("banner", {"text": "The garrison sallies" if walls else "They're all coming" if side == "B" else "Everybody goes at them",
			"sub": "They've seen the attack falter" if walls else "They're twice what you have left, and they know it" if side == "B" else "You're twice what they have left",
			"kind": "red" if side == "B" else "gold"})
	# missiles and engines shoot first, the general goes last
	var keyed := []
	for i in list.size():
		var u := list[i]
		keyed.append([(1 if u.boss else 0), (-1 if (u.cls == "missile" or u.cls == "siege") else 1), i, u])
	keyed.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and (x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]))))
	var told: Array[Unit] = []
	if scenario and side == "B": told = scenario.his_order(list)
	if told.size(): keyed = told.map(func(u: Unit) -> Array: return [0, 0, 0, u])
	for row in keyed:
		var u: Unit = row[3]
		await _breath()
		if over: return
		if not u.alive(): continue
		if _wary(u): await _threats_slowly(u); await _breath()
		if u.bolt == 1: u.bolt = 2; u.wild = turn; u.acted = true; continue
		if u.duped or Plan.caught(self, u): u.acted = true; continue
		if scenario and scenario.goes_alone(u):
			scenario.own_turn(u)
			if await _settled(): return
			continue
		if u.boss: boss_turn(u)
		var beh := _habit(u, sally)
		_order = Plan.order(self, u)
		if _order.size(): beh = _order.beh
		var held := u.boss != "" and not boss_commits(u)
		if held and scenario.boss_holds(): await ai_unit(u, "hold", -1, true)
		elif held: hang_back(u)
		else: await ai_unit(u, beh, -1, true)
		_order = {}
		if Foe.on(self):
			if check_end(): return
			continue
		if u.boss and not held and u.alive() and "twice" in DB.boss(u.boss).abil and not over:
			u.acted = false
			await ai_unit(u, "advance", int(floor(u.mv / 2.0)), true)
		if mode == "war": await _breath()
		if await _settled(): return
	if side != "B": return
	await _breath()
	if Foe.on(self): Foe.close(self)
	else: KingSpear.foe_spends(self, list)

func check_end() -> bool:
	if over or Pursuit.on(self): return true
	Bolting.settle(self)
	if over: return true
	if mode == "war": Fields.settle(self)
	Plan.watch(self)
	Army.note(self)
	var hero := hero_of("A")
	# in War a general carried off comes back; the war's own rules say when it is lost
	if not hero and mode != "war":
		_finish(false, "%s is down." % hero_name)
		return true
	var r: String = scenario.check() if scenario else ""
	if r == "win": _finish(true, ""); return true
	if Army.on(self):
		if r == "lose": _finish(false, scenario.lose_text()); return true
		r = Army.verdict(self)
		if r == "": blow = []; return false
		Army.break_up(self, "B" if r == "win" else "A")
		return true
	# no fighting company left beside Menon: the army is broken, and he can't take the field alone
	if mode != "war" and turn_side != "" and not _army_stands():
		_finish(false, "The army is broken. %s can't hold the field alone." % hero_name)
		return true
	if r == "lose": _finish(false, scenario.lose_text()); return true
	return false

func _army_stands() -> bool:
	for u in side_units("A"):
		if not u.hero and not u.king and not u.routed and u.cls != "siege": return true
	return false

func _finish(win: bool, txt: String) -> void:
	over = true; won = win; end_text = txt; phase = "idle"
	emit("end", {"win": win, "text": txt})

# ------------------------------------------------------------------ the generals

func check_boss_phases() -> void:
	for b in units:
		if b.boss == "" or not b.alive() or _wound(b): continue
		var fr := b.hp / b.maxhp
		# one heavy blow can carry a general through both thresholds; he then goes through both phases
		if b.ph == 0 and fr < 0.6: b.ph = 1; boss_queue.append([b, 1])
		if b.ph == 1 and fr < 0.35: b.ph = 2; boss_queue.append([b, 2])

func run_boss_queue() -> void:
	while boss_queue.size():
		var q: Array = boss_queue.pop_front()
		var b: Unit = q[0]
		var ph: int = q[1]
		if not b.alive(): continue
		if scenario: scenario.on_boss_phase(b, ph)
		if Foe.on(self):
			emit("boss_phase", {"id": b.id, "ph": ph})
			continue
		var ab: Array = DB.boss(b.boss).abil
		if ph == 1 and "oath" in ab:
			for o in units:
				if o.alive() and o.side == b.side and HexMap.dist(o, b) <= 2:
					o.def_buff = 1.3; o.def_buff_t = 2; text(o, "Shield oath", "warn")
		if ph == 1 and "fire" in ab:
			var foes := side_units("A")
			for f in foes.slice(0, 4):
				for n in map.neighbors(hex_of(f)):
					if n.t in ["forest", "farm", "meadow", "plain"] and rng.randf() < 0.35: ignite_hex(n)
		if ph == 2 and ("reserves" in ab or "ships" in ab) and scenario: scenario.reserves(b)
		if ph >= 1 and "whip" in ab:
			for o in units:
				if o.alive() and o.side == b.side and o.cls == "chariot": o.mv_buff = 4
		emit("boss_phase", {"id": b.id, "ph": ph})

## A story general commands from behind his line: he holds his ground (striking only what comes to him)
## until he is wounded, his army is close to breaking, or the chapter has a reason of its own.
## Reaching him early means breaking his line first. War's generals are the player's equals and always fight.
## has this general left his place behind the line (read only: boss_commits decides it on his turn)
func boss_out(u: Unit) -> bool:
	if mode == "war" or scenario == null or u.side == "A": return true
	return bool(scenario.state.get("out_%d" % u.id, false))

## A waiting general keeps out of reach: if anything could strike him next turn he falls back toward
## where he began, behind his line; otherwise he stands, and strikes only what is already in reach.
func hang_back(u: Unit) -> void:
	var key := "home_%d" % u.id
	if not scenario.state.has(key): scenario.state[key] = hex_of(u).i
	var home: Cell = map.cells[int(scenario.state[key])]
	var here := hex_of(u)
	if threat_at(u, here) == 0 and not falling.has(here.i):
		ai_unit(u, "hold")
		return
	var rg := move_range(u)
	var best := here
	var bs := threat_at(u, here) * 100.0 + HexMap.dist(here, home) + peril(u, here) * 4.0
	for k in rg:
		var h: Cell = rg[k].h
		if unit_at(h) and h != here: continue
		var sc := threat_at(u, h) * 100.0 + HexMap.dist(h, home) + peril(u, h) * 4.0
		if sc < bs: bs = sc; best = h
	if best != here: move_unit(u, best, rg)
	u.acted = true

const LOW := 35              ## with less than this left in his army a general comes on himself

## what would bring him out now, or ""
func _why_out(u: Unit) -> String:
	return "hurt" if u.ph >= 1 else "own" if scenario.comes_down() else "low" if Army.on(self) and Army.morale(self, "B") < LOW else ""

func boss_commits(u: Unit) -> bool:
	if mode == "war" or scenario == null or u.side == "A": return true
	var key := "out_%d" % u.id
	if scenario.state.get(key, false): return true
	var why := _why_out(u)
	if why == "": return false
	scenario.state[key] = true
	emit("banner", {"text": "%s rides out" % u.name if u.cls in ["cav", "lcav", "chariot", "ele"] else "%s comes on" % u.name,
		"sub": {"hurt": "Wounded, and angry", "low": "His line is breaking, so he comes himself", "own": "There's nothing left behind him to guard"}[why], "kind": "red"})
	log_chron("%s left his place behind the line and came on." % u.name, "bad")
	var lines: Array = scenario.commit_line(u)
	if lines.size(): emit("say", {"lines": lines})
	return true

func boss_turn(b: Unit) -> void:
	run_boss_queue()
	if Foe.on(self) or (mode == "war" and Peace.truce(scenario)): return
	var ab: Array = DB.boss(b.boss).abil
	b.bt += 1
	if "storm" in ab and b.bt % 2 == 0:
		var hits: Array[Unit] = []
		for o in units:
			if o.alive() and o.side != b.side and HexMap.dist(o, b) <= 2: hits.append(o)
		if hits.size():
			emit("banner", {"text": "Javelin storm", "kind": "red"})
			for h in hits:
				var dm := 11 + rng.randi_range(0, 4)
				apply_damage(h, dm, b)
				emit("hurt", {"id": h.id, "dmg": dm, "hp": h.hp, "why": "storm", "by": b.id})
	if "rocks" in ab and b.bt % 2 == 1:
		var hits2: Array[Unit] = []
		for o in units:
			if o.alive() and o.side != b.side and HexMap.dist(o, b) <= 3 and hits2.size() < 3: hits2.append(o)
		if hits2.size():
			emit("banner", {"text": "Stones from the walls", "kind": "red"})
			for h in hits2:
				apply_damage(h, 12, b)
				emit("hurt", {"id": h.id, "dmg": 12, "hp": h.hp, "why": "rocks", "by": b.id})
	if "stampede" in ab and b.ph >= 1 and not b.stamped:
		b.stamped = true
		emit("banner", {"text": "Stampede!", "kind": "red"})
		for o in units:
			if o.alive() and o.side == b.side and o.cls == "ele": o.buff_atk = 1.5; o.mv_buff = 4

# ------------------------------------------------------------------ the brain shared by the enemy and standing orders

## what this company stands to lose on a hex where stones are about to come down
func peril(u: Unit, h: Cell) -> float:
	var n: float = falling.get(h.i, 0.0)
	return n * 3.0 if n >= u.hp else n

## will he look at where ours could strike before he makes up his mind (then that is worked out first, by itself)
func _wary(u: Unit) -> bool: return u.alive() and not u.routed and (u.boss != "" or u.cls in ["missile", "skirm", "siege", "lcav"])

## how many enemy companies could strike a hex next turn
func threat_at(u: Unit, h: Cell) -> int: return threats(u).get(h.i, 0)

## the same for every hex at once: cell index -> how many. Whoever asks about a lot of hexes asks for this and looks them up
func threats(u: Unit) -> Dictionary:
	var foes := _threatens(u)
	var key := u.side + "|"
	for o in foes: key += "%d:%d,%d%s;" % [o.id, o.q, o.r, "p" if o.pinned else ""]
	if _threat_key != key:
		_threat_key = key
		_threat_map = _threats_now(u, foes)
	return _threat_map

## What the last man saw is forgotten after every order and at the turn of the sides. It is kept by where the other side stands
## and by nothing else, so a battle that had just been loaded could think again and settle on something different
func _look_again() -> void: _threat_key = ""

func _threatens(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for o in units:
		if o.alive() and o.side != u.side and not o.routed and not o.duped and not o.unseen and o.bolt != 1 and o.ai != "watch" and not (o.side == "N" and u.side != "N" and o.ai == "hold"): out.append(o)
	return out

## everything that says who could strike where, and nothing else: where everybody stands, how far these can go, fires and
## gates. Not the blows already struck or what he plans, or it would be counted afresh for every man of his who thinks
func _reach_now(foes: Array[Unit]) -> int:
	var h := _ground_now()
	for f in foes: h = h * 31 + _stands_now(f)
	return h

func _stands_now(f: Unit) -> int: return hash([f.id, f.q, f.r, f.mv, f.mv_buff, f.pinned, f.away, f.charging, f.start_in_rad, f.rng, f.lvl])

func _ground_now() -> int:
	var h := hash([turn, weather, has_skill("s1"), foe.get("shut", -1), scenario.shut() if scenario else -1, lair.keys()])
	if mode == "war": h = h * 31 + (scenario as War).going()
	for i: int in occ:
		var o: Unit = occ[i]
		if o == null: continue
		var x := hash([i, o.id, o.side, o.routed, o.unseen])
		# (in War they are added up, so that it doesn't matter in what order they came there)
		h = h + x if mode == "war" else h * 31 + x
	for c in map.cells: if c.fire > 0 or c.gate_side != "": h = h * 31 + hash([c.i, c.fire, c.gate_side, c.gate_hp])
	return h

## the two sides ask in turn, so each has its own kept for as long as nobody has moved
func _threats_now(u: Unit, foes: Array[Unit]) -> Dictionary:
	var now := _reach_now(foes)
	var had: Array = _threats.get(u.side, [0, {}])
	if had[0] == now: return had[1]
	var m := {}
	var ground := _ground_now()
	for f in foes: _count_reach(f, m, ground)
	_threats[u.side] = [now, m]
	return m

## the same with room for the screen to draw between them, for whoever will ask next. Dropped if somebody moved meanwhile
func _threats_slowly(u: Unit) -> void:
	var foes := _threatens(u)
	var now := _reach_now(foes)
	if _threats.get(u.side, [0, {}])[0] == now: return
	var m := {}
	var ground := _ground_now()
	for f in foes:
		_count_reach(f, m, ground)
		await _breath()
	if _reach_now(_threatens(u)) == now: _threats[u.side] = [now, m]

## adds one to every hex this company could strike. In War what it could strike is kept for as long as the ground is the
## same: each man of his who thinks may know of others of ours, since some are hidden from him, and only the adding up differs
func _count_reach(f: Unit, m: Dictionary, ground: int) -> void:
	var now := hash([ground, _stands_now(f)])
	var had: Array = _strikes.get(f.id, [0, {}])
	if had[0] != now or mode != "war": had = [now, _could_strike(f)]; _strikes[f.id] = had
	for i in had[1]: m[i] = m.get(i, 0) + 1

func _could_strike(f: Unit) -> Dictionary:
	var seen := {}
	var rg: Dictionary = {hex_of(f).i: {"h": hex_of(f)}} if f.cls == "siege" else move_range(f)
	var mx := f.rng.y + (1 if f.rng.y > 1 else 0)
	if mx <= 1:
		for k in rg: for x in map.neighbors(rg[k].h): seen[x.i] = true
	else:
		# outward from everywhere he could stand, a hex at a time
		var rim: Array[Cell] = []
		for k in rg: seen[k] = true; rim.append(rg[k].h)
		for step in mx:
			var next: Array[Cell] = []
			for c in rim: for x in map.neighbors(c): if not seen.has(x.i): seen[x.i] = true; next.append(x)
			rim = next
	return seen

## a first blow is worth more where others of the same side can follow it in from other sides this turn
func _opens(u: Unit, t: Unit, fc: Dictionary) -> float:
	if fc.ranged or t.sides or t.routed or t.wall or t.loose or not (Army.on(self) or Fields.fights(self, t)) or fc.kill_p > 0.5: return 0.0
	var room := 0
	for n in map.neighbors(hex_of(t)): if n.cost() < 99 and (unit_at(n) == null or unit_at(n).side == u.side): room += 1
	var more := 0
	for o in units:
		if o.side == u.side and o != u and o.alive() and not (o.acted and turn_side == u.side) and not o.routed and o.rng.x <= 1 and o.cls != "siege" and o.boss == "" and not o.hero and HexMap.dist(o, t) <= 1 + o.mv / 2: more += 1
	return OPENS * clampi(mini(room - 1, more), 0, 2)

func ai_extra(u: Unit, h: Cell, t: Unit, fc: Dictionary) -> float:
	var s := 0.0
	if u.boss or u.hero: return s
	var n_e := 0
	var n_f := 0
	for n in map.neighbors(h):
		var o := unit_at(n)
		if not o or o == u: continue
		if o.side != u.side and not o.routed: n_e += 1
		elif o.side == u.side: n_f += 1
	if not fc.ranged:
		if n_e >= 2 and n_f == 0: s -= 9 * (n_e - 1)
		if n_e >= 3: s -= 6
	if fc.die_p: s -= fc.die_p * 60
	# the commander's head is worth a great deal
	if t.hero and t.side == "A":
		var hits: float = intent.hits.get(t.id, 0)
		if t.hp <= fc.a.dmg * 1.08 + hits * 0.5: s += clampf(30 * diff - 14, 4, 24) * AI_TUNE.hunt
	if t.king: s += 6 + fc.kill_p * 40
	if fat_state(u) == 2 and not fc.ranged: s -= 8
	return s

var _order := {}              ## what the plan wants of the company that is thinking (Plan.order)
var going_alone := false      ## is the company that is thinking one of ours on "advance" in War (Standing)
var wing_plan := []            ## what RivalMind.plan last worked out, in the same shape
var standing := []            ## what Standing.plan last worked out: [the field it was for, {unit id: {go, strike}}]
var _only: Unit = null        ## a challenged company thinks of nobody but the man who called it out

var shun := {}                ## hexes our companies on standing orders keep off (the bot sets it when it has read a plan)

## where this company would go and whom it would strike there. Null when it has nobody to think of
func ai_pick(u: Unit, beh: String, mv_ov: int = -1):
	for how: String in ["taunt", "drawn", "plain"]:
		var x := _pose(u, how, beh)
		if x.is_empty(): continue
		var r = _ai_pick(u, x.beh, mv_ov)
		if _unpose_thought(u, x, r): return r
	return null

## the same with room for the screen to draw while a long one goes on. Everything a thought needs out of the way is put
## back for every picture in between
func _ai_pick_slowly(u: Unit, beh: String, mv_ov: int):
	for how: String in ["taunt", "drawn", "plain"]:
		var x := _pose(u, how, beh)
		if x.is_empty(): continue
		if u.cls == "missile" or (x.beh == "skirmish" and u.cls != "siege"):
			# he'll ask who could strike where, and of these foes only: that is most of a skirmisher's thought
			var foes := _threatens(u)
			var now := _reach_now(foes)
			if _threats.get(u.side, [0, {}])[0] != now:
				var ground := _ground_now()
				var m := {}
				for f in foes:
					_count_reach(f, m, ground)
					_unpose_thought(u, x, null)
					await _breath()
					x = _pose(u, how, beh)
				_threats[u.side] = [now, m]
		var c := _thought(u, x.beh, mv_ov)
		while c.size() and c.at < c.keys.size():
			_unpose_thought(u, x, null)
			await _breath()
			x = _pose(u, how, beh)
			_weigh(c, THOUGHT)
		var r = _made_up(c)
		if _unpose_thought(u, x, r): return r
	return null

const THOUGHT := 9            ## blows he weighs between one picture and the next

## what has to stand differently while a company thinks: a challenged one sees only the man who called it out, one that
## somebody jumped down beside only him, and his see nothing of companies hidden in the woods. {} when that isn't the case
func _pose(u: Unit, how: String, beh: String) -> Dictionary:
	var x := {"how": how, "beh": "advance" if how != "plain" else beh, "order": _order, "hid": {}}
	if how == "taunt":
		if not u.taunt: return {}
		var t := unit_by_id(u.taunt)
		if t == null or not t.alive(): return {}
		_only = t
		_order = {}
	elif how == "drawn":
		_only = scenario.draws(u) if scenario else null
		if _only == null: return {}
	elif u.side != "A":
		# woods: the enemy can't pick out companies hidden more than two hexes away
		var hid: Array[Unit] = []
		var seen_any := false
		for o in units:
			if not o.alive() or o.side == u.side: continue
			if concealed(o) and HexMap.dist(o, u) > 2: hid.append(o)
			else: seen_any = true
		if seen_any: for o in hid: x.hid[o] = o.hp; o.hp = 0
	return x

## everything back where it was. True when `r` settles it and nothing further is asked
func _unpose_thought(u: Unit, x: Dictionary, r) -> bool:
	_only = null
	_order = x.order
	for o: Unit in x.hid: o.hp = x.hid[o]
	if x.how == "taunt": return r != null and r.best != null and r.best.has("t")
	if x.hid.size() and r:
		var fo: Array[Unit] = []
		for o in units: if o.alive() and o.side != u.side and not x.hid.has(o): fo.append(o)
		r.foes = fo
	return true

func _ai_pick(u: Unit, beh: String, mv_ov: int):
	var c := _thought(u, beh, mv_ov)
	_weigh(c)
	return _made_up(c)

## a company's thought, begun: where it can go, whom it knows of and what draws it. {} when there's nobody
func _thought(u: Unit, beh: String, mv_ov: int) -> Dictionary:
	var my_hex := hex_of(u)
	var siege := u.cls == "siege"
	var here := {my_hex.i: {"c": 0, "prev": null, "h": my_hex}}
	var rg: Dictionary = here if (beh == "hold" or siege) else move_range(u, mv_ov)
	var hero := hero_of(u.side)
	var foes := _foes_of(u.side)
	# the player's standing orders don't start a fight with a company that is only watching
	if u.side == "A":
		var keep: Array[Unit] = []
		for f in foes: if f.ai != "watch" and not (scenario and scenario.spares(f)) and (not going_alone or Standing.may_strike(self, "advance" if u.wing == "" else "his", f)): keep.append(f)
		foes = keep
	if _only: foes = [_only] as Array[Unit]
	if foes.is_empty(): return {}
	var nearest := 99
	for f in foes: nearest = mini(nearest, HexMap.dist(my_hex, f))
	if beh == "guard" and nearest > (u.guard if u.guard else 4): return {}
	var side_n := side_units(u.side).size()
	var camps := Army.pulls(self, u)
	if scenario:
		var own: Dictionary = scenario.pulls(u)
		for i: int in own: camps[i] = camps.get(i, 0.0) + own[i]
	var near_enough := Plan.rein(self, _order, rg)
	var hot: Dictionary = threats(u) if u.cls == "missile" or (beh == "skirmish" and not siege) else {}
	return {"u": u, "beh": beh, "keys": near_enough.keys(), "at": 0, "best": null, "bs": -1e9, "side_n": side_n, "camps": camps, "hot": hot,
		"rg": rg, "my_hex": my_hex, "siege": siege, "hero": hero, "foes": foes}

## weigh it, from where it was left off: all of it, or about `most` blows
func _weigh(c: Dictionary, most := 1 << 30) -> void:
	if c.is_empty(): return
	var u: Unit = c.u
	var beh: String = c.beh
	var my_hex: Cell = c.my_hex
	var siege: bool = c.siege
	var hero: Unit = c.hero
	var foes: Array[Unit] = c.foes
	var rg: Dictionary = c.rg
	var camps: Dictionary = c.camps
	var hot: Dictionary = c.hot
	var side_n: int = c.side_n
	var best = c.best
	var bs: float = c.bs
	var keys: Array = c.keys
	var done := 0
	while c.at < keys.size() and done < most:
		var k: int = keys[c.at]
		c.at += 1
		done += 1
		if shun.size() and u.side == "A" and shun.has(k) and k != my_hex.i: continue
		var h: Cell = rg[k].h
		if beh == "follow" and hero and HexMap.dist(h, hero) > cmd_radius() + 1 and h != my_hex: continue
		var danger := 0.0
		if beh == "skirmish" or u.cls == "missile" or siege:
			for f in foes:
				if HexMap.dist(h, f) <= 1: danger += 40
			if not siege:
				danger += hot.get(h.i, 0) * (13.0 if u.side == "A" else 0.0 if (u.boss or turn > 14 or side_n <= 4) else AI_TUNE.threatB)
		var tdef: float = terr_def(h, u) * 25 + (ground_of(u, h).d - 1) * 40 - peril(u, h) * (3.0 if u.side == "A" else 1.5) + KingSpear.pull(self, u, h) + camps.get(h.i, 0.0)
		for t in targets_from(u, h, foes):
			var fc := forecast(u, t, h)
			done += 2
			var friends := 0
			if not fc.ranged:
				for n in map.neighbors(h):
					var o := unit_at(n)
					if o and o != u and o.side == u.side: friends += 1
			var s: float = fc.a.dmg * ((1.15 if u.side == "A" else 0.7) if t.boss else 1.0) + fc.kill_p * 70 + ((6 if fc.ranged else 14) if t.hero else 0) \
				+ (12 if u.side == "B" and int(spear.get("i", -1)) == hex_of(t).i else 0) + (8 if t.cls == "siege" or t.cls == "missile" else 0) - (fc.c.dmg * 0.8 if fc.c else 0.0) + tdef - danger + fc.a.flank * 8 \
				+ (1 - t.hp / t.maxhp) * 12 + friends * 3
			s += _opens(u, t, fc) + ai_extra(u, h, t, fc) + Army.worth(self, u, t, fc) + (Rivals.worth(self, u, t, fc) if auto and u.side == "A" else 0.0) + Bolting.worth(self, u, t, h, fc)
			if u.hero and u.side == "A" and u.hp < u.maxhp * 0.35: s -= 60
			if s > bs: bs = s; best = {"h": h, "t": t}
		if siege or u.cls == "missile" or u.d.has("struct") or _order.get("cuts", false):
			for g in struct_targets(u, h):
				var s2: float = (60 if siege else 30) + tdef - danger
				if s2 > bs: bs = s2; best = {"h": h, "gate": g}
	c.best = best
	c.bs = bs

## and what came of it
func _made_up(c: Dictionary):
	if c.is_empty(): return null
	return {"best": c.best, "rg": c.rg, "my_hex": c.my_hex, "siege": c.siege, "hero": c.hero, "foes": c.foes}

func ai_withdraw(u: Unit, P: Dictionary) -> bool:
	if u.boss or u.hero or u.king or u.cls == "siege" or (u.side == "A" and not u.ally): return false
	if Breath.on(self, u): return Breath.pull_out(self, u, P)
	if u.guard: return false
	if not AI_TUNE.withdraw or u.hp > u.maxhp * 0.28 or P.rg.size() < 2: return false
	if P.best and P.best.has("t"):
		var f := forecast(u, P.best.t, P.best.h)
		if f.kill_p > 0.5: return false
	if rng.randf() < 0.35: return false
	var bh: Cell = P.my_hex
	var bs := -1e9
	for k in P.rg:
		var vh: Cell = P.rg[k].h
		var nf := 0
		for n in map.neighbors(vh):
			var o := unit_at(n)
			if o and o.side == u.side and o != u: nf += 1
		var s := mini(nearest_dist(vh, P.foes), 5) * 3 + (6 if vh.heal() else 0) + terr_def(vh, u) * 10 + nf * 1.5
		if s > bs: bs = s; bh = vh
	if bh == P.my_hex: return false
	move_unit(u, bh, P.rg)
	text(u, "Falls back", "warn")
	log_chron("%s fell back, badly hurt." % chron_name(u), "foe")
	return true

func nearest_dist(h, list: Array) -> int:
	var m := 99
	for f in list: m = mini(m, HexMap.dist(h, f))
	return m

## one company's turn by its own lights. `slow` takes a breath between its thinking, its march and its blow, and is for
## whoever awaits it: without it the whole of it happens at once
func ai_unit(u: Unit, beh: String, mv_ov: int = -1, slow := false) -> void:
	slow = slow and breathe.is_valid()
	# skirmishers on standing orders keep out of reach
	if phase == "drill" and u.side == "A" and not u.ally and (u.cls == "missile" or u.cls == "skirm") and beh == "advance": beh = "skirmish"
	if not u.alive() or u.routed: return
	u.acted = true
	# a company that is watching (Bomilcar's wing at Tunis) neither moves nor strikes until the scenario says so
	if beh == "watch": return
	if stepped_back.get(u.id, 0) == turn: return
	if (phase != "drill" or u.side != "A") and _step_through(u): mv_ov = 0
	if slow: await _breath()
	var P = await _ai_pick_slowly(u, beh, mv_ov) if slow else ai_pick(u, beh, mv_ov)
	if not P: return
	if slow: await _breath()
	if slow and Breath.worn(self, u): await _threats_slowly(u); await _breath()
	var told := _order
	if told.get("quiet", false): P.best = null
	if not told.has("quiet") and ai_withdraw(u, P): return
	if beh != "hold" and beh != "follow" and told.is_empty() and KingSpear.go(self, u, P): return
	var best = P.best
	if told.size() and int(told.i) >= 0 and not best:
		Plan.march(self, u, told, P.rg)
		if told.face: Plan.turn_to_us(self, u, P.foes)
		_stand(u, P.foes)
		return
	var my_hex: Cell = P.my_hex
	var foes: Array = P.foes
	var siege: bool = P.siege
	if not best:
		if beh == "hold": ShipVolley.step_off(self, u); _stand(u, foes); return
		var goal = _goal_of(u, beh, P)
		if goal == null: return
		var rg2: Dictionary = move_range(u, mv_ov) if siege else P.rg
		# walking distance, so a company finds the ford instead of standing on the bank opposite its target
		if slow: await _breath()
		var walk := walk_field(u, goal if goal is Cell else hex_of(goal))
		if slow: await _breath()
		if slow and (beh == "skirmish" or siege): await _threats_slowly(u); await _breath()
		var bh := _march_hex(u, beh, P, goal, rg2, walk)
		if slow: await _breath()
		if bh != my_hex: move_unit(u, bh, rg2)
		_stand(u, foes)
		return
	if best.h != my_hex:
		move_unit(u, best.h, P.rg)
		if slow: await _breath()
	if not u.alive() or over: return
	if best.has("t") and not best.t in targets_from(u, hex_of(u)): return
	if best.has("gate"): attack_gate(u, best.gate)
	elif best.t.alive():
		var adj := HexMap.dist(u, best.t) == 1
		var o := {}
		if u.side != "A" or u.ally:
			for k in u.abs():
				if not k in STRIKES or u.cd.get(k, 0) or (k in CLOSE) != adj: continue
				if k == "shove" and Ground.outcome(self, u, best.t, hex_of(u), forecast_with(u, best.t, hex_of(u), {"shove": true})) != "back": continue
				if rng.randf() < (0.3 if k == "fire" else 0.4): o[k] = true; u.cd[k] = 3; break
		attack(u, best.t, o)
		if told.is_empty() or int(told.i) < 0: Ground.think(self, u, beh)
		if over or not u.alive(): return
		if u.second:
			u.second = false; u.again = turn
			if slow: await _breath()
			await ai_unit(u, beh, u.mv / 2, slow)
		elif u.has_tr("away") and not u.routed: _fall_back(u, foes)

## whom or what a company with nobody in reach makes for: a Unit, a Cell, or null
func _goal_of(u: Unit, beh: String, P: Dictionary) -> Variant:
	var my_hex: Cell = P.my_hex
	var goal = null
	if beh == "follow" and P.hero: goal = P.hero
	else:
		var md := 1e9
		for f in P.foes:
			var dd := HexMap.dist(my_hex, f) + (-2 if f.hero else 0)
			if dd < md: md = dd; goal = f
		if u.goal_q > -9999: goal = map.hex_at(u.goal_q, u.goal_r)
		elif _order.is_empty() and KingSpear.party(self, u): goal = KingSpear.cell(self)
		else:
			var tents := Army.errand(self, u, P.rg)
			if tents: goal = tents
	if P.siege and beh != "follow":
		var gd := 1e9
		for g in map.cells:
			if g.has_gate() and g.gate_side != u.side and HexMap.dist(my_hex, g) < gd: gd = HexMap.dist(my_hex, g); goal = g
	return goal

## and how far it gets on the way there this turn. walk: walk_field to the goal
func _march_hex(u: Unit, beh: String, P: Dictionary, goal: Variant, rg2: Dictionary, walk: Dictionary) -> Cell:
	var my_hex: Cell = P.my_hex
	var foes: Array = P.foes
	var siege: bool = P.siege
	var want := range_of(u).y if siege and beh != "follow" else 0
	var big_side := not (u.boss or turn > 14 or side_units(u.side).size() <= 4)
	var bh := my_hex
	var bd := 1e9
	var own: Dictionary = scenario.pulls(u) if scenario else {}
	var hot: Dictionary = threats(u) if beh == "skirmish" or siege else {}
	for k in rg2:
		var h: Cell = rg2[k].h
		var gdist: float = float(HexMap.dist(h, goal))
		# engines want a firing distance, which is measured in a straight line; everyone else walks
		if not siege and walk.has(h.i) and walk.has(my_hex.i): gdist = walk[h.i]
		var dd := absf(gdist - want) - terr_def(h, u) * 1.5 - ground_pref(u, h) - float(own.get(h.i, 0.0)) * 0.15 + peril(u, h) * 0.15
		if beh == "follow" and HexMap.dist(h, goal) < 1: dd += 3
		if beh == "skirmish" or siege:
			for f in foes:
				if HexMap.dist(h, f) <= 1: dd += 4
			if u.side == "A" or big_side: dd += hot.get(h.i, 0) * (0.3 if siege else 1.6)
		if siege:
			for f in foes:
				if HexMap.dist(h, f) <= 2: dd += 1.5
		if dd < bd: bd = dd; bh = h
	return bh

## what one of ours on "advance" in War would do with its turn, without doing it (Standing.will_do): {go: Cell, strike: id or -1}
func would_do(u: Unit, beh: String) -> Dictionary:
	var here := hex_of(u)
	going_alone = true
	var P = ai_pick(u, beh)
	going_alone = false
	if not P: return {"go": here, "strike": -1}
	if P.best and P.best.has("t"): return {"go": P.best.h, "strike": P.best.t.id}
	var goal = _goal_of(u, beh, P)
	if goal == null: return {"go": here, "strike": -1}
	return {"go": _march_hex(u, beh, P, goal, move_range(u) if P.siege else P.rg, walk_field(u, goal if goal is Cell else hex_of(goal))), "strike": -1}

## the special orders that are a strike, and the ones among them that need the enemy next to you
const STRIKES := ["rush", "wedge", "trample", "fire", "volley", "pin", "shove"]
const CLOSE := ["rush", "wedge", "trample", "shove"]

## a company with nobody to hit makes the best of where it stands: shields locked, spears set, or bows drawn
func _stand(u: Unit, foes: Array) -> void:
	if not u.alive() or u.hero or u.king or u.boss != "": return
	var ab := u.abs()
	var near := nearest_dist(hex_of(u), foes)
	if "ready" in ab and near <= u.rng.y + 5: u.ready = 2
	elif "wall" in ab and not u.moved_now and near <= 6: u.wall = true
	elif "brace" in ab and not u.moved_now and near <= 6: u.braced = true

## strike and away: back to the safest ground within two hexes
func _fall_back(u: Unit, foes: Array) -> void:
	u.away = true
	var rg := move_range(u)
	var here := hex_of(u)
	var best := here
	var bs := -1e9
	for k in rg:
		var h: Cell = rg[k].h
		var s := mini(nearest_dist(h, foes), 4) * 2.0 - threat_at(u, h) * 1.5 + terr_def(h, u) * 4 - (0.0 if h == here else 0.5)
		if s > bs: bs = s; best = h
	if best != here: move_unit(u, best, rg)
	u.away = false

## steps from every hex to `goal` for this company's feet (terrain only, ignoring who stands where), in hexes:
## each step counts its terrain cost over the company's cheapest step, so a ford two hexes away beats a river one away
func walk_field(u: Unit, goal: Cell) -> Dictionary:
	var out := {goal.i: 0.0}
	# hexes to look at next, by how many half steps off they are, the nearest first
	var rings: Array = [[goal]]
	var at := 0
	while at < rings.size():
		var ring: Array = rings[at]
		var k := 0
		while k < ring.size():
			var c: Cell = ring[k]
			k += 1
			if out[c.i] * 2.0 < at: continue      # a shorter way was found since
			var sc := 0 if c == goal else step_cost(u, c)   # stepping from n into c costs what c costs; the goal is struck, not entered
			if sc >= 99: continue
			var to := at + sc
			while rings.size() <= to: rings.append([])
			for n in map.neighbors(c):
				if to / 2.0 < out.get(n.i, 1e9):
					out[n.i] = to / 2.0
					rings[to].append(n)
		at += 1
	return out

# ------------------------------------------------------------------ reading the enemy: who will strike whom next turn

func compute_intent(_force: bool = false) -> void:
	intent = _no_intent()
	if phase != "player" or over: return
	var out := _no_intent()
	var mind := _mind(out)
	for e in units: _read_mind(e, out, mind)
	_sum_up(out)

## the same, a company at a time with room for the screen to draw between them. What was known before stands until
## the new reading is whole; `stale` says when the field has changed and this one is no use. True when it finished
func compute_intent_slowly(stale: Callable) -> bool:
	var out := _no_intent()
	if phase == "player" and not over:
		if not await _mind_slowly(stale): return false
		var mind := _mind(out)
		# the red hexes come next, since whoever is picked up in the meantime wants them
		await _breath()
		if stale.call(): return false
		if not await _danger_slowly(stale): return false
		await _breath()
		if stale.call(): return false
		# and where ours could strike: nobody moves while he's read, so once does for all of his
		var his := side_units("B")
		if his: await _threats_slowly(his[0])
		for e in units.duplicate():
			await _breath()
			if stale.call(): return false
			if mode == "war":
				if not await _read_mind_slowly(e, out, stale): return false
				continue
			var was := intent
			intent = _no_intent()
			_read_mind(e, out, mind)
			intent = was
	_sum_up(out)
	return true

static func _no_intent() -> Dictionary: return {"list": [], "hits": {}, "sides": {}, "lethal": false, "hero_dmg": 0}

## the field as he sees it when he thinks: while this is the same, so is everything he means to do
func seen_now() -> int:
	var h := world_hash()
	for u in units:
		if u.alive(): h = h * 31 + hash([u.acted, u.struck, u.sides, u.mv_buff, u.charging, u.away, u.shocked, u.cd])
	return hash([h, turn_side, stepped_back, falling, mom, king])

var runs := {}             ## King.runs, and the field it was worked out for
var runs_for := 0
var by_wagon := []        ## and of WarPursuit.near: [the field, who can be at the wagons]
var chase := []           ## the same of Pursuit.matches and WarPursuit.matches: [the field, who can catch whom]
var _mind_key := 0
var _his_mind := {}
var _blows_key := 0
var blows := {}            ## what Foe._blow has worked out for the field as it is ("id|more" -> its answer)
var keep_blows := false    ## may it look there, and add to it
var _danger_key := 0
var _danger := {}

## what he will open his turn with: his plan a step further on, and the command he'll give with it. It takes some working
## out, and the danger display, the arrows and Menon's own danger all ask, so it is kept until the field changes. Read it,
## never change it
func _mind(out: Dictionary) -> Dictionary:
	var now := seen_now()
	if _mind_key != now or _his_mind.is_empty():
		_his_mind = {"plan": Plan.ahead(self), "cmd": {}}
		if _blows_key != now: blows = {}; _blows_key = now
		var was := plan
		plan = _his_mind.plan
		keep_blows = true
		_his_mind.cmd = Foe.opening(self)
		keep_blows = false
		plan = was
		_mind_key = now
	var m := _his_mind
	var cut := Foe.bites(self, m.cmd)
	for id: int in cut: out.hits[id] = out.hits.get(id, 0) + cut[id]
	if scenario: for id: int in scenario.opens_with(): out.hits[id] = out.hits.get(id, 0) + scenario.opens_with()[id]
	if m.cmd.get("k", "") == "sortie":
		var e := unit_by_id(m.cmd.ids[0])
		var t := unit_by_id(m.cmd.t)
		var c: Cell = map.cells[int(m.cmd.i)]
		var fc := forecast(e, t, c)
		var hi := jround(fc.a.dmg * 1.08)
		out.list.append({"e": e.id, "t": t.id, "q": c.q, "r": c.r, "dmg": fc.a.dmg, "hi": hi, "ranged": fc.ranged})
		out.hits[t.id] = out.hits.get(t.id, 0) + hi
	return m

## is that known already, for the field as it is
func knows_his_mind() -> bool: return _mind_key == seen_now() and not _his_mind.is_empty()
func knows_danger() -> bool: return _danger_key == seen_now() and not _danger.is_empty()

## the dear part of it with room for pictures in between: what each company his opening commands could fall on would do with
## them. False when `stale` says the field has changed meanwhile
func _mind_slowly(stale: Callable) -> bool:
	if knows_his_mind(): return true
	await _breath()
	if stale.call(): return false
	var now := seen_now()
	if _blows_key != now: blows = {}; _blows_key = now
	var ahead := Plan.ahead(self)
	for x: Array in Foe.trials(self):
		await _breath()
		if stale.call(): return false
		_try_blow(x, ahead)
	await _breath()
	return not stale.call()

func _try_blow(x: Array, with: Dictionary) -> void:
	var was := plan
	plan = with
	keep_blows = true
	Foe._blow(self, x[0], x[1])
	keep_blows = false
	plan = was

## his turn: the plan and the command he opens with, each in its own time
func _open_his_turn() -> void:
	await _breath()
	if mode == "war": Once.opens(scenario as War); await _breath()
	Plan.turn(self)
	await _breath()
	blows = {}
	_blows_key = 0
	if Foe.opens(self):
		for x: Array in Foe.trials(self):
			_try_blow(x, plan)
			await _breath()
	keep_blows = true
	Foe.open(self)
	keep_blows = false
	blows = {}

## think a thought of his with his next plan and his next command in place, and put everything back
func _as_he_will(m: Dictionary, what: Callable) -> void:
	var was := plan
	plan = m.plan
	var undo := Foe.pose(self, m.cmd)
	what.call()
	Foe.unpose(undo)
	plan = was

## what this company will do: "" when it won't strike anybody
func _will(e: Unit) -> String:
	if not e.alive() or e.side == "A" or e.routed or e.ally or e.duped or e.bolt == 1 or e.ai == "watch" or Plan.caught(self, e): return ""
	if e.boss != "" and Foe.on(self) and not boss_out(e) and _why_out(e) == "":
		return "hold" if scenario.boss_holds() or threat_at(e, hex_of(e)) == 0 else ""
	return _order.beh if _order.size() else _habit(e, _sallies(e.side))

func _read_mind(e: Unit, out: Dictionary, mind: Dictionary) -> void:
	if mind.cmd.get("k", "") == "sortie" and e.id in mind.cmd.ids: return
	# the men he has thought of already have struck by now, each from his own side
	var had := _his_count(out)
	if scenario and scenario.goes_alone(e):
		var blow: Dictionary = scenario.own_blow(e) if e.alive() and not Plan.caught(self, e) else {}
		if blow.size(): _note_blow(e, {"best": blow}, out)
		for o: Unit in had: o.sides = had[o]
		return
	_as_he_will(mind, func() -> void:
		_order = Plan.order(self, e)
		var beh := _will(e)
		var P = ai_pick(e, beh) if beh != "" else null
		if P and beh != "hold" and _order.is_empty() and KingSpear.goes(self, e, P): P.best = KingSpear.blow(self, e, P)
		_order = {}
		_note_blow(e, P, out))
	for o: Unit in had: o.sides = had[o]

## the sides ours will have been struck from by the time he thinks of this one. Gives back what they were
func _his_count(out: Dictionary) -> Dictionary:
	var had := {}
	for id: int in out.sides: var o := unit_by_id(id); had[o] = o.sides; o.sides = out.sides[id]
	return had

func _note_blow(e: Unit, P: Variant, out: Dictionary) -> void:
	if not P or not P.best or not P.best.has("t"): return
	var t: Unit = P.best.t
	var fc := forecast(e, t, P.best.h)
	if scenario and scenario.harmless(e, t, P.best.h): fc.a.dmg = 0
	var hi := jround(fc.a.dmg * 1.08)
	out.list.append({"e": e.id, "t": t.id, "q": P.best.h.q, "r": P.best.h.r, "dmg": fc.a.dmg, "hi": hi, "ranged": fc.ranged})
	if not fc.ranged: out.sides[t.id] = out.sides.get(t.id, 0) | 1 << HexMap.dir_to(hex_of(t), P.best.h)
	out.hits[t.id] = out.hits.get(t.id, 0) + hi

## the same for War, where one company can have the whole island to think about: a few blows at a time, with everything put
## back for the pictures in between. False when the field has changed meanwhile
func _read_mind_slowly(e: Unit, out: Dictionary, stale: Callable) -> bool:
	_order = Plan.order(self, e)
	var order := _order
	var beh := _will(e)
	_order = {}
	if beh == "": return true
	for how: String in ["taunt", "drawn", "plain"]:
		var c := {}
		var settled := false
		for bit in 1 << 30:
			if bit:
				await _breath()
				if stale.call(): return false
			var had := _his_count(out)
			var was := intent
			intent = _no_intent()
			_order = order
			var x := _pose(e, how, beh)
			var more := false
			if x.size():
				if bit: _weigh(c, THOUGHT)
				else: c = _thought(e, x.beh, -1)
				more = c.size() > 0 and c.at < c.keys.size()
				var r = null if more else _made_up(c)
				settled = _unpose_thought(e, x, r) and not more
				_order = {}
				if settled: _note_blow(e, r, out)
			_order = {}
			intent = was
			for o: Unit in had: o.sides = had[o]
			if not more: break
		if settled: break
	return true

func _sum_up(out: Dictionary) -> void:
	Bolting.foresee(self, out)
	var hero := hero_of("A")
	out.hero_dmg = out.hits.get(hero.id, 0) if hero else 0
	out.lethal = hero != null and out.hero_dmg >= hero.hp
	intent = out

func danger_hexes() -> Dictionary:
	var now := seen_now()
	if _danger_key != now or _danger.is_empty():
		_danger = _all_danger()
		_danger_key = now
	return _danger.duplicate()

func _all_danger() -> Dictionary:
	var set := {}
	var mind := _mind(_no_intent())
	_as_he_will(mind, func() -> void: _reddens(units, set))
	_danger_besides(mind, set)
	return set

## the same, a few of his companies at a time. False when the field has changed meanwhile
func _danger_slowly(stale: Callable) -> bool:
	if knows_danger(): return true
	var now := seen_now()
	var set := {}
	var mind := _mind(_no_intent())
	var all := units.duplicate()
	for i in range(0, all.size(), 3):
		_as_he_will(mind, func() -> void: _reddens(all.slice(i, i + 3), set))
		await _breath()
		if stale.call(): return false
	_danger_besides(mind, set)
	_danger = set
	_danger_key = now
	return true

## every hex these of his could strike goes into `set`
func _reddens(some: Array[Unit], set: Dictionary) -> void:
	for u in some:
		if not u.alive() or u.side == "A" or u.routed or u.duped or u.bolt == 1 or u.ai == "watch" or Plan.caught(self, u): continue
		var rg := Plan.rein(self, Plan.order(self, u), move_range(u, -1, true))
		# a general behind his line strikes from where he stands or not at all
		if u.boss != "" and Foe.on(self) and not boss_out(u) and _why_out(u) == "": rg = {hex_of(u).i: {"h": hex_of(u)}}
		if u.rng.y <= 1:
			# hand to hand: the hexes beside each of those he could stand on
			for k in rg:
				if u.rng.x <= 0: set[k] = true
				for h in map.neighbors(rg[k].h): if mode != "war" or Gifts.strikes_into(scenario, u, rg[k].h, h): set[h.i] = true
			continue
		for k in rg:
			var vh: Cell = rg[k].h
			var r := range_of(u, vh)
			for h in map.within(vh, r.y):
				if r.x <= 0 or HexMap.dist(vh, h) >= r.x: set[h.i] = true

## and what threatens besides them
func _danger_besides(mind: Dictionary, set: Dictionary) -> void:
	if mind.cmd.get("k", "") == "sortie": for n in map.neighbors(map.cells[int(mind.cmd.i)]): set[n.i] = true
	if scenario: for i: int in scenario.perils(null): set[i] = true

## Menon, or the king, on a hex he is thinking of marching to: the most that everyone who could get at him there next
## turn could do to him, one after another, as the danger display's arrows count it (no lucky blows, no second ones). They
## needn't all choose to. {dmg, fall: is that enough to bring him down, ids: who they are, the hardest blow first}, or {}
## where he can't stand. Nothing is changed by asking. What each of them can reach is worked out once and kept for as long
## as nobody moves, so it can be asked for every hex the pointer crosses
func danger_at(u: Unit, to: Cell) -> Dictionary:
	if u == null or to == null or not u.alive() or (unit_at(to) != null and unit_at(to) != u): return {}
	var here := hex_of(u)
	var key := "%d|%d" % [u.id, world_hash()]
	if _reach_key != key:
		_reach_key = key
		_reach = _all_reach(u)
	var face := u.facing
	var been := u.sides
	if to != here:
		var way := path_to(_reach.mine, to)
		if way.size() > 1: u.facing = HexMap.dir_to(way[-2], way[-1])
	occ.erase(here.i)
	u.q = to.q; u.r = to.r
	occ[to.i] = u
	var at := u.facing
	# from which hexes each of them could strike, and how hard. A blow from a distance is the same from any hex of a kind
	var can := []
	for x: Array in _reach.list:
		var e: Unit = x[0]
		var near := {}
		var far := 0
		for c in map.neighbors(to) if e.rng.x <= 1 else [] as Array[Cell]:
			if x[1].has(c.i) and (unit_at(c) == null or unit_at(c) == e): near[c.i] = {}
		if e.rng.y > 1:
			var kinds := {}
			for c in map.within(to, e.rng.y + 1):
				if kinds.has(c.t) or not x[1].has(c.i) or HexMap.dist(c, to) < 2 or HexMap.dist(c, to) < e.rng.x or HexMap.dist(c, to) > range_of(e, c).y: continue
				if map.los_blocked(c, to, e.cls == "siege"): continue
				kinds[c.t] = true
				far = maxi(far, jround(calc(e, u, c, true).dmg * 1.08))
		if near.size() or far: can.append([e, near, far])
	var out := {"dmg": 0, "fall": false, "ids": []}
	var close := []          # what each blow hand to hand would be if it were the first
	# he turns to meet each man who comes up to him, and gives the next one his side
	while can.size():
		var best := -1
		var bc := -1
		var bd := 0
		for i in can.size():
			if can[i][2] > bd: bd = can[i][2]; best = i; bc = -1
			for k: int in can[i][1]:
				var c: Cell = map.cells[k]
				var memo: Dictionary = can[i][1][k]
				var side := HexMap.dir_diff(HexMap.dir_to(to, c), u.facing) + 4 * pressed(u, c)
				if not memo.has(side): memo[side] = jround(calc(can[i][0], u, c, false).dmg * 1.08)
				if memo[side] > bd: bd = memo[side]; best = i; bc = k
		if best < 0: break
		if bc < 0: out.dmg += bd
		else: close.append(bd / (1.0 + PRESS * pressed(u, map.cells[bc])))
		out.ids.append(can[best][0].id)
		can.remove_at(best)
		if bc < 0: continue
		u.facing = HexMap.dir_to(to, map.cells[bc])
		u.sides |= 1 << u.facing
		for x: Array in can: x[1].erase(bc)
	u.facing = at
	u.sides = been
	# at worst the lightest of them opens the way for the rest
	close.sort()
	for i in close.size(): out.dmg += ceili(close[i] * (1.0 + PRESS * mini(2, i)))
	var more: Dictionary = scenario.perils(u) if scenario else {}
	out.dmg += jround(float(more.get(to.i, 0.0)) + float(falling.get(to.i, 0.0)))
	out.fall = out.dmg >= u.hp
	occ.erase(to.i)
	u.q = here.q; u.r = here.r; u.facing = face
	occ[here.i] = u
	return out

## What to say of a man who could at worst be done `most` next turn, when they mean to do `aimed` of it to him as the field
## stands (-1: nobody has asked that of this hex). Nearly always they have others to strike, and the worst never comes. How
## much each of the two is worth, and where the lines are drawn, was measured on the bot's stories and wars
## (tools/untold_probe.gd, docs/probes/r22-untold.txt). {likely: about what it will come to, word: "fall" when he may well go down,
## "hurt" when he may lose a good part of what he has, or ""}
const AIMED := 0.7             ## how much of the judgement goes by what they mean to do, and the rest by the worst
const GRAVE := 0.55            ## of his strength: from here he could fall
const SERIOUS := 0.25          ## and from here it is worth a word
const UNASKED := 1.6           ## with nothing but the worst to go by, it has to be this many times his strength
static func outlook(most: int, aimed: int, hp: float) -> Dictionary:
	var a := maxi(aimed, 0)
	var weight := most * (1.0 - AIMED) + a * AIMED if aimed >= 0 else most * GRAVE / UNASKED
	return {"likely": jround(a * 0.5 + (most - a) * 0.12), "word": "fall" if most >= hp and weight >= hp * GRAVE else "hurt" if weight >= hp * SERIOUS else ""}

var _reach_key := ""
var _reach := {}

## every hex each of his companies could strike from next turn if this one of ours weren't in the way, with the command he
## means to open with: {mine: where ours can march, list: [[unit, {cell index: true}]]}
func _all_reach(u: Unit) -> Dictionary:
	var out := {"mine": move_range(u), "list": []}
	var mind := _mind(_no_intent())
	occ.erase(hex_of(u).i)
	_as_he_will(mind, func() -> void:
		for e in side_units("B"):
			if e.routed or e.duped or e.bolt == 1 or e.ai == "watch" or Plan.caught(self, e): continue
			var still := e.cls == "siege" or (e.boss != "" and Foe.on(self) and not boss_out(e) and _why_out(e) == "")
			out.list.append([e, {hex_of(e).i: true} if still else move_range(e)]))
	occ[hex_of(u).i] = u
	return out

# ------------------------------------------------------------------ the player's orders

func cost(u: Unit) -> int:
	return 0 if u.hero or u.king or u.unseen or u.wing != "" or Pursuit.on(self) or (mode == "war" and WarPursuit.is_free(self, u)) else 1 if in_radius(u) else 2

func can_order(u: Unit) -> bool:
	return u != null and u.side == "A" and u.alive() and not u.acted and not u.routed and phase == "player" and not over and (u.wing == "" or Rivals.obeys(self, u)) and not (mode == "war" and WarPursuit.asking(self))

func pay(u: Unit) -> bool:
	if u.paid >= 0: return true
	var c := cost(u)
	if cp < c:
		emit("banner", {"text": "Need %d command" % c, "kind": "red"})
		return false
	cp -= c; u.paid = c
	return true

## a fingerprint of the world, so a move that changed anything (a reveal, a capture, a trigger) can't be undone
func world_sig(except: Unit) -> String:
	var s := "%d|" % units.size()
	for u in units:
		if u != except and u.alive(): s += "%d:%d,%d:%d%s;" % [u.id, u.q, u.r, jround(u.hp), u.side]
	if scenario: s += "|" + JSON.stringify(scenario.state)
	s += "|" + JSON.stringify(spear) + JSON.stringify(army) + JSON.stringify(plan) + JSON.stringify(foe)
	return s + "|%d" % chron.size()

## march a company. Returns true when the march can still be taken back
func order_move(u: Unit, h: Cell) -> bool:
	if not can_order(u) or not pay(u): return false
	var before := world_sig(u)
	move_unit(u, h, move_range(u))
	_look_again()
	if u.away or not u.alive(): finish_unit(u); return false
	return world_sig(u) == before

func order_undo(u: Unit, origin: Cell) -> void:
	place_unit(u, origin)
	_look_again()
	cp += maxi(0, u.paid); u.paid = -1; u.moved_now = false; u.charged = false
	emit("move", {"id": u.id, "path": [[origin.q, origin.r]], "facing": u.facing, "snap": true})

## standing in a town of its own side, in War
func garrison(u: Unit) -> bool: return mode == "war" and (scenario as War).town_at(hex_of(u)).get("side", "") == u.side

## the best hex to strike a target from: as close to src/80-input.js planAttack as possible. Men in a town of ours don't walk out
## of it for a slightly better blow
func attack_spot(u: Unit, t: Unit, moved: bool) -> Cell:
	var cur := hex_of(u)
	var spots: Array[Cell] = []
	if u.cls == "siege" or moved: spots = [cur]
	else:
		var rg := move_range(u)
		for k in rg: spots.append(rg[k].h)
	var best: Cell = null
	var bs := -1e9
	for p in spots:
		var r := range_of(u, p)
		var dd := HexMap.dist(p, t)
		if dd < r.x or dd > r.y: continue
		if not t in targets_from(u, p, [t]): continue
		var f := forecast(u, t, p)
		var s: float = f.a.dmg - (f.c.dmg * 0.8 if f.c else 0.0) + f.a.flank * 6 + terr_def(p, u) * 15 + (4 if p == cur else 0) + f.kill_p * 50
		# men who are guarding the spear don't walk off it for a better blow, not even one from behind. You can still send them
		if KingSpear.leaves(self, u, p): s -= 30.0
		if p != cur and not auto and garrison(u): s -= 30.0
		if s > bs: bs = s; best = p
	return best

## the special orders a company can give from where it stands
func abilities_ready(u: Unit) -> Array:
	var out := []
	if u.away: return out
	var h := hex_of(u)
	var tg := targets_from(u, h)
	for ab in u.abs():
		if ab_why(u, ab) == "" and (not ab in STRIKES or tg.any(func(t: Unit) -> bool: return can_strike_with(u, t, ab))): out.append(ab)
	return out

## why a special order can't be given yet, or ""
func ab_why(u: Unit, ab: String) -> String:
	if ab in ["brace", "wall"] and u.moved_now: return "They have to stand still for this"
	var cd := int(u.cd.get(ab, 0))
	if cd > 0: return "Ready again in %d turn%s" % [cd, "" if cd == 1 else "s"]
	return ""

func can_strike_with(u: Unit, t: Unit, ab: String) -> bool:
	return can_strike_from(u, t, ab, hex_of(u))

func can_strike_from(u: Unit, t: Unit, ab: String, from: Cell) -> bool:
	return ab in STRIKES and ab_why(u, ab) == "" and (HexMap.dist(from, t) == 1 or not ab in CLOSE) and t in targets_from(u, from)

## why this company can't march to `dest` and strike `t` from there, or "". Asked before anything is paid
func strike_no(u: Unit, t: Unit, dest: Cell = null) -> String:
	var here := hex_of(u)
	if dest == null: dest = here
	if t == null or not t.alive(): return "They're gone"
	if u.cls == "siege" and (dest != here or u.moved_now): return "Engines can't move and shoot in one turn"
	if dest != here and (unit_at(dest) != null or not move_range(u).has(dest.i)): return "They can't get there"
	return "" if t in targets_from(u, dest, [t]) else "Out of reach from there"

## march and strike in one order. What can't be done is refused before it is paid for. If something on the way keeps them
## from the blow (men hidden in the trees, a target that has gone over to us) they have marched and still have it to strike
func order_attack(u: Unit, t: Unit, dest: Cell, opts: Dictionary = {}) -> bool:
	if not can_order(u) or u.away: return false
	var no := strike_no(u, t, dest)
	if no != "": emit("banner", {"text": no, "kind": "red"}); return false
	if not pay(u): return false
	follow = {}
	if dest and dest != hex_of(u): move_unit(u, dest, move_range(u))
	if not u.alive() or not t in targets_from(u, hex_of(u)):
		if not _stopped_short(u): finish_unit(u)
		return true
	for k in STRIKES:
		if opts.get(k): u.cd[k] = 2 if k == "rush" else 3
	if opts.get("wedge"): u.wedge_now = true
	if opts.get("trample"): u.trample_now = true
	if u.alive() and t.alive() and t in targets_from(u, hex_of(u)): attack(u, t, opts)
	finish_unit(u)
	return true

## they marched for a blow and something kept them from it. They have paid, and keep it for whoever is in reach. False when
## there is nobody left to keep it, or no player to give it back to
func _stopped_short(u: Unit) -> bool:
	if auto or not u.alive() or u.routed or over: return false
	text(u, "Stopped short", "warn")
	log_chron("%s were stopped short of the blow. They can still strike this turn." % called(u))
	after_action()
	return true

func order_gate(u: Unit, g: Cell, dest: Cell = null) -> bool:
	if not can_order(u) or u.away: return false
	if dest == null: dest = hex_of(u)
	if dest != hex_of(u) and (u.cls == "siege" or not move_range(u).has(dest.i)) or not g in struct_targets(u, dest):
		emit("banner", {"text": "Out of reach", "kind": "red"}); return false
	if not pay(u): return false
	if dest != hex_of(u): move_unit(u, dest, move_range(u))
	if u.alive() and g in struct_targets(u, hex_of(u)): attack_gate(u, g)
	elif _stopped_short(u): return true
	finish_unit(u)
	return true

## shields locked where they stand, until their next turn
func order_wall(u: Unit) -> bool:
	if not can_order(u) or u.away or u.moved_now or not "wall" in u.abs() or not pay(u): return false
	u.wall = true
	text(u, "Shield wall", "warn")
	log_chron("%s locked their shields." % u.name)
	finish_unit(u)
	return true

## bows drawn, waiting: the first two enemy companies to come into range are shot at
func order_ready(u: Unit) -> bool:
	if not can_order(u) or u.away or not "ready" in u.abs() or not pay(u): return false
	u.ready = 2
	text(u, "Standing ready", "warn")
	log_chron("%s are standing ready to shoot." % u.name)
	finish_unit(u)
	return true

## turn on the spot. It costs nothing and doesn't end their orders
func order_face(u: Unit, dir: int) -> bool:
	if u == null or u.side != "A" or not u.alive() or u.routed or phase != "player" or over or not Rivals.obeys(self, u): return false
	u.facing = posmod(dir, 6)
	emit("face", {"id": u.id, "facing": u.facing})
	return true

func order_brace(u: Unit) -> bool:
	if not can_order(u) or u.away or not pay(u): return false
	u.braced = true
	text(u, "Braced", "warn")
	finish_unit(u)
	return true

## who will move by themselves when the turn ends
func on_their_own() -> Array[Unit]:
	return side_units("A").filter(func(u: Unit) -> bool: return not u.acted and u.paid < 0 and not u.hero and not u.king and not u.routed and not u.unseen and u.wing == "")

## those of them who may leave the hex they stand on: the others keep a post, and strike only what comes up beside them
func may_go() -> Array[Unit]: return on_their_own().filter(func(u: Unit) -> bool: return not Standing.rules(self, u) or not Standing._stays(self, u))

## nobody else moves: the rest of them stand where they are this turn. It costs nothing
func hold_rest() -> void:
	if phase != "player" or over: return
	for u in on_their_own(): u.acted = true; u.second = false
	after_action()

func order_wait(u: Unit) -> void:
	if can_order(u): finish_unit(u)

func finish_unit(u: Unit) -> void:
	u.acted = true
	if mode == "war": Counsel.beside(scenario as War, u)
	if u.alive() and not u.routed and not over and u.side == "A" and phase == "player":
		if u.second:
			# one more: they've paid for this turn already
			u.again = turn; u.acted = false; u.moved_now = false; u.charged = false
			text(u, "Again!", "crit")
		elif u.struck and u.has_tr("away") and not u.away:
			u.away = true; u.acted = false
		else: u.away = false
	u.second = false; u.struck = false
	after_action()

func after_action() -> void:
	_look_again()
	run_boss_queue()
	if scenario: scenario.after_action()
	if Pursuit.on(self): Pursuit.after(self); return
	check_end()

# supplies -------------------------------------------------------------

func use_sup(u: Unit, k: String) -> bool:
	if not sup.get(k, 0): return false
	if not can_order(u) or u.away or not pay(u): return false
	sup[k] -= 1
	match k:
		"kit":
			var v := mini(int(u.maxhp - u.hp), jround(u.maxhp * 0.4))
			u.hp += v
			emit("heal", {"id": u.id, "v": v, "hp": u.hp})
			log_chron("%s %s patched up. +%d strength." % [u.name, "was" if Tale.one_man(u) else "were", v], "good")
		"wine":
			u.lift(40); u.fat = 0
			if u.routed: u.routed = false; emit("rally", {"id": u.id}); Rivals.rallied(self, u)
			text(u, "Wine and bread", "heal")
			log_chron("%s had wine and bread. Morale up." % u.name, "good")
		"pitch":
			u.pitch = true
			text(u, "Pitch and tow", "warn")
			log_chron("%s got the pitch ready." % u.name)
			if targets_from(u, hex_of(u)).size(): return true   # still to choose a target
	finish_unit(u)
	return true

# relieving the line: a fresh company steps into a tired one's place ----

func relief_targets(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	if not u or u.hero or u.king or u.cls == "siege" or u.routed or u.away: return out
	for n in map.neighbors(hex_of(u)):
		var o := unit_at(n)
		if o and o.side == u.side and not o.hero and not o.king and not o.boss and o.alive() and o.cls != "siege" and in_contact(o) and (o.wing == "" or Rivals.obeys(self, o)) \
			and step_cost(u, hex_of(o)) < 99 and step_cost(o, hex_of(u)) < 99: out.append(o)
	return out

## the maniples: Rome's line companies pass through each other. It costs no command, and the fresh men can strike
## from the place they've taken in the same turn
const LINES := ["hastati", "principes", "triarii"]
var stepped_back := {}            ## unit id: the turn it was relieved in, so the enemy can't use a company twice

func maniples(u: Unit, o: Unit) -> bool: return u.t in LINES and o.t in LINES

func relieve(u: Unit, o: Unit) -> bool:
	if not can_order(u) or not o in relief_targets(u): return false
	if maniples(u, o):
		if u.moved_now: return false
		_change_places(u, o)
		return true
	if not pay(u): return false
	_change_places(u, o)
	finish_unit(u)
	return true

## the enemy's maniples do the same: a company sees a worn-out one in the line beside it and goes in for it
func _step_through(u: Unit) -> bool:
	if not u.t in LINES or u.moved_now: return false
	var best: Unit = null
	for o in relief_targets(u):
		if not maniples(u, o) or stepped_back.get(o.id, 0) == turn: continue
		if o.hp / o.maxhp > 0.6 or u.hp / u.maxhp < o.hp / o.maxhp + 0.25: continue
		if not best or o.hp < best.hp: best = o
	if not best: return false
	stepped_back[best.id] = turn
	_change_places(u, best)
	return true

func _change_places(u: Unit, o: Unit) -> void:
	var ha := hex_of(u)
	var hb := hex_of(o)
	occ.erase(ha.i); occ.erase(hb.i)
	u.q = hb.q; u.r = hb.r; o.q = ha.q; o.r = ha.r
	occ[hb.i] = u; occ[ha.i] = o
	var f := o.facing
	u.facing = f
	emit("move", {"id": u.id, "path": [[ha.q, ha.r], [hb.q, hb.r]], "facing": f})
	emit("move", {"id": o.id, "path": [[hb.q, hb.r], [ha.q, ha.r]], "facing": f, "with_prev": true})
	o.lift(12); o.fat = maxf(0, o.fat - 12); o.acted = true; u.moved_now = true
	text(o, "Relieved", "heal"); text(u, "Into the line", "warn")
	log_chron("%s relieved %s in the line." % [called(u), called(o)], "good" if u.side == "A" else "")

# Menon's active skills ---------------------------------------------------

func use_skill(k: String) -> bool: return Commands.use(self, k)

# ------------------------------------------------------------------ saving a battle in progress

## the same thing in the order and with the whole numbers a save would give it, so that a loaded battle hashes the same
static func _whole(v: Variant) -> Variant:
	if v is float: return int(v) if v == floorf(v) and absf(v) < 1e15 else v
	if v is Array: return v.map(_whole)
	if v is Dictionary:
		var o := {}
		var keys: Array = v.keys()
		keys.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x) < str(y))
		for k in keys: o[str(k)] = _whole(v[k])
		return o
	return v

## a quick fingerprint of all that could change what the enemy means to do: not for saving, only to tell "same" from "not"
func world_hash() -> int:
	var h := hash([turn, phase, weather, units.size(), chron.size(), skills.size(), over, foe_mom, spear.get("i", -1), spear.get("own", ""), army.hash(), pursuit.hash(), plan.hash(), foe.hash(), (scenario.fingerprint() if mode == "war" else _whole(scenario.state).hash()) if scenario else 0])
	for u in units:
		if not u.alive(): h = h * 31 + 7; continue
		var bits := 0
		for on: bool in [u.routed, u.mounted, u.braced, u.wall, u.revealed, u.duped, u.pinned, u.charged, u.ambush, u.moved_now, u.ally, u.firm, u.loose, u.close, u.unseen, u.bolt == 1]: bits = bits * 2 + int(on)
		h = h * 31 + hash(Vector4(u.q * 64 + u.r, u.hp, u.mor, u.fat))
		h = h * 31 + (((((bits * 8 + u.facing) * 64 + u.taunt) * 8 + u.ready) * 4 + u.ph) * 16 + u.lvl) + hash(u.ai) + hash(u.side) + int(u.buff_atk * 100.0) + int(u.def_buff * 1000.0) + u.goal_q * 77 + u.goal_r
	for c in map.cells:
		if c.fire > 0 or c.gate_side != "": h = h * 31 + c.i * 4096 + c.fire * 512 + c.gate_hp + hash(c.gate_side)
	return h

const WAR_CHRON := 100          ## lines of the chronicle a war's save keeps

func to_dict() -> Dictionary:
	var cells := []
	for c in map.cells:
		if c.fire or c.gate_hp or c.gate_side != "" or c.own != "" or c.style != "" or c.name != "" or c.big != "":
			cells.append({"i": c.i, "fire": c.fire, "gate_hp": c.gate_hp, "gate_side": c.gate_side, "own": c.own, "style": c.style, "name": c.name, "big": c.big, "big_s": c.big_s})
	# a war kills more companies than it keeps, and nobody asks after them again once their fight is over. The same goes for
	# what the chronicle said twenty turns ago
	var war := mode == "war"
	var kept := Fields.members(self) if war else {}
	var us := []
	for u in units: if not war or u.alive() or u.hid or kept.has(u.id): us.append(u.to_dict())
	return {"v": 1, "orders": 1, "rows": Array(map.rows_src), "geo": map.geo, "cells": cells, "units": us, "turn": turn, "turn_side": turn_side,
		"phase": phase, "cp": cp, "cp_max": cp_max, "mom": mom, "diff": diff, "mode": mode, "chapter": chapter, "weather": weather,
		"skills": skills, "sp": sp, "hero_name": hero_name, "next_uid": next_uid, "rng_seed": str(rng.seed), "rng_state": str(rng.state),
		"lost": lost, "lost_own": lost_own, "slain": slain, "duel_used": duel_used, "sup": sup, "chron": chron.slice(-WAR_CHRON) if war else chron, "first_blow": first_blow, "cmd_used": cmd_used, "flank_mom": flank_mom, "spear": spear, "king": king, "foe_mom": foe_mom, "plan": plan, "foe": foe, "army": army, "pursuit": pursuit,
		"scenario": scenario.id() if scenario else "", "scenario_state": scenario.state if scenario else {}}

## rebuild a battle from to_dict(). `roster` lets companies find their campaign records again by uid
static func from_dict(o: Dictionary, roster: Array = [], hero_rec = null) -> Battle:
	var b := Battle.new()
	b.turn_started = true
	b.map = HexMap.parse(PackedStringArray(o.rows), o.geo)
	for c in o.cells:
		var cell: Cell = b.map.cells[int(c.i)]
		cell.fire = int(c.fire); cell.gate_hp = int(c.gate_hp); cell.gate_side = c.gate_side; cell.own = c.own; cell.style = c.style; cell.name = c.name
		cell.big = c.get("big", ""); cell.big_s = float(c.get("big_s", 0.0))
	var by_uid := {}
	for r in roster: by_uid[r.get("uid", "")] = r
	for ud in o.units:
		var u := Unit.from_dict(ud)
		if u.hero and u.side == "A" and hero_rec is Dictionary: u.rec = hero_rec
		elif u.rec is Dictionary and by_uid.has(u.rec.get("uid", "")): u.rec = by_uid[u.rec.uid]
		b.units.append(u)
		if u.alive(): b.occ[b.hex_of(u).i] = u
		elif u.hid and u.side == "B": b.lair[b.hex_of(u).i] = u
	for k in ["turn", "cp", "cp_max", "mom", "chapter", "sp", "next_uid", "lost", "lost_own", "slain"]: b.set(k, int(o[k]))
	for k in ["turn_side", "phase", "mode", "weather", "hero_name"]: b.set(k, o[k])
	b.diff = float(o.diff); b.skills = o.skills; b.duel_used = o.duel_used; b.sup = o.sup; b.chron = o.chron
	b.first_blow = o.get("first_blow", false)
	b.flank_mom = int(o.get("flank_mom", 0))
	b.spear = KingSpear.tidy(o.get("spear", {}))
	b.king = King.tidy(o.get("king", {}))
	b.foe_mom = int(o.get("foe_mom", 0))
	b.plan = Plan.tidy(o.get("plan", {}))
	b.foe = Foe.tidy(o.get("foe", {}))
	b.army = Army.tidy(o.get("army", {}))
	b.pursuit = Pursuit.tidy(o.get("pursuit", {}))
	var used: Dictionary = o.get("cmd_used", {})
	for k in used: b.cmd_used[k] = int(used[k])
	b.rng.seed = int(o.rng_seed); b.rng.state = int(o.rng_state)
	if o.scenario != "":
		b.scenario = Chapters.make(o.scenario)
		b.scenario.battle = b
		b.scenario.state = o.scenario_state
		b.scenario.relink()
		Rivals.tidy(b)
	# a story battle saved when they still went for the enemy by themselves
	if b.mode != "war" and not o.has("orders"): for u in b.units: if u.side == "A" and not u.hero and u.order != "hold": u.order = "with"
	if not o.has("army"): Army.adopt(b)
	if not o.has("plan"): Plan.adopt(b)
	return b
