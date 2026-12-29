extends SceneTree
## Rome alone (docs/r26-rome.md), fought by the armies that came to Vesuvius in whole stories.
## godot --headless --path . -s tools/rome_probe.gd -- make <folder for the camps> <camp before Vesuvius> [...]
## godot --headless --path . -s tools/rome_probe.gd -- <how> <diff> <tries> <camp before Rome> [...]
##   how: ChapterRome.bot_how. One line of JSON for each battle, each starting with ROME. SAY=1 prints every turn.
## SHIFT: added to the seeds. tools/godot/rome_probe.sh runs many.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "make": _make(a[1], a.slice(2)); quit(); return
	for at in a.slice(3):
		var c := Campaign.from_json(FileAccess.get_file_as_string(at))
		var name := at.get_file().get_basename()
		var s := int(name.get_slice("-", 2)) * 1000 + 300 + int(OS.get_environment("SHIFT"))
		for attempt in int(a[2]):
			s += 1
			seed(s)
			var b := Chapters.make("rome").build(c, float(a[1]), s)
			b.scenario.bot_how = a[0]
			var o := play(b, OS.get_environment("SAY") != "")
			o.merge({"how": a[0], "diff": float(a[1]), "camp": name, "try": attempt + 1})
			print("ROME ", JSON.stringify(o))
			if b.won: break
			c.data.fails["rome"] = int(c.data.fails.get("rome", 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()

func _make(to: String, list: Array) -> void:
	for at: String in list:
		var c := Campaign.from_json(FileAccess.get_file_as_string(at))
		var name := at.get_file().get_basename()
		var diff := float(name.get_slice("-", 1))
		var n := int(name.get_slice("-", 2))
		var s := n * 1000 + 200
		for t in 6:
			s += 1
			seed(s)
			var b := Chapters.make("vesuvius").build(c, diff, s)
			b.auto = true
			var bot := Bot.new(b)
			bot.before()
			b.start()
			while not b.over and b.turn <= 30:
				bot.turn()
				if not b.over: b.end_player_turn()
			if not b.won and t < 5: continue
			var res: Dictionary = b.scenario.choose(n % (3 if b.scenario.alive() else 2))
			Rivals.judge(c, b, Rivals.bot_shout(c, b, ""))
			c.win_battle(b, res)
			break
		Roads.take(c, "rome", randi() % 2)
		c.bot_camp()
		FileAccess.open("%s/%s.json" % [to, name.replace("vesuvius", "rome")], FileAccess.WRITE).store_string(c.to_json())
		print(name, " ch ", c.data.ch, " roster ", c.data.roster.size(), " purse ", c.data.talents)

static func play(b: Battle, say: bool) -> Dictionary:
	var bot := Bot.new(b)
	b.auto = true
	bot.before()
	b.start()
	var why := {"A": {}, "B": {}}
	var trail := []
	var slow := 0
	while not b.over and b.turn <= 30:
		if say:
			print("== turn ", b.turn, " bar ", Army.bar(b), " ford ", Halt.held(b, "ford"), " gate ", Halt.held(b, "gate"), " theirs ", b.side_units("B").size())
			for u in b.units: if u.alive(): print("   ", u.side, " ", u.name, " ", u.hp, "/", u.maxhp, " at ", b.hex_of(u).col, ",", b.hex_of(u).row, " ran" if u.routed else "")
		bot.turn()
		var t0 := Time.get_ticks_msec()
		if not b.over: b.end_player_turn()
		slow = maxi(slow, Time.get_ticks_msec() - t0)
		for e in b.take_events(): if e.e == "ledger": why[e.side][e.why] = why[e.side].get(e.why, 0.0) + e.n
		trail.append([Army.bar(b)[0], Halt.held(b, "ford"), Halt.held(b, "gate"), b.side_units("B").size()])
	var h := Halt.of(b)
	return {"win": b.won, "turns": b.turn, "lost": b.lost_own, "slain": b.slain, "bar": Army.bar(b), "why": why, "end": b.end_text, "ford": h.ford.n, "gate": h.gate.n, "sent": h.sent, "boys": h.boys,
		"left": h.left, "fetched": h.fetched, "trail": trail, "slow": slow}
