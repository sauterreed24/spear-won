class_name Roads
## The road to each battle: where the army goes between chapters, and the two ways of getting there. A road
## pays or costs something now and changes the field the army arrives on. Every effect a player reads is
## written from the same numbers the battle uses (effects), so the map can't promise what it doesn't do.
##
## Keys: gold (hundreds of drachmae are 10s here, as in the war chest), sup {kind: n}, fat (our companies start
## this tired), mor (their morale changes by), gate (gates have this share of their strength), foes [[kind,
## level]] (enemy companies more), late [kind] (enemy companies that only arrive at the start of turn LATE).
## The map also reads sea (they go by ship) and ashore (which point of the line they land at and walk from)

const LATE := 3

## places on the campaign map: [lon, lat]
const AT := {"beach": [12.47, 37.71], "eryx": [12.60, 38.04], "halycus": [13.44, 37.50], "lily": [12.45, 37.80],
	"landing": [10.98, 37.04], "tunis": [10.20, 36.72], "byrsa": [10.30, 36.862], "forks": [14.60, 41.13], "luceria": [15.27, 41.49], "vesuvius": [14.50, 40.84], "rome": [12.52, 41.93]}

## where things stand when the map opens
const NEWS := {
	"eryx": "The beach is yours. Hamilcar has pulled everyone he has left behind the walls of Lilybaeum. The king wants the mountain to the north before he tries them.",
	"halycus": "With Eryx behind you the king turns east. Gisgo has brought the chariots of Carthage up to the old border at the Halycus and is waiting on the far bank.",
	"lily": "Gisgo's chariots are firewood. The only Punic army left on the island is the one inside Lilybaeum.",
	"landing": "The winter is over and Sicily is the king's. Two hundred ships are loaded at Lilybaeum. Africa is a day and a night to the southwest.",
	"tunis": "The army is ashore at Cape Hermaeum. Hanno and Bomilcar are bringing the whole levy of Carthage out to the White Tunis to meet you.",
	"byrsa": "Hanno's army broke at Tunis. From the camp you can see the roofs of Carthage across the lake, and at night you can count the lamps.",
	"forks": "Carthage is yours. A Samnite named Gavius Pontius has crossed the sea to ask for the king who took it. He says both consuls of Rome will march into a pass near Caudium, and he hasn't the men to keep them there.",
	"luceria": "Rome has sent Lucius Papirius Cursor to take Luceria back from the Samnites. He has the town shut in and he knows you're coming. He's been asking people who fought you what it was like.",
	"vesuvius": "The road to Rome goes back over the hills and round the foot of Vesuvius. The Romans are standing on it. Publius Decius Mus has the command, and on that ground twenty years ago his father gave himself to the gods of the dead and won.",
	"rome": "Nobody is standing on the road to Rome. The Senate has met every day since Vesuvius and they haven't sent anybody to talk. The marshals would like to know what happens when you get there."}

