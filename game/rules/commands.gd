class_name Commands
extends RefCounted
## The general's commands: what momentum buys. Each is a skill with an `act`, open to anyone who has learned it
## ("press" is known from the start). A command is given once a turn. Some want a target first:
##   tgt ""      nothing to pick        "ours" / "foe"   a company
##   tgt "hex"   any hex in reach       "swap"           two of our own companies

const FOOT := ["heavy", "spear", "pike"]
const SHOOTERS := ["missile", "skirm"]
const SKY := 9           ## strength lost under the arrows, for each company shooting
const SKY_MAX := 5

static func known(b: Battle) -> Array:
	var out := ["press"]
	for k in DB.data().skills: if k in b.skills and DB.skill(k).has("act"): out.append(k)
	return out

## why a command can't be given now, or "" when it can
static func why_not(b: Battle, k: String) -> String:
	var S := DB.skill(k)
	if not k in known(b): return "Not learned"
	if b.phase != "player" or b.over: return "Not your turn"
	if Pursuit.on(b): return "The battle is won"
	var h := b.hero_of("A")
	if not h: return "%s isn't on the field" % b.hero_name
	if k == "t8" and b.cmd_used.has(k): return "The reserve has already come up"
	if b.cmd_used.get(k, 0) == b.turn: return "Already used this turn"
	if b.mom < int(S.cost): return "Needs %d momentum" % int(S.cost)
	if k == "burn" or S.act == "burn": if b.wx_wet(): return "Too wet to burn"
	match S.act:
		"wind": if not h.acted: return "%s still has his orders to give" % b.hero_name
		"feign": if not in_circle(b).any(func(u: Unit) -> bool: return _can_again(b, u)): return "Nobody in the circle has acted yet"
		"sky": if shooters(b).is_empty(): return "No archers or skirmishers in the command circle"
		"lock": if not in_circle(b).any(func(u: Unit) -> bool: return u.cls in FOOT and not u.routed and Rivals.obeys(b, u)): return "No foot in the command circle"
		"reserve": if b.free_near(b.hex_of(h)) == null: return "No room beside %s" % b.hero_name
	if S.tgt != "" and targets(b, k).is_empty(): return {"ours": "Nobody in the circle has acted yet", "foe": "No enemy to use it on", "hex": "Nothing in reach", "swap": "No two companies to swap"}[S.tgt]
	return ""

static func in_circle(b: Battle) -> Array[Unit]:
	var out: Array[Unit] = []
	for u in b.side_units("A"): if b.in_radius(u): out.append(u)
	return out

static func shooters(b: Battle) -> Array[Unit]:
	return in_circle(b).filter(func(u: Unit) -> bool: return u.cls in SHOOTERS and not u.routed and Rivals.obeys(b, u))

## the hexes a command can be aimed at. For a swap, `first` is the company already picked
static func targets(b: Battle, k: String, first: Unit = null) -> Array[Cell]:
	var S := DB.skill(k)
	var h := b.hero_of("A")
	var out: Array[Cell] = []
	if not h: return out
	var reach := int(S.get("rng", 0))
	match S.act:
		"again":
			for u in in_circle(b): if _can_again(b, u): out.append(b.hex_of(u))
		"swap":
			var l := in_circle(b).filter(func(u: Unit) -> bool: return u.cls != "siege" and not u.routed and u != first and Rivals.obeys(b, u))
			for u: Unit in l:
				var other := [first] if first else l
				if other.any(func(o: Unit) -> bool: return o != u and b.step_cost(u, b.hex_of(o)) < 99 and b.step_cost(o, b.hex_of(u)) < 99): out.append(b.hex_of(u))
		"taunt", "dupe", "bribe":
			for u in b.side_units("B"):
				if HexMap.dist(u, h) > reach or u.boss != "" or u.hero or u.routed or u.ai == "watch": continue
				if S.act == "bribe" and (u.cls == "ele" or (u.hp >= u.maxhp * 0.5 and u.mor >= u.mor_max * 0.5)): continue
				out.append(b.hex_of(u))
		"burn":
			for c in b.map.cells: if HexMap.dist(c, h) <= reach and burns(c): out.append(c)
		"sky":
			for c in b.map.cells: if HexMap.dist(c, h) <= reach and not c.edge: out.append(c)
	return out

static func burns(c: Cell) -> bool:
	return not (c.water() or c.edge or c.fire > 0 or c.t in ["sand", "mount", "wall", "gate"])

