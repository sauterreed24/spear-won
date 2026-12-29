class_name RomeTalk
extends RefCounted
## Everything said in and around Rome (docs/r26-rome.md), and what is said at the Pillars of Heracles after it. ChapterRome, Halt and
## Pillars ask for it here and nothing in this file changes a rule.
##
## A line is {c, t, sub}, as in Story, and one that needs the king alive carries "dead". Everything handed out has been through
## Story.heard already, so pass the flags from Story.now(scenario). {H} is left for the screens.

# ------------------------------------------------------------------ the evening before

## what Ptolemy makes of it so far. He counts the ones we lost too
static func _sum(f: Dictionary) -> String:
	var lost := ["lost_forks", "lost_luceria", "lost_vesuvius"].filter(func(k: String) -> bool: return f.has(k)).size()
	if lost == 0: return "I've been adding up. Between the Forks, Luceria and Vesuvius they've lost three armies in a year and a half. I sent a herald to ask what they wanted to say about it."
	if lost < 3: return "I've been adding up. We've beaten them and they've beaten us, and either way there's a new army on the road by the spring. I sent a herald to ask if they'd had enough of it."
	return "I've been adding up. We haven't beaten them once since we landed, and here we are outside their front door. I sent a herald to ask if they could explain it."

static func evening(f: Dictionary) -> Array:
	var out: Array = [
		{"c": "scout", "t": "You can see it from the top of the road. There's smoke from every roof, and they've got people carrying stones up on the wall in the dark."},
		{"c": "ptolemy", "t": _sum(f)},
		{"c": "alexander", "t": "And?", "dead": {"c": "craterus", "t": "And?"}},
		{"c": "ptolemy", "t": "They asked him if he'd eaten. Then they told him they don't discuss terms while there's an enemy in Italy."},
		{"c": "pontius", "t": "I've been trying to explain this to you people. Beat them or don't, they go home and make some more. I've been winning against Rome since I was nineteen."},
		{"c": "perdiccas", "t": "Then we go in. It's a wall. We've done Tyre."},
		{"c": "alexander", "t": "Every city I ever stood in front of had somebody in it who wanted to stop. Tomorrow I'd like to meet him.",
			"dead": {"c": "perdiccas", "t": "He'd have gone in. You all know he would. I don't see why we've stopped to talk about it."}},
		{"c": "ptolemy", "t": "There are two places worth having, {H}. The ford is how they get their corn from the north. And there's the flat ground outside the Colline Gate. If we're standing on those they may at least be polite."},
		{"c": "menon", "t": "And when do we stop?"},
		{"c": "ptolemy", "t": "Nobody has raised that."}]
	if f.get("papiriusOwes"): out.append({"c": "scout", "t": "There's a note from Papirius Cursor. It says, \"I owe you a day. I have the keys of the gate until noon and I've mislaid them.\""})
	elif f.get("papiriusHeld"): out.append({"c": "papirius", "t": "They'll be slow without me. Somebody has to decide which gate, and there'll be a meeting about it."})
	elif f.get("fabiusJoined"): out.append({"c": "fabius", "t": "The left half of the Colline Gate drags on the stones. It has since I was a boy. If you get close quickly they won't have it shut."})
	if f.get("deciusKept"): out.append({"c": "decius", "t": "I'll stand where they can see me, if that's what you want. I'd rather not say anything."})
	elif f.get("deciusHome"): out.append({"c": "scout", "t": "Decius Mus has sent word that he's planting beans and can't come."})
	return Story.heard(out, f)

# ------------------------------------------------------------------ before it

