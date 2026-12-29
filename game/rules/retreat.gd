class_name Retreat
extends RefCounted
## Sound the retreat (docs/r22-the-funeral-games.md, section 7). A battle that is lost, or as good as lost, can be left behind:
## somebody holds the rear, the marshal on the wing gets the army away and takes the credit for it, and the war goes on to
## the next chapter. From Eryx to Rome, and never twice running.
##
## The page is page(b), and sound(camp, b, who) does it. Pass it the campaign the battle was fought with, not one reloaded
## from before it. What became of the rearguard is heard in camp (tonight).
##
## Campaign.data: retreats, last_retreat (the chapter, -1 for none), hero.down: the chapter Menon starts hurt in, flags.lost_<chapter>,
## rear {fate, due, n: the company, cap: its captain, company: its record while it's away}. fate: "dead", "captured" (an
## envoy is waiting for an answer), "waiting" (nobody knows), "back", "ransomed", "sold", "wing". due: the chapter it is told in

const FIRST := 1                ## chapters, from Eryx
const LAST := 10                ## to Rome
const FROM := 4                 ## the first turn it can be sounded in battle
const UNDER := 100.0 / 3.0      ## and what our bar must be below
const SHOWN := 3
const ODDS := {"thin": [50, 35, 15], "whole": [35, 40, 25], "ground": [20, 45, 35]}      ## per cent dead, captured, waiting
const GROUND := ["hill", "forest", "ford"]
const RANSOM := 100             ## in tens of drachmae, as in the war chest
const HALF := 0.5
const DOWN := 2.0 / 3.0          ## Menon's strength in the next battle if he fell in this one
const MORE := {1: "libyan", 2: "libyan", 3: "libyan", 4: "numidian", 5: "libyan", 6: "libyan", 7: "hastati", 8: "hastati", 9: "hastati", 10: "hastati"}      ## the company more they bring to each

## which of a chapter's options the marshal takes, and the words for it
const CHOICE := {
	"eryxA": [0, "Ptolemy makes allies of the Elymians."],
	"eryxB": [1, "Ptolemy strips the sanctuary's gold."],
	"halycus": [1, "Craterus hands Agathocles to Syracuse."],
	"lily": [1, "Perdiccas sacks Lilybaeum."],
	"landing": [1, "Ptolemy keeps the fleet."],
	"tunis": [0, "Seleucus takes Bomilcar's offer."],
	"byrsa": [1, "Perdiccas burns Carthage."],
	"forks": [0, "Craterus lets the men who sat down go home with their swords."],
	"luceria": [0, "Papirius marches the garrison of Luceria out under a yoke."],
	"vesuvius": [0, "The Romans carry Decius home, and the whole city comes out to look at him."],
	"rome": [0, "Rome shuts its gates and goes back to work."]}
const LOG := {
	"eryxA": "Driven off the mountain. Ptolemy made friends of the Elymians",
	"eryxB": "Driven off the mountain. Ptolemy looted the sanctuary",
	"halycus": "Beaten at the Halycus. Craterus handed Agathocles to Syracuse, and he escaped",
	"lily": "Beaten back from the walls. Perdiccas starved Lilybaeum out and sacked it",
	"landing": "Beaten on the beach. Ptolemy held the ships and kept the fleet",
	"tunis": "Beaten at the White Tunis. Seleucus took Bomilcar's offer",
	"byrsa": "Beaten back from the walls of Carthage. Perdiccas starved it out and burned it",
	"forks": "Beaten at the Caudine Forks. Craterus let the prisoners go home with their swords",
	"luceria": "Beaten at Luceria. Papirius has the town, and Seleucus got the army away",
	"vesuvius": "Beaten under Vesuvius. Perdiccas got the army away over the hills",
	"rome": "Beaten outside Rome. Perdiccas got the army away up the river"}

## at the Forks there may be nobody to let go: they shut nobody in, or everybody they shut in got out
const NOBODY := {"choice": "There are no prisoners to settle about. The Romans march on to Luceria.",
	"log": "Beaten at the Caudine Forks. Both Roman armies marched out of the valley"}
static func _nobody_sat(b: Battle) -> bool: return Ring.on(b) and Ring.laid(b) == 0
static func _choice(b: Battle) -> String: return NOBODY.choice if _nobody_sat(b) else CHOICE[b.scenario.id()][1]
static func _log(b: Battle) -> String: return NOBODY.log if _nobody_sat(b) else LOG[b.scenario.id()]

