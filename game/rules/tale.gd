class_name Tale
extends RefCounted
## What became of the enemy general's plans in one battle, kept so that people can talk about it afterwards and so that
## reading him can earn a deed. It changes nothing in the fight.
##
## Scenario.state.tale: {read: plans called right, wrong: plans called wrong, broken, beat: called right and then broken,
## sprung, bad: the turn the last one we hadn't read went off, k: which one that was, kinds: [every kind called right]}
## Campaign.data.beaten: {chapter id: the plan that lost us the last try, or ""}

const FRESH := 3                ## a plan that went off this many turns ago or fewer is what lost it

static func fresh() -> Dictionary: return {"read": 0, "wrong": 0, "broken": 0, "beat": 0, "sprung": 0, "bad": 0, "k": "", "kinds": []}

static func of(b: Battle) -> Dictionary: return b.scenario.state.get("tale", fresh()) if b and b.scenario else fresh()
static func n(b: Battle, k: String) -> int: return int(of(b).get(k, 0))

static func note(b: Battle, what: String) -> void:
	if b.scenario == null or b.mode == "war": return
	if not b.scenario.state.has("tale"): b.scenario.state.tale = fresh()
	var t: Dictionary = b.scenario.state.tale
	t[what] = int(t[what]) + 1
	match what:
		"read": if not b.plan.kind in t.kinds: t.kinds.append(b.plan.kind)
		"broken": if Plan.read(b): t.beat = int(t.beat) + 1
		"sprung":
			if not Plan.read(b): t.bad = b.turn; t.k = b.plan.kind

## the plan that lost it, or "" when it was lost some other way
static func undone(b: Battle) -> String:
	var t := of(b)
	return str(t.k) if int(t.bad) > 0 and b.turn - int(t.bad) <= FRESH else ""

# ------------------------------------------------------------------ the chronicle, and what went wrong

## one man and not a company: Menon, the king or a general
static func one_man(u: Unit) -> bool: return u.hero or u.king or u.boss != ""

static var _goes_on := RegEx.create_from_string("^(\\w|['\u2019]s)")

## a line of the chronicle put right where it is about one man: "was" and "he" for him, and no "the enemy" before a name
static func plain(b: Battle, line: String) -> String:
	if b == null: return line
	for u in b.units:
		if not one_man(u) or not u.name in line: continue
		var nm := u.name
		if u.side != "A": for art: String in ["The enemy ", "the enemy ", "The ", "the "]:
			var at := line.find(art + nm)
			# (not "the enemy Bostar's Guard", which is a company)
			while at >= 0 and not _goes_on.search(line.substr(at + (art + nm).length(), 2)):
				line = line.substr(0, at) + line.substr(at + art.length())
				at = line.find(art + nm)
		line = line.replace(nm + " were ", nm + " was ")
		if (nm + " for [b]") in line:
			line = line.replace("They struck back", "He struck back").replace("They shot back", "He shot back").replace("and they were [b]destroyed[/b]", "and he was [b]killed[/b]")
		line = line.replace("%s was destroyed" % nm, "%s was killed" % nm)
	return line

const COUNT := ["Nobody", "One company", "Two companies", "Three companies", "Four companies", "Five companies", "Six companies"]

## who struck this man of ours in one turn, from the chronicle: {n: how many of them, last: the name of the one who struck
## last, own: he fell to the answer to a blow of his own}
static func _struck(b: Battle, u: Unit, turn: int) -> Dictionary:
	var hits := {}
	var out := {"n": 0, "last": "", "own": false}
	for x: Dictionary in b.chron:
		if int(x.t) != turn: continue
		var t := plain(b, str(x.txt))
		var by: Unit = null
		for e in b.units:
			if e.side == "A": continue
			var nm := _of(e)
			if t.to_lower().begins_with(nm.to_lower() + " ") or t.to_lower().begins_with("the enemy " + e.name.to_lower() + " "):
				if by == null or e.name.length() > by.name.length(): by = e
		if by and (" %s for [b]" % u.name) in t:
			hits[by.name] = int(hits.get(by.name, 0)) + 1
			out.last = _of(by); out.own = false
		elif by == null and t.begins_with(u.name + " ") and (" back for [b]" in t):
			for e in b.units:
				if e.side != "A" and (e.name + " for [b]") in t: out.last = _of(e); out.own = true
	# one company may have struck twice, and three of them may share a name
	for nm: String in hits: out.n += mini(hits[nm], b.units.filter(func(e: Unit) -> bool: return e.side != "A" and e.name == nm).size())
	return out