static func intro(f: Dictionary) -> Array:
	var out: Array = [
		{"c": "publilius", "sub": "Quintus Publilius Philo, consul of Rome", "t": "Good morning. I'd like a word with whoever is in charge of these tents."},
		{"c": "menon", "t": "That's not a short conversation. What about them?"},
		{"c": "publilius", "t": "You're on my field. I bought it an hour ago, at auction, from a man who's inside with his goats. I paid the full price. I'd like to know when you'll be off it, because I want to get beans in."},
		{"c": "alexander", "t": "He bought it this morning? With us standing on it?", "dead": {"c": "ptolemy", "t": "You bought it this morning? With us standing on it?"}},
		{"c": "publilius", "t": "There were four other bidders."},
		{"c": "ptolemy", "t": "I think that was their answer to the herald, {H}."}]
	if f.get("forksKilled") and not f.get("lost_forks"): out.append({"c": "publilius", "t": "I should tell you that every man out there had a brother at Caudium. They've been asked not to run, and they said nobody needed to ask."})
	elif f.get("forksYoke"): out.append({"c": "publilius", "t": "Some of those men went under your yoke at Caudium. They asked to be let out first."})
	elif f.get("forksFreed") and not f.get("lost_forks"): out.append({"c": "publilius", "t": "One of our companies has stayed at home. You let them go at Caudium, and they said they'd sooner mend a roof today. We haven't made them come."})
	out.append_array([
		{"c": "menon", "t": "The ford and the gate! Get somebody on each and keep them there!"},
		{"c": "perdiccas", "t": "You take your ford. I'm going to be the man who walked into Rome."}])
	return Story.heard(out, f)

const AGAIN := [{"c": "publilius", "sub": "Consul of Rome", "t": "You're back. The beans have come up very nicely where your horses were."},
	{"c": "menon", "t": "The ford and the gate again. And this time we stop while we've still got an army."}]
static func again() -> Array: return AGAIN.duplicate(true)

const LOST := [{"c": "scout", "t": "They aren't following us. They've gone back in and somebody's already mending the fence."},
	{"c": "menon", "t": "I should have stopped it an hour ago."}]
static func lost() -> Array: return LOST.duplicate(true)

static func objective(b: Battle) -> String:
	if not Halt.on(b) or Halt.points(b) == 0: return "Hold the ford and the ground outside the Colline Gate"
	if b.turn < Halt.FROM: return "Hold on to them. Rome won't break"
	if Halt.points(b) < Halt.LEAST: return "Rome won't break. Hold the ford and the gate until you can stop"
	return "Rome won't break. Call the army off before yours does"

# ------------------------------------------------------------------ during it

const ONCE := {
	"City Legion": [{"c": "scout", "t": "There's another company coming out of the gate! There wasn't room for them before!"},
		{"c": "ptolemy", "t": "That's the city legion. They're meant to stay in and guard the place."}],
	"Men Past Fifty": [{"c": "scout", "t": "More of them. These are walking a bit slowly."},
		{"c": "menon", "t": "Look at the beards. They did their service before I was born."}],
	"Boys of Seventeen": [{"c": "scout", "t": "Who are these? Their helmets don't fit."},
		{"c": "ptolemy", "t": "Boys. They've called up the next two years early. I don't think they'll run, {H}. I don't think anybody has told them you can."}],
	"Men from the Debtors' Prison": [{"c": "scout", "t": "These have still got a mark round one ankle!"},
		{"c": "ptolemy", "t": "They've opened the debtors' prison. If they live they don't owe anybody anything."}],
	"boys": [{"c": "scout", "t": "That's the last of that lot. One of ours is being sick."},
		{"c": "menon", "t": "Nobody's to cheer. Nobody's cheering."}]}
static func once(k: String, f := {}) -> Array: return Story.heard(ONCE[k].duplicate(true), f)

## one at the start of every turn from the first that he could have stopped in
const NOT_YET := [
	["Not yet, {H}. I want to see who comes out next.", "Not yet. He'd have wanted to see who comes out next."],
	["Not yet.", "Not yet. We're nearly there."],
	["They'll stop. People stop, {H}. Give it a little longer.", "They'll stop. Everybody stops. Give it a little longer."],
	["One more. Then we'll see.", "One more push. He always got one more out of them."],
	["I turned round once, in India, because the men asked me to. I've thought about it every day since.", "He turned round once, in India, because the men asked him to. He never forgave us."],
	["Not yet.", "Not yet. Do you want to be the man who stopped?"],
	["Is that children? I can't see from here. Is that children, {H}?", "Don't tell me who they are. I can see who they are."],
	["Not yet.", "Not yet."]]
static func not_yet(n: int) -> Dictionary:
	var l: Array = NOT_YET[mini(n, NOT_YET.size() - 1)]
	return {"c": "alexander", "t": l[0], "dead": {"c": "perdiccas", "t": l[1]}}

