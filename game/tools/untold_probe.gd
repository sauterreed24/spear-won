extends SceneTree
## What the companies a player gives no order do, and whether the red line about Menon tells the truth. The other probes'
## player gives every order himself, so they see next to nothing of either. This one leaves some of his companies alone each
## turn, as people do, and never tells anybody "go at them".
## godot --headless --path . -s tools/untold_probe.gd -- story <battle key> <diff> <games> [first seed] [share told, 0.5]
## godot --headless --path . -s tools/untold_probe.gd -- war <mac:car:m:1.0> <wars> [first seed] [share told] [turn limit]
## BOLD=1: Menon goes at them himself, which is what brings him into danger. The bot is careful with him.
## KEEP: a folder with the armies that come to each story battle (battle_probe.gd), so two versions of the rules get the same.
## One line of JSON for each battle or war, starting with UNTOLD. tools/godot/untold_probe.sh runs many and adds them up.

const Camps := preload("res://tools/plan_probe.gd")
const HURT := 0.55
const NEAR := 2
const REACH := 4

var share := 0.5
var bold := false
var o := {}

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var war: bool = a[0] == "war"
	var x: PackedStringArray = a[1].split(":")
	var games := int(a[2] if war else a[3])
	var rest: Array = a.slice(3 if war else 4)
	var first := int(rest[0]) if rest.size() else 100
	share = float(rest[1]) if rest.size() > 1 else 0.5
	bold = OS.get_environment("BOLD") != ""
	for k in games:
		var s := first + k
		seed(s)
		var b: Battle
		if war:
			Landing.by_itself = false
			b = War.create(x[0], x[1], x[2], float(x[3]), s)
			var w := b.scenario as War
			if not w.state.landing.is_empty() and w.state.landing.side == "A": Landing.land(w, Landing.bot_pick(w))
		else: b = Chapters.make(a[1]).build(_camp(a[1], float(a[2]), k % 4), float(a[2]), s)
		play(b, s, war, int(rest[2]) if rest.size() > 2 else 30)
		o.merge({"key": a[1], "diff": float(x[3]) if war else float(a[2]), "seed": s})
		print("UNTOLD ", JSON.stringify(o))
	quit()

func _camp(key: String, diff: float, i: int) -> Campaign:
	var keep := OS.get_environment("KEEP")
	var at := "%s/%s-%s-%d.json" % [keep, key, diff, i]
	if keep != "" and FileAccess.file_exists(at): return Campaign.from_json(FileAccess.get_file_as_string(at))
	var kept: String = Camps.camp_at(key, diff, 7 + i).to_json()
	if keep != "": FileAccess.open(at, FileAccess.WRITE).store_string(kept)
	return Campaign.from_json(kept)

func play(b: Battle, s: int, war: bool, most: int) -> void:
	# left: company-turns without an order. In those: struck blows, dealt and took back for them, went (moved), alone: ended
	# with nobody of ours within NEAR, hurt_on: went nearer the enemy, to within REACH of him, with under HURT of its men, wet: went into water or over
	# it, own: broke or fell in its own go, his: in the enemy's turn after it, cost: strength lost in both
	o = {"left": 0, "told": 0, "struck": 0, "dealt": 0, "took": 0, "went": 0, "alone": 0, "hurt_on": 0, "wet": 0, "own": 0, "his": 0, "cost": 0, "warn": [], "king": []}
	b.auto = true
	var bot: RefCounted = WarBot.new(b) if war else Bot.new(b)
	if not war: bot.before()
	b.start()
	var orders := {}
	while not b.over and b.turn <= most:
		for u in b.side_units("A"): if not orders.has(u.id): orders[u.id] = u.order
		var h := b.hero_of("A")
		var kept: Array[Unit] = []
		for u in b.side_units("A"):
			if u.hero or u.king or u.wing != "" or not b.can_order(u): continue
			if absi(hash([s, b.turn, u.id])) % 100 >= share * 100: kept.append(u); u.acted = true
		if bold and h and b.can_order(h) and not Pursuit.on(b):
			if b.in_contact(h) or b.turn > 1: b.ai_unit(h, "advance"); b.after_action()
		bot.turn()
		if b.over: break
		for u in kept: if u.alive() and not u.routed: u.acted = false
		if not war: for u in b.side_units("A"): if orders.has(u.id): u.order = orders[u.id]
		if Pursuit.on(b): b.end_player_turn(); continue
		_turn(b, h)
	var gone := 0
	for u in b.units: if u.side == "A" and not u.hero and not u.king and (not u.alive() or u.routed): gone += 1
	o.merge({"win": b.won, "over": b.over, "turns": b.turn, "lost": b.lost, "slain": b.slain, "gone": gone})