# ------------------------------------------------------------------ can it be sounded

static func sounded(b: Battle) -> bool: return b.scenario != null and b.scenario.state.has("retreat")

## can it be sounded now, in the battle or on the defeat screen
static func offered(b: Battle) -> bool:
	if b.mode != "story" or b.scenario == null or b.scenario.camp == null or sounded(b): return false
	var camp: Campaign = b.scenario.camp
	if b.chapter < FIRST or b.chapter > LAST or int(camp.data.ch) != b.chapter or int(camp.data.get("last_retreat", -1)) == b.chapter - 1: return false
	if b.over: return not b.won
	return b.phase == "player" and not Pursuit.on(b) and b.turn >= FROM and Army.morale(b, "A") < UNDER

## who gets the army away, and has the credit for it
static func leader(b: Battle) -> String: return str(Rivals.of(b).who) if Rivals.on(b) else "perdiccas"

# ------------------------------------------------------------------ the page

## {who: the marshal, price: [lines], choice: what he will do about the chapter, cards: [{k: a company's uid or "wing", id: its unit,
## name, cap: its captain, odds: {dead, captured, waiting}, ok, d}]}. The first card that can be had is the default
static func page(b: Battle) -> Dictionary:
	var who := leader(b)
	var cards := []
	for u in rear(b):
		var o := odds(b, u)
		cards.append({"k": u.rec.uid, "id": u.id, "name": u.name, "cap": Company.title(u.rec) if u.rec.get("cap") is Dictionary else "", "odds": o, "why": why(b, u), "ok": true,
			"d": "%d in 100 they die there. %d in 100 they're captured. %d in 100 they get away into the hills." % [o.dead, o.captured, o.waiting]})
	if Rivals.on(b): cards.append(_wing(b, who))
	# after the last battle there's no road for him to pick yet, nor an army waiting on it
	if last(b.scenario.id()): return {"who": who, "choice": _choice(b), "cards": cards, "price": [
		GamesTalk.price(who, true), "No pay and no plunder. He wears the wreath. %s" % _choice(b)]}
	return {"who": who, "choice": _choice(b), "cards": cards, "price": [
		GamesTalk.price(who),
		"No pay and no plunder. He wears the wreath and picks the next road. %s" % _choice(b),
		"Their next army has one more company and 1 more momentum%s." % (", and %s is with it" % _captain(b) if _captain(b) != "" else "")]
		+ (["You fell, so you start the next battle at two thirds of your strength."] if fell(b) else [])}

static func last(id: String) -> bool: return Campaign.CHAPTERS[-1].id == id

static func _captain(b: Battle) -> String:
	var m: Dictionary = b.scenario.state.get("captain", {})
	return str(m.name) if m.size() and not m.out in ["taken", "dead"] else ""

static func _wing(b: Battle, who: String) -> Dictionary:
	var had := Rivals.bone(b, who)
	var n: String = Rivals.NAMES[who]
	var left := Rivals.men(b).any(func(u: Unit) -> bool: return u.hp > 0)
	return {"k": "wing", "id": 0, "name": "%s men" % Rivals.whose(who), "cap": n, "odds": {}, "ok": had >= 0 and left,
		"d": "He has nobody left to do it." if not left else "You owe %s already." % n if had < 0 else "Nobody of yours stays behind. %s" % ("You'll owe %s one." % n if had == 0 else "Then you and %s are square." % n)}

static func fell(b: Battle) -> bool: return b.hero_of("A") == null

## the companies who could be asked: the three nearest the enemy, those still on their feet first
static func rear(b: Battle) -> Array[Unit]:
	var foes := b.side_units("B")
	var can: Array[Unit] = b.units.filter(func(u: Unit) -> bool: return u.side == "A" and u.rec is Dictionary and not u.hero and not u.king and not u.hid and not (u.gone and u.hp > 0))
	can.sort_custom(func(x: Unit, y: Unit) -> bool:
		if x.alive() != y.alive(): return x.alive()
		var dx := b.nearest_dist(x, foes)
		var dy := b.nearest_dist(y, foes)
		return dx < dy or (dx == dy and x.id < y.id))
	return can.slice(0, SHOWN)