static func _of(u: Unit) -> String: return u.name if one_man(u) else "the " + u.name

static func _went(b: Battle, u: Unit, turn: int, fell: String) -> String:
	var s := _struck(b, u, turn)
	if s.last == "": return "%s %s on turn %d." % [u.name, fell, turn]
	if s.own: return "%s went at %s on turn %d, and what they gave him back was too much." % [u.name, s.last, turn] if s.last.begins_with("the ") else "%s went at %s on turn %d and got the worst of it." % [u.name, s.last, turn]
	if s.n <= 1: return "%s %s on turn %d, struck by %s." % [u.name, fell, turn, s.last]
	return "%s got to %s on turn %d, and the last blow came from %s." % [COUNT[mini(s.n, 6)], u.name, turn, s.last]

## for the defeat sheet, when Menon or the king went down: who reached him, and what their general was up to. "" when
## neither of them did
static func why(b: Battle) -> String:
	if b.mode == "war" or b.won: return ""
	var out: Array[String] = []
	for u in b.units:
		if u.side != "A" or u.alive(): continue
		if u.hero: out.append(_went(b, u, b.turn, "fell"))
	var king := King.unit_of(b)
	if king and not king.alive() and str(b.king.get("how", "")) != "eighth":
		var turn := 0
		for x: Dictionary in b.chron: if str(x.txt).begins_with("The king was struck down") or str(x.txt) == "Alexander is dead.": turn = int(x.t)
		if turn > 0: out.append(_went(b, king, turn, "went down"))
	if out.is_empty(): return ""
	var g := Plan.general(b)
	if g and Plan.on(b) and b.plan.kind != "" and b.plan.stage in ["form", "move", "poised", "sprung"]:
		var read := "you had read it" if Plan.read(b) else "you guessed it was something else" if b.plan.called == "wrong" else "nobody had read it"
		out.append("%s %s %s, and %s." % [g.name, "had just sprung" if b.plan.stage == "sprung" else "was in the middle of", str(Plan.NAMES[b.plan.kind]).replace("The ", "the "), read])
	return " ".join(out)

# ------------------------------------------------------------------ what is said about it

## when a battle is lost to a plan nobody saw
const LOST := {
	"envelop": [{"c": "scout", "t": "They're behind us! They came round both ends at once!"},
		{"c": "menon", "t": "He was watching that gap the whole time. I saw him do it and I still went for his middle."}],
	"retreat": [{"c": "captain", "t": "They ran, {H}. So we ran after them."},
		{"c": "menon", "t": "They ran in step. I should have said so louder."}],
	"refuse": [{"c": "captain", "t": "There were twice as many of them on that end."},
		{"c": "ptolemy", "t": "And hardly anyone on the other. He kept looking over there to see if we'd noticed."}],
	"reserve": [{"c": "captain", "t": "Where did they come from? There was nothing there!"},
		{"c": "menon", "t": "He never took his eyes off it. Next time somebody goes over there and looks."}],
	"hammer": [{"c": "scout", "t": "They were in the trees. They were in there since before we came."},
		{"c": "ptolemy", "t": "I did wonder why he kept clear of a perfectly good wood. I went on wondering for too long."}]}

