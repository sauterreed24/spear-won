class_name Deeds
## Deeds (port of src/68-deeds.js): goals that carry over from one game to the next. They are saved in
## their own file, apart from any campaign or war, as {"got": {id: unix time}, "best": {power: fewest turns
## to win a war}, "plans": {kind: 1} the enemy plans called right in a won battle}. A deed is checked at the end of a story battle or a war, and gain() is the one place a
## deed is earned (a Steam achievement can hook in there later).

static var path := "user://deeds.json"

const LIST := [
	{"id": "first", "g": "Story", "n": "Blooded", "d": "Win your first battle of the story."},
	{"id": "swift", "g": "Story", "n": "Swift as the king", "d": "Win a story battle by its target turn."},
	{"id": "whole", "g": "Story", "n": "Every man home", "d": "Win a story battle without losing a company."},
	{"id": "story", "g": "Story", "n": "Sons of Opis", "d": "Finish the story."},
	{"id": "spare", "g": "Story", "n": "The city stands", "d": "Take Carthage and leave it standing."},
	{"id": "burn", "g": "Story", "n": "Fire on the Byrsa", "d": "Take Carthage and burn it."},
	{"id": "laurels", "g": "Story", "n": "Full honours", "d": "Finish the story with both honours in every battle."},
	{"id": "comp", "g": "Story", "n": "Companion of the King", "d": "Finish the story on Companion."},
	{"id": "b_win", "g": "Field", "n": "A free afternoon", "d": "Win a single battle."},
	{"id": "b_rom", "g": "Field", "n": "Too early for this", "d": "Beat Macedon as Rome in a single battle."},
	{"id": "b_poor", "g": "Field", "n": "Change from the purse", "d": "Win a single battle with 2,000 drachmae unspent."},
	{"id": "b_up", "g": "Field", "n": "Uphill", "d": "Beat an enemy who holds the height at Eryx."},
	{"id": "p_beat", "g": "Plans", "n": "What are you looking at?", "d": "Say what a general is up to, break his plan and win the battle."},
	{"id": "p_two", "g": "Plans", "n": "Twice in one day", "d": "Win a battle in which you read two plans right and none wrong."},
	{"id": "p_none", "g": "Plans", "n": "He never got round to it", "d": "Win a battle in which his plans were broken and not one of them went off."},
	{"id": "p_five", "g": "Plans", "n": "All five", "d": "Read each of the five plans right, in battles you win."},
	{"id": "w_win", "g": "War", "n": "Spear-won", "d": "Win a war."},
	{"id": "w_mac", "g": "War", "n": "For Macedon", "d": "Win a war as Macedon."},
	{"id": "w_car", "g": "War", "n": "For Carthage", "d": "Win a war as Carthage."},
	{"id": "w_rom", "g": "War", "n": "For Rome", "d": "Win a war as Rome."},
	{"id": "w_syr", "g": "War", "n": "For Syracuse", "d": "Win a war as Syracuse."},
	{"id": "w_four", "g": "War", "n": "Lord of Sicily", "d": "Win a war as each of the four powers."},
	{"id": "w_cap", "g": "War", "n": "The gates are open", "d": "Win a war in which you took the enemy capital."},
	{"id": "w_towns", "g": "War", "n": "Three quarters", "d": "Win a war with three quarters of the towns in your hands."},
	{"id": "w_army", "g": "War", "n": "To the last company", "d": "Win a war by destroying the last of the enemy's companies."},
	{"id": "w_fast", "g": "War", "n": "A short war", "d": "Win a war in 15 turns or fewer."},
	{"id": "w_large", "g": "War", "n": "The whole island", "d": "Win a war on a large island."},
	{"id": "w_comp", "g": "War", "n": "Against the odds", "d": "Win a war on Companion."},
	{"id": "w_hold", "g": "War", "n": "Still here", "d": "Win a second war for an island you already held."},
	{"id": "w_reign", "g": "War", "n": "Whoever holds Sicily", "d": "Hold the island against all three of the others, one after another."},
	{"id": "w_found", "g": "War", "n": "Founder of cities", "d": "Found two cities in one war."},
	{"id": "w_gen", "g": "War", "n": "Old soldier", "d": "Get your commander to level 10 in a war."},
]
const POWERS := ["mac", "car", "rom", "syr"]

static func by_id(id: String) -> Dictionary:
	for x in LIST:
		if x.id == id: return x
	return {}

static func data() -> Dictionary:
	var out := {"got": {}, "best": {}, "plans": {}}
	if not FileAccess.file_exists(path): return out
	var o = JSON.parse_string(FileAccess.get_file_as_string(path))
	if o is Dictionary:
		if o.get("got") is Dictionary: out.got = o.got
		if o.get("best") is Dictionary: out.best = o.best
		if o.get("plans") is Dictionary: out.plans = o.plans
	return out

static func save(d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))

static func count() -> int:
	var got: Dictionary = data().got
	return LIST.filter(func(x): return got.has(x.id)).size()

static func done(id: String) -> bool: return data().got.has(id)

## earns every id in the list not yet earned; returns the ones earned now
static func gain(ids: Array) -> Array:
	var d := data()
	var now := []
	for id in ids:
		if by_id(id).is_empty() or d.got.has(id) or id in now: continue
		d.got[id] = int(Time.get_unix_time_from_system())
		now.append(id)
	if now.size(): save(d)
	return now

