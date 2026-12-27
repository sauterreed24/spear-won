extends SceneTree
## Plays the whole story with the bot and reports every try at every battle: turns, how it was decided, what each side
## lost, and how often the lead changed hands. A chapter lost `tries` times is counted as failed and then passed over
## (as if won) so the later ones are measured too.
## godot --headless --path . -s tools/story_probe.gd -- <diff> <first seed> <count> [tries] [picks]
## CAMPS: a folder to keep the army that came to each battle in, so one battle can be tuned with the armies it really gets
## (tools/retry_probe.gd).
## SHOUT: whose name the bot shouts after a win. "mine" always Menon's when it may, "his" always the marshal's, unset whoever
## earned it (Rivals.bot_shout).
## RETREAT: set, it sounds the retreat at a defeat whenever it may, in place of fighting again.
## One line of JSON for each battle, each starting with STORY. tools/godot/story_probe.sh runs many at once.

const LONG := 30

static func weight(b: Battle, side: String) -> float:
	var n := 0.0
	for u in b.units: if u.side == side and u.alive() and not u.routed: n += u.hp
	return n

## one battle from its first turn to its last, and everything worth counting about it
static func play(b: Battle, bot: Bot) -> Dictionary:
	var own0 := b.side_units("A").size() - 1
	b.auto = true
	bot.before()
	b.start()
	var lead := 0
	var swaps := 0            # how often the larger share of what each began with changed hands
	var bar := 0
	var bar_swaps := 0        # and how often the longer half of the bar did
	var sa := weight(b, "A")
	var sb := weight(b, "B")
	var plans := {"made": [], "sprung": 0, "broken": 0, "dropped": 0, "right": 0, "wrong": 0}
	var first := 0            # the turn of the first blow
	var line := []            # the bar at the end of each round
	var ledger := {"A": {}, "B": {}}   # what each army lost heart over, besides its dead
	var blows := []           # what each round's fighting came to: [blows, strength taken, companies struck, companies that ran or fell, strength got back] of his, then of ours
	var hits := []            # each blow struck hand to hand before the break: [side struck, flank, sides struck before, right troops, his plan's guard, dealt and left as shares of full strength in 100, did they go, who, the round]
	var gone := {}            # the round each company ran or fell in, by whatever it was
	var break_i := -1
	var alone := 0            # turns we went on with one company
	var need := [0, 0]        # turns that opened with an enemy beside a marshal's company under half, and those we could break one of them in
	while not b.over and b.turn <= LONG:
		if b.plan.kind != "" and not b.plan.kind in plans.made: plans.made.append(b.plan.kind)
		var chance := saves(b)
		if chance >= 0: need[0] += 1; need[1] += chance
		bot.turn()
		if not b.over: b.end_player_turn()
		var by := {"A": [0, 0, {}, 0, 0], "B": [0, 0, {}, 0, 0]}
		for e in b.take_events():
			if e.e == "break": break_i = blows.size()
			if e.e in ["rout", "die"] and hits.size() and hits[-1][8] == e.id: hits[-1][7] = 1
			if e.e in ["rout", "die"] and break_i < 0 and not gone.has(str(e.id)): gone[str(e.id)] = blows.size()
			if e.e == "strike" and not e.counter and break_i < 0 and not e.ranged and not b.unit_by_id(e.a).king:
				var y := b.unit_by_id(e.d)
				if y.boss == "" and not y.hero and not y.king: hits.append([y.side, e.flank, e.press, int(e.right), int(e.guard), roundi(100.0 * e.dmg / y.maxhp), roundi(100.0 * e.hp / y.maxhp), 0, e.d, blows.size()])
			if e.e == "strike" and not e.counter and break_i < 0:
				var x: Array = by["A" if b.unit_by_id(e.d).side == "A" else "B"]
				x[0] += 1; x[1] += e.dmg; x[2][e.d] = true
			elif e.e == "heal": by["A" if b.unit_by_id(e.id).side == "A" else "B"][4] += e.v
			elif e.e in ["rout", "die"] and break_i < 0: by["A" if b.unit_by_id(e.id).side == "A" else "B"][3] += 1
			if first == 0 and e.e in ["clash", "king_charge"]: first = b.turn
			if e.e == "plan" and e.what != "made": plans[e.what] += 1
			elif e.e == "ledger": ledger[e.side][e.why] = ledger[e.side].get(e.why, 0.0) + e.n
			elif e.e == "call": plans["right" if e.right else "wrong"] += 1
		var sum := []
		for x: String in ["B", "A"]: sum.append_array([by[x][0], by[x][1], by[x][2].size(), by[x][3], by[x][4]])
		blows.append(sum)
		var d := weight(b, "A") / maxf(sa, 1.0) - weight(b, "B") / maxf(sb, 1.0)
		var now := 1 if d > 0.04 else -1 if d < -0.04 else 0
		if now and lead and now != lead: swaps += 1
		if now: lead = now
		if not Army.on(b): continue
		var ends := Army.bar(b)
		line.append(ends)
		now = 1 if ends[0] > ends[1] + 2 else -1 if ends[1] > ends[0] + 2 else 0
		if now and bar and now != bar: bar_swaps += 1
		if now: bar = now
		if not b.over and Army.fielded(b, "A") >= Army.THIN and Army.fighting(b, "A") <= 1: alone += 1
	var state: Dictionary = b.scenario.state if b.scenario else {}
	var gen := int(b.army.get("B", {}).get("gen", 0))
	return {"win": b.won, "stall": not b.over, "turns": b.turn, "first": first, "lost": b.lost, "own": own0, "slain": b.slain,
		"fielded": Army.fielded(b, "A"), "standing": Army.fighting(b, "A"), "alone": alone,
		"boss_dead": gen > 0, "boss_blow": b.won and str(state.get("how", "")) == "boss",
		"end": ("spirit" if b.army.get("how", "") == "spirit" else "last" if b.army.get("how", "") == "last" else "other"),
		"swaps": swaps, "bar_swaps": bar_swaps, "line": line, "text": b.end_text, "blows": blows, "hits": hits, "gone": gone, "chase": bot.chase, "plans": plans, "ledger": ledger,
		"king_used": b.king.get("used", false), "king_here": not b.king.is_empty() and int(b.king.left) > 0, "king_out": b.king.get("out", false) or b.king.get("dead", false),
		"rival": rival(b), "need": need, "bar": Army.bar(b), "camp": b.army.get("camps", {}).has("B") and b.army.camps.B.lost, "pursuit": b.pursuit.get("k", "")}