## what will probably become of them, in per cent
static func odds(b: Battle, u: Unit) -> Dictionary:
	var o: Array = ODDS["thin" if u.hp < u.maxhp * 0.5 else "ground" if b.hex_of(u).t in GROUND else "whole"]
	return {"dead": o[0], "captured": o[1], "waiting": o[2]}

## and why, in a few words for the page
const WHY := {"thin": "They've lost half their men already", "whole": "Out in the open with nowhere to go",
	"hill": "They're on a hill and know the way down the back", "forest": "They're in a wood, and it's easy to get lost in one", "ford": "They have a ford to hold and water to get away along"}

static func why(b: Battle, u: Unit) -> String: return WHY["thin" if u.hp < u.maxhp * 0.5 else b.hex_of(u).t if b.hex_of(u).t in GROUND else "whole"]

## who stayed, for the card after the battle. What became of them is heard in camp
static func stayed(camp: Campaign) -> String:
	var r: Dictionary = camp.data.get("rear", {})
	if r.is_empty(): return ""
	if r.fate == "wing": return "%s and his men held the road, and nobody of yours stayed behind." % r.n
	return ("%s stayed behind to hold the road with the %s. Nobody has heard from him yet." % [r.cap, _short(r.n)]) if r.cap != "" else "The %s stayed behind to hold the road. Nobody has heard from them yet." % _short(r.n)

## a company's name without what it has been called since: "Hypaspists of the Line, Bane of Bostar"
static func _short(n: String) -> String: return n.get_slice(",", 0).trim_prefix("The ")

## the battle's own seed and the company settle it, so there's nothing to be had from loading it again
static func roll(b: Battle, u: Unit) -> String:
	var g := RandomNumberGenerator.new()
	g.seed = hash("%d/%d/rear" % [b.rng.seed, u.id])
	var n := g.randi_range(1, 100)
	var o := odds(b, u)
	return "dead" if n <= o.dead else "captured" if n <= o.dead + o.captured else "waiting"

# ------------------------------------------------------------------ doing it

## who: the rearguard, a company's uid or "wing". Anything else is the first who can. It ends the battle if it's still being
## fought, writes it all into the campaign and moves that on a chapter. {} when it can't be sounded, else {who, chapter,
## lines: how the army got past the field it lost, log, act_end, fleet, unlock, captains}
static func sound(camp: Campaign, b: Battle, who: String) -> Dictionary:
	if not offered(b): return {}
	var cards: Array = page(b).cards.filter(func(c: Dictionary) -> bool: return c.ok)
	if not cards.any(func(c: Dictionary) -> bool: return c.k == who): who = cards[0].k if cards.size() else ""
	var sc: Scenario = b.scenario
	var ch := int(camp.data.ch)
	var id: String = camp.chapter_meta().id
	var down := fell(b)
	var u: Unit = null
	for o in rear(b): if o.rec.uid == who: u = o
	var fate := roll(b, u) if u else "wing"
	sc.state.retreat = who
	if not b.over:
		b.over = true; b.won = false; b.phase = "idle"
		b.end_text = "%s sounded the retreat." % b.hero_name
		b.log_chron(b.end_text, "bad")
	camp.absorb(b)
	King.settle(camp, b)
	if Pursuit.paid(b): Pursuit.wake(camp).fewer = 0; Pursuit.wake(camp).thin = 0      # those who were missing today have been missed
	if u: _stay(camp, u, fate)
	else:
		if who == "wing": Rivals._move(b, leader(b), -1)
		camp.data.rear = {"fate": "wing", "due": ch + 1, "n": Rivals.NAMES[leader(b)], "cap": "", "company": {}}
	if down: camp.data.hero.down = ch + 1
	camp.data.flags["lost_" + id] = 1
	var told := _told(sc, down)
	var res := sc.choose(CHOICE[sc.id()][0])
	# he beat us. He has no reason to change sides
	if id == "landing": camp.data.flags.erase("numidAlly")
	for k: String in res.get("unlock", []): if not k in camp.data.unlocked: camp.data.unlocked.append(k)
	camp.data.log.append(_log(b))
	var out := {"who": Rivals.retreat(camp, b), "chapter": camp.chapter_meta().n, "log": _log(b), "act_end": res.get("act_end", false), "final": res.get("final", false), "act": int(camp.chapter_meta().get("act", 1)), "fleet": res.get("fleet", ""),
		"unlock": res.get("unlock", []), "captains": Captains.settle(camp, b)}
	out.lines = Story.heard(_goodbye(b, u) + told[0] + res.get("lines", []) + told[1], camp.data.flags)
	camp.data.rear.led = out.who if out.who in Rivals.IDS else "perdiccas"
	camp.data.retreats = int(camp.data.get("retreats", 0)) + 1
	camp.data.last_retreat = ch
	camp.data.ch = ch + 1
	# a winter in Sicily between the acts, or the crossing to Italy: everyone who can come back has
	if out.act_end: camp.mend()
	Rivals.trim(camp)
	# (the evening before Rome is the last there is, so one who is lost under Vesuvius walks in at once)
	out.stayed = stayed(camp)
	evening(camp)
	if out.final and u: out.stayed = _last_of(u, "dead" if fate == "dead" else str(camp.data.rear.fate))
	return out

