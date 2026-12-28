class_name ChapterLuceria
extends Scenario
## Chapter IX. Luceria, summer 320 BC, noon: the open plain of Apulia with the town on its hill, a Samnite garrison starving inside
## it, and Lucius Papirius Cursor turned round to face us. Tablet has the rules and LuceriaTalk the words.

const ROWS := [
	",..,..hh.,..,...,..,",
	"..,..hhh..,...,.hh..",
	".,....hh.,..,..hhhh,",
	"...,.,.....,...hWWWW",
	".,...,..,......rWTTT",
	"...,....,.,...rrGTFT",
	".Crrrrrrrrrrrrr.WTTT",
	"...,..,...,..,..WWWW",
	".,..,....,....C.hhh.",
	"..,..,.w.,..,....,..",
	".,...ww..f.,..,..,..",
	"...,..w.fff..,....,.",
	",..,....ff..,...,..,",
	"..,..,..,....,..,..."]
## kind, column, row, what it does (Tablet.role). The last of them stay at home when Rome has nobody to send, and fewer of them when some of the men you let go are standing by
const LINE := [["hastati", 11, 5, ""], ["principes", 12, 7, ""], ["hastati", 11, 8, ""], ["triarii", 13, 4, "spear"], ["triarii", 13, 8, "spear"], ["triarii", 13, 6, "spear"],
	["velites", 10, 7, ""], ["equites", 13, 10, "horse"], ["principes", 15, 5, "reserve"], ["principes", 15, 7, "reserve"],
	["hastati", 11, 6, ""], ["principes", 12, 5, ""], ["velites", 10, 5, ""], ["equites", 13, 2, "horse"]]
const FEWER := {"killed": 2, "freed": 3}      ## the last of them who aren't there
const OWES := 4                 ## companies let go at the Forks that stand and watch
const STANDS := 6               ## and who went under the yoke there and won't run
const MORE := 2                 ## and the most of those who got out over the top that are here besides
const GATE := [[15, 6], [15, 4]]

var boss: Unit
var bot_how := "good"          ## for tools/luceria_probe.gd

func id() -> String: return "luceria"
func objective() -> String: return LuceriaTalk.objective(battle.turn >= Tablet.HUNGRY)
func enemy_name() -> String: return "Papirius moves"
func intro_lines() -> Array: return LuceriaTalk.intro(Story.now(self))
func meet_line(_who: String) -> String: return LuceriaTalk.meet()
func commit_line(_b: Unit) -> Array: return LuceriaTalk.commit()

func _flag(k: String) -> bool: return camp != null and camp.flag(k)
func _sat(k: String) -> Array: return camp.data.flags.get("caudine", {}).get(k, []) if camp else []

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "luceria")
	for c in battle.map.cells: if c.t in ["town", "wall", "gate", "fort"]: c.own = "sam"
	at(1, 6).own = "mac"
	at(14, 8).own = "rom"
	spawn_roster(spots([[2, 6], [4, 6], [4, 5], [4, 7], [4, 4], [4, 8], [3, 6], [3, 5], [3, 8], [4, 3], [4, 9]]), 10)
	boss = E("principes", 14, 6, {"boss": "papirius"})
	state.boss = boss.id
	var killed := _flag("forksKilled") and not _flag("lost_forks")
	var freed := _flag("forksFreed") and not _flag("lost_forks")
	var list: Array = LINE.slice(0, LINE.size() - int(FEWER.killed if killed else FEWER.freed if freed else 0))
	var lvl := Lv(11 if killed else 12)
	var roles := {}
	# (first, so that a quick march on our part never leaves him on the road: Roads.apply takes the last of a kind)
	var fab := E("equites", 16, 8, {"lvl": lvl + 1, "name": "Fabius' Horse"})
	roles[fab.id] = "reserve"
	state.fabius = fab.id
	for row: Array in list:
		var u := E(row[0], row[1], row[2], {"lvl": lvl})
		if row[3] != "": roles[u.id] = row[3]
	# whoever climbed out of the valley, and whoever was let go or shamed there, by name
	var sat := _sat("sat")
	var free := [[14, 1], [14, 11], [13, 12], [13, 0]]
	if _flag("forksYoke"):
		state.stands = []
		var pool := sat.duplicate()
		for u in battle.side_units("B"):
			if u.boss != "" or u == fab or state.stands.size() >= STANDS: continue
			for x: Dictionary in pool:
				if x.t != u.t: continue
				u.name = x.n; pool.erase(x); state.stands.append(u.id); break
		for i in 2: F("samnite", 3, [2, 10][i], {"lvl": 7, "name": ["Pontius' Samnites", "Samnites of Caudium"][i]})
	elif freed:
		state.owes = []
		for x: Dictionary in sat.filter(func(x: Dictionary) -> bool: return x.t in Tablet.ROMANS).slice(0, OWES):
			var p: Array = free.pop_front()
			state.owes.append(E(x.t, p[0], p[1], {"lvl": Lv(12), "name": x.n, "ai": "watch"}).id)
	var spare := [[14, 3], [14, 9]]
	for x: Dictionary in _sat("out").filter(func(x: Dictionary) -> bool: return x.t in Tablet.ROMANS).slice(0, MORE):
		var p: Array = spare.pop_front()
		E(x.t, p[0], p[1], {"lvl": Lv(12), "name": x.n})
	Tablet.join(battle, roles)
	_stand_fast()

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	for k: String in ["owes", "stands"]: if state.has(k): state[k] = state[k].map(func(x: Variant) -> int: return int(x))
	Tablet.tidy(battle)

