class_name ChapterBeach
extends Scenario
## Chapter I. The Beach at Lilybaeum, summer 322 BC, dawn. Ported from src/60-modes.js BATTLES.beach.

const ROWS := [
	"hhff...fffhh..ffMMhh",
	"hf..h,.rr..fh,..fMMh",
	"ff.hhF.r.w,..,ff.hMh",
	".f..h..r.ww.f..,..hh",
	"..,...rr..w.ff.....f",
	"ff...r..,..fff..,...",
	"f,..r.....,f...ww...",
	"...r..ff.,....www.,.",
	".,.r..f......,.....f",
	"s..rr...,..,.C.....s",
	"ssssrsssssssssssssss",
	"SSSSSSSSSSSSSSSSSSSS"]

var boss: Unit

func id() -> String: return "beach"
func objective() -> String: return "Break Bostar's army"
func enemy_name() -> String: return "Bostar's garrison moves"

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "beach")
	at(5, 2).own = "car"; at(5, 2).style = "punic"; at(13, 9).own = "mac"
	spawn_roster(spots([[13, 9], [12, 8], [14, 8], [11, 9], [10, 8], [15, 9]]), 5)
	E("libyan", 8, 4, {"lvl": Lv(1)}); E("libyan", 11, 3, {"lvl": Lv(1), "guard": 5}); E("slinger", 7, 3, {"lvl": Lv(1)}); E("slinger", 4, 3, {"lvl": Lv(1), "guard": 6})
	E("libyan", 6, 2, {"lvl": Lv(1), "guard": 3})
	if battle.diff > 0.9:
		E("libyan", 6, 3, {"lvl": Lv(1), "guard": 3})
		E("slinger", 5, 3, {"lvl": Lv(1), "guard": 4})
	boss = E("sacred", 5, 2, {"boss": "bostar", "guard": 3})
	state.boss = boss.id
	state.piece = Feint.fresh()

func told(u: Unit) -> Dictionary: return Feint.told(battle, u)
func bot(_me: Bot, last: bool) -> void: if not last: Feint.bot(battle)

func camp_at() -> Array: return [5, 2]
func plans() -> Array: return ["refuse", "reserve", "hammer"]

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	# (a landing fought before there was a boat goes on without one)
	state.piece = Feint.tidy(state.get("piece", {}))

func intro_lines() -> Array:
	# it follows the last words of the opening: "File leader. Go and fetch my spear."
	return Story.heard([
		{"c": "menon", "t": "Your spear, Basileus. It went in a long way."},
		{"c": "alexander", "sub": "King of Macedon, Lord of Asia", "t": "Come closer. Closer than that. The fever took my voice and it isn't coming back. I can talk across a table, and that's as far as it goes."},
		{"c": "ptolemy", "sub": "Bodyguard of the King", "t": "The marshals know, and his doctor, and now you. If the men find out he can't call to them across a field, we'll be swimming home."},
		{"c": "alexander", "t": "So you stay beside me and shout what I say. They'll think I've got myself a herald. I'll be fighting with them, and that's the part they look at."},
		{"c": "menon", "t": "Why me, Basileus?"},
		{"c": "alexander", "t": "You held the bank at the Hydaspes with forty men, in the rain, and I could hear you on the other side of the river. There's another reason, and it'll keep."},
		{"c": "scout", "t": "Beacons lit on every tower along the coast. They know we're here."},
		{"c": "ptolemy", "t": "See the fort on the rise, {H}? It covers the harbour road. Bostar holds it with the Sacred Band. Citizen spearmen with white shields, and the last to run. You have five companies ashore and one more still in a boat."},
		{"c": "menon", "t": "White shows up well at dawn. Easier to aim at."},
		{"c": "alexander", "t": "Never mind the shields. Look at Bostar. He's a careful man, and a careful man can't stop looking at whatever he's afraid of losing. Find out what it is, and go and stand on it."},
		{"c": "alexander", "t": "At Tyre I caught Carthage's envoys hiding in the temple of Melqart. I sent them home and told them I'd follow. It's taken me ten years, and I was dead for part of it."},
		{"c": "alexander", "t": "Take that fort and you eat at my table tonight. Now, the spear. It goes in ahead of the line and the men go and get it. Where do you want it?"}], Story.now(self))