const ALL := {
	"eryx": [{"n": "", "by": "", "line": [[12.47, 37.71], [12.56, 37.78], [12.56, 37.90], [12.60, 38.04]]}],
	"halycus": [
		{"n": "The coast road", "tag": 0.36, "by": "Down through Mazara and Selinus. The towns pay to be left alone, and everyone on the river hears you coming.",
			"say": ["ptolemy", "The towns on the coast paid up. One of them also put a boy on a fast horse, so Gisgo has had time to whistle up more Libyans."],
			"gold": 80, "foes": [["libyan", 3]],
			"line": [[12.60, 38.04], [12.58, 37.86], [12.62, 37.68], [12.84, 37.61], [13.10, 37.53], [13.28, 37.42], [13.44, 37.50]]},
		{"n": "Over the hills by night", "by": "Past Segesta and Entella with no fires lit. Gisgo's horse is still out foraging.",
			"say": ["scout", "Gisgo's horse aren't back from foraging. We came over those hills in the dark, sir, so go easy on the men's legs."],
			"late": ["punicCav", "slinger"], "fat": 70,
			"line": [[12.60, 38.04], [12.84, 37.95], [13.02, 37.86], [13.12, 37.76], [13.28, 37.66], [13.44, 37.50]]}],
	"lily": [
		{"n": "Straight at the walls", "by": "Four days by the inland road. Hamilcar is still stacking stone behind the gate when you get there.",
			"say": ["ptolemy", "Four days on the road and nobody has slept. Look at the gate, though. They ran out of stone halfway up."],
			"gate": 0.7, "fat": 70,
			"line": [[13.44, 37.50], [13.20, 37.62], [12.95, 37.74], [12.68, 37.78], [12.45, 37.80]]},
		{"n": "Clear the farms first", "by": "Two weeks among the barns and olive presses of the big Punic estates. Hamilcar uses the time as well.",
			"say": ["scout", "The barns are empty and our baggage is full. Hamilcar took in more Libyans while we were busy."],
			"gold": 90, "sup": {"kit": 1}, "foes": [["libyan", 2]],
			"line": [[13.44, 37.50], [13.26, 37.42], [12.98, 37.54], [12.83, 37.60], [12.64, 37.68], [12.52, 37.74], [12.45, 37.80]]}],
	"landing": [
		{"n": "Straight across", "by": "A day and a night of open water with the wind behind you, and two fat corn ships taken on the way. All of Africa sees you coming.",
			"say": ["ptolemy", "Two corn ships the richer. The trouble with sailing straight is that people watch you do it."],
			"gold": 90, "foes": [["numidian", 3]], "sea": true,
			"line": [[12.42, 37.78], [12.05, 37.62], [11.55, 37.36], [11.18, 37.16], [10.98, 37.04]]},
		{"n": "By way of Cossyra", "by": "South around the island, then in from the empty side before dawn. It's a long, rough crossing.",
			"say": ["scout", "Half the men are still green from the crossing. But most of the Numidians went to watch the wrong beach."],
			"late": ["numidian", "numidian"], "mor": -20, "sea": true,
			"line": [[12.42, 37.78], [12.38, 37.42], [12.30, 37.02], [12.14, 36.66], [11.88, 36.58], [11.52, 36.70], [11.26, 36.98], [11.12, 37.13], [10.98, 37.04]]}],
	"tunis": [
		{"n": "Through Neapolis", "tag": 0.3, "by": "The rich side of the cape, all vines and fig orchards. It feeds the army and gives Hanno another week.",
			"say": ["ptolemy", "The men have had figs for a week. Hanno had the same week, and he spent it hiring Libyans."],
			"gold": 100, "foes": [["libyan", 3]],
			"line": [[10.98, 37.04], [11.06, 36.86], [10.92, 36.66], [10.72, 36.48], [10.52, 36.46], [10.36, 36.58], [10.20, 36.72]]},
		{"n": "Under the hot springs", "by": "The short way, along the cliffs above the gulf. Bad for carts and worse for feet.",
			"say": ["scout", "We've beaten some of their elephants here, sir. They're still on the road from the stables."],
			"late": ["elephant"], "fat": 70,
			"line": [[10.98, 37.04], [10.82, 36.96], [10.64, 36.82], [10.50, 36.70], [10.36, 36.70], [10.20, 36.72]]}],
	"byrsa": [
		{"n": "Dig in across the isthmus", "by": "Three weeks of trenches while Diades' engines work on the gates. Inside, they hand out spears.",
			"say": ["ptolemy", "Diades says the gates will go at half the knocking. He also says there are bakers on the wall with spears."],
			"gate": 0.4, "foes": [["militia", 8, "Citizens of Carthage"]],
			"line": [[10.20, 36.72], [10.13, 36.76], [10.14, 36.85], [10.23, 36.862], [10.30, 36.862]]},
		{"n": "Attack while they're counting their dead", "by": "Straight on from the White Tunis, tired as you are. Some of the garrison is still walking home.",
			"say": ["ptolemy", "Part of Hanno's army is still trying to get home. I'd like us to be inside before they are."],
			"late": ["libyan", "slinger"], "fat": 70,
			"line": [[10.20, 36.72], [10.262, 36.752], [10.287, 36.80], [10.290, 36.835], [10.30, 36.862]]}],
	"forks": [
		{"n": "Round by Tarentum", "tag": 0.62, "by": "Past Sicily and the toe of Italy, then inland through Venusia. Tarentum has hated Rome for years and will pay to see it beaten. The consuls get time to call up more men.",
			"say": ["pontius", "Tarentum paid in silver and wine. They'd have sent men too, only there was a festival on. The consuls have had time to bring up another company of Hastati."],
			"gold": 120, "sup": {"wine": 1}, "foes": [["hastati", 8]], "sea": true, "ashore": 10,
			"line": [[10.30, 36.862], [10.62, 37.14], [11.15, 37.24], [12.20, 37.02], [13.50, 36.74], [14.90, 36.44], [15.80, 36.80], [16.70, 37.85], [17.52, 39.00], [17.28, 39.95], [17.23, 40.46], [16.60, 40.76], [15.82, 40.96], [15.20, 41.02], [14.60, 41.13]]},
		{"n": "Straight over to Neapolis", "tag": 0.5, "by": "Three days of open water. Neapolis has a treaty with Rome, so you land down the shore from it after dark and march up through the night.",
			"say": ["scout", "We came up from the beach without a stop and the men are feeling it. Some of the consuls' horse and light troops are still on the road from Calatia."],
			"late": ["equites", "velites"], "fat": 70, "sea": true, "ashore": 6,
			"line": [[10.30, 36.862], [10.60, 37.12], [11.20, 37.80], [12.10, 38.75], [13.10, 39.72], [13.98, 40.56], [14.44, 40.71], [14.63, 40.88], [14.60, 41.13]]}],
	"luceria": [
		{"n": "Round by Arpi", "tag": 0.55, "by": "South through Venusia and up the plain. Arpi has been feeding the Romans outside Luceria, and its wagons are on the road without much of a guard. Papirius will wonder where his dinner has got to.",
			"say": ["ptolemy", "Forty wagons of barley and a good deal of money to pay for it. Papirius noticed when supper didn't come. He's called in another company of Hastati."],
			"gold": 120, "sup": {"kit": 1}, "foes": [["hastati", 9]],
			"line": [[14.60, 41.13], [14.86, 41.06], [15.24, 40.98], [15.62, 41.00], [15.74, 41.22], [15.62, 41.46], [15.44, 41.44], [15.27, 41.49]]},
		{"n": "Over the drove road", "tag": 0.5, "by": "The way the Samnites walk their sheep down in the autumn. It's steep, and there's nothing on it but sheep. Some of his men are still out looking for barley.",
			"say": ["scout", "Nobody was watching the sheep road. We came down it in the dark, so the men are blown. Some of his horse and light troops are still out after barley."],
			"late": ["equites", "velites"], "fat": 70,
			"line": [[14.60, 41.13], [14.72, 41.26], [14.86, 41.36], [15.00, 41.40], [15.13, 41.47], [15.27, 41.49]]}],
	"vesuvius": [
		{"n": "Round by Nola", "tag": 0.55, "by": "South by Aeclanum and Abellinum and out into the plain at Nola. Nola is a Samnite town these days and would like to be on the winning side. Decius gets time to call up more men.",
			"say": ["perdiccas", "Nola gave us money, and a great deal of advice about wine. Decius used the time. There's another company of Hastati over there."],
			"gold": 120, "sup": {"wine": 1}, "foes": [["hastati", 10]],
			"line": [[15.27, 41.49], [15.14, 41.28], [15.02, 41.05], [14.86, 40.92], [14.70, 40.90], [14.53, 40.93], [14.50, 40.84]]},
		{"n": "Back through the Forks", "tag": 0.45, "by": "The short way, through the valley at Caudium and out at the bottom. The trees are still lying where they fell. Some of Decius' men are out watching the other road.",
			"say": ["scout", "We came through the valley at night and nobody wanted to stop, so they're tired. Some of his horse and light troops are still over by Nola, waiting for us."],
			"late": ["equites", "velites"], "fat": 70,
			"line": [[15.27, 41.49], [15.02, 41.32], [14.80, 41.16], [14.62, 41.12], [14.48, 41.04], [14.40, 40.94], [14.50, 40.84]]}],
	"rome": [
		{"n": "By the Latin towns", "tag": 0.62, "by": "Up the Latin road and round by Praeneste and Tibur. They were at war with Rome twenty years ago and they'll pay to see this. Rome gets another week.",
			"say": ["ptolemy", "Praeneste paid. So did Tibur, and they'd like it kept quiet. Rome has had a week longer to get people up on that wall."],
			"gold": 150, "sup": {"kit": 1}, "foes": [["principes", 11]],
			"line": [[14.50, 40.84], [14.21, 41.10], [13.83, 41.48], [13.35, 41.66], [13.05, 41.80], [12.88, 41.88], [12.78, 41.98], [12.52, 41.93]]},
		{"n": "Along the sea", "tag": 0.4, "by": "Formiae, Tarracina and across the marsh by night, with the flies. Some of the men they've called up are still walking in from the country.",
			"say": ["scout", "We came over that marsh in the dark and half the army's been bitten. But there's a couple of their companies still out on the farms, looking for their boots."],
			"late": ["hastati", "velites"], "fat": 70,
			"line": [[14.50, 40.84], [14.20, 41.07], [13.86, 41.20], [13.60, 41.26], [13.25, 41.31], [12.92, 41.47], [12.66, 41.68], [12.52, 41.93]]}]
}

