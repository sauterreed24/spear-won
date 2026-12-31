class_name OldField
extends RefCounted
## The fields of the last war, in the next one (Reign). Men fight better on ground where they've won, and worse where they ran. A company
## with a field for a name fights best of all on that field. Break an army of his where yours once broke and the trophy there is his armour.
## And whoever marches past what the last war left behind has something to say about it, each place once in a war.
##
## In the reign: said: [what has been remarked on], said_on: the turn of the last remark. A trophy that has changed hands has back: true

const NEAR := 2                ## how far from the trophy the ground counts
const WON := 1.1
const OURS := 1.2              ## and the company that has its name from here
const LOST := 0.92
const BACK := 6                ## will, for breaking him where he, or somebody like him, broke you

## the trophy this ground belongs to, or {}. The nearest, and of two as near the later battle
static func of(w: War, c: Cell) -> Dictionary:
	var best := {}
	var far := NEAR + 1
	for x: Dictionary in Reign.of(w).get("trophies", []):
		var i := War._i(x.i)
		if i < 0: continue
		var d := HexMap.dist(c, w.battle.map.cells[i])
		if d <= far and d <= NEAR: best = x; far = d
	return best

static func named(w: War, u: Unit, x: Dictionary) -> bool:
	var at := Reign.field_of(w, str(x.n))
	return at != "" and u.name.begins_with(at + " ") and u.name in Reign.of(w).get("kept", [])

## what the ground does to a blow (Battle.dmg_calc)
static func hits(w: War, u: Unit, c: Cell, mods: Array) -> float:
	if u.side != "A" or not Reign.on(w): return 1.0
	var x := of(w, c)
	if x.is_empty(): return 1.0
	var k := LOST if x.won != "A" else OURS if named(w, u, x) else WON
	mods.append(["You broke here once" if x.won != "A" else "Their own field" if k == OURS else "You won here before", k])
	return k

## an army of his has broken round this hex (Fields)
static func broke(w: War, at: int) -> void:
	if at < 0 or not Reign.on(w): return
	for x: Dictionary in Reign.of(w).get("trophies", []):
		if x.won == "A" or War._i(x.i) < 0 or HexMap.dist(w.battle.map.cells[at], w.battle.map.cells[War._i(x.i)]) > NEAR + 1: continue
		x.won = "A"; x.war = Reign.number(w); x.back = true
		Will.add(w, "A", BACK, "field_back")
		w.battle.emit("trophy", {"i": War._i(x.i), "n": x.n})
		w.battle.log_chron("The men took their own armour down from the post at %s and hung up his." % place(w, x), "gold")
		return

static func place(w: War, x: Dictionary) -> String:
	var at := Reign.field_of(w, str(x.n))
	return at if at != "" else "the old field"

# ------------------------------------------------------------------ what they say

const LINES := {
	"own": ["This is the place. There was a man with a red beard about where that post is.", "My brother's under that tree. They'll have to carry us off this one.",
		"We've got this field for a name. I'd sooner not have to change it."],
	"won": ["That's their armour on the post. The straps have gone.", "You can see where their line was. The barley comes up greener.",
		"Let the new lads walk round it. They think we made it up.", "Somebody's stolen the good sandals off it."],
	"lost": ["Keep walking. Don't look at the post.", "That's my old captain's shield up there. I'd know the dent.", "We ran from here as far as the water. I'd like another go at it."],
	"back": ["Get that armour down. It belongs to people I knew.", "That's better. Now hang his up, and do the straps properly."],
	"ashes": ["There's a dog living in the council house at {town}. Nobody else is.", "A boy at {town} asked if I was one of the ones who burned it. I told him no.",
		"They saw the standard at {town} and shut their doors, the ones who have doors."],
	"roofs": ["They've got their roofs on again at {town}. They still don't wave.", "New beams all along the street at {town}. We paid for those, one way and another."],
	"his_ashes": ["{foe} burned {town}, and they've been told it was on our account.", "They've kept the burned door at {town}. They walk the children past it."],
	"friend": ["They've had a table laid for us at {town} since the last war.", "An old man at {town} counted us in. He says there used to be more of us."]}

## a march of ours has ended (Battle.arrived)
static func came(w: War, u: Unit) -> void:
	if u.side != "A" or u.t == "militia" or not Reign.on(w) or w.state.why != "": return
	var R: Dictionary = Reign.of(w)
	if War._i(R.get("said_on", 0)) == w.battle.turn: return
	var x := _what(w, u)
	if x.is_empty() or x.key in R.get_or_add("said", []): return
	R.said.append(x.key)
	R.said_on = w.battle.turn
	_say(w, u, x.m, x)

static func _say(w: War, u: Unit, m: String, args := {}) -> void:
	var L: Array = LINES[m]
	var t: String = L[(w.battle.turn + Reign.number(w)) % L.size()]
	w.battle.emit("word", {"id": u.id, "c": "captain", "text": t.format(args)})

## {key, m: which lines, town, foe}, or {}
static func _what(w: War, u: Unit) -> Dictionary:
	var c := w.battle.hex_of(u)
	var x := of(w, c)
	if x.size() and HexMap.dist(c, w.battle.map.cells[War._i(x.i)]) <= 1:
		return {"key": "f%d" % War._i(x.i), "m": "lost" if x.won != "A" else "own" if named(w, u, x) else "won"}
	for t: Dictionary in w.state.towns:
		if HexMap.dist(c, w.cell(t)) > 1: continue
		var wars: Array = Reign.of(w).get("wars", [])
		for i in range(wars.size() - 1, -1, -1):
			var y: Dictionary = wars[i]
			var out := {"key": "t" + str(t.name), "town": t.name, "foe": War.FAC[y.foe].n}
			if t.name in y.get("sacked", []): return out.merged({"m": "roofs" if "rebuild" in Reign.of(w).get("did", []) else "ashes"})
			if t.name in y.get("he_burned", []): return out.merged({"m": "his_ashes"})
			if t.name in y.get("freed", []) and (Fall.friend(t, "A") or t.side == "A"): return out.merged({"m": "friend"})
	return {}