## after Rome there's no evening left to hear about it in
const LAST_OF := {
	"dead": ["None of them came back.", "None of them came back."],
	"back": ["He walked in three nights later by way of the hills, with about half of them.", "About half of them walked in three nights later by way of the hills."],
	"ransomed": ["Rome sold him back for %s drachmae, with about half of them.", "Rome sold about half of them back for %s drachmae."],
	"sold": ["Rome has him still. There wasn't the money to buy him back.", "Rome has them still. There wasn't the money to buy them back."]}
static func _last_of(u: Unit, fate: String) -> String:
	var one: bool = u.rec.get("cap") is Dictionary
	return ("%s stayed behind to hold the road with the %s. " % [Company.title(u.rec), _short(u.name)] if one else "The %s stayed behind to hold the road. " % _short(u.name)) \
		+ str(LAST_OF[fate][0 if one else 1]).replace("%s", War.dr(RANSOM))

## a company stays behind. Its record goes with it, or to the dead
static func _stay(camp: Campaign, u: Unit, fate: String) -> void:
	var r: Dictionary = u.rec
	var ch := int(camp.data.ch)
	camp.data.roster.erase(r)
	Company.note(r, ch, "Held the rear while the army got away.")
	# (if his captain was killed in the fighting, the man who took over goes unnamed)
	if fate == "dead" and r.get("cap") is Dictionary and not u.cap_fell:
		camp.data.dead.append({"n": r.cap.n, "from": r.cap.from, "s": r.cap.s, "t": r.t, "of": r.get("name", DB.unit(r.t).n), "ch": ch})
	camp.data.rear = {"fate": fate, "due": mini(LAST, ch + (2 if fate == "waiting" else 1)), "told": ch + 1, "n": r.get("name", DB.unit(r.t).n), "cap": Company.title(r) if r.get("cap") is Dictionary else "",
		"company": {} if fate == "dead" else r}

# ------------------------------------------------------------------ the evenings after

## the campaign has moved on to another evening: somebody may have walked in, and an envoy nobody answered has gone. (He is
## paid if there's money for it. Nobody should lose a company to a page he never saw)
static func evening(camp: Campaign) -> void:
	var r: Dictionary = camp.data.get("rear", {})
	if r.is_empty(): return
	var ch := int(camp.data.ch)
	match str(r.fate):
		"waiting":
			if ch < int(r.due): return
			ChapterLanding.level_up(r.company)
			_home(camp, r, "back")
		"captured": if int(r.due) < ch: answer(camp, can_pay(camp))
		_: if int(r.due) < ch: camp.data.rear = {}

static func _home(camp: Campaign, r: Dictionary, fate: String) -> void:
	var c: Dictionary = r.company
	c.short = roundi(int(c.hp) * HALF)
	c.dep = camp.deployed() < camp.slots()
	camp.data.roster.append(c)
	camp.muster()
	r.company = {}
	r.fate = fate
	r.due = int(camp.data.ch)
	Company.note(c, int(camp.data.ch), "Walked back into camp." if fate == "back" else "Ransomed for %s drachmae." % War.dr(RANSOM))

static func envoy(camp: Campaign) -> bool: return str(camp.data.get("rear", {}).get("fate", "")) == "captured"
static func can_pay(camp: Campaign) -> bool: return int(camp.data.talents) >= RANSOM

