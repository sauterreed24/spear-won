class_name ChapterLily
extends Scenario
## Chapter IV. The Walls of Lilybaeum, autumn 322 BC, night: engines against the gate, Hamilcar in the citadel.
## Ported from src/60-modes.js BATTLES.lily.

const LONG := 8               ## from this turn, once the gate is down, the city wants it over
const CITY := 3                ## and what that costs the garrison each turn
const SEA := 180.0            ## strength of the sea gate, when nobody has told us where to hit it
const STREETS := 1.4           ## how much harder ours hit hand to hand in the town once a gate is down
const ALLEYS := 1.8            ## and his, who live there
const GATE := 4               ## heart the garrison loses when a gate goes
var boss: Unit

func id() -> String: return "lily"
func objective() -> String: return "Breach the walls and break Hamilcar's army"
func enemy_name() -> String: return "The garrison of Lilybaeum"

func _flag(k: String) -> bool: return camp != null and camp.flag(k)

func setup() -> void:
	var rows := PackedStringArray([
		"SSSSSSWhh...ff..,...",
		"SSSTTTW.....f..r....",
		"SSTTTTW....,...r..,.",
		"SSTFTTW.....r.r.....",
		"SSTTTTG...r...r....,",
		"SSSTTTW.rr.......f..",
		"SSTTTTW..,.ff.......",
		"SSTTTTW....fff..,...",
		"SSSTTTG.....f....C..",
		"SSSsssW.....,.......",
		"SSSSssW......,....f.",
		"SSSSSSS............."])
	battle.map = HexMap.parse(rows, "lily")
	for c in battle.map.cells:
		if c.t in ["town", "wall", "gate", "fort"]: c.own = "car"; c.style = "punic"
	at(3, 3).big = "citadel"; at(3, 3).big_s = 0.5
	var g := at(6, 4)
	g.gate_hp = roundi(240 * battle.diff); g.gate_side = "B"
	# the smaller of the two. Bostar knows where it's cracked
	var sg := at(6, 8)
	sg.gate_hp = 50 if _flag("bostarSpared") else roundi(SEA * battle.diff); sg.gate_side = "B"; sg.name = "Sea gate"
	at(17, 8).own = "mac"
	spawn_roster(spots([[16, 7], [15, 6], [15, 8], [14, 7], [16, 9], [13, 6], [13, 8], [14, 9], [17, 6], [12, 7]]), 9)
	F("lithobolos", 12, 5, {"lvl": 3}); F("lithobolos", 12, 9, {"lvl": 3})
	if _flag("agaBetrayed"):
		F("hoplite", 14, 4, {"fac": "syr", "lvl": 4}); F("hoplite", 14, 10, {"fac": "syr", "lvl": 4})
	if _flag("elyAlly"): F("elymian", 17, 10, {"fac": "ely", "lvl": 4})
	boss = E("sacred", 3, 3, {"boss": "hamilcar", "guard": 2})
	for row in [["sacred", 4, 4, 3], ["sacred", 4, 2, 3], ["libyan", 5, 8, 3], ["libyan", 5, 3, 3], ["libyan", 5, 5, 3], ["libyan", 5, 7, 3], ["slinger", 4, 6, 5],
			["slinger", 3, 5, 5], ["slinger", 4, 8, 5], ["elephant", 3, 6, 4], ["libyan", 8, 2, 0], ["iberian", 9, 6, 0], ["slinger", 8, 9, 0]]:
		E(row[0], row[1], row[2], {"lvl": Lv(4), "guard": row[3]})
	state.boss = boss.id
	state.rope = Climbers.fresh()

func camp_at() -> Array: return [3, 3]
func plans() -> Array: return ["retreat", "hammer", "reserve"]
func plan_waits(kind: String) -> bool: return kind == "reserve"
## the companies in the field run for the gate, and the slingers inside have the range of the ground in front of it
func plan_ground(kind: String) -> Dictionary: return {"at": [[8, 4]], "run": [[7, 3], [7, 5]], "lair": [[5, 4], [5, 5]], "over": true} if kind == "retreat" else {}
## once there's a hole in his wall Hamilcar comes to it himself, and everyone in the town with him
func comes_down() -> bool: return state.has("breach")
## there is no rest to be had in a town with the enemy at its gates, for his men
func rests(u: Unit) -> bool: return u.side == "A" or not state.has("breach")
func cell_heal(u: Unit, h: Cell) -> int: return 0 if not rests(u) else h.heal()
## in the streets and the gateway nobody has room to give ground, and every blow hand to hand tells for more. For
## his men most of all, since they know where the next corner is
func dmg_mult(a: Unit, d: Unit, ranged: bool, mods: Array) -> float:
	if ranged or not state.has("breach") or not (_street(battle.hex_of(d)) or _street(battle.hex_of(a))): return 1.0
	var k := STREETS if a.side == "A" else ALLEYS
	mods.append(["No room to give way", k] if a.side == "A" else ["They know the streets", k])
	return k