func _turn(b: Battle, h: Unit) -> void:
	b.events.clear()
	var L := b.on_their_own()
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return not u.routed).map(func(u: Unit) -> Cell: return b.hex_of(u))
	var at := {}                 # where each of ours stands
	for u in b.side_units("A"): at[u.id] = b.hex_of(u)
	var mine := {}
	for u in L: mine[u.id] = {"hp": u.hp, "hurt": u.hp < u.maxhp * HURT, "at": at[u.id]}
	o.left += L.size()
	o.told += b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king and u.wing == "" and u.paid >= 0).size()
	var t := b.turn
	b.compute_intent()
	var watched := {}
	for u: Unit in [h, King.unit(b)]:
		if u == null or not u.alive(): continue
		watched[u.id] = _warned(b, u)
		watched[u.id].merge({"t": t, "hp": roundi(u.hp), "max": u.maxhp, "lost": 0})
	b.end_player_turn()
	var his := false
	var near := func(c: Cell) -> int:
		var d := 99
		for f: Cell in foes: d = mini(d, HexMap.dist(c, f))
		return d
	for e: Dictionary in b.events:
		if e.e == "turn" and e.side == "B":
			his = true
			for id: int in mine:
				var c: Cell = at[id]
				if c != mine[id].at:
					o.went += 1
					if mine[id].hurt and near.call(c) <= REACH and near.call(c) < near.call(mine[id].at): o.hurt_on += 1
				if not at.keys().any(func(k: int) -> bool: return k != id and b.unit_by_id(k) != null and HexMap.dist(at[k], c) <= NEAR): o.alone += 1
		elif e.e == "turn" and e.side == "A" and his: break
		elif e.e == "move" and at.has(e.id):
			var p: Array = e.path
			at[e.id] = b.map.hex_at(p[-1][0], p[-1][1])
			if not his and mine.has(e.id) and not mine[e.id].at.water() and p.any(func(q: Array) -> bool: return b.map.hex_at(q[0], q[1]).water()): o.wet += 1
		elif e.e == "strike":
			if mine.has(e.a) and not his and not e.counter: o.struck += 1; o.dealt += e.dmg
			if mine.has(e.d): o.cost += e.dmg; if not his: o.took += e.dmg
			if watched.has(e.d): watched[e.d].lost += roundi(e.dmg)
		elif e.e == "hurt":
			if mine.has(e.id): o.cost += e.dmg
			if watched.has(e.id): watched[e.id].lost += roundi(e.dmg)
		elif (e.e == "die" or e.e == "rout") and mine.has(e.id) and not mine[e.id].has("gone"):
			mine[e.id].gone = true
			o["his" if his else "own"] += 1
	for id: int in watched:
		watched[id].fell = b.unit_by_id(id).hp <= 0
		var rows: Array = o.warn if h and id == h.id else o.king
		rows.append(watched[id])
	b.events.clear()

## "could" for the red line, "soft" for the quiet one. (Rules from before there were two of them said it whenever the worst was enough)
static func _says(b: Battle, most: int, hits: int, hp: float) -> String:
	if not b.has_method("outlook"): return "could" if most >= hp else ""
	return {"fall": "could", "hurt": "soft", "": ""}[b.call("outlook", most, hits, hp).word]

## what the screen would say of him, worked out as it does (BattleView._in_danger, most_on, KingOrders.warning)
func _warned(b: Battle, h: Unit) -> Dictionary:
	var hits: int = b.intent.get("hits", {}).get(h.id, 0)
	var sum := 0.0
	for e in b.side_units("B"):
		if e.routed or HexMap.dist(e, h) > e.mv + maxi(e.rng.y, 1) + 2: continue
		var from := b.hex_of(e)
		sum += maxf(b.calc(e, h, from, false).dmg, b.calc(e, h, from, true).dmg if e.rng.y > 1 else 0.0) * 1.6
	var asked := hits > 0 or sum >= h.hp
	var d: Dictionary = b.danger_at(h, b.hex_of(h)) if asked else {}
	var most := maxi(int(d.get("dmg", 0)), hits)
	# (what each of them would do from where it stands, and how many others of ours it could go for, to look into it further)
	var blows: Array = d.get("ids", []).map(func(id: int) -> Array:
		var e := b.unit_by_id(id)
		var near := b.side_units("A").filter(func(u: Unit) -> bool: return u != h and not u.routed and HexMap.dist(u, e) <= e.mv / 2 + e.rng.y).size()
		return [b.calc(e, h, b.hex_of(e), e.rng.y > 1).dmg, near, HexMap.dist(e, h)])
	return {"hits": hits, "strike": b.intent.list.filter(func(x: Dictionary) -> bool: return int(x.t) == h.id).size(), "most": most, "n": d.get("ids", []).size(), "blows": blows, "said": _says(b, most, hits, h.hp)}