## the round of the island before the next war: [{i: the hex to look at, t: the words}], four at most
const ROUND := {
	"field": ["{foe}'s armour is still on the post at {at}. Nobody's had to mend it yet."],
	"named": ["{foe}'s armour is still on the post at {at}. The {men} go and look at it when they're drunk."],
	"lost": ["That's our armour on the post at {at}. Nobody's had the heart to take it down."],
	"ashes": ["{town} hasn't many roofs. That was us."],
	"his_ashes": ["{foe} did that to {town}. Hardly anybody's come back to it."],
	"roofs": ["{town} has its roofs on again. They sent us the bill."],
	"walls": ["That's the new wall at {town}. I tried to think how I'd get over it, and I couldn't."],
	"friends": ["{town} has stopped fighting the neighbours over a field. They all send their regards."],
	"old": ["The {men} have farms at {town} now. They've got fat, and they've kept their shields."]}
static func stops(w: War) -> Array:
	var R: Dictionary = Reign.of(w)
	var out := []
	var add := func(i: int, m: String, args: Dictionary) -> void:
		if i >= 0 and out.size() < 4 and not out.any(func(x: Dictionary) -> bool: return x.i == i): out.append({"i": i, "t": str(ROUND[m][0]).format(args)})
	var last: Array = R.get("trophies", []).filter(func(x: Dictionary) -> bool: return War._i(x.war) == Reign.number(w) - 1 and War._i(x.i) >= 0 and Reign.field_of(w, str(x.n)) != "")
	last.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.won == "A" and y.won != "A")
	if last.size():
		var x: Dictionary = last[0]
		var men := w.battle.side_units("A").filter(func(u: Unit) -> bool: return named(w, u, x))
		add.call(War._i(x.i), "lost" if x.won != "A" else "named" if men.size() else "field", {"foe": War.FAC[R.wars[-1].foe].n, "at": place(w, x), "men": men[0].name if men.size() else ""})
	var y: Dictionary = R.wars[-1] if R.get("wars", []).size() else {}
	for t: Dictionary in w.state.towns:
		var m := "ashes" if t.name in y.get("sacked", []) else "his_ashes" if t.name in y.get("he_burned", []) else ""
		if m == "": continue
		add.call(War._i(t.i), "roofs" if "rebuild" in R.get("did", []) else m, {"town": t.name, "foe": War.FAC[y.foe].n})
		break
	for k: Array in [["walled", "walls"], ["quarrel", "friends"]]:
		for t: Dictionary in w.state.towns:
			if R.get(k[0], []).size() and t.name == R[k[0]][0]: add.call(War._i(t.i), k[1], {"town": t.name})
	for u in w.battle.side_units("A"):
		if u.t != "militia" or not u.name.begins_with("Old "): continue
		add.call(w.battle.hex_of(u).i, "old", {"men": u.name.trim_prefix("Old "), "town": w.town_at(w.battle.hex_of(u)).get("name", "the town")})
		break
	return out

## on the second morning the new man sends word about something you really did: a town you burned, one you set free, or who you beat
const GRUDGE := {
	"sosistratus": {"sacked": "I've got eleven families from {town} living in my courtyard. They've told me all about you.", "freed": "{town} says you're an honest man. I've told them to wait.", "beat": "You beat {foe}. I've read how you did it, twice."},
	"hamilcar": {"sacked": "We've added up {town}. The roofs come to forty talents, and then there were the people.", "freed": "You gave {town} back. I've been trying to work out what you get for it.", "beat": "{foe} was paying us to keep out of your war. They've stopped, so here I am."},
	"postumius": {"sacked": "Some people from {town} came to the Senate and showed us their burns. We voted that afternoon.", "freed": "I read out in the Senate that you'd given {town} back. Nobody believed me.", "beat": "I've read what you did to {foe}. You'll have to think of something else for us."},
	"ptolemy": {"sacked": "I'm writing this up, you know. What would you like me to put for {town}?", "freed": "The king asked who gave {town} away. He wants to meet you before he beats you.", "beat": "You did {foe} for us and saved us a summer. The king says thank you, and he'd like the island now."}}
static func grudge(w: War) -> bool:
	var L: Array = Reign.of(w).get("wars", [])
	var h := WarTalk._speaker(w, "A", "")
	if L.is_empty() or h == null or not GRUDGE.has(WarTalk.foe(w)): return false
	var y: Dictionary = L[-1]
	var m := "sacked" if y.get("sacked", []).size() else "freed" if y.get("freed", []).size() else "beat"
	var t: String = str(GRUDGE[WarTalk.foe(w)][m]).format({"town": y[m][-1] if m != "beat" else "", "foe": War.FAC[y.foe].n})
	var n := w.leader("B")
	w.battle.emit("word", {"id": h.id, "c": WarTalk.foe(w), "text": "%s sends word. “%s”" % [n, t]})
	w.battle.log_chron("%s sent you word. “%s”" % [n, t], "foe")
	return true

static func all() -> Array:
	var out := []
	for m: String in LINES: for t: String in LINES[m]: out.append(["captain", m, t])
	for m: String in ROUND: for t: String in ROUND[m]: out.append(["menon", m, t])
	for who: String in GRUDGE: for m: String in GRUDGE[who]: out.append([who, m, GRUDGE[who][m]])
	return out