func _street(c: Cell) -> bool: return c.t in ["town", "gate"]
func commit_line(_b: Unit) -> Array: return [{"c": "hamilcar", "t": "The Sacred Band can hold the streets without me. I'm going to the gate."}]

## three hundred men up the back of it, as at the Sogdian Rock
func on_attack(a: Unit, _d: Unit) -> void: if a.unseen: Climbers.seen(battle, "struck")
func on_move(u: Unit, h: Cell) -> void: if u.unseen and h == Army.camp(battle, "B"): Climbers.seen(battle, "camp")
func bot_piece(_b: Bot, when: String) -> void:
	if when == "before": Climbers.bot_sends(battle)
	elif when == "orders": Climbers.bot_orders(battle)

func relink() -> void:
	Climbers.tidy(state)
	boss = battle.unit_by_id(int(state.boss))

func intro_lines() -> Array:
	var out := [
		{"c": "alexander", "t": "Lilybaeum. Old Dionysius of Syracuse tried these walls fifty years ago and went home. They're thicker now. Diades says his engines don't care.",
			"dead": {"c": "ptolemy", "t": "Lilybaeum. Old Dionysius of Syracuse tried these walls fifty years ago and went home. They're thicker now. Diades says his engines don't care."}},
		{"c": "hamilcar", "sub": "Commander of Lilybaeum", "t": "King Alexander. Take gold and a treaty cut in bronze, and go home. I make that offer once.",
			"dead": {"c": "hamilcar", "sub": "Commander of Lilybaeum", "t": "Macedonians. Your king is dead and I'm sorry for it. Take gold and a treaty cut in bronze, and go home. I make that offer once."}},
		{"c": "alexander", "t": "Tell him Darius offered me half of Asia and his daughter. I didn't take those either."},
		{"c": "menon", "t": "The king says he's had better offers!", "dead": {"c": "menon", "t": "Darius offered him half of Asia and a daughter and he said no! Nobody's told us to start saying yes!"}},
		{"c": "hamilcar", "t": Retreat.taken(camp.data.flags if camp else {}) + " My men call you the Dead King, and some of them have asked me for a different stretch of wall. They're staying where they are. If I lose this city, the Hundred and Four will crucify me in front of the Byrsa. I don't mean to lose it.",
			"dead": {"c": "hamilcar", "t": Retreat.taken(camp.data.flags if camp else {}) + " If I lose this city, the Hundred and Four will crucify me in front of the Byrsa. I don't mean to lose it."}}]
	out.append({"c": "ptolemy", "t": "He's held this place for years and nobody has heard him raise his voice. Whatever he lets us see at the gate, there'll be something else behind it. Watch his face, {H}, if you can find a lamp."})
	if _flag("bostarSpared"): out.append({"c": "ptolemy", "t": "Your prisoner talked. The tower by the sea gate is cracked at the footings. One good stone and it comes down."})
	if _flag("agaHired"): out.append({"c": "agathocles", "t": "Keep them busy at the main gate, {H}. I know another way in."})
	var men := Story.yours(self, ["heavy", "spear"]) if Story.yours(self, ["heavy", "spear"]) != "" else Story.yours(self, Story.FOOT)
	out.append({"c": "menon", "t": "Engines forward. When the gate goes, %s." % ("%s go in first" % men if men != "" else "whoever's nearest goes in")})
	return Story.heard(out, Story.now(self))

func coming() -> Array:
	var out := super()
	if not state.get("fleet") and not _flag("agaBetrayed"): out.append_array([["libyan", Lv(4)], ["iberian", Lv(4)]])
	return out