## the next goal to suggest: the first one not yet done in the group just played, else in the other
static func next(g: String) -> Dictionary:
	var got: Dictionary = data().got
	for x in LIST:
		if x.g == g and not got.has(x.id): return x
	for x in LIST:
		if not got.has(x.id): return x
	return {}

## the end of a won story battle. `sm` is Campaign.win_battle()'s summary, after the campaign has
## recorded the battle (so its honours count towards Full honours)
static func story(sm: Dictionary, camp: Campaign) -> Array:
	var ids := ["first"]
	if sm.get("swift", false): ids.append("swift")
	if sm.get("whole", false): ids.append("whole")
	# what became of Carthage is settled at Carthage
	var f: Dictionary = camp.data.flags
	if sm.get("id", "") == "byrsa":
		if f.get("carthSpared"): ids.append("spare")
		if f.get("carthBurned"): ids.append("burn")
	if sm.get("final", false):
		var st: Dictionary = camp.data.stars
		ids.append("story")
		if Campaign.CHAPTERS.all(func(c): return int(st.get(c.id, 0)) >= 2): ids.append("laurels")
		if float(camp.data.get("diff", 1.0)) > 1.1: ids.append("comp")
	return gain(ids)

## the story can be finished without the last battle being won
static func ended(camp: Campaign) -> Array: return gain(["story"] + (["comp"] if float(camp.data.get("diff", 1.0)) > 1.1 else []))

## the end of a war, won or lost. A win also keeps the fewest turns it took for that power
static func war(b: Battle, won: bool) -> Array:
	var w := b.scenario as War
	var S: Dictionary = w.state
	var ids := []
	var h := b.hero_of("A")
	var lvl := h.lvl if h else War._i(S.hero.lvl)
	if War._i(S.founded) >= 2: ids.append("w_found")
	if lvl >= 10: ids.append("w_gen")
	if won:
		var pfac := str(S.pfac)
		ids.append("w_win")
		ids.append("w_" + pfac)
		# one war can earn all three. What was held is what was held when it ended, before the terms gave any of it back
		if S.took: ids.append("w_cap")
		if War._i(S.end.get("A", w.held("A"))) >= War._i(S.end.get("need", w.need())): ids.append("w_towns")
		if str(S.why) == "army": ids.append("w_army")
		if b.turn <= 15: ids.append("w_fast")
		if str(S.size) == "l": ids.append("w_large")
		if Reign.level(w) > 1.1: ids.append("w_comp")
		if Reign.on(w): ids.append("w_hold")
		if Reign.complete(w): ids.append("w_reign")
		var d := data()
		d.best[pfac] = mini(int(d.best.get(pfac, 999)), b.turn)
		save(d)
		if POWERS.all(func(k): return k == pfac or d.got.has("w_" + k)): ids.append("w_four")
	return gain(ids)

## the end of a won story or single battle: how well we read him
static func plans(b: Battle) -> Array:
	var t := Tale.of(b)
	var ids := []
	if int(t.beat) >= 1: ids.append("p_beat")
	if int(t.read) >= 2 and int(t.wrong) == 0: ids.append("p_two")
	if int(t.broken) >= 1 and int(t.sprung) == 0: ids.append("p_none")
	var d := data()
	var had: int = d.plans.size()
	for k: String in t.kinds: d.plans[k] = 1
	if d.plans.size() > had: save(d)
	if Plan.KINDS.all(func(k: String) -> bool: return d.plans.has(k)): ids.append("p_five")
	return gain(ids)

## the end of a single battle
static func field(b: Battle, won: bool) -> Array:
	if not won: return []
	var c: Dictionary = b.scenario.state.cfg
	var ids := ["b_win"]
	if c.pfac == "rom" and c.foe == "mac": ids.append("b_rom")
	if int(c.purse) - FieldBattle.total(c.army) >= 200: ids.append("b_poor")
	if c.field == "eryxA" and int(c.end) == 1: ids.append("b_up")
	return gain(ids)

## a name that ends in a question mark needs no full stop after it
static func _stop(n: String) -> String: return "" if n.right(1) in ["?", "!", "."] else "."

## the lines for an end screen: the deeds just done, then the next goal
static func report(now: Array, g: String) -> Array:
	var out := []
	var nx := next(g)
	if now.is_empty() and nx.is_empty(): return out
	var head := ("Deeds done" if now.size() > 1 else "Deed done") if now.size() else "Deeds"
	out.append("[color=#f6ead0][b]%s[/b][/color]   %d of %d" % [head, count(), LIST.size()])
	for id in now:
		var x := by_id(id)
		out.append("[color=#eabd45]◆[/color] [b]%s[/b]%s %s" % [x.n, _stop(x.n), x.d])
	if not nx.is_empty(): out.append("[color=#bfae92]◇ Next: [b]%s[/b]%s %s[/color]" % [nx.n, _stop(nx.n), nx.d])
	return out

## the fastest win with each power, for the Deeds screen
static func best_line() -> String:
	var best: Dictionary = data().best
	var parts := []
	for k in POWERS:
		if best.has(k): parts.append("%s in %d turns" % [War.FAC[k].n, int(best[k])])
	return "" if parts.is_empty() else "Fastest victories: %s." % ", ".join(parts)
