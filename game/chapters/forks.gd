class_name ChapterForks
extends Scenario
## Chapter VIII. The Caudine Forks, autumn 321 BC, mist on the hills. Both consuls of Rome are in a bowl with six ways out of it and we
## stand on the rim. Ring has the rules and ForksTalk the words. This is the ground, the two armies, and what is done with them
## that night.

## each way out from the bowl upwards: the trees, the mouth, the neck, the top and the rim path, [column, row]
const WAYS := [
	{"n": "The goat path", "at": [[9, 5], [9, 4], [8, 3], [8, 2], [7, 1]]},
	{"n": "The charcoal path", "at": [[13, 5], [14, 4], [14, 3], [15, 2], [15, 1]]},
	{"n": "The Caudium road", "at": [[16, 8], [17, 8], [18, 8], [19, 8], [20, 8]]},
	{"n": "The mill path", "at": [[12, 12], [12, 13], [13, 14], [13, 15], [14, 16]]},
	{"n": "The dry stream", "at": [[8, 12], [7, 13], [7, 14], [6, 15], [6, 16]]},
	{"n": "The Capua road", "at": [[5, 9], [4, 9], [3, 9], [2, 9], [1, 9]]}]
const BRAVE := {"postumius": 1.5, "veturius": 1.4}      ## how much more of a man a consul is here than in a single battle

var tables := {}        ## Ring's survey of the ground, worked out once
var posts := {}         ## where Craterus' men were when our turn ended
var bot_how := "good"   ## how the bot plays it (Ring.bot)
var looked := {}        ## where the consuls were looking when the screen was last told

func id() -> String: return "forks"
func objective() -> String: return ForksTalk.objective(Ring.laid(battle), Ring.out(battle), Ring.LOSE)
func enemy_name() -> String: return "The consuls move"
func lose_text() -> String: return ForksTalk.lost()
func intro_lines() -> Array: return Story.heard(ForksTalk.intro(camp.data.flags if camp else {}), Story.now(self))

func build(c: Campaign, diff: float, seed_value: int = 0) -> Battle:
	var b := super(c, diff, seed_value)
	Ring.join(b)
	return b

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray([
		"MMMMMMMMMMMMMMMMMMMMMM",
		"MMMMMMMrrrrrrrrrMMMMMM",
		"MMMMMMMrhMMMMMMhrMMMMM",
		"MMMMMrrM.MMMMM.MrMMMMM",
		"MMMMMrMMMrMMMMrMMrMMMM",
		"MMMMrMMMMrMMMrMMMrrMMM",
		"MMMMrMMM,,.,,,MMMMMrMM",
		"MMrrMMM.,,,~,,,MMMMrMM",
		"MMrMMM,,.~=~.,,,rr.hrM",
		"Mrh.rr,,,.,,,.,,MMMrMM",
		"MMrMMMM,,,.,,,.MMMrrMM",
		"MMrMMMMM,,,.,,MMMrMMMM",
		"MMMrMMMMrMMMrMMMMrMMMM",
		"MMMrrMMrMMMMrMMMrMMMMM",
		"MMMMMrM.MMMMM.MrrMMMMM",
		"MMMMMrhMMMMMMhrMMMMMMM",
		"MMMMMMrrrrrrrrrMMMMMMM",
		"MMMMMMMMMMMMMMMMMMMMMM"]), "forks")
	# the line is along the north and west, where the king's tents are. Pontius' men have the far side
	spawn_roster(spots([[11, 1], [7, 1], [7, 2], [14, 1], [15, 2], [2, 8], [2, 9], [6, 16], [6, 15], [9, 1], [12, 1], [4, 5], [3, 7]]), 10)
	F("samnite", 19, 8, {"lvl": 7, "name": "Pontius' Samnites", "facing": 3})
	F("samnite", 14, 15, {"lvl": 7, "name": "Samnites of Caudium", "facing": 2})
	var first: Unit
	for k: String in ["postumius", "veturius"]:
		var u := E("principes", 9 if k == "postumius" else 11, 9 if k == "postumius" else 10, {"boss": k})
		u.maxhp = roundi(u.maxhp * BRAVE[k]); u.hp = u.maxhp
		if first == null: first = u
		# nobody commands from behind a line in here
		state["out_%d" % u.id] = true
	for row in [["equites", 8, 8], ["velites", 8, 7], ["hastati", 8, 9], ["hastati", 7, 8], ["principes", 8, 10], ["triarii", 9, 10],
			["equites", 13, 9], ["velites", 12, 7], ["hastati", 13, 8], ["hastati", 12, 9], ["principes", 12, 10], ["triarii", 11, 9]]:
		E(row[0], row[1], row[2], {"lvl": Lv(10)})
	state.boss = first.id