static func of(id: String) -> Array: return ALL.get(id, [])

## does this chapter ask which road to take?
static func asks(id: String) -> bool: return of(id).size() > 1

static func picked(c: Campaign, id: String) -> int: return int(c.data.flags.get("road_" + id, -1))

## choose a road: what it pays, it pays now
static func take(c: Campaign, id: String, i: int) -> void:
	if not asks(id) or picked(c, id) >= 0: return
	if Rivals.road(c, id) >= 0: i = Rivals.road(c, id)      # the marshal who wears the wreath has picked
	var r: Dictionary = of(id)[i]
	c.data.flags["road_" + id] = i
	c.data.talents = int(c.data.talents) + int(r.get("gold", 0))
	for k in r.get("sup", {}): c.data.sup[k] = int(c.data.sup.get(k, 0)) + int(r.sup[k])

## what someone has to say about the road when the battle opens
static func arrival(c: Campaign, id: String) -> Array:
	var i := picked(c, id)
	if i < 0 or not asks(id): return []
	var s: Array = of(id)[i].say
	return [{"c": s[0], "t": s[1]}]

static func _count(n: int) -> String: return ["no", "one", "two", "three", "four"][mini(n, 4)]

static func _names(list: Array) -> String:
	var out := []
	for k in list:
		var nm: String = DB.unit(k).n
		if not nm in out: out.append(nm)
	return " and ".join([", ".join(out.slice(0, -1)), out[-1]]) if out.size() > 1 else str(out[0])

