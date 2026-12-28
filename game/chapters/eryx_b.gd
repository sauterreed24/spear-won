class_name ChapterEryxB
extends Scenario
## Chapter II, second road. The Mountain of Eryx, stormed: break the gate and take the sanctuary's gold.
## Ported from src/60-modes.js BATTLES.eryxB.

const ROWS := [
	"MMMMhhhMMMMhhhMMMMMM",
	"MMhhfhTTATThhfhhMMMM",
	"MMhff.hh.r.hhffhhMMM",
	"MMMhW.T..r..T.WfhMMM",
	"MMMMWWWWWGWWWWWffhMM",
	"hhff....rr....fff.hM",
	"hf..,..r.,.....ff.hh",
	"f..ff.r...,ww.....,h",
	"..fff.r.,..ww..f...h",
	".,...r..ff.....ff...",
	"..,.r..fff..,......f",
	"...r....,....,......"]

var boss: Unit

func id() -> String: return "eryxB"
func objective() -> String: return "Break the gate, then Entellos' army"
func enemy_name() -> String: return "The Elymians defend their mountain"

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "eryx")
	for c in battle.map.cells:
		if c.t in ["town", "temple", "wall", "gate"]: c.own = "reb"
	at(8, 1).big = "eryx"; at(8, 1).big_s = 0.4
	var g := at(9, 4)
	g.gate_hp = roundi(100 * battle.diff); g.gate_side = "B"
	spawn_roster(spots([[9, 9], [8, 9], [10, 9], [7, 10], [11, 10], [9, 10], [8, 11]]), 6)
	F("lithobolos", 10, 11, {"lvl": 2, "name": "Diades' Engine"})
	boss = E("elymian", 8, 1, {"boss": "entellos", "fac": "reb", "guard": 2})
	for row in [["elymian", 6, 3], ["elymian", 12, 3], ["elymian", 9, 2], ["militia", 8, 3], ["militia", 10, 3], ["militia", 7, 2]]:
		E(row[0], row[1], row[2], {"fac": "reb", "lvl": Lv(1), "guard": 2 if row[0] == "militia" else 4})
	E("elymian", 16, 6, {"fac": "reb", "lvl": Lv(1)}); E("militia", 3, 6, {"fac": "reb", "lvl": Lv(1)})
	state.boss = boss.id
	state.piece = Wagons.fresh()

func on_turn(_t: int, side: String) -> void:
	if side == "A": Wagons.bring(battle)
	else: Wagons.roll(battle)

func perils(u: Unit) -> Dictionary: return Wagons.perils(battle, u)
func opens_with() -> Dictionary:
	var out := {}
	for x: Dictionary in Wagons.forecast(battle): out[x.id] = x.dmg
	return out
func shut() -> int: return int(Wagons.of(battle).i)
func cell_note(c: Cell) -> String: return "The wagon comes down here when your turn is over." if c in Wagons.lane(battle) else ""
func bot(_me: Bot, last: bool) -> void: Wagons.bot(battle, last)

## round by the goat path, for the ones outside the wall
func wing_flag() -> Array: return [17, 8]
func camp_at() -> Array: return [8, 1]
func of_carthage() -> bool: return false
func plans() -> Array: return ["retreat", "hammer", "reserve"]
func plan_waits(kind: String) -> bool: return kind == "reserve"
## the outer two run for the gate, and the javelins on the wall have the range of the ground in front of it
func plan_ground(kind: String) -> Dictionary: return {"at": [[9, 6]], "run": [[8, 5], [10, 5]], "lair": [[8, 3], [9, 3]], "over": true} if kind == "retreat" else {}

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	state.piece = Wagons.tidy(state.get("piece", {}))

func intro_lines() -> Array:
	return [
		{"c": "entellos", "sub": "Lord of Eryx", "t": "This mountain was old when Troy burned. Go back to your ships, Macedonian."},
		{"c": "ptolemy", "t": "Diades sent one stone-thrower and a lot of advice. Keep the engine alive and point it at the gate. There are goat paths up through the woods. Send the javelins that way."},
		{"c": "ptolemy", "t": "Entellos has never fought anywhere else. He knows every rock up there and he'll be counting on one of them. If you see him looking at it, that's the one."},
		{"c": "menon", "t": "Right. We knock until somebody answers."}]

func on_gate(_g: Cell) -> void:
	battle.emit("banner", {"text": "The gate is breached", "kind": "gold"})
	Wagons.gone(battle)

func outro() -> Dictionary:
	return {"lines": Tale.found(self, "entellos") + Tale.after(self, "entellos") + [
		{"c": "entellos", "t": "Enough. The mountain is yours. Let my men go home to their farms."},
		{"c": "ptolemy", "t": "There's the treasury, {H}. I had a look inside. You'll want to see it before you decide."}],
		"prompt": "The bronze doors of the Lady's treasury are open.",
		"options": [{"t": "Spare the sanctuary", "s": "Eryx pays tribute and stays calm. +1,500 drachmae."},
			{"t": "Strip its gold", "s": "+4,500 drachmae. The Elymians will rise against you."}]}

func choose(i: int) -> Dictionary:
	camp.data.flags.elySubject = 1
	var lines: Array
	if i == 1:
		camp.data.flags.looted = 1
		lines = [{"c": "akestes", "t": "You robbed the goddess. Every Elymian who can throw a javelin will come after you."}]
	else:
		lines = [{"c": "akestes", "t": "You left the gold where it was. I'll make sure my people hear about it."}]
	return {"lines": lines, "talents": 450 if i else 150, "unlock": ["companion"], "log": "Stormed Eryx and looted the sanctuary" if i else "Stormed Eryx and spared the sanctuary"}
