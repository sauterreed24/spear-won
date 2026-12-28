class_name ChapterTunis
extends Scenario
## Chapter VI. The White Tunis, spring 321 BC, midday: Hanno's elephants and the Sacred Band in the centre,
## Bomilcar's horse on their right, and Bomilcar watching to see who wins. Ported from src/74-act2.js BATTLES.tunis.

const ROWS := [
	"ww,,..hhC,.,,.mmSSSS",
	"w,,..hhh.,..,mmmSSSS",
	",..,.,..,.,..,mmmSSS",
	".,ff..,..r.,..,,mmSS",
	".fff.,.rr...,.ww,.mm",
	",.f..rr..,.,..www.,,",
	",.,.r..,..ww.,.,..ff",
	".,.r..,..www..hh.,ff",
	"..r..,.,..w..hhh..,.",
	".r.,,..ww......h.,ww",
	"r.,.ff..www,...ff.ww",
	"..C.fff..w..,..fff.."]

var boss: Unit
var wing: Array[Unit] = []

func id() -> String: return "tunis"
func objective() -> String: return "Break Hanno's army"
func enemy_name() -> String: return "The army of Carthage"

func _flag(k: String) -> bool: return camp != null and camp.flag(k)

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "tunis")
	at(2, 11).own = "mac"
	spawn_roster(spots([[2, 11], [3, 10], [1, 10], [4, 11], [2, 9], [5, 10], [3, 9], [0, 10], [6, 11], [1, 8], [4, 9]]), 10)
	boss = E("elephant", 9, 2, {"boss": "hanno"})
	var line := [["sacred", 8, 2], ["sacred", 10, 2], ["libyan", 6, 3], ["libyan", 12, 3], ["libyan", 9, 4], ["slinger", 7, 1], ["slinger", 11, 1],
		["celt", 13, 2], ["libyan", 5, 2]]
	for row in line: E(row[0], row[1], row[2], {"lvl": Lv(8)})
	# two besides Hanno's own, on every difficulty, since what they do when they're hurt is what this battle is about (Bolting)
	for c in [7, 11]: E("elephant", c, 3, {"lvl": Lv(6)})
	# Bomilcar's wing on the Carthaginian right. It stands and watches, as Bomilcar did at the real White Tunis
	# in 310 BC, until someone hurts it. Then it fights.
	wing = [E("punicCav", 2, 1, {"lvl": Lv(10), "name": "Bomilcar's Guard", "N": 4, "ai": "watch"}), E("punicCav", 1, 2, {"lvl": Lv(8), "ai": "watch"}),
		E("punicCav", 3, 0, {"lvl": Lv(8), "ai": "watch"}), E("libyan", 3, 2, {"lvl": Lv(8), "ai": "watch"})]
	state.boss = boss.id
	state.road = 0
	state.wing = wing.map(func(u: Unit) -> int: return u.id)

func camp_at() -> Array: return [8, 0]
func fate() -> String: return "fell"
func plans() -> Array: return ["refuse", "reserve", "envelop"]
func plan_never(u: Unit) -> bool: return u.id in state.get("wing", [])
## whoever is still only watching when Hanno's army goes doesn't wait to see the rest
func on_break(side: String) -> void:
	if side != "B" or state.get("gone"): return
	state.gone = 1
	if not state.get("provoked"): battle.withdraw(wing, "Bomilcar's wing left the field.")

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	# (saved when the whole army was drawn up from the start)
	if not state.has("road"): state.road = 1
	wing.clear()
	for k in state.get("wing", []):
		var u := battle.unit_by_id(int(k))
		if u: wing.append(u)

func intro_lines() -> Array:
	var out := []
	if _flag("numidAlly"):
		out.append({"c": "naravas", "t": "Carthage has sent out everything it has left. Hanno has the centre with the Sacred Band and the elephants. Bomilcar has the horse on their right."})
	else:
		out.append({"c": "scout", "t": "Everything they've got is out of the city. Hanno in the centre with the Sacred Band and the elephants. Bomilcar and the horse on their right."})
	out.append_array([
		{"c": "ptolemy", "t": "Two generals from two families that hate each other, sharing one army. The Council does that on purpose, so neither of them can make himself king."},
		{"c": "hanno", "sub": "General of Carthage", "t": "So the king of Macedon has come to Africa. Good. My father fought the Greeks all his life and never got to meet a king. The Libyans call him the Dead King and they've asked for the other wing, so I've put myself across from him.",
			"dead": {"c": "hanno", "sub": "General of Carthage", "t": "So the king of Macedon is dead and his army came anyway. Good. My father fought the Greeks all his life. He said they never knew when to go home."}},
		{"c": "bomilcar", "sub": "General of Carthage", "t": "Fight well, Hanno. I'll be watching from the right."},
		{"c": "ptolemy", "t": "Watching. Leave his horse alone, {H}, and he may do exactly that. Hit it and he'll have to fight."},
		{"c": "alexander", "t": "Their centre is heavy and slow to turn. Hanno won't have told anyone what he means to do with it, so get it from his face. Break his army, {H}, and we'll see what the clever one does.",
			"dead": {"c": "perdiccas", "t": "Their centre is heavy and slow to turn. Hanno won't have told anyone what he means to do with it, so get it from his face. Break his army, {H}, and we'll see what the clever one does. I know what I'd do."}},
		{"c": "menon", "t": ("Pikes for the elephants, with lanes open to let them through." if Story.yours(self, ["pike"]) != "" else "Nobody stands in front of an elephant. Open a lane and let it through.") + (" %s go for Hanno." % Story.yours_first(self, ["heavy", "spear"]) if Story.yours(self, ["heavy", "spear"]) != "" else "")}])
	return Story.heard(out, Story.now(self))

