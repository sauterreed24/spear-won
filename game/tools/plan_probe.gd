extends SceneTree
## How the enemy general's plans go: many bot games of one battle from the same camp, once with a bot that goes for the
## hinge and once with one that plays as if he had no plan.
## godot --headless --path . -s tools/plan_probe.gd -- <battle key> <diff> <games> [first seed]
## The camp on the way there is made by taking every earlier battle as won. One line of JSON each, starting with PLAN.

static func camp_at(key: String, diff: float, s: int) -> Campaign:
	seed(s)
	var c := Campaign.create()
	c.data.diff = diff
	while true:
		var id: String = c.chapter_meta().id
		c.bot_camp()
		if id == "eryx": c.data.flags.eryxPath = key if key.begins_with("eryx") else "eryxA"
		var k := Chapters.key_for(id, c.data.flags)
		if k == key: return c
		for attempt in 8:
			var b := Chapters.make(k).build(c, 0.8, s * 100 + attempt)
			Bot.new(b).play(30)
			if not b.won and attempt < 7: continue
			var opts: Array = b.scenario.outro().options
			c.win_battle(b, b.scenario.choose(0 if opts.size() else 0))
			break
		c.data.diff = diff
		c = Campaign.from_json(c.to_json())
	return c

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var key: String = a[0]
	var diff := float(a[1])
	var n := int(a[2])
	var first := int(a[3]) if a.size() > 3 else 500
	# KEEP: a folder to keep the camps in, so two versions of the rules can be tried with the same army
	var keep := OS.get_environment("KEEP")
	var kept := ""
	if keep != "" and FileAccess.file_exists("%s/%s.json" % [keep, key]): kept = FileAccess.get_file_as_string("%s/%s.json" % [keep, key])
	else:
		kept = camp_at(key, diff, 7).to_json()
		if keep != "": FileAccess.open("%s/%s.json" % [keep, key], FileAccess.WRITE).store_string(kept)
	for hinges: bool in [true, false]:
		var out := {"key": key, "diff": diff, "hinges": hinges, "n": n, "won": 0, "stall": 0, "turns": [], "made": {}, "sprung": {}, "broken": {}, "dropped": {}, "right": 0, "wrong": 0, "cmd": {}, "why": {}, "first": {}, "ledger": {}, "loss": [0.0, 0.0], "blows": 0, "lord": 0}
		for i in n:
			var b := Chapters.make(key).build(Campaign.from_json(kept), diff, first + i)
			var bot := Bot.new(b)
			bot.hinges = hinges
			b.auto = true
			bot.before()
			b.start()
			var plan1: String = b.plan.kind
			var fate := "open"
			var striking := []
			while not b.over and b.turn <= 30:
				out.made[b.plan.kind] = true
				bot.turn()
				if not b.over: b.end_player_turn()
				for e in b.take_events():
					if e.e == "ledger": out.ledger[e.side + " " + e.why] = out.ledger.get(e.side + " " + e.why, 0.0) + e.n / n
					if e.e == "turn": striking = []
					elif e.e == "clash" and e.a in striking: out.blows += 1
					if e.e == "plan" and e.what != "made":
						if e.what == "sprung": striking = e.ids
						if fate == "open": fate = e.what
						if e.what == "broken": out.why["%s %s %d" % [e.k, e.why, b.chron[-1].t]] = int(out.why.get("%s %s %d" % [e.k, e.why, b.chron[-1].t], 0)) + 1
						out[e.what][e.k] = int(out[e.what].get(e.k, 0)) + 1
					elif e.e == "foe_command": out.cmd[e.k] = int(out.cmd.get(e.k, 0)) + 1
					elif e.e == "call": out["right" if e.right else "wrong"] += 1
			if b.won: out.won += 1
			var f: Array = out.first.get_or_add("%s %s" % [plan1, fate], [0, 0])
			f[0] += int(b.won); f[1] += 1
			for side in 2: out.loss[side] += (100.0 - Army._raw(b, "AB"[side]) - float(b.army["AB"[side]].ledger)) / n
			if not b.over: out.stall += 1
			if b.won and b.scenario.state.get("how") == "boss": out.lord += 1
			out.turns.append(b.turn)
		out.turns.sort()
		out.median = out.turns[n / 2]
		out.erase("turns")
		out.made = out.made.keys()
		print("PLAN ", JSON.stringify(out))
	quit()