const SHORT := {"ford": "The ford", "gate": "The gate"}
const NAMES := {"ford": "The ford", "gate": "The Colline Gate"}
static func place(k: String, n: int, who: String) -> String:
	var out := "[b]%s[/b] is worth %d of %d. " % [NAMES[k], n, Halt.MOST]
	if who == "A": return out + ("It's worth no more than this, however long you stay." if n >= Halt.MOST else "Hold it until the enemy's turn is over and it's worth one more.")
	if who == "B": return out + "They're standing on it, so it goes back to nothing when their turn is over."
	return out + ("Have a company here when the enemy's turn is over and it's worth one more." if n == 0 else "Nobody is on it. If one of theirs is here when their turn is over it goes back to nothing.")

## the button's own words
static func call_words(b: Battle) -> String:
	var no := Halt.why_not(b)
	if no != "" : return no + "."
	var out := "Menon shouts the halt and the battle is over. You come away with %s." % got_words(Halt.held(b, "ford"), Halt.held(b, "gate"))
	match Halt.marshal(b):
		"deaf": out += "\n[color=#ff9a72]%s is under the wall and won't hear it. Put one of your companies beside him first, or go without him.[/color]" % Rivals.NAMES[Rivals.of(b).who]
		"fetched": out += "\n[color=#8fcf6a]%s has one of yours beside him, so he'll come away too.[/color]" % Rivals.NAMES[Rivals.of(b).who]
	return out

const FORD_GOT := ["", "the toll at the ford", "the ford and the road north", "the ford and a treaty with Etruria"]
const MORE := {"ford": ["the toll at the ford", "the road north", "a treaty with Etruria"], "gate": ["the prisoners they took", "peace for the Samnites", "the gate open and hostages from the Senate"]}
const GATE_GOT := ["", "the prisoners they took", "your prisoners and peace for the Samnites", "the gate open and hostages from the Senate"]
static func got_words(ford: int, gate: int) -> String:
	var l := [FORD_GOT[ford], GATE_GOT[gate]].filter(func(x: String) -> bool: return x != "")
	return ", and ".join(l) if l.size() else "nothing"

## what one more turn would add as things stand, or ""
static func more_words(b: Battle) -> String:
	var l := []
	for k: String in Halt.PLACES: if Halt.stands(b, k) == "A" and Halt.held(b, k) < Halt.MOST: l.append(MORE[k][Halt.held(b, k)])
	return ", and ".join(l)
static func cost_words(b: Battle) -> String:
	return "Your army has %d of its 100 morale left, and another turn takes %d of that before anybody is hit." % [roundi(Army.morale(b, "A")), Halt.TOLL]

# ------------------------------------------------------------------ after it

const OPTIONS := [["They were boys", "The army hears it and nobody argues."],
	["You weren't going to", "It's true, and somebody had to say it to him."],
	["I told them it was you", "He gave the order. Ptolemy can write it down that way."]]

const OPTIONS_DEAD := [["They were boys", "The army hears it and nobody argues."],
	["You weren't going to", "It's true, and nobody else was going to say it."],
	["It was the king's order", "It's what you told the men. Ptolemy can write it down that way."]]
static func options(f: Dictionary) -> Array: return OPTIONS_DEAD if f.has("kingDead") else OPTIONS

static func prompt(f: Dictionary) -> String: return "Perdiccas is waiting for an answer, and so is everybody behind him." if f.has("kingDead") else "The king has sent everybody else out of the tent."

