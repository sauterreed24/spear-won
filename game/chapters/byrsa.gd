class_name ChapterByrsa
extends Scenario
## Chapter VII. The Walls of Carthage, summer 321 BC, dusk and a storm off the sea: the isthmus wall, its
## gates, and Hasdrubal on the Byrsa. Every choice of the campaign shows up here. Ported from src/74-act2.js BATTLES.byrsa.

## The city feeds its own defence. Until a company of ours marches into them, the stables in the wall send out
## elephants, the arsenal arms the citizens and the vow at the temple of Tanit steadies the Sacred Band. The
## straight road from the main gate passes none of them. Storm the hill early against all three, or take the
## quarters first: with the last one gone Hasdrubal has nothing to hold the hill for, and comes down.
const SHORT := {"stables": "stables", "arsenal": "arsenal", "temple": "temple"}
const VOW := 0.8
const LONG := 14               ## from this turn, once a gate is down, the city wants it over, as at Lilybaeum
const CITY := 4                ## and what that costs its army each turn

var boss: Unit

func id() -> String: return "byrsa"
func objective() -> String:
	var left := quarters_held().map(func(q: Dictionary) -> String: return SHORT[q.k])
	if left.size() == 3: return "Break Hasdrubal's army. Each of his three quarters you take shakes it"
	if left.size() == 2: return "Break Hasdrubal's army. He still has the %s and the %s" % left
	if left.size() == 1: return "Break Hasdrubal's army. He still has the %s" % left[0]
	return "Break Hasdrubal's army"
func enemy_name() -> String: return "The citizens of Carthage"

func _flag(k: String) -> bool: return camp != null and camp.flag(k)

## along the shore, if you've given him the wing
func wing_flag() -> Array: return [3, 9]

func setup() -> void:
	var rows := PackedStringArray([
		"hh..,.fWTTTTwTTTSSSS",
		"h..r..,WTTTATTTTTSSS",
		"..r....WTT.rTTTTTSSS",
		".r..,..GrrrrhFhTTTSS",
		"r...ff.WTTTThhhTTTSS",
		".C..ff.WTT.TTTTTsSSS",
		"r......GrrrrTTTTssSS",
		".r..,..WTTTTTTTsSSSS",
		"..r...." + ("G" if _flag("bostarSpared") else "W") + "TTT.TTssSSSS",
		"mm.r...WTTsssssSSSSS",
		"mmmmr..WssSSSSSSSSSS",
		"SSSSSssWSSSSSSSSSSSS"])
	battle.map = HexMap.parse(rows, "carthage")
	for c in battle.map.cells:
		if c.t in ["town", "wall", "gate", "fort", "temple"]: c.own = "car"; c.style = "punic"
	at(13, 3).big = "citadel"; at(13, 3).big_s = 0.55
	var g1 := at(7, 3)
	g1.gate_hp = roundi(260 * battle.diff); g1.gate_side = "B"
	var g2 := at(7, 6)
	g2.gate_hp = 20 if _flag("bomilcarDeal") else roundi(260 * battle.diff); g2.gate_side = "B"; g2.name = "Tunis gate"
	if _flag("bostarSpared"):
		var g3 := at(7, 8)
		g3.gate_hp = 30; g3.gate_side = "B"; g3.name = "Fishermen's gate"
	quarter("stables", 9, 5, "Elephant stables")
	quarter("arsenal", 12, 7, "Arsenal")
	quarter("temple", 11, 1, "Temple of Tanit")
	at(1, 5).own = "mac"
	spawn_roster(spots([[1, 5], [2, 4], [2, 6], [3, 5], [0, 4], [0, 6], [3, 3], [3, 7], [1, 3], [1, 7], [4, 5]]), 10)
	F("lithobolos", 4, 2, {"lvl": 5}); F("lithobolos", 4, 7, {"lvl": 5})
	boss = E("sacred", 13, 3, {"boss": "hasdrubal", "guard": 2})
	for row in [["sacred", 12, 2, 3], ["sacred", 12, 4, 3], ["sacred", 14, 4, 3], ["libyan", 8, 3, 2], ["libyan", 8, 6, 2], ["iberian", 9, 4, 3],
			["iberian", 12, 8, 3], ["slinger", 8, 1, 4], ["slinger", 8, 5, 4], ["slinger", 8, 8, 4], ["celt", 10, 5, 0], ["elephant", 11, 6, 4], ["libyan", 10, 1, 3]]:
		E(row[0], row[1], row[2], {"lvl": Lv(10), "guard": row[3]})
	if not _flag("bomilcarExposed"): E("punicCav", 11, 7, {"lvl": Lv(10)})
	state.boss = boss.id