## the talk before the next try, in place of the whole of the first one
const AGAIN := {
	"envelop": [{"c": "ptolemy", "t": "He got round both ends of us last time. When his horse goes wide there's a hole behind it, {H}, and he knows it. Put somebody in it."},
		{"c": "menon", "t": "If he tries it twice. He may have thought of something else."}],
	"retreat": [{"c": "ptolemy", "t": "If some of them run today, count how many are running and look at where they're going. Men who are really frightened don't all go the same way."},
		{"c": "menon", "t": "I've told the captains. Nobody chases anyone until I say."}],
	"refuse": [{"c": "ptolemy", "t": "He put everything on one end last time and we went and met it there. The man to hit was at the other end, on his own."},
		{"c": "menon", "t": "Then I'll look for the one he's worried about."}],
	"reserve": [{"c": "scout", "t": "I've counted them twice this time. If there are two companies missing I'll say so."},
		{"c": "menon", "t": "And I'll watch where he's looking. He knows where they are."}],
	"hammer": [{"c": "scout", "t": "I'll keep an eye on the trees. If the birds go up, somebody's in there."},
		{"c": "menon", "t": "Then we go in after them, or burn it."}],
	"": [{"c": "ptolemy", "t": "The same field and the same man. We know how he likes to stand now."},
		{"c": "menon", "t": "Then we watch him before anybody marches."}]}

## said over the field when it is lost, or [] when no plan had much to do with it
static func lost(b: Battle) -> Array:
	if b.mode == "story" and b.scenario and b.scenario.id() == "luceria": return LuceriaTalk.lost()
	if b.mode == "story" and b.scenario and b.scenario.id() == "vesuvius": return VesuviusTalk.lost()
	if b.mode == "story" and b.scenario and b.scenario.id() == "rome": return RomeTalk.lost()
	return LOST.get(undone(b), []).duplicate(true) if b.mode == "story" else []

static func remember(camp: Campaign, id: String, b: Battle) -> void:
	if not camp.data.get("beaten") is Dictionary: camp.data.beaten = {}
	camp.data.beaten[id] = undone(b)

## what is said before a battle: the chapter's own talk the first time, and a word or two on the tries after it
static func before(sc: Scenario) -> Array:
	if sc.camp == null or sc.camp.fails_here() <= 0: return sc.intro_lines() + GamesTalk.opening(sc)
	if sc.id() == "forks": return ForksTalk.again() + GamesTalk.opening(sc)
	if sc.id() == "luceria": return LuceriaTalk.again() + GamesTalk.opening(sc)
	if sc.id() == "vesuvius": return VesuviusTalk.again() + GamesTalk.opening(sc)
	if sc.id() == "rome": return RomeTalk.again() + GamesTalk.opening(sc)
	return AGAIN[str(sc.camp.data.get("beaten", {}).get(sc.camp.chapter_meta().id, ""))].duplicate(true) + GamesTalk.opening(sc)

## what is said after one that was won, about how his plans went: [when we broke one, when he got one away]
const AFTER := {
	"bostar": [[{"c": "bostar", "t": "How did you know where to go? I told four men."}, {"c": "menon", "t": "You kept looking at it."}],
		[{"c": "bostar", "t": "You walked right into it, you know. I had you for about as long as it takes to say so."}]],
	"ailymas": [[{"c": "akestes", "t": "He had something ready for you and you spoiled it. He went off shouting at his own men."}],
		[{"c": "akestes", "t": "He caught you with that trick of his. He'll tell it round a fire tonight and leave out how it ended."}]],
	"entellos": [[{"c": "entellos", "t": "Nobody told you about that. No one on this mountain would."}, {"c": "menon", "t": "You did. You couldn't leave it alone."}],
		[{"c": "entellos", "t": "My grandfather's trick worked, and I lost with it all the same. So did he."}]],
	"gisgo": [[{"c": "ptolemy", "t": "He looked over there so often I thought he'd dropped something."}],
		[{"c": "agathocles", "t": "He had you worried for a bit, didn't he? I did say to watch him."}]],
	"hamilcar": [[{"c": "hamilcar", "t": "I told nobody about it until this evening, and you had it in an hour."}],
		[{"c": "hamilcar", "t": "It worked, you know, the thing I'd planned. Write that down somewhere. The Council won't ask."}]],
	"naravas": [[{"c": "naravas", "t": "You never looked at my riders. You were looking at me. That's cheating."}],
		[{"c": "naravas", "t": "I had you, though. For a moment. Admit it."}]],
	"hanno": [[{"c": "ptolemy", "t": "Hanno never told his own officers what he was about. {H} had to tell them."}],
		[{"c": "ptolemy", "t": "He got his plan away and it cost us. It didn't get him any help from Bomilcar."}]],
	"hasdrubal": [[{"c": "hasdrubal", "t": "I had an order written for every street. You seem to have read them before my captains did."}],
		[{"c": "hasdrubal", "t": "For an hour down there it was going the way I'd written it."}]],
	"postumius": [[{"c": "postumius", "t": "I had something ready for you, you know. You went and stood on it."}],
		[{"c": "postumius", "t": "I got one good move in today. I'd like that on the tablet as well."}]],
	"veturius": [[{"c": "veturius", "t": "You saw that coming. I told Spurius it was too clever."}],
		[{"c": "veturius", "t": "That one worked. I'm too old to be modest about it, and it didn't get us out."}]]}