func coming() -> Array:
	var out := super()
	if not state.get("numi"): for i in (2 if battle.diff > 1.1 else 1): out.append(["numidian", Lv(1)])
	return out

func on_turn(t: int, side: String) -> void:
	if side == "A": Feint.turn(battle)
	if t == 3 and side == "B" and not state.get("numi"):
		state.numi = 1
		say([{"c": "scout", "t": "Riders out of the dunes on the left! Numidians. No bridles, and each one has a fistful of javelins."}])
		var list := [[0, 6, "numidian", "B", {"lvl": Lv(1)}]]
		if battle.diff > 1.1: list.append([0, 8, "numidian", "B", {"lvl": Lv(1)}])
		reinforce(list)

func reserves(_b: Unit) -> void:
	reinforce([[1, 9, "libyan", "B", {"lvl": Lv(1)}], [2, 10, "libyan", "B", {"lvl": Lv(1)}]])

func outro() -> Dictionary:
	return {"lines": Story.heard(Tale.found(self, "bostar") + Tale.after(self, "bostar") + [
		{"c": "bostar", "t": "Take it, Macedonian. They told us your king died in Babylon. Half my Libyans wouldn't stand in front of him this morning. The Dead King, they call him. The walls at Lilybaeum are a lot thicker than mine."},
		{"c": "alexander", "t": "He fought well, and so did you. {H}, he's your prisoner. You decide what to do with him.",
			"dead": {"c": "ptolemy", "t": "He fought well. The king would have been the first to say so. He's your prisoner, {H}. You decide what to do with him."}}], Story.now(self)),
		"who": "menon", "prompt": "Bostar kneels in the sand with his hands tied. He looks straight at you.",
		"options": [{"t": "Spare Bostar", "s": "He knows the walls of Lilybaeum. He might tell you where they're weak."},
			{"t": "Execute him before the army", "s": "The men will cheer. Carthage fights harder for the rest of the war."}]}

func choose(i: int) -> Dictionary:
	var lines: Array
	if i == 0:
		camp.data.flags.bostarSpared = 1
		lines = [{"c": "bostar", "t": "I didn't expect that from a Macedonian. I won't forget it, {H}."}, {"c": "ptolemy", "t": "He'll talk. Give him a week and some decent wine."}]
	else:
		camp.data.flags.bostarExecuted = 1
		lines = [{"c": "menon", "t": "That's for the men we lost on the beach."}, {"c": "ptolemy", "t": "The men liked that. Carthage will have heard about it by the end of the month."}]
	return {"lines": lines, "talents": 250, "unlock": ["prodromoi"], "log": "Spared Bostar" if i == 0 else "Executed Bostar"}

func ships() -> Array: return [
	{"at": [1.4, 13.5], "yaw": -88}, {"at": [7.4, 13.6], "yaw": -93}, {"at": [9.9, 13.3], "yaw": -86}, {"kind": "cargo", "at": [12.3, 12.5], "yaw": -92},
	{"at": [15.0, 13.5], "yaw": -90}, {"kind": "cargo", "at": [17.3, 12.4], "yaw": -84}, {"at": [19.8, 13.4], "yaw": -91}, {"at": [22.8, 13.2], "yaw": -95},
	{"at": [-1.6, 13.3], "yaw": -85}, {"at": [5.0, 21.0], "yaw": 160}, {"kind": "cargo", "at": [11.5, 20.0], "yaw": 172}, {"at": [18.0, 22.0], "yaw": 165}]