## he holds the Byrsa until he is wounded or has lost all three quarters
func boss_holds() -> bool: return true
func pursued() -> bool: return false
## the king over the wall, as at the town of the Mallians. A quarter he is beside can do nothing while he's in there
func draws(u: Unit) -> Unit: return Leap.draws(battle, u) if state.has("leap") else null
func holds(k: String) -> bool:
	if not state.has("leap"): return super(k)
	for q in state.get("quarters", []): if q.k == k: return q.own == "B" and not Leap.stops(battle, q)
	return false
func bot_piece(_b: Bot, when: String) -> void:
	if when != "orders": return
	Leap.reach_him(battle)
	Leap.bot_orders(battle)

func comes_down() -> bool: return quarters_held().is_empty()
func plans() -> Array: return ["reserve", "retreat", "refuse"]
func plan_waits(_kind: String) -> bool: return true
## up the main street, with the Sacred Band in the side doors
func plan_ground(kind: String) -> Dictionary: return {"at": [[10, 3]], "run": [[12, 3], [11, 3]], "lair": [[12, 2], [12, 4]]} if kind == "retreat" else {}
func commit_line(_b: Unit) -> Array:
	if quarters_held().size(): return [{"c": "hasdrubal", "t": "I won't bleed to death behind a door. Open it."}]
	return [{"c": "hasdrubal", "t": "He has the rest of the city. There's nothing left up here to guard. Open the doors, I'm going down to him."}]

func dmg_mult(_a: Unit, d: Unit, _ranged: bool, mods: Array) -> float:
	if d == Leap.who(battle):
		mods.append(["The wall at his back" if d.king else "The wall at their backs", Leap.HALF])
		return Leap.HALF
	if d.side != "B" or not (d.boss != "" or d.t == "sacred") or not holds("temple"): return 1.0
	mods.append(["Vow to Tanit", VOW])
	return VOW

func on_move(u: Unit, h: Cell) -> void:
	match take_quarter(u, h):
		"stables":
			battle.emit("banner", {"text": "The stables are ours", "sub": "No more elephants, and one of theirs changes sides", "kind": "gold"})
			reinforce([[9, 5, "elephant", "A", {"ally": true, "lvl": 6, "name": "The Captured Elephants"}]])
		"arsenal":
			battle.emit("banner", {"text": "The arsenal is ours", "sub": "No more arms for the citizens", "kind": "gold"})
		"temple":
			battle.emit("banner", {"text": "The temple is ours", "sub": "The Sacred Band's vow is broken", "kind": "gold"})
		_: return
	if quarters_held().is_empty(): say([{"c": "ptolemy", "t": "That's the last of them, {H}. Watch the hill. He has no reason to stay on it now."}])

func cell_note(c: Cell) -> String:
	for q in state.get("quarters", []):
		if int(q.i) != c.i: continue
		if q.own == "A": return "[color=#eabd45]Ours.[/color]"
		if Leap.stops(battle, q): return "[color=#ff9d86]Theirs.[/color] Nothing comes out of it while %s is this close." % ("the king" if Leap.who(battle).king else Leap.who(battle).name)
		return "[color=#ff9d86]Theirs.[/color] " + str({"stables": "He can send elephants out of it until you take it.", "arsenal": "He can arm the citizens from it until you take it.",
			"temple": "While it stands, Hasdrubal and the Sacred Band take a fifth less damage."}[q.k])
	return ""

## what the quarters still in their hands can send him when he calls for it
func called_up(k: String) -> void:
	if k == "doors" and holds("stables"):
		if not state.get("ele"):
			state.ele = 1
			say([{"c": "scout", "t": "Elephants coming out of the wall! They keep them inside it, in stalls."}])
		reinforce([[9, 5, "elephant", "B", {"lvl": Lv(9)}]])
	if k == "arm" and holds("arsenal"):
		state.armed = int(state.get("armed", 0)) + 1
		reinforce([[12, 6, "militia", "B", {"fac": "car", "lvl": Lv(9), "name": "Citizens of Carthage"}]])

func relink() -> void:
	Leap.tidy(state)
	boss = battle.unit_by_id(int(state.boss))