## what the arrows would do: company id -> strength lost
static func sky_hits(b: Battle, at: Cell) -> Dictionary:
	var n := mini(SKY_MAX, shooters(b).size())
	var out := {}
	for u in b.side_units("B"):
		if u.ai == "watch": continue
		var d := HexMap.dist(u, at)
		if d <= 1: out[u.id] = SKY * n if d == 0 else Battle.jround(SKY * n * 0.5)
	return out

## give the command. `at` is the hex aimed at, `with` the second company of a swap
static func use(b: Battle, k: String, at: Cell = null, with: Cell = null) -> bool:
	if why_not(b, k) != "": return false
	var S := DB.skill(k)
	if S.tgt != "" and not at in targets(b, k): return false
	var h := b.hero_of("A")
	var u := b.unit_at(at) if at else null
	if S.act == "swap" and (with == null or not with in targets(b, k, u)): return false
	b.mom -= int(S.cost)
	b.cmd_used[k] = b.turn
	b.follow = {}
	b.emit("command", {"k": k, "id": h.id, "i": at.i if at else b.hex_of(h).i, "r": b.cmd_radius()})
	b.log_chron("%s gave the order. %s." % [b.hero_name, S.n], "gold")
	match S.act:
		"press": b.cp += 1
		"wind": _fresh(b, h)
		"paean": for o in in_circle(b): o.buff_atk = 1.25
		"rally":
			for o in in_circle(b):
				o.lift(40)
				if o.routed and not Fields.is_broken(b, o): o.routed = false; o.acted = true; b.emit("rally", {"id": o.id})
		"again": _fresh(b, u)
		"feign": for o in in_circle(b): if not o.hero and not o.routed and not Bolting.out_of_hand(b, o) and Rivals.obeys(b, o): _fresh(b, o)
		"lock": for o in in_circle(b): if o.cls in FOOT and not o.routed and Rivals.obeys(b, o): o.wall = true; b.text(o, "Shield wall", "warn")
		"swap":
			var o := b.unit_at(with)
			_swap(b, u, o)
		"taunt":
			u.taunt = h.id
			b.text(u, "Challenged", "warn")
		"dupe":
			u.duped = true
			b.text(u, "False orders", "warn")
		"bribe":
			b.slain += 1
			u.routed = false
			b.withdraw([u], "%s took Menon's silver and went home." % u.name if b.hero_name == "Menon" else "%s took the silver and went home." % u.name)
			u.hp = 0          # bought is as good as beaten, for his army
		"burn": b.ignite_hex(at)
		"sky":
			var hits := sky_hits(b, at)
			b.emit("sky", {"i": at.i, "from": shooters(b).map(func(o: Unit) -> int: return o.id)})
			for id: int in hits:
				var o := b.unit_by_id(id)
				if not o.alive(): continue
				b.apply_damage(o, hits[id], null)
				b.emit("hurt", {"id": id, "dmg": hits[id], "hp": o.hp, "why": "sky"})
			b.check_boss_phases()
		"reserve":
			var c := b.free_near(b.hex_of(h))
			var o := b.mk_unit("argyraspid", "A", c.q, c.r, {"name": "The King's Reserve", "lvl": clampi(h.lvl, 3, 9), "facing": h.facing})
			o.acted = true
			b.emit("banner", {"text": "The King's Reserve", "sub": "Silver Shields, sent by %s" % ("Ptolemy" if Story.now(b.scenario).get("kingDead") else "Alexander"), "kind": "gold"})
	b.after_action()
	return true

## a company that has had its turn and could be given another. One whose beasts have bolted couldn't
static func _can_again(b: Battle, u: Unit) -> bool: return u.acted and not u.hero and not u.routed and not Bolting.out_of_hand(b, u) and Rivals.obeys(b, u)

static func _fresh(_b: Battle, u: Unit) -> void:
	u.acted = false; u.away = false; u.moved_now = false; u.charged = false
	u.paid = 0

static func _swap(b: Battle, u: Unit, o: Unit) -> void:
	var ha := b.hex_of(u)
	var hb := b.hex_of(o)
	b.occ.erase(ha.i); b.occ.erase(hb.i)
	u.q = hb.q; u.r = hb.r; o.q = ha.q; o.r = ha.r
	b.occ[hb.i] = u; b.occ[ha.i] = o
	b.emit("move", {"id": u.id, "path": [[ha.q, ha.r], [hb.q, hb.r]], "facing": u.facing})
	b.emit("move", {"id": o.id, "path": [[hb.q, hb.r], [ha.q, ha.r]], "facing": o.facing, "with_prev": true})
	if b.scenario: b.scenario.on_move(u, hb); b.scenario.on_move(o, ha)
	b.arrived(u); b.arrived(o)