## the general was cut down in the fighting and is about to speak
const FOUND := {
	"bostar": {"c": "scout", "t": "Bostar's alive. They found him under two of his own men, still holding the shield."},
	"entellos": {"c": "scout", "t": "The old man's breathing. His sons carried him out here on a door."},
	"hamilcar": {"c": "scout", "t": "Hamilcar's alive. The Sacred Band wouldn't let us near him until he told them to."},
	"naravas": {"c": "scout", "t": "Naravas is up. He was lying under his horse, swearing at it."},
	"hasdrubal": {"c": "scout", "t": "Hasdrubal's alive. He's asked for a chair, and to be let talk."},
	"postumius": {"c": "scout", "t": "Postumius is alive. His standard-bearer had thrown a cloak over him and was telling everybody it was somebody else."},
	"veturius": {"c": "scout", "t": "Veturius is alive. He's asked how Postumius is, and he didn't sound very worried."}}

static func found(sc: Scenario, who: String) -> Array:
	return [FOUND[who].duplicate()] if sc.state.get("general") == "dead" else []

static func after(sc: Scenario, who: String) -> Array:
	var b := sc.battle
	if b == null or n(b, "broken") + n(b, "sprung") == 0: return []
	return AFTER[who][0 if n(b, "broken") >= n(b, "sprung") else 1].duplicate(true)

# ------------------------------------------------------------------ what the marshals think of the last beaten army

## said in camp the evening after: for each thing that can be done with them, one talk for each time it is done
const WAKE := {
	"ride": [
		[{"c": "perdiccas", "t": "You sent them after the ones who ran. Good. Any man who gets away is standing in front of us again next month."},
			{"c": "ptolemy", "t": "The horses can hardly walk, Perdiccas. I went and looked."}],
		[{"c": "ptolemy", "t": "The prisoners say nobody over there expects to be let go. They've stopped dropping their shields."},
			{"c": "perdiccas", "t": "They've also got fewer people to hold them."}],
		[{"c": "menon", "t": "The men don't like it. Sticking people who are running."},
			{"c": "perdiccas", "t": "Nobody likes it. They'd like it less if they had to fight them twice."}]],
	"none": [
		[{"c": "perdiccas", "t": "We rode after them till dark and caught nobody. My horses are lame for nothing."},
			{"c": "ptolemy", "t": "They had a long start, Perdiccas, and nothing left to carry."}]],
	"camp": [
		[{"c": "ptolemy", "t": "I've been through his tents. Silver plate, eleven lamps, and a flute girl who says she's owed wages."},
			{"c": "perdiccas", "t": "And every man who was in those tents has got away. I hope it's good silver."}],
		[{"c": "perdiccas", "t": "We stopped for the baggage again."},
			{"c": "ptolemy", "t": "You had his wine at supper. You had it twice."}],
		[{"c": "scout", "t": "Half the army's got new cooking pots. They've been banging them since noon."},
			{"c": "ptolemy", "t": "And his army hasn't got any. I'd call that a fair day."}]],
	"missed": [
		[{"c": "perdiccas", "t": "We went for his camp and didn't get to it, and while we were at that his men went home."},
			{"c": "ptolemy", "t": "I'd leave it out, if I were writing it down."}]],
	"go": [
		[{"c": "perdiccas", "t": "You let them walk away, {H}. I'd like somebody to explain it to me."},
			{"c": "ptolemy", "t": "They'll be telling everyone they ran from us and lived. I'd sooner the next lot heard that before they've made up their minds to stand."}],
		[{"c": "scout", "t": "A deserter says they talk about it over there. If it goes badly you drop your shield, and the Macedonians let you go home."},
			{"c": "ptolemy", "t": "I said it would travel."}],
		[{"c": "perdiccas", "t": "Some of the faces today were ones we'd seen before. We let them go and they came back."},
			{"c": "menon", "t": "They ran sooner, though."}]]}