func camp_at() -> Array: return [14, 8]
func plans() -> Array: return ["none"]
func of_carthage() -> bool: return false
func heard_of_us() -> bool: return false
func fate() -> String: return "taken"

# ------------------------------------------------------------------ the tablet

func told(u: Unit) -> Dictionary: return Tablet.told(battle, u)
func blow_mult(a: Unit, d: Unit, ranged: bool, flank: int, mods: Array) -> float:
	# (the bots who don't look: "blind" never sees that he's ready, and "stubborn" likes the way he opened ready for best of all)
	if bot_how != "good" and battle.auto and battle.blow != [a.id, d.id]: return 2.5 if bot_how == "stubborn" and a.side == "A" and Tablet.kind(a, ranged, flank) == state.tab.first else 1.0
	return Tablet.dulls(battle, a, d, ranged, flank, mods)
func answer(a: Unit, d: Unit, ranged: bool, flank: int) -> Array:
	return [] if bot_how != "good" and battle.auto and battle.blow != [a.id, d.id] else Tablet.answers(battle, a, d, ranged, flank)
func break_price(a: Unit, d: Unit, ranged: bool, flank: int) -> int: return Tablet.price(battle, a, d, ranged, flank)
func on_broke(d: Unit, src: Unit) -> void:
	var was: int = Tablet.of(battle).out.size()
	Tablet.broke(battle, d, src)
	if was != Tablet.of(battle).out.size() and Tablet.of(battle).blow != Tablet.ready(battle): _once("unread")
func turn_ending() -> void: Tablet.turn_ending(battle)
func his_done() -> void: Tablet.done(battle)
func stuck(u: Unit) -> bool: return Tablet.idle(battle, u)
func on_attack(_a: Unit, d: Unit) -> void:
	if not Tablet.idle(battle, d): return
	for id: int in state.owes:
		var u := battle.unit_by_id(id)
		if u: u.ai = ""
	state.erase("owes")
	_once("owed")
	battle.emit("banner", {"text": "They were only watching", "sub": "The companies you let go at Caudium will fight now", "kind": "red"})

func _once(k: String) -> void:
	if state.tab.said.has(k): return
	state.tab.said[k] = 1
	say(LuceriaTalk.ONCE[k])

## went under the yoke. Won't run
func _stand_fast() -> void:
	for id: int in state.get("stands", []):
		var u := battle.unit_by_id(id)
		if u and u.alive(): u.firm = true

func on_turn(t: int, side: String) -> void:
	if side == "B":
		var was: String = Tablet.ready(battle)
		var sent := int(state.tab.sent)
		Tablet.turn(battle, side)
		_stand_fast()
		if Tablet.ready(battle) != was:
			battle.emit("banner", {"text": "A Roman trumpet", "sub": LuceriaTalk.WAYS[Tablet.ready(battle)].how, "kind": "red"})
			_once("trumpet")
		if sent == 0 and int(state.tab.sent) != 0: _once("reserve")
	elif t >= Tablet.HUNGRY:
		_once("hunger")
		Army.hit(battle, "A", Tablet.HUNGER, "hunger")

## the garrison has been watching from the wall
func after_action() -> void:
	if state.has("open") or battle.over or Army.morale(battle, "B") > Tablet.OPEN or Army.broken(battle, "B"): return
	state.open = battle.turn
	var g := at(16, 5)
	g.gate_hp = 0
	battle.emit("banner", {"text": "The gates of Luceria open", "sub": "The garrison comes out behind them", "kind": "gold"})
	_once("gates")
	reinforce(GATE.map(func(p: Array) -> Array: return [p[0], p[1], "samnite", "A", {"ally": true, "lvl": 6, "name": "The Garrison of Luceria", "facing": 3}]))

# ------------------------------------------------------------------ that evening

func outro() -> Dictionary:
	return {"lines": ([LuceriaTalk.FOUND.duplicate()] if state.get("general") == "dead" else []) + LuceriaTalk.score(int(state.tab.n)) + LuceriaTalk.night(Story.now(self)), "who": "menon", "head": "The lictor's axe", "prompt": LuceriaTalk.PROMPT,
		"options": LuceriaTalk.options().map(func(o: Array) -> Dictionary: return {"t": o[0], "s": o[1]})}

const DID := ["papiriusOwes", "papiriusHeld", "fabiusJoined"]
func choose(i: int) -> Dictionary:
	# (he kept the field, so there is nobody to settle about)
	if Retreat.sounded(battle): return {"lines": [], "talents": 0, "unlock": [], "log": "", "final": true}
	camp.data.flags[DID[i]] = 1
	return {"lines": LuceriaTalk.after(i, Story.now(self)), "talents": [0, 300, 0][i], "unlock": ["equites"] if i == LuceriaTalk.FABIUS else [], "log": LuceriaTalk.log(i), "final": true}