## the envoy asks once. Pay and they're back tonight at half strength. False when there was nobody to answer or no money
static func answer(camp: Campaign, pay: bool) -> bool:
	if not envoy(camp) or pay and not can_pay(camp): return false
	var r: Dictionary = camp.data.rear
	if pay:
		camp.data.talents = int(camp.data.talents) - RANSOM
		_home(camp, r, "ransomed")
	else:
		r.fate = "sold"
		r.company = {}
		r.due = int(camp.data.ch)
	return true

## what there is to say about the rearguard this evening: {} or {fate, n, cap, ask: is there an answer to give, price, can,
## lines}. A missing company is spoken of once, and again when it's back
static func tonight(camp: Campaign) -> Dictionary:
	var r: Dictionary = camp.data.get("rear", {})
	if r.is_empty() or int(camp.data.ch) != int(r.told if r.fate == "waiting" else r.due): return {}
	var x: String = r.cap if r.cap != "" else r.n
	var l := []
	# the king has heard who got them away, and so has the man who did it
	if int(camp.data.last_retreat) == int(camp.data.ch) - 1: l = GamesTalk.credit(camp, str(r.get("led", "perdiccas")))
	match str(r.fate):
		"waiting": l.append({"c": "scout", "t": "No word of %s. A goatherd saw some of ours going up into the hills with nobody behind them." % x})
		"wing": l.append({"c": "scout", "t": "The rearguard came in after midnight. %s has told everybody who'll listen." % r.n})
		_: l.append(GamesTalk.rear(camp, {"ransomed": "paid", "sold": "unpaid"}.get(r.fate, r.fate), r.n, x))
	return {"fate": r.fate, "n": r.n, "cap": r.cap, "ask": r.fate == "captured", "price": RANSOM, "can": can_pay(camp), "lines": Story.heard(l, camp.data.flags)}

## names of captains who are away and may come back, so that nobody new is given one of them
static func away(camp: Campaign) -> Array:
	var c: Dictionary = camp.data.get("rear", {}).get("company", {})
	return [c.cap] if c.get("cap") is Dictionary else []

static func tidy(d: Dictionary) -> void:
	if not d.get("rear") is Dictionary: d.rear = {}
	for k: String in ["due", "told"]: if d.rear.has(k): d.rear[k] = int(d.rear[k])
	var c: Dictionary = d.rear.get("company", {})
	for k: String in ["lvl", "xp", "hp", "atk", "def", "kills", "short"]: if c.has(k): c[k] = int(c[k])
	d.retreats = int(d.get("retreats", 0))
	d.last_retreat = int(d.get("last_retreat", -1))

# ------------------------------------------------------------------ the battle after

static func followed(sc: Scenario) -> bool: return sc.camp != null and int(sc.camp.data.get("last_retreat", -1)) == sc.battle.chapter - 1 and sc.battle.chapter > FIRST

## the next battle opens with whatever that left it (Scenario.build)
static func arrive(sc: Scenario) -> void:
	if sc.camp == null: return
	var b := sc.battle
	var h := b.hero_of("A")
	if h and int(sc.camp.data.hero.get("down", -1)) == b.chapter: h.hp = roundi(h.maxhp * DOWN)
	if not followed(sc): return
	var more := one_more(sc)
	if more == null: return
	sc.state.more = more.id
	if Army.on(b): b.army.shown = Army.bar(b)
	b.log_chron("They've been coming on since you left the last field to them. They have one more company, and their general has 1 more momentum.", "bad")

## another company for his line, of the kind he has most use for here, beside his general and as good as the ones like it
static func one_more(sc: Scenario) -> Unit:
	var b := sc.battle
	var t: String = "militia" if sc.id() == "eryxB" else MORE[b.chapter]
	var like: Unit = null
	for u in b.side_units("B"): if u.t == t and u.name == str(u.d.n) and (like == null or u.lvl < like.lvl): like = u
	var g := Plan.general(b)
	var c := b.free_near(b.hex_of(g)) if g else null
	if c == null: return null
	var more := b.mk_unit(t, "B", c.q, c.r, {"lvl": like.lvl if like else sc.Lv(Rivals.LVL[b.chapter]), "fac": like.fac if like else g.fac})
	if like: more.maxhp = like.maxhp; more.hp = more.maxhp; more.guard = like.guard; more.heart = like.heart
	return more