func relink() -> void: Ring.tidy(battle)

# ------------------------------------------------------------------ what this battle does otherwise than the others

func spear_thrown() -> bool: return false
func plans() -> Array: return ["none"]
func pursued() -> bool: return false
func of_carthage() -> bool: return false
func heard_of_us() -> bool: return false
func told(u: Unit) -> Dictionary: return Ring.told(battle, u)
func draws(u: Unit) -> Unit: return Ring.draws(battle, u)
func bars(u: Unit) -> Dictionary: return Ring.bars(battle, u)
func keeps_off(u: Unit) -> Dictionary: return Ring.keeps_off(battle, u)
func keeps_post(u: Unit) -> bool: return Ring.keeps_post(battle, u)
func keeps_still(u: Unit) -> bool: return Ring.lies(battle, u)
func surprises(u: Unit, from: Cell) -> bool: return Ring.lies(battle, u, from)
func dmg_mult(a: Unit, _d: Unit, ranged: bool, mods: Array) -> float:
	var k := 1.0 if ranged else Ring.push(battle, a)
	if k > 1.0: mods.append(["The ones behind push", k])
	return k
func on_attack(a: Unit, d: Unit) -> void: Ring.struck(battle, a, d)
func on_gate(g: Cell) -> void: Ring.cut_through(battle, g)
func turn_ending() -> void: Ring.ending(battle)
func his_order(list: Array[Unit]) -> Array[Unit]: return Ring.in_order(battle, list)
func his_done() -> void: Ring.done(battle)
func after_action() -> void: Ring.looks(battle)
func check() -> String: return "lose" if Ring.out(battle) >= Ring.LOSE else ""
func gives_up() -> bool:
	Ring.sit(battle)
	return true
func bot_piece(b: Bot, when: String) -> void: Ring.bot(b, when)
func bot_has_it() -> bool: return true

func on_turn(_t: int, side: String) -> void:
	Ring.turn(battle, side)

func cell_note(c: Cell) -> String: return Ring.note(battle, c)

# ------------------------------------------------------------------ that night

func outro() -> Dictionary:
	var f: Dictionary = camp.data.flags if camp else {}
	var o := ForksTalk.night(f, Ring.names(battle))
	return {"lines": Story.heard(Tale.found(self, "postumius") + Tale.after(self, "postumius") + o.lines, Story.now(self)), "who": "menon", "prompt": o.prompt, "options": ForksTalk.options()}

const DID := ["forksFreed", "forksKilled", "forksYoke"]
const PAID := [0, 0, 800]

## 0, 1 and 2 are the player's. LEFT is what a retreat from here comes to: they all marched out to Luceria (Retreat.CHOICE)
const LEFT := 3

func choose(i: int) -> Dictionary:
	if i == LEFT:
		camp.data.flags.forksLost = 1
		camp.data.flags.caudine = Ring.left(battle)
		return {"lines": [], "talents": 0, "unlock": [], "log": "", "final": true}
	camp.data.flags[DID[i]] = 1
	camp.data.flags.caudine = Ring.names(battle)
	return {"lines": Story.heard(ForksTalk.after(i, camp.data.flags), Story.now(self)), "talents": PAID[i], "unlock": ["samnite"] if i == 2 else [], "log": ForksTalk.log(i), "final": true}