static func night(f: Dictionary, h: Dictionary) -> Array:
	var pts := int(h.ford.n) + int(h.gate.n)
	var out: Array = [
		{"c": "scout", "t": "They've shut the gate. There's a lot of hammering. I think they're making more shields."},
		{"c": "publilius", "t": "I've brought you a bill for the fence."}]
	if pts >= 5: out.append({"c": "publilius", "t": "I've also brought eleven senators' sons, a list of roads you may use and a treaty. It says Rome and the king of Macedon have agreed to leave each other alone. It doesn't say who won. We were quite firm about that."})
	elif pts >= 3: out.append({"c": "publilius", "t": "I've also brought your prisoners back, washed. The Senate will let the Samnites alone for thirty years. That's not a surrender. We'd have got tired of them anyway."})
	else: out.append({"c": "publilius", "t": "I've also brought back such of your men as we had. There's no treaty. We don't make them with people who are in the garden."})
	out.append({"c": "ptolemy", "t": "That's more than anybody else has ever got out of them. I'll write it large." if pts >= 3 else "I'll write that we saw Rome. We did see it."})
	if h.left: out.append_array([
		{"c": "perdiccas", "t": "You left me there. I turned round and there was nobody behind me. I had to walk out along the river in the dark with four men and somebody else's hat."},
		{"c": "menon", "t": "I shouted."}])
	elif h.fetched: out.append({"c": "perdiccas", "t": "I had my hand on that gate. I had it on the actual wood. All right, your lads got me out, and I'll remember it. But I had my hand on it."})
	else: out.append({"c": "perdiccas", "t": "We could have had it. I want it written down that I said so."})
	out.append_array([
		{"c": "alexander", "t": "In seventeen years nobody has given that order but me. The army turned round and walked off a field because you told it to, {H}. Why did you?",
			"dead": {"c": "perdiccas", "t": "You told the army to stop. I'd said not yet, in front of everybody, and it stopped because you told it to. Why?"}}])
	return Story.heard(out, f)

## how many of them are said at the fence, before anybody goes in
static func outside(l: Array) -> int:
	for i in l.size(): if str(l[i].c) == "perdiccas": return i
	return 0

static func log(pts: int) -> String:
	return "Called the army off outside Rome, with a treaty" if pts >= 5 else "Called the army off outside Rome, with the prisoners" if pts >= 3 else "Called the army off outside Rome"

static func after(i: int, f: Dictionary) -> Array:
	return Story.heard([
		[{"c": "menon", "t": "Their helmets didn't fit. I had one of them hold on to my foot."},
			{"c": "alexander", "t": "I was sixteen the first time my father left me the seal. I took a town the same month. I thought I was very old.", "dead": {"c": "craterus", "t": "That's good enough for me. That's good enough for anybody who was standing there."}},
			{"c": "alexander", "t": "All right. No more of that.", "dead": {"c": "perdiccas", "t": "All right. All right."}}],
		[{"c": "menon", "t": "You weren't going to. You'd have been there at midsummer with nobody left but the horses."},
			{"c": "alexander", "t": "Thirteen men died at Opis for saying less than that.", "dead": {"c": "perdiccas", "t": "Men have died for saying less than that."}},
			{"c": "menon", "t": "You had the number wrong. You told me so yourself.", "dead": {"c": "menon", "t": "I know. I knew most of them."}},
			{"c": "alexander", "t": "So I did. Sit down, {H}, before you fall down.", "dead": {"c": "ptolemy", "t": "I think you had better sit down, Perdiccas."}}],
		[{"c": "menon", "t": "I told them it was you. They think you looked at the wall and decided it wasn't worth it.", "dead": {"c": "menon", "t": "I told them it was the king's order. They think he left it with me, for when we got here."}},
			{"c": "alexander", "t": "Did I give a reason?", "dead": {"c": "perdiccas", "t": "Did he?"}},
			{"c": "menon", "t": "You said you'd seen it now.", "dead": {"c": "menon", "t": "They didn't ask that. They picked up their shields."}},
			{"c": "alexander", "t": "That's rather good. I wish I'd said it.", "dead": {"c": "ptolemy", "t": "I'll put it down that he did."}}]][i], f)

# ------------------------------------------------------------------ for the tests

static func all(f: Dictionary) -> Array:
	var out := [["evening", evening(f)], ["intro", intro(f)], ["again", again()], ["lost", lost()]]
	for k: String in ONCE: out.append(["once " + k, once(k, f)])
	for n in NOT_YET.size(): out.append(["not yet %d" % n, Story.heard([not_yet(n)], f)])
	for x: Array in [[0, 1, false, false], [2, 1, true, false], [3, 3, false, true]]:
		out.append(["night %s" % [x], night(f, {"ford": {"n": x[0]}, "gate": {"n": x[1]}, "left": x[2], "fetched": x[3]})])
	for i in 3: out.append(["after %d" % i, after(i, f)])
	return out