## and once he has a plan: the momentum of a man who is winning
static func presses(b: Battle) -> void: if b.scenario.state.has("more"): b.foe_mom = mini(Foe.MAX, b.foe_mom + 1)

## for the talk as the battle opens
static func arrival(sc: Scenario) -> Array:
	return [{"c": "scout", "t": "They've been coming on since we left them the last field. There's a company over there that nobody told us about."}] if sc.state.has("more") else []

# ------------------------------------------------------------------ how the army got past each lost field

static func _goodbye(b: Battle, u: Unit) -> Array:
	return GamesTalk.sounded(b.scenario.camp, "" if u else leader(b)) + ([{"c": "scout", "t": ("%s stayed behind with the %s. We could hear it for about an hour." % [Company.title(u.rec), _short(u.name)]) if u.rec.get("cap") is Dictionary else "The %s stayed behind to hold them. We could hear it for about an hour." % _short(u.name)}] if u else [])

## [before the marshal's choice is carried out, after it]
static func _told(sc: Scenario, down: bool) -> Array:
	var hanno_dead := int(sc.battle.army.get("B", {}).get("gen", 0)) > 0
	match sc.id():
		"eryxA": return [[
			{"c": "akestes", "t": "He's in the sanctuary, and he burned the olive trees anyway. My grandfather planted some of those."},
			{"c": "ptolemy", "t": "I've been talking to the villages while %s. There isn't one up there that would swear to Carthage now. They've stopped sending him barley, and somebody has put a dead goat in his well." % ("the doctor was sewing you up, {H}" if down else "you were getting the men down, {H}")},
			{"c": "scout", "t": "Ailymas rode off the mountain on the fourth day. His horses had eaten the thatch."},
			{"c": "akestes", "t": "So Eryx swears to Macedon after all. You can have our javelins. I'd have liked it better if you'd held the door."},
			{"c": "alexander", "t": "Ptolemy did that by talking, {H}. I'll have to tell the army so. He'll be unbearable at supper.",
				"dead": {"c": "perdiccas", "t": "Ptolemy did that by talking. He's told the whole army already, {H}, so I don't see what's left for you to shout."}}], []]
		"eryxB": return [[
			{"c": "ptolemy", "t": "You kept them looking at the gate until dark, {H}. My javelins went up the goat path about then, and there was nobody on it but goats."},
			{"c": "entellos", "t": "I was in the temple thanking the goddess. I turned round and there were forty Macedonians in the doorway."},
			{"c": "ptolemy", "t": "The gold is on the mules. I had it counted twice, and I'm afraid none of it is yours."}], []]
		"halycus": return [[
			{"c": "craterus", "sub": "Commander of the phalanx", "t": "Gisgo has the river and we've nothing left to cross it with. So I've written to the Six Hundred in Syracuse. They'll send hoplites up behind him, and all they want is one man."},
			{"c": "agathocles", "t": "I can guess who."}],
			[{"c": "scout", "t": "The hoplites came over the ridge behind Gisgo on the sixth day. He took one look, drove for the coast and put his chariots on the first boats he found."}]]
		"lily": return [[
			{"c": "perdiccas", "t": "We sat down in front of it and nothing went in for forty days. Diades threw stones at anybody who came up on the wall to look at the weather. There's no more to it than that."},
			{"c": "scout", "t": "They opened the sea gate this morning. It was the bakers who did it. Hamilcar came out last and gave Perdiccas his sword."},
			{"c": "hamilcar", "t": "Do what you like with me. The Council will do worse."},
			{"c": "perdiccas", "t": "I let my men have the city. They'd had forty days of beans. You'll have seen the smoke."}] + GamesTalk.kneel(sc), []]
		"landing": return [[
			{"c": "ptolemy", "t": "We've still got the ships and about a mile of sand, and it turns out that's enough. I've put every catapult in the fleet along the waterline."},
			{"c": "scout", "t": "Naravas came down to the beach twice more and lost horses both times. This morning there's nobody on the hills."},
			{"c": "ptolemy", "t": "He's hired by the season, and he'll say he won. I'd keep the ships, {H}. We'd all be in the sea without them."}], []]
		"tunis": return [[
			{"c": "scout", "t": "Hanno's dead, but there were enough of them left to run us off the field."} if hanno_dead
				else {"c": "scout", "t": "Hanno came after us with his elephants, right along the edge of the lake. Seleucus turned round and waited for him there. Hanno's dead."},
			{"c": "scout", "t": "Bomilcar took his horse home. He didn't stop to help and he didn't stop to look."},
			{"c": "seleucus", "sub": "Commander of the elephants", "t": "A rider came in after dark with an olive branch. Bomilcar will open the Tunis gate for us if he can be lord of the city afterwards. I said yes. You were busy."}], []]
		"byrsa": return [[
			{"c": "perdiccas", "t": "We went back behind the ditch, and Diades asked me for a week to mend his towers. I gave him five. They'd eaten the mules by then."},
			{"c": "scout", "t": "Somebody opened the Tunis gate last night and asked if we had any bread. Perdiccas was in the street before he'd finished asking."}]
			+ ([] if sc.state.get("general") == "dead" else [{"c": "hasdrubal", "t": "I kept the wall, Macedonian. I couldn't keep the bread."}]), []]
		"forks" when _nobody_sat(sc.battle): return [[
			{"c": "craterus", "sub": "Who brought the veterans back", "t": "We got our backs against Pontius's sheepfolds and stood there, and they went straight past the end of the road. They didn't want us, lad. They wanted to go home."},
			{"c": "scout", "t": "They're on the road to Luceria, and they're singing."},
			{"c": "pontius", "t": "I went down after dark to see what they'd left. It's a lot of warm ashes and one dead mule. We were nine nights sawing those trees."},
			{"c": "craterus", "t": "I went after them as far as the bridge and never laid a hand on one."},
			{"c": "pontius", "t": "My father had two pieces of advice about prisoners, and I've none to try them on. I'm taking my men home."}], []]
		"forks": return [[
			{"c": "craterus", "sub": "Who brought the veterans back", "t": "We got our backs against Pontius's sheepfolds and stood there, and they went straight past the end of the road. They didn't want us, lad. They wanted to go home."},
			{"c": "scout", "t": "Both consuls are on the road to Luceria. They haven't stopped to bury anybody."},
			{"c": "pontius", "t": "When it got dark there were still Romans shut in behind the trees. I'd have kept them."},
			{"c": "craterus", "t": "I let them go, with their swords. They'd sat down. I've helped kill men who weren't fighting, and I'm not doing any more of it."},
			{"c": "pontius", "t": "My father says he'd have done the same. He'd have done it after winning, though. I'm taking my men home."}], []]
		"luceria": return [[
			{"c": "seleucus", "sub": "Who brought the army off", "t": "We went back by files, right to left, with the spears facing him. He came after us for a mile. Then he stopped to watch how it was done."},
			{"c": "ptolemy", "t": "He's had a table carried out and he's sitting at it. He's writing again."},
			{"c": "scout", "t": "He put the garrison under the yoke and let them keep their shirts. He counted them as they went, and he'd got the number right before they started."},
			{"c": "seleucus", "t": "He sent to ask me how I turn the rear files. I've written him a short answer, and it's wrong."}], []]
		"vesuvius": return [[
			{"c": "perdiccas", "sub": "Who brought the army off", "t": "I took us up through the vines, where their horse can't go. We lost some baggage. I'd sooner lose baggage."},
			{"c": "scout", "t": "They haven't come after us. They've put him on a wagon with his cloak over him, and the whole army's walking behind it."} if sc.state.get("general") == "dead" or Vow.ended(sc.battle) in ["dead", "fell"]
				else {"c": "scout", "t": "They haven't come after us. Decius is with them. He's got his cloak over his head still, and they've left a space all round him."},
			{"c": "ptolemy", "t": "There were people along the road from Nola, throwing flowers. They'd come out to see if it had worked."},
			{"c": "perdiccas", "t": "The king asked who gave the order to go back, so I told him it was me. Somebody had to have a voice.", "dead": {"c": "perdiccas", "t": "Nobody gave the order, so I did. Somebody has to."}}], []]
		"rome": return [[
			{"c": "perdiccas", "sub": "Who brought the army off", "t": "Up the river and over the ford, and nobody came after us. I looked back and they were putting washing out on the wall."},
			{"c": "scout", "t": "There's a man out there already with a measuring rod. I think it's the one who bought the field."},
			{"c": "ptolemy", "t": "We came to see what Rome does when it has lost everything. I don't think we've seen it yet."},
			{"c": "perdiccas", "t": "The king asked who told the army to come away. I said it was me, and he said it ought to have been {H}, about an hour sooner.", "dead": {"c": "perdiccas", "t": "I told them to come away. It ought to have been you, {H}, about an hour sooner."}}], []]
	return [[], []]

