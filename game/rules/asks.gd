class_name Asks
## Before each battle after the first, one captain asks for something. Say yes and it's a promise: keep it
## and his company is better for good, break it and they start the next battle sour. Saying no costs a
## little today. Kept in camp.data.ask {ch, uid, k, uid2, was, ans}  (ans: 1 yes, -1 no, 0 not answered)

const GIFT := {"first": {"atk": 2}, "general": {"atk": 3}, "home": {"def": 2}, "revenge": {"atk": 2}, "bet": {"atk": 2}, "rest": {"hp": 8}}
## what each promise means in the fight, for the company's card
const GOAL := {"first": "Promised: they strike the first blow.", "general": "Promised: they kill the general, or are the last to strike him.", "home": "Promised: they finish with half their men standing.",
	"revenge": "Promised: they break two companies.", "bet": "Has a bet on with %s. Whoever breaks more companies wins.", "rest": ""}
## morale lost for the whole of this battle by a company that was told no, and by one you broke a promise to
const NO := 10
const SOUR := 20

static func _find(camp: Campaign, uid: String) -> Dictionary:
	for r: Dictionary in camp.data.roster: if r.uid == uid: return r
	return {}

## today's request, made up the first time it's looked at. Empty if nobody wants anything
static func today(camp: Campaign) -> Dictionary:
	var ch := int(camp.data.ch)
	if ch < 1 or ch >= Campaign.CHAPTERS.size(): return {}
	if Rivals.today(camp).size(): return {}      # a marshal is asking tonight, and the captain waits
	camp.muster()
	var a: Dictionary = camp.data.get("ask", {})
	if not a.is_empty() and int(a.ch) == ch: return {} if a.k == "" or _find(camp, a.uid).is_empty() or (a.uid2 != "" and _find(camp, a.uid2).is_empty()) else a
	var g := RandomNumberGenerator.new()
	g.seed = hash("%s/%d/%d" % [camp.data.roster[0].uid, ch, int(camp.data.talents)])
	var last: String = a.get("uid", "")
	var line: Array = camp.data.roster.filter(func(r: Dictionary) -> bool: return r.get("dep", true) and r.uid != last)
	if line.is_empty(): return {}
	var can := []
	for r: Dictionary in line:
		var foot: bool = int(DB.unit(r.t).r[1]) <= 1
		if Company.short(r) > int(r.hp) * 0.3: for i in 2: can.append([r, "rest"])
		if r.get("hist", []).any(func(h: Array) -> bool: return int(h[0]) == ch - 1 and h[1].begins_with("Captain ")): for i in 3: can.append([r, "revenge"])
		if foot: can.append([r, "first"])
		# Naravas can come over to you, so nobody can be promised his head. And Decius wants his taken
		if foot and not Campaign.CHAPTERS[ch].id in ["landing", "vesuvius"]: can.append([r, "general"])
		can.append([r, "home"])
		can.append([r, "bet"])
	# not the same request two battles running
	var fresh := can.filter(func(c: Array) -> bool: return c[1] != a.get("k", ""))
	if fresh.size(): can = fresh
	var c: Array = can[g.randi() % can.size()]
	var o := {"ch": ch, "uid": c[0].uid, "k": c[1], "uid2": "", "ans": 0, "s": g.randi() % 1000, "was": ""}
	if o.k == "bet":
		var other := line.filter(func(r: Dictionary) -> bool: return r.uid != o.uid)
		if other.is_empty(): o.k = "home"
		else: o.uid2 = other[g.randi() % other.size()].uid
	if o.k == "revenge" and camp.data.get("dead", []).size(): o.was = camp.data.dead[-1].n
	for d: Dictionary in camp.data.get("dead", []):
		var r: Dictionary = c[0]
		if o.k == "revenge" and int(d.ch) == ch - 1 and d.t == r.t: o.was = d.n
	camp.data.ask = o
	return o

static func rec(camp: Campaign, a: Dictionary) -> Dictionary: return _find(camp, a.uid)

static func words(camp: Campaign, a: Dictionary) -> String:
	var other: Dictionary = _find(camp, a.uid2) if a.uid2 != "" else {}
	var l: Array = {
		"first": ["Let us go in first tomorrow. The men are tired of arriving when it's half over.", "I'd like us to strike the first blow. I've already told the men you'd say yes, which was a mistake."],
		"general": ["Their general. Leave him to us. My men have been talking about it for a week.", "I want their general. I don't care who softens him up as long as we finish it."],
		"home": ["We've buried enough. Promise me at least half of us will be standing at the end of it.", "My brother joined the company last week. Don't put us anywhere stupid, please."],
		"revenge": ["%s was my friend. Give us two of their companies and we'll call it even." % a.was, "The men want to pay them back for %s. Two companies should do it." % a.was],
		"bet": ["%s says his men will break more companies than mine. There's a month's pay on it. Will you let us both march?" % other.cap.n if not other.is_empty() else "",
			"I've got a bet on with %s. Whoever breaks more of them wins. You'd be holding the money." % other.cap.n if not other.is_empty() else ""],
		"rest": ["We're worn out. Leave us in camp for this one and you'll get us back whole.", "Half my men can't lift a shield. Let us sit this one out."]}[a.k]
	return l[int(a.s) % l.size()]

