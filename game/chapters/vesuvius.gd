class_name ChapterVesuvius
extends Scenario
## Chapter X. Under Vesuvius, autumn 320 BC, late in the day: vines and ploughland at the foot of a mountain nobody has any reason to
## be afraid of, and Publius Decius Mus with a spear lying on the grass behind his line. Vow has the rules and VesuviusTalk the words.

const ROWS := [
	",..f.,...,..hh.fhhMM",
	"..ff..,...w.h.ffhhMM",
	".,f..,..www..,.fhhMM",
	"...,....ww.,...whhhM",
	".,..,.,.,.,..,.wwhhM",
	"..,...,...,..,..whhh",
	".C..,...,..,...,.whh",
	"...,..,...,..,..whhh",
	".,..,..,..,.,..,..CM",
	"..w.,...f..,..,whhhM",
	".ww.,..fff..,..whhMM",
	".w.,..ffh..w.,ffhhMM",
	"...,...f..ww..ffhMMM",
	",..,..,..,.w.,fhhMMM"]
const SPEAR := [14, 6]
## kind, column, row, what they're for. The last of them stay at home when Rome has nobody to send
const LINE := [["hastati", 11, 5, ""], ["hastati", 11, 7, ""], ["principes", 12, 6, ""], ["hastati", 11, 6, ""], ["principes", 12, 4, ""], ["principes", 12, 8, ""],
	["triarii", 14, 5, "guard"], ["triarii", 14, 7, "guard"], ["equites", 13, 3, "escort"], ["equites", 13, 9, "escort"],
	["velites", 10, 4, ""], ["velites", 10, 8, ""], ["principes", 12, 10, ""], ["hastati", 11, 3, ""], ["hastati", 11, 9, ""], ["principes", 12, 2, ""]]
const FEWER := {"killed": 1, "freed": 1}
const WROTE := [["triarii", 15, 6], ["triarii", 13, 6]]      ## when Papirius has had time to write to him about the spear
const FABIUS := [2, 10]

var boss: Unit
var bot_how := "good"          ## for tools/vesuvius_probe.gd (Vow.bot)

func id() -> String: return "vesuvius"
func objective() -> String: return VesuviusTalk.objective("" if not Vow.on(battle) else Vow.ended(battle) if not Vow.riding(battle) else "riding")
func enemy_name() -> String: return "The legions move" if Vow.ended(battle) in ["taken", "dead"] else "Decius moves"
func intro_lines() -> Array: return VesuviusTalk.intro(Story.now(self))
func meet_line(_who: String) -> String: return VesuviusTalk.meet()

func _flag(k: String) -> bool: return camp != null and camp.flag(k)

func setup() -> void:
	battle.map = HexMap.parse(PackedStringArray(ROWS), "vesuvius")
	at(1, 6).own = "mac"
	at(18, 8).own = "rom"
	spawn_roster(spots([[2, 6], [4, 6], [4, 5], [4, 7], [4, 4], [4, 8], [3, 6], [3, 5], [3, 8], [4, 3], [4, 9]]), 10)
	boss = E("equites", SPEAR[0], SPEAR[1], {"boss": "decius"})
	state.boss = boss.id
	state.piece = Lanes.fresh()
	var killed := _flag("forksKilled") and not _flag("lost_forks")
	var freed := _flag("forksFreed") and not _flag("lost_forks")
	var lvl := Lv(12 if killed else 13)
	var roles := {"guard": [], "escort": []}
	for row: Array in LINE.slice(0, LINE.size() - int(FEWER.killed if killed else FEWER.freed if freed else 0)):
		var u := E(row[0], row[1], row[2], {"lvl": lvl})
		# with nobody at home who has read about you, nobody has told his horse to ride with him
		if row[3] != "" and not (row[3] == "escort" and _flag("papiriusHeld")): roles[row[3]].append(u.id)
	if _flag("fabiusJoined"):
		for p: Array in WROTE: roles.guard.append(E(p[0], p[1], p[2], {"lvl": lvl}).id)
		F("equites", FABIUS[0], FABIUS[1], {"lvl": 11, "name": "Fabius' Horse"})
	Vow.join(battle, boss, at(SPEAR[0], SPEAR[1]), roles.escort, roles.guard)

func relink() -> void:
	boss = battle.unit_by_id(int(state.boss))
	state.piece = Lanes.tidy(state.get("piece", {}))
	Vow.tidy(battle)

func camp_at() -> Array: return [18, 8]
func plans() -> Array: return ["none"]
func of_carthage() -> bool: return false
func heard_of_us() -> bool: return false
func fate() -> String: return "taken"
func boss_holds() -> bool: return true

# ------------------------------------------------------------------ the vow