func intro_lines() -> Array:
	var lost := "Hanno is dead and Bomilcar is on a cross in our own market." if _flag("bomilcarExposed") else "Hanno is dead, and nobody has seen much of Bomilcar since."
	var out := [
		{"c": "alexander", "t": "Carthage. Five hundred years old, and no enemy has ever got inside. Diades says the wall on the isthmus is the thickest he's ever seen. He can't wait to start on it.",
			"dead": {"c": "perdiccas", "t": "Carthage. Five hundred years old, and no enemy has ever got inside. He talked about it every night at supper. Diades says the wall on the isthmus is the thickest he's ever seen, and he can't wait to start on it."}},
		{"c": "hasdrubal", "sub": "Suffete of Carthage", "t": "I am Hasdrubal, suffete of Qart-hadasht. Our people sailed here from Tyre with Elissa, back when yours were herding goats in the hills of Macedon."},
		{"c": "hasdrubal", "t": lost + " So the Council has given the city to me. Our children call you the Dead King and hide under the bed. You took Tyre, king of Macedon. You won't take Carthage.",
			"dead": {"c": "hasdrubal", "t": lost + " So the Council has given the city to me. Your king took Tyre, and he isn't here. You won't take Carthage without him."}}]
	if _flag("bostarSpared"):
		out.append({"c": "bostar", "t": "Macedonian. You let me live on the beach at Lilybaeum. The fishermen use a small gate by the lake. Tonight it won't be barred. I'm doing this for my city. If it ends tonight, fewer of my people die."})
	if _flag("bomilcarDeal"):
		out.append({"c": "scout", "t": "Lamp in the Tunis gate. Bomilcar's men are holding it open for us."})
	if _flag("burned"):
		out.append({"c": "ptolemy", "t": "No ships behind us, {H}. Just that wall."})
	out.append_array([
		{"c": "ptolemy", "t": "I've had a potter from the lower town draw me a map. The elephants are stabled in the wall itself, just inside, between the two gates. The arsenal is down by the harbour. The Sacred Band swears its vow at the temple of Tanit, north of the main street."},
		{"c": "ptolemy", "t": "The potter says Hasdrubal walks the whole of it every night with a lamp, and he always stops at the same corners. He's an orderly man. Watch which corner he goes back to."},
		{"c": "alexander", "t": "And the main street goes straight up to Hasdrubal and passes none of them. Go up it now and he has all of that behind him. Take the city first and he has to come down to us. You'll be the one in the street, {H}. You choose. You've been doing it anyway.",
			"dead": {"c": "perdiccas", "t": "And the main street goes straight up to Hasdrubal and passes none of them. Go up it now and he has all of that behind him. Take the city first and he has to come down to us. You'll be the one in the street, {H}, so you choose. I never expected to say that to a file leader."}},
		{"c": "menon", "t": "Engines on the gates%s. I'll choose when I'm inside." % (", and %s behind them" % Story.yours(self, Story.FOOT) if Story.yours(self, Story.FOOT) != "" else "")}])
	return Story.heard(out, Story.now(self))

func on_turn(t: int, side: String) -> void:
	Leap.turn(battle, t, side)
	if t == 2 and side == "A" and _flag("numidAlly") and not state.get("num"):
		state.num = 1
		say([{"c": "naravas", "t": "My riders are out among their farms. Nobody gets through to the city today."}])
		reinforce([[0, 0, "numidian", "A", {"ally": true, "fac": "num", "lvl": 7, "name": "Naravas' Riders"}], [0, 9, "numidian", "A", {"ally": true, "fac": "num", "lvl": 7}]])
	if t == 3 and side == "A" and _flag("fleetKept") and not state.get("fleet"):
		state.fleet = 1
		battle.emit("fleet", {})
		say([{"c": "scout", "t": "Our fleet's in the harbour! Marines landing on the quays!"}])
		reinforce([[12, 9, "hypaspist", "A", {"ally": true, "lvl": 7, "name": "Marines of the Fleet"}], [13, 9, "hypaspist", "A", {"ally": true, "lvl": 7, "name": "Marines of the Fleet"}],
			[11, 9, "archer", "A", {"ally": true, "lvl": 7}]])
	if t == 4 and side == "A" and _flag("agaHired") and not state.get("aga"):
		state.aga = 1
		say([{"c": "agathocles", "t": "Harbour stairs again, {H}. I brought the Campanians. They're good at stairs."}])
		reinforce([[15, 8, "agathocles", "A", {"ally": true, "fac": "syr", "lvl": 8, "name": "Agathocles"}], [14, 8, "campanian", "A", {"ally": true, "fac": "cam", "lvl": 7}]])
	if side == "B" and t >= LONG and state.has("breach"):
		# two armies that could both rest went on in there past turn 30
		if not state.get("terms"):
			state.terms = 1
			say([{"c": "scout", "t": "There's a crowd at the foot of the hill. They're shouting at Hasdrubal to ask for terms."}])
		Army.hit(battle, "B", CITY, "city")
	if side == "B" and quarters_held().is_empty() and not state.get("sally"):
		# nothing left to guard: everyone still standing comes down the hill with him
		state.sally = 1
		for u in battle.side_units("B"): u.guard = 0
		reserves(boss)
	if t == 3 and side == "B" and _flag("sacked") and not state.get("cit"):
		state.cit = 1
		say([{"c": "hasdrubal", "t": "Remember Lilybaeum! Every citizen to the streets!"}])
		reinforce([[15, 2, "libyan", "B", {"lvl": Lv(10)}], [15, 6, "libyan", "B", {"lvl": Lv(10)}]])