## what yes and no come to, in numbers
static func terms(a: Dictionary) -> String:
	var g := Company.gift_text(GIFT[a.k])
	var how: String = {"first": "Their attack has to be your first of the battle", "general": "They have to kill him, or be the last to strike him before his army breaks. He keeps behind his line until he's hurt or his army is nearly done", "home": "They have to finish with half their strength",
		"revenge": "They have to break two companies", "bet": "Both companies have to march. The winner gets", "rest": "They stay in camp this battle"}[a.k]
	return ("%s %s." % [how, g] if a.k == "bet" else "%s. %s." % [how, g]) + " Break the promise and they start the next battle with %d less morale. Say no and it's %d less in this one." % [SOUR, NO]

static func answer(camp: Campaign, yes: bool) -> void:
	var a := today(camp)
	if a.is_empty(): return
	a.ans = 1 if yes else -1
	var r := rec(camp, a)
	if a.k == "rest": r.dep = not yes
	if a.k == "bet" and yes: r.dep = true; _find(camp, a.uid2).dep = true

## as the army draws up: a refusal and an old broken promise both show in a company's morale
static func muster_mood(camp: Campaign, u: Unit) -> void:
	var a := today(camp)
	var less := 0
	if int(u.rec.get("sour", -1)) == int(camp.data.ch): less += SOUR
	if not a.is_empty() and a.uid == u.rec.uid and int(a.ans) != 1: less += NO
	if less:
		u.mor_max -= less
		u.mor = u.mor_max

## the promise as it stands, for a company's card in battle
static func goal(camp: Campaign, r: Dictionary) -> String:
	var a: Dictionary = camp.data.get("ask", {})
	if a.is_empty() or int(a.ch) != int(camp.data.ch) or int(a.ans) != 1: return ""
	if a.k == "bet":
		if r.uid == a.uid: return GOAL.bet % _find(camp, a.uid2).get("cap", {}).get("n", "")
		if r.uid == a.uid2: return GOAL.bet % _find(camp, a.uid).get("cap", {}).get("n", "")
		return ""
	return GOAL[a.k] if r.uid == a.uid else ""

## after a victory, before the campaign moves on: [face, line, kept] or [] if there was no promise.
static func settle(camp: Campaign, b: Battle) -> Array:
	var a := today(camp)
	if a.is_empty() or int(a.ans) != 1: return []
	var r := rec(camp, a)
	var u := _unit(b, a.uid)
	var win := r
	var kept := false
	match a.k:
		"first": kept = u != null and u.feats.has("first")
		"general": kept = u != null and (u.st_boss != "" or u.took != "")
		"home": kept = u != null and u.alive() and u.hp >= u.maxhp * 0.5
		"revenge": kept = u != null and int(u.feats.get("kills", 0)) >= 2
		"rest": kept = u == null
		"bet":
			var v := _unit(b, a.uid2)
			kept = u != null and v != null
			if kept:
				var ka := int(u.feats.get("kills", 0))
				var kb := int(v.feats.get("kills", 0))
				if ka == kb: return [Company.face(r), "%s and %s broke the same number, so nobody has to pay. They're both annoyed about it." % [r.cap.n, _find(camp, a.uid2).cap.n], true]
				if kb > ka: win = _find(camp, a.uid2)
	var ch := int(camp.data.ch)
	if kept:
		for k: String in GIFT[a.k]: win[k] = int(win[k]) + int(GIFT[a.k][k])
		var g := Company.gift_text(GIFT[a.k])
		Company.note(win, ch, "Won the bet." if a.k == "bet" else "You kept your promise to them.")
		if a.k == "bet": return [Company.face(win), "%s won the bet and is being unbearable about it. %s." % [win.cap.n, g], true]
		return [Company.face(win), "You kept your promise to %s. %s." % [Company.title(win), g], true]
	r.sour = ch + 1
	Company.note(r, ch, "You promised them something and it didn't happen.")
	if ch == Campaign.CHAPTERS.size() - 1: return [Company.face(r), "You broke your promise to %s. He hasn't mentioned it, which is worse." % Company.title(r), false]
	return [Company.face(r), "You broke your promise to %s. His men will start the next battle with %d less morale." % [Company.title(r), SOUR], false]

static func _unit(b: Battle, uid: String) -> Unit:
	for u in b.units: if u.side == "A" and not u.hero and u.rec is Dictionary and u.rec.get("uid", "") == uid: return u
	return null
