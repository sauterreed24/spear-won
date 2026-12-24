extends SceneTree
## Plays whole wars with the bot on both sides' behalf and says what kind of war it was: how far apart the seats are,
## when the armies first met, how often towns changed hands, how it ended and how long it took.
## godot --headless --path . -s tools/war_probe.gd -- <pfac> <foe> <size> <diff> <first seed> <count> [turn limit]
## One line of JSON for each war, each starting with WAR. tools/godot/war_probe.sh runs many at once and adds them up.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var most := int(a[6]) if a.size() > 6 else 40
	for k in int(a[5]):
		var t0 := Time.get_ticks_msec()
		var s := int(a[4]) + k
		var b := War.create(a[0], a[1], a[2], float(a[3]), s)
		var w := b.scenario as War
		var bot := WarBot.new(b)
		b.auto = true
		if not w.state.landing.is_empty(): Landing.land(w, Landing.bot_pick(w))
		var o := {"p": a[0], "f": a[1], "size": a[2], "diff": float(a[3]), "seed": s, "caps": HexMap.dist(w.cap_cell("A"), w.cap_cell("B")), "takes": 0, "take_turns": 0, "met": 0, "stall": false}
		var free0 := {}
		var ever := {}
		var was := {}
		for t in w.state.towns:
			was[int(t.i)] = t.side
			if t.side == "N": free0[int(t.i)] = true
		var gap := 99
		for u in b.side_units("A"): for e in b.side_units("B"): gap = mini(gap, HexMap.dist(u, e))
		o.gap = gap
		b.start()
		while not b.over and b.turn <= most:
			var t1 := b.turn
			bot.turn()
			if not b.over: b.end_player_turn()
			for e in b.events: if e.e == "clash" and o.met == 0:
				var x := b.unit_by_id(int(e.a))
				var y := b.unit_by_id(int(e.d))
				if x and y and x.side != "N" and y.side != "N": o.met = t1
			b.events.clear()
			var n := 0
			for t in w.state.towns:
				var i := int(t.i)
				if was.has(i) and was[i] != t.side: n += 1; ever[i] = true
				was[i] = t.side
			o.takes += n
			if n: o.take_turns += 1
			if not b.over and (b.turn != t1 + 1 or b.phase != "player"): o.stall = true; break
		var left := 0
		var fought := 0
		for i in free0:
			if was[i] == "N": left += 1
			if ever.has(i): fought += 1
		o.merge({"turns": b.turn, "over": b.over, "win": b.won, "why": str(w.state.why) if b.over else "limit", "free": free0.size(), "free_left": left, "free_taken": fought, "towns": w.state.towns.size(), "lost": b.lost, "slain": b.slain, "ms": Time.get_ticks_msec() - t0})
		print("WAR ", JSON.stringify(o))
	quit()