func on_turn(t: int, side: String) -> void:
	if side == "A": Climbers.turn(battle, t)
	# a city with a hole in it doesn't hold out for ever, and one nobody could finish went on past turn 30
	if side == "B" and t >= LONG and state.has("breach"):
		if not state.get("terms"):
			state.terms = 1
			say([{"c": "scout", "t": "There's a crowd outside the citadel. They're shouting at Hamilcar to ask for terms."}])
		Army.hit(battle, "B", CITY, "city")
	if t == 3 and side == "A" and _flag("agaHired") and not state.get("aga"):
		state.aga = 1
		say([{"c": "agathocles", "t": "Did you really think I'd wait for a gate? Campanians, up the harbour stairs!"}])
		reinforce([[4, 9, "agathocles", "A", {"ally": true, "fac": "syr", "lvl": 6}], [3, 9, "campanian", "A", {"ally": true, "fac": "cam", "lvl": 5}]])
	if t == 2 and side == "B" and _flag("looted") and not state.get("reb"):
		state.reb = 1
		say([{"c": "akestes", "t": "For the goddess you robbed!"}])
		reinforce([[19, 0, "elymian", "B", {"fac": "reb", "lvl": Lv(4)}], [18, 0, "elymian", "B", {"fac": "reb", "lvl": Lv(4)}], [19, 1, "militia", "B", {"fac": "reb", "lvl": Lv(4)}]])
	if t == 5 and side == "B" and not _flag("agaBetrayed") and not state.get("fleet"):
		state.fleet = 1
		say([{"c": "scout", "t": "Punic ships in the harbour! They're landing marines."}])
		reinforce([[3, 9, "libyan", "B", {"lvl": Lv(4)}], [4, 10, "iberian", "B", {"lvl": Lv(4)}]])

func reserves(_b: Unit) -> void:
	reinforce([[2, 3, "sacred", "B", {"lvl": Lv(5)}], [2, 4, "sacred", "B", {"lvl": Lv(5)}]])

func on_gate(_g: Cell) -> void:
	battle.emit("banner", {"text": "The gate is breached", "kind": "gold"})
	if state.has("breach"): return
	Army.hit(battle, "B", GATE, "gate")
	state.breach = battle.turn
	for u in battle.side_units("B"): u.guard = 0

func outro() -> Dictionary:
	return {"lines": Story.heard(Tale.found(self, "hamilcar") + Tale.after(self, "hamilcar") + [
		{"c": "hamilcar", "t": "Do what you like with me. The Council will do worse."},
		{"c": "alexander", "t": "Western Sicily is spear-won. {H}, kneel.",
			"dead": {"c": "ptolemy", "t": "Western Sicily is spear-won. {H}, kneel. He told me what to say here if he couldn't."}},
		{"c": "alexander", "t": "I had thirteen men killed at Opis for starting it. It was fourteen. I can count, {H}.",
			"dead": {"c": "ptolemy", "t": "He had thirteen men killed at Opis for starting it. It was fourteen. He said to tell you he could count."}},
		{"c": "menon", "t": "My file never gave me up, Basileus.", "dead": {"c": "menon", "t": "He knew. All that time."}},
		{"c": "alexander", "t": "No. I stood there and waited for it, and they looked at their feet. So did you. The men at Opis said it to my face, and my friends waited until I was dead. That's why I picked you.",
			"dead": {"c": "ptolemy", "t": "Your file never gave you up and he never asked them twice. He said the men at Opis told him to his face, and his friends waited until he was dead. I was in the room, so I can't argue. That's why he picked you."}},
		{"c": "alexander", "t": "Now stand up. You're a Companion of the King.",
			"dead": {"c": "ptolemy", "t": "Now stand up. You're a Companion of the King. There isn't one at the moment, so nobody can take it off you."}},
		{"c": "ptolemy", "t": "The men are already asking what's in the city for them."}], Story.now(self)),
		"prompt": "The army is waiting for your word on Lilybaeum.",
		"options": [{"t": "Spare the city", "s": "The Punic towns of Sicily open their gates to you."},
			{"t": "Sack Lilybaeum", "s": "+6,000 drachmae. Every Punic city will fight you to the end."}]}

func choose(i: int) -> Dictionary:
	if i == 0: camp.data.flags.mercy = 1
	else: camp.data.flags.sacked = 1
	return {"lines": [], "talents": 600 if i else 200, "unlock": ["elephantM"], "log": "Sacked Lilybaeum" if i else "Spared Lilybaeum", "act_end": true}