# ---- the lines of the evenings after that take a win for granted

const NEWS := {
	"lily": "Gisgo has gone home by sea with Syracusan hoplites behind him. The only Punic army left on the island is the one inside Lilybaeum.",
	"byrsa": "Hanno is dead, and what's left of his army is back behind its walls. From the camp you can see the roofs of Carthage across the lake, and at night you can count the lamps.",
	"rome": "The Romans went home from Vesuvius to get the harvest in, and they've left the road empty behind them. The Senate hasn't sent anybody to talk. The marshals would like to know what happens when you get there."}
const AFTER := {"lily": "halycus", "byrsa": "tunis", "rome": "vesuvius"}

## where things stand on the map when the last field was lost, or ""
static func news(id: String, f: Dictionary) -> String: return NEWS[id] if AFTER.has(id) and f.get("lost_" + AFTER[id]) else ""

const INSTEAD := {
	"lily": ["halycus", {
		"Give him the oxen": "Give him the oxen from my own baggage. At Tyre I had to build a road into the sea to reach the walls. These are on dry land. I told you the river would go like Gaugamela, so I won't tell you anything about this.",
		"Give him the king's own": "Give him the king's own. At Tyre we had to build a road into the sea to reach the walls. He'd have told you this would be easy. We were told the river would go like Gaugamela.",
		"Easy. He said": "Thank you. You said it at Aornos, too.",
		"He said the same at Aornos": "He said that at Aornos, too.",
		"You see how it works": "You see how it works, {H}? We lose a river, and they still find the time to steal each other's guides."}],
	"halycus": ["eryx", {
		"You did well on the mountain, {H}. The king": "You got them down off that mountain, {H}, and the king noticed who was last. He's started to rely on you. Be careful with that.",
		"You did well on the mountain, {H}. The men": "You got them down off that mountain, {H}. The men go where you shout now, and they don't ask who thought of it. Be careful with that."}],
	"tunis": ["landing", {
		"You're starting to sound like me": "You're starting to sound like me, {H}. You gave orders at the landing that I never gave you, and they got my army back to the ships. Ptolemy, should I worry?",
		"That's what Alexander would have said": "That's what Alexander would have said. He gave orders at the landing nobody had given him, too, and most of us got back to the ships."}]}

