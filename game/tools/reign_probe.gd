extends SceneTree
## Whole reigns played by the bot (Reign): a war won, then the next two on the same island.
## Usage: godot --headless --path game -s res://tools/reign_probe.gd -- <power> <first foe> <size> <diff> <first seed> <how many>
## Prints one line of JSON for each reign: REIGN {wars: [{foe, won, turns, began: [towns, his], will: [A, B]}]}
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Landing.by_itself = false
	for k in int(a[5]):
		var s := int(a[4]) + k
		var out := []
		var b := War.create(a[0], a[1], a[2], float(a[3]), s)
		var tries := 0
		while true:
			var w := b.scenario as War
			b.auto = true
			if not w.state.landing.is_empty() and w.state.landing.side == "A": Landing.land(w, Landing.bot_pick(w))
			var bot := WarBot.new(b)
			var far := HexMap.dist(w.cap_cell("A"), w.cap_cell("B")) if w.cap_cell("A") and w.cap_cell("B") else -1
			var began := [w.towns_of("A").size(), w.towns_of("B").size(), b.side_units("A").size(), b.side_units("B").size()]
			b.start()
			while not b.over and b.turn <= 40:
				bot.turn()
				if not b.over: b.end_player_turn()
			if b.won and Peace.owed(w): Peace.sign(w, "A", {"towns": Peace.towns(w, "A").map(func(t: Dictionary) -> int: return int(t.i)), "tribute": false, "hostages": false, "oath": false})
			# the first has to be won for there to be a reign at all
			if out.is_empty() and not b.won and tries < 6:
				tries += 1
				b = War.create(a[0], a[1], a[2], float(a[3]), s + 1000 * tries)
				continue
			out.append({"foe": w.state.foe, "won": b.won, "turns": b.turn, "began": began, "will": [w.state.will.A, w.state.will.B], "why": w.state.why, "far": far, "log": w.state.will_log.filter(func(x: Array) -> bool: return x[1] == "B")})
			if not Reign.can_hold(w): break
			b = Reign.next(w, Reign.bot_keep(w), Reign.bot_works(w), s * 7 + out.size())
		print("REIGN ", JSON.stringify({"p": a[0], "diff": float(a[3]), "seed": s, "wars": out}))
	quit()