## what a road does, for the player: [[text, good for us?]]
static func effects(r: Dictionary) -> Array:
	var out := []
	if r.has("gold"): out.append(["+%s drachmae" % War.dr(r.gold), true])
	for k in r.get("sup", {}): out.append(["+%d %s" % [r.sup[k], str(DB.data().supplies[k].n).to_lower()], true])
	if r.has("gate"): out.append(["The gates start %d%% weaker" % roundi((1.0 - r.gate) * 100), true])
	if r.has("late"):
		var n: int = r.late.size()
		out.append(["%s enemy compan%s (%s) can't get there before turn %d" % [_count(n).capitalize(), "y" if n == 1 else "ies", _names(r.late), LATE], true])
	if r.has("mor"): out.append(["Your companies start with %+d morale" % r.mor, r.mor > 0])
	if r.has("foes"):
		var n: int = r.foes.size()
		out.append(["%s more enemy compan%s (%s)" % [_count(n).capitalize(), "y" if n == 1 else "ies", r.foes[0][2] if r.foes[0].size() > 2 else _names(r.foes.map(func(f: Array) -> String: return f[0]))], false])
	if r.has("fat"): out.append(["Your companies start %s" % ("exhausted" if r.fat >= 80 else "tired"), false])
	return out

## change the battle the army arrives at. Called once, after the chapter has set up its field
static func apply(sc: Scenario) -> void:
	if sc.camp == null: return
	var id := str(sc.camp.chapter_meta().id)
	var i := picked(sc.camp, id)
	if i < 0 or not asks(id): return
	var r: Dictionary = of(id)[i]
	var b := sc.battle
	for u in b.side_units("A"):
		if u.ally: continue
		u.fat = maxf(u.fat, float(r.get("fat", 0)))
		u.mor = clampf(u.mor + float(r.get("mor", 0)), 1.0, u.mor_max)
	if r.has("gate"):
		for c in b.map.cells:
			if c.has_gate() and c.gate_side == "B" and c.gate_hp > 60: c.gate_hp = roundi(c.gate_hp * float(r.gate))
	var late := []
	for k: String in r.get("late", []):
		for j in range(b.units.size() - 1, -1, -1):
			var u: Unit = b.units[j]
			if u.side != "B" or u.t != k or u.boss != "": continue
			var h := b.hex_of(u)
			late.append([k, u.lvl, h.col, h.row, u.guard])
			b.occ.erase(h.i)
			b.units.remove_at(j)
			break
	if late.size(): sc.state.late = late
	var boss: Unit = null
	for u in b.units: if u.boss != "" and u.side == "B": boss = u
	# outside Rome there's no general to put them beside
	if boss == null: for u in b.units: if u.side == "B" and boss == null: boss = u
	for f: Array in r.get("foes", []):
		var h := b.free_near(b.hex_of(boss)) if boss else null
		if h == null: continue
		var o := {"lvl": sc.Lv(int(f[1]))}
		if f.size() > 2: o.name = f[2]; o.fac = boss.fac
		b.mk_unit(f[0], "B", h.q, h.r, o)

## the companies a quick march left behind come up
static func turn(sc: Scenario, t: int, side: String) -> void:
	if t < LATE or side != "B" or not sc.state.has("late"): return
	var rows := []
	for l: Array in sc.state.late:
		rows.append([int(l[2]), int(l[3]), l[0], "B", {"lvl": int(l[1]), "guard": int(l[4])}])
	sc.state.erase("late")
	sc.reinforce(rows)
	sc.battle.emit("banner", {"text": "The rest of their army is here", "sub": "The companies you got ahead of have caught up", "kind": "red"})
	sc.battle.log_chron("The enemy companies you got ahead of on the road reached the field.", "bad")