## the last of the Sacred Band, once, at his side when he comes down
func reserves(_b: Unit) -> void:
	if state.get("band"): return
	state.band = 1
	reinforce([[14, 2, "sacred", "B", {"lvl": Lv(11)}], [14, 3, "sacred", "B", {"lvl": Lv(11)}]])

func on_gate(_g: Cell) -> void:
	battle.emit("banner", {"text": "The gate is breached", "kind": "gold"})
	state.breach = 1

func outro() -> Dictionary:
	var opts := [{"t": "Spare Carthage", "s": "It keeps its walls and its gods and gives up its fleet. Its ships carry the army to Italy, and to the Pillars of Heracles after that."},
		{"t": "Destroy Carthage", "s": "Burn it and sell its people, as Rome would in 146 BC. +8,000 drachmae."}]
	if _flag("agaHired"): opts.append({"t": "Give it to Agathocles", "s": "A Greek tyrant rules Carthage and pays you tribute."})
	return {"lines": Story.heard(Tale.found(self, "hasdrubal") + Tale.after(self, "hasdrubal") + [
		{"c": "hasdrubal", "t": "It's over, then. Do what you did at Tyre, Macedonian. We won't beg."},
		{"c": "alexander", "t": "You've been with me since the first beach, {H}. What would you do with this city?",
			"dead": {"c": "ptolemy", "t": "The marshals have been arguing for an hour and they've agreed on lunch. The men are looking at you, {H}. What would you do with this city?"}}], Story.now(self)),
		"who": "menon", "prompt": "Fires on the Byrsa light up the harbour. Everyone is looking at you.", "options": opts}

func choose(i: int) -> Dictionary:
	var lines: Array
	if i == 0:
		camp.data.flags.carthSpared = 1
		lines = [{"c": "alexander", "t": "Then it's my first city in the west. Ptolemy, write down that {H} suggested it.",
			"dead": {"c": "ptolemy", "t": "It stands, then. I'll write down that it was {H}'s idea."}},
			{"c": "ptolemy", "t": "I write everything down.", "dead": {"c": "perdiccas", "t": "Write down that I was against it."}}]
	elif i == 1:
		camp.data.flags.carthBurned = 1
		lines = [{"c": "alexander", "t": "Tyre again. So be it.", "dead": {"c": "perdiccas", "t": "Tyre again. He'd have done the same."}},
			{"c": "ptolemy", "t": "The king will want a list of everything in it by morning, {H}.", "dead": {"c": "ptolemy", "t": "He did, and he didn't sleep well after it. Perdiccas will want a list of everything in there by morning, {H}."}}]
	else:
		camp.data.flags.carthAga = 1
		lines = [{"c": "agathocles", "t": "King of Carthage. My father made pots. Don't look at me like that, Ptolemy. I'll be the most loyal tyrant the king ever had.",
				"dead": {"c": "agathocles", "t": "King of Carthage. My father made pots. Don't look at me like that, Ptolemy. I'll be the most loyal tyrant you ever had, whichever of you it turns out to be."}},
			{"c": "ptolemy", "t": "That's what worries me."}]
	return {"lines": Story.heard(lines, Story.now(self)), "talents": 800 if i == 1 else 300, "unlock": [],
		"log": ["Spared Carthage", "Destroyed Carthage", "Gave Carthage to Agathocles"][i], "act_end": true}

## the fleet that was kept at Cape Hermaeum, once it has rowed in
func ships() -> Array:
	if not state.get("fleet"): return []
	return [{"at": [11.4, 13.2], "yaw": -96, "rig": false}, {"at": [13.6, 12.9], "yaw": -84, "rig": false}, {"at": [16.4, 12.4], "yaw": -70, "rig": false},
		{"kind": "cargo", "at": [18.6, 9.6], "yaw": -40}, {"at": [22.0, 12.5], "yaw": -60}]