## is one of the marshal's companies in trouble as our turn opens: -1 no, 0 yes, 1 yes and there is a blow of ours that would save it
static func saves(b: Battle) -> int:
	if not Rivals.on(b) or Rivals.of(b).saved or Pursuit.on(b): return -1
	var at := b.side_units("B").filter(func(d: Unit) -> bool: return Rivals.touches(b, d) == "save")
	if at.is_empty(): return -1
	for u in b.side_units("A"):
		if not Rivals.yours(u) or not b.can_order(u): continue
		var rg := b.move_range(u)
		for i: int in rg: for t in b.targets_from(u, rg[i].h, at): if Rivals.may_break(b, u, t, b.forecast(u, t, rg[i].h)): return 1
	return 0

## what the marshal on the wing did, and what became of the bones
static func rival(b: Battle) -> Dictionary:
	if not Rivals.on(b): return {}
	var r := Rivals.of(b)
	var n := Rivals.counts(b)
	return {"who": r.who, "his": n[0], "mine": n[1], "broken": r.broken, "saved": r.saved, "stolen": r.stolen, "left": r.left, "borrowed": r.borrowed, "called": r.called,
		"favour": r.favour.get("id", ""), "bones": r.bones.duplicate(), "log": r.log.map(func(x: Dictionary) -> Array: return [x.w, x.id, x.of, x.n])}

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var diff := float(a[0])
	var tries := int(a[3]) if a.size() > 3 else 4
	var keep := OS.get_environment("CAMPS")
	for k in int(a[2]):
		var s := (int(a[1]) + k) * 1000
		var picks: String = a[4] if a.size() > 4 else ["00000000", "11111111", "01010101", "10101010"][k % 4]
		seed(s)
		var c := Campaign.create()
		c.data.diff = diff
		var pi := 0
		while int(c.data.ch) < Campaign.CHAPTERS.size():
			var id: String = c.chapter_meta().id
			Roads.take(c, id, randi() % 2)
			c.bot_camp()
			if id == "eryx":
				c.data.flags.eryxPath = "eryxB" if picks[pi] == "1" else "eryxA"
				pi += 1
			var key := Chapters.key_for(id, c.data.flags)
			if keep != "": FileAccess.open("%s/%s-%s-%d.json" % [keep, key, a[0], int(a[1]) + k], FileAccess.WRITE).store_string(c.to_json())
			for attempt in tries:
				s += 1
				var b := Chapters.make(key).build(c, diff, s)
				var bot := Bot.new(b)
				var o := play(b, bot)
				o.merge({"key": key, "diff": diff, "seed": s, "try": attempt + 1})
				var cap: Dictionary = b.scenario.state.get("captain", {})
				if cap.size(): o.captain = {"id": cap.id, "out": cap.out, "met": cap.scar, "tricks": cap.tricks, "how": cap.get("how", "")}
				if OS.get_environment("RETREAT") != "" and Retreat.offered(b):
					var r := Retreat.sound(c, b, Retreat.bot_who(b))
					o.retreat = {"by": r.who, "rear": c.data.rear.fate}
					print("STORY ", JSON.stringify(o))
					break
				if not b.won and attempt < tries - 1: print("STORY ", JSON.stringify(o))
				else:
					var opts: Array = b.scenario.outro().options
					var i := int(picks[pi]) if pi < picks.length() and opts.size() else 0
					if opts.size(): pi += 1
					var best := Company.nominees(b)
					var res: Dictionary = b.scenario.choose(mini(i, opts.size() - 1) if opts.size() else 0)
					o.shout = Rivals.judge(c, b, Rivals.bot_shout(c, b, OS.get_environment("SHOUT")))
					print("STORY ", JSON.stringify(o))
					c.win_battle(b, res)
					if best.size(): Company.award(best[0], b.chapter)
					break
				c.data.fails[id] = int(c.data.fails.get(id, 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()
