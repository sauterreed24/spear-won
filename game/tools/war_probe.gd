extends SceneTree
## Plays whole wars with the bot on both sides' behalf and says what kind of war it was: how far apart the seats are,
## when the armies first met, how often towns changed hands, how it ended and how long it took. Also his schemes (begun,
## ruined and by which way, come off), armies broken and whose, and how the will to fight went up and down.
## godot --headless --path . -s tools/war_probe.gd -- <pfac> <foe> <size> <diff> <first seed> <count> [turn limit] [blind]
## With "blind" the bot plays as if he had no schemes, to see what answering them is worth.
## One line of JSON for each war, each starting with WAR. tools/godot/war_probe.sh runs many at once and adds them up.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var most := int(a[6]) if a.size() > 6 else 40
	Landing.by_itself = false      # their Macedon is seen off the coast and lands on turn 2, as in the game
	var blind: bool = a.size() > 7 and a[7] == "blind"
	for k in int(a[5]):
		var t0 := Time.get_ticks_msec()
		var s := int(a[4]) + k
		var b := War.create(a[0], a[1], a[2], float(a[3]), s)
		var w := b.scenario as War
		b.auto = true
		if not w.state.landing.is_empty() and w.state.landing.side == "A": Landing.land(w, Landing.bot_pick(w))
		var bot := WarBot.new(b)
		bot.reads = not blind
		var o := {"p": a[0], "f": a[1], "size": a[2], "diff": float(a[3]), "seed": s, "caps": HexMap.dist(w.cap_cell("A"), w.cap_cell("B")) if w.cap_cell("A") and w.cap_cell("B") else 0, "takes": 0, "take_turns": 0, "met": 0, "stall": false, "blind": blind,
			"begun": {}, "ruined": {}, "off": {}, "dropped": 0, "named": 0, "broke": {"A": 0, "B": 0}, "leads": 0, "wind": 0, "ways": []}
		var free0 := {}
		var ever := {}
		var was := {}
		for t in w.state.towns:
			was[int(t.i)] = t.side
			if t.side == "N": free0[int(t.i)] = true
		var gap := 99
		for u in b.side_units("A"): for e in b.side_units("B"): gap = mini(gap, HexMap.dist(u, e))
		o.gap = gap
		var led := 0
		b.start()
		while not b.over and b.turn <= most:
			var t1 := b.turn
			bot.turn()
			if not b.over: b.end_player_turn()
			for e in b.events:
				match e.e:
					"clash": if o.met == 0:
						var x := b.unit_by_id(int(e.a))
						var y := b.unit_by_id(int(e.d))
						if x and y and x.side != "N" and y.side != "N": o.met = t1
					"sails": if e.what == "wind": o.wind += 1
					"break": if e.has("field"): o.broke[e.side] += 1
					"scheme":
						# his kind is blank in the event until you've seen it. The state has it
						var kind: String = e.kind if e.kind != "" else str(w.state.scheme.kind)
						match e.what:
							"prepare": o.begun[kind] = o.begun.get(kind, 0) + 1; o.ways.append([kind, t1, ""])
							"ruined": o.ruined[e.how] = o.ruined.get(e.how, 0) + 1
							"off": o.off[kind] = o.off.get(kind, 0) + 1
							"dropped": o.dropped += 1
							"named": o.named += 1
						if e.what in ["ruined", "off", "dropped"] and o.ways.size() and o.ways[-1][2] == "": o.ways[-1][2] = e.what if e.what != "ruined" else e.how; o.ways[-1].append(t1)
			var lead := signi(w.state.will.A - w.state.will.B)
			if lead != 0 and led != 0 and lead != led: o.leads += 1
			if lead != 0: led = lead
			b.events.clear()
			var n := 0
			for t in w.state.towns:
				var i := int(t.i)
				# (what the terms handed over on the last turn was nobody's capture)
				if was.has(i) and was[i] != t.side and (not b.over or was[i] == "N"): n += 1; ever[i] = true
				was[i] = t.side
			o.takes += n
			if n: o.take_turns += 1
			if not b.over and (b.turn != t1 + 1 or b.phase != "player"): o.stall = true; break
		var left := 0
		var fought := 0
		for i in free0:
			if was[i] == "N": left += 1
			if ever.has(i): fought += 1
		o.merge({"turns": b.turn, "over": b.over, "win": b.won, "why": str(w.state.why) if b.over else "limit", "free": free0.size(), "free_left": left, "free_taken": fought, "towns": w.state.towns.size(), "answers": bot.answers, "will": w.state.will, "shore": w.state.shore.get("key", ""), "lost": b.lost, "slain": b.slain, "ms": Time.get_ticks_msec() - t0})
		print("WAR ", JSON.stringify(o))
	quit()