## what the enemy can say we've taken in Sicily by the time we get to Lilybaeum. A field we were driven off isn't one of them
static func taken(f: Dictionary) -> String:
	if f.get("lost_halycus"): return "So far you've taken a beach and a hill. You didn't take the river. Gisgo left it because of some Greeks."
	if f.get("lost_eryx"): return "So far you've taken a beach and a river. The hill came over to you after you'd been thrown off it."
	return "So far you've taken a beach, a hill and a river."

static func mend(id: String, f: Dictionary, talk: Array) -> Array:
	if not INSTEAD.has(id) or not f.get("lost_" + INSTEAD[id][0]): return talk
	for l: Dictionary in talk:
		for x: Variant in [l, l.get("dead", {})]:
			for k: String in INSTEAD[id][1]: if str(x.get("t", "")).begins_with(k): x.t = INSTEAD[id][1][k]
	return talk

# ------------------------------------------------------------------ the bot's part

## who it leaves behind: the marshal's men if they'll do it, else whoever has least behind them
static func bot_who(b: Battle) -> String:
	var best := ""
	var lvl := 99
	for c: Dictionary in page(b).cards:
		if not c.ok: continue
		if c.k == "wing": return "wing"
		var u := b.unit_by_id(c.id)
		if u.lvl < lvl: lvl = u.lvl; best = c.k
	return best

## it pays the envoy when it can. True when a company has come home
static func bot_evening(camp: Campaign) -> bool: return envoy(camp) and answer(camp, can_pay(camp))