## the wing fights once any of it is hurt. It keeps to its own end of the field until Hanno sends for it
func _watch() -> void:
	if state.get("provoked") or state.get("gone"): return
	for u in wing:
		if u.alive() and u.hp >= u.maxhp: continue
		state.provoked = 1
		for w in wing: w.ai = ""; w.guard = 5
		say([{"c": "bomilcar", "t": "So you want my horse in this too. Very well."}])
		battle.emit("banner", {"text": "Bomilcar's wing joins the fight", "kind": "red"})
		return

func after_action() -> void: _watch()

func on_turn(t: int, side: String) -> void:
	_watch()
	if t == 1 and side == "A" and not state.get("shown"):
		state.shown = 1
		for u in wing: battle.text(u, "Watching", "warn")
	if t == 5 and side == "B" and not state.get("road"):
		state.road = 1
		say([{"c": "scout", "t": "Iberians on the road from the city. They've run most of the way here."}])
		reinforce(_late().map(func(p: Array) -> Array: return [p[0], p[1], "iberian", "B", {"lvl": Lv(7)}]))
	if t == 3 and side == "A" and _flag("numidAlly") and not state.get("num"):
		state.num = 1
		say([{"c": "naravas", "t": "Up, brothers! Their flank is wide open!"}])
		reinforce([[19, 6, "numidian", "A", {"ally": true, "fac": "num", "lvl": 6, "name": "Naravas' Riders"}], [19, 8, "numidian", "A", {"ally": true, "fac": "num", "lvl": 6}]])

func coming() -> Array:
	var out := super()
	if not state.get("road"): for i in _late().size(): out.append(["iberian", Lv(7)])
	return out

## men still on the road from the city when it begins
func _late() -> Array:
	var out := [[12, 0], [10, 0], [14, 0]] if battle.diff > 0.9 else [[12, 0], [10, 0]]
	return out + [[8, 0]] if Rivals.on(battle) else out      # Seleucus' elephants are here, and Hanno has sent for more men

func on_boss_phase(_b: Unit, ph: int) -> void:
	if ph == 2 and not state.get("gone"):
		state.gone = 1
		say([{"c": "hanno", "t": "Bomilcar! Bring up the right wing! Bomilcar!"},
			{"c": "scout", "t": "Their right wing's pulling back! Bomilcar is leaving him to it."},
			{"c": "ptolemy", "t": "Well. There's the clever one."}])
		battle.emit("banner", {"text": "Bomilcar's wing withdraws", "kind": "gold"})
		battle.withdraw(wing, "Bomilcar's wing left the field.")

## Hanno's rider has reached Bomilcar: the wing that was only defending itself comes on
func called_up(k: String) -> void:
	if k != "send" or state.get("gone"): return
	state.sent = 1
	for u in wing: u.guard = 0

func outro() -> Dictionary:
	return {"lines": Story.heard([
		{"c": "hanno", "t": "Bomilcar. You snake."}] + Tale.after(self, "hanno") + [
		{"c": "ptolemy", "t": "Two Carthaginian generals gone in one morning. Hanno dead and Bomilcar running home."},
		{"c": "alexander", "t": "How many of today's orders were mine, {H}?"},
		{"c": "menon", "t": "About half, Basileus.", "dead": {}},
		{"c": "alexander", "t": "That's what I made it. They were good ones. Don't tell Perdiccas."},
		{"c": "scout", "t": "A rider came in after dark with an olive branch. From Bomilcar. He'll only talk to you."},
		{"c": "bomilcar", "t": "Tell your king this. The Council will crucify me for today whatever I do. So I'll open the Tunis gate of Carthage for him, and he makes me lord of the city under him. That seems fair to me.",
			"dead": {"c": "bomilcar", "t": "I don't know who gives your orders now, so I'm writing to the one who shouts them. The Council will crucify me for today whatever I do. I'll open the Tunis gate of Carthage, and you make me lord of the city under Macedon. That seems fair to me."}}], Story.now(self)),
		"who": "menon", "prompt": "The letter is sealed with Bomilcar's ring. The rider waits for an answer.",
		"options": [{"t": "Accept the offer", "s": "A gate opens for you in the final assault. Bomilcar will want paying."},
			{"t": "Send the letter to the Council", "s": "+2,000 drachmae from his captured camp. Carthage loses its last general."}]}

func choose(i: int) -> Dictionary:
	var lines: Array
	if i == 0:
		camp.data.flags.bomilcarDeal = 1
		lines = [{"c": "alexander", "t": "Tell him yes. Then put two men on him who don't sleep.",
			"dead": {"c": "ptolemy", "t": "Tell him yes. Then put two men on him who don't sleep. I can recommend some."}}]
	else:
		camp.data.flags.bomilcarExposed = 1
		lines = [{"c": "ptolemy", "t": "The Council read the letter aloud in the market square. They crucified him there the same afternoon."},
			{"c": "menon", "t": "That's one less general on their walls."}]
	return {"lines": Story.heard(lines, Story.now(self)), "talents": 400 if i else 200, "unlock": [],
		"log": "Broke Hanno at White Tunis and " + ("betrayed Bomilcar to the Council" if i else "took Bomilcar's offer")}