func turn_ending() -> void: Vow.mark(battle)
func lanes() -> bool: return true
## one man on one horse: horsemen can let him by as well as foot can, and so can the king
func opens(u: Unit) -> bool: return Vow.riding(battle) and u.cls != "siege"
func runs_on(a: Unit) -> bool: return Vow.is_he(battle, a) and Vow.riding(battle)
func wound(u: Unit) -> float: return Vow.wound(battle, u)
func spares(u: Unit) -> bool: return Vow.is_he(battle, u) and Vow.of(battle).stage != "over" and not (bot_how == "blind" and battle.auto)
func dies_well(u: Unit) -> bool: return Vow.is_he(battle, u) and Vow.riding(battle)
func goes_alone(u: Unit) -> bool: return Vow.is_he(battle, u) and (Vow.riding(battle) or str(Vow.of(battle).stage) == "before")
func own_blow(_u: Unit) -> Dictionary:
	var x := Vow.next(battle)
	return {"h": x.from, "t": x.t} if x.get("t") != null else {}
func own_turn(u: Unit) -> void:
	u.acted = true
	Vow.ride(battle)
func wing_goes(u: Unit) -> Dictionary: return Vow.wing(battle, u)
func meets(a: Unit, d: Unit) -> bool:
	var went := Lanes.run_through(battle, a, d)
	if went: _once("through")
	return went
func harmless(a: Unit, d: Unit, from: Cell) -> bool: return Lanes.through(battle, a, d, from)
func dmg_mult(a: Unit, d: Unit, ranged: bool, mods: Array) -> float: return Lanes.dmg_mult(battle, a, d, ranged, mods)
func stuck(u: Unit) -> bool: return Vow.stuck(battle, u)
func told(u: Unit) -> Dictionary: return Vow.told(battle, u)
func keeps_off(u: Unit) -> Dictionary: return Vow.keeps_off(battle, u)
func bars(u: Unit) -> Dictionary: return {int(Vow.of(battle).at): true} if u.side == "B" and Vow.on(battle) and not Vow.is_he(battle, u) else {}
func his_order(list: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	if not Vow.riding(battle) or not boss in list: return out
	# he goes first of anybody, and his horse after him
	out.append(boss)
	for u in list: if u.id in Vow.of(battle).escort: out.append(u)
	for shoots: bool in [true, false]: for u in list: if not u in out and (u.cls == "missile") == shoots: out.append(u)
	return out
func bot(me: Bot, last: bool) -> void:
	if not last: Vow.bot(battle, me, bot_how)
	elif bot_how == "good" and not battle.over: Vow._open(battle)

func on_move(u: Unit, _h: Cell) -> void: if u.side == "A": _was(func() -> void: Vow.caught(battle, u))
func after_action() -> void: _was(func() -> void: Vow.caught(battle))
func his_done() -> void: _was(func() -> void: Vow.done(battle))
func on_death(d: Unit) -> void: if Vow.is_he(battle, d): _was(func() -> void: Vow.died(battle, battle.unit_by_id(battle.blow[0] if battle.blow.size() and battle.blow[0] != d.id else battle.blow[1] if battle.blow.size() else 0)))

func on_turn(_t: int, side: String) -> void:
	if side == "A":
		Lanes.close(battle)
		if Vow.riding(battle) and Vow.left(battle) == 1: _once("last")
	Vow.stand_fast(battle)

## something may have come of it that people have a word to say about
func _was(what: Callable) -> void:
	if not Vow.on(battle): return
	var v := Vow.of(battle)
	var was: Array = [v.stage, v.end]
	what.call()
	if [v.stage, v.end] == was: return
	if v.stage == "riding": _once("vow")
	elif v.end == "taken" and battle.unit_by_id(int(v.by)).wing != "": _once("theirs")
	elif v.end != "fell": _once(v.end)

func _once(k: String) -> void:
	var said: Dictionary = Vow.of(battle).said
	if said.has(k): return
	said[k] = 1
	say(VesuviusTalk.ONCE[k])

# ------------------------------------------------------------------ that evening

## is he alive to be asked about
func alive() -> bool: return state.get("general") != "dead" and not Vow.ended(battle) in ["dead", "fell"]

func outro() -> Dictionary:
	var f := Story.now(self)
	return {"lines": VesuviusTalk.night(f, "dead" if not alive() else "pulled" if Vow.ended(battle) == "taken" else "sat"), "who": "menon", "head": VesuviusTalk.HEAD[int(alive())],
		"prompt": VesuviusTalk.PROMPT[int(alive())], "options": VesuviusTalk.options(alive()).map(func(o: Array) -> Dictionary: return {"t": o[0], "s": o[1]})}

const DID := [["deciusBody", "deciusHidden"], ["deciusHome", "deciusKept", "deciusCursed"]]
func choose(i: int) -> Dictionary:
	if Retreat.sounded(battle): return {"lines": [], "talents": 0, "unlock": [], "log": "", "final": true}
	camp.data.flags[DID[int(alive())][i]] = 1
	return {"lines": VesuviusTalk.after(alive(), i, Story.now(self)), "talents": 0, "unlock": [], "log": VesuviusTalk.log(alive(), i), "final": true}