## called when a battle is won, by Pursuit.settle: what we did with them, for the marshals to talk about
static func keep(camp: Campaign, k: String, caught: int, got: bool) -> void:
	var w := Pursuit.wake(camp)
	w.last = {}
	if k == "ride" and caught == 0: k = "none"
	if k == "camp" and not got: k = "missed"
	if not WAKE.has(k): return
	if not w.get("said") is Dictionary: w.said = {}
	w.last = {"ch": int(camp.data.ch), "k": k, "n": int(w.said.get(k, 0))}
	w.said[k] = int(w.said.get(k, 0)) + 1

# ------------------------------------------------------------------ the king was struck down and lived

## said the next evening, before anything else but the lost field. {N} is how many of his charges it cost, {n} the same
## without the capital. {H} is left for the screen
const STRUCK := [
	[{"c": "ptolemy", "t": "You came off your horse {where}, Basileus. The doctor would like a word about it."},
		{"c": "alexander", "t": "I was on the ground for about as long as it takes to say so. What does he want for it?"},
		{"c": "ptolemy", "t": "{N} of your charges. I'm taking the {coins} off the table tonight, and you can watch me do it."}],
	[{"c": "perdiccas", "t": "They had him across a saddle {where}, {H}. I saw his feet."},
		{"c": "menon", "t": "So did half the army. What does the doctor say?"},
		{"c": "ptolemy", "t": "That he'll live, and that it cost him {n} of the charges he had left. The {coins} go in the cup tonight."}],
	[{"c": "alexander", "t": "Somebody threw me over a saddle like a dead goat. Find out who, {H}. I'd like to thank him, and I'd shout at him if I could."},
		{"c": "menon", "t": "He's outside, Basileus. He thinks you'll have his head."},
		{"c": "ptolemy", "t": "He should have seen the doctor. That fall cost you {n} of the charges you had left. I tried to beat him down and he wouldn't have it."}]]

## a battle is over, won or got away from: was the king struck down in it, and what did it cost him. Called before the campaign
## moves on. Campaign.data.king.hurt: {ch, n}
static func mark(camp: Campaign, b: Battle) -> void:
	var k := King.of(camp)
	if not b.king.get("out", false) or b.king.get("dead", false): return
	k.hurt = {"ch": int(camp.data.ch), "n": clampi(int(k.charges) - (1 if b.king.get("used", false) else 0), 0, King.HURT)}

## how many of the king's charges it cost when he was struck down in the last battle, or 0
static func struck(camp: Campaign) -> int:
	var h: Variant = King.of(camp).get("hurt")
	return int(h.n) if h is Dictionary and King.lives(camp) and int(h.ch) == int(camp.data.ch) - 1 else 0

static func struck_lines(camp: Campaign) -> Array:
	var n := struck(camp)
	if n == 0: return []
	var few := Company._num(n)
	return STRUCK[(int(camp.data.ch) + 1) % STRUCK.size()].map(func(l: Dictionary) -> Dictionary: return {"c": l.c, "t": l.t.format({"N": few.capitalize(), "n": few, "coins": "coin" if n == 1 else "coins", "where": Rivals.PLACES[int(camp.data.ch) - 1]})})

static func wake(camp: Campaign) -> Array: return _wake(camp) + GamesTalk.evening(camp)

static func _wake(camp: Campaign) -> Array:
	var l: Dictionary = Pursuit.wake(camp).get("last", {})
	if l.is_empty() or int(l.ch) != int(camp.data.ch) - 1: return []
	var list: Array = WAKE[str(l.k)]
	return list[int(l.n) % list.size()].duplicate(true)
