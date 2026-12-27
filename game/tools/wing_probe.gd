extends SceneTree
## Whole battles by the bot, a turn at a time, to see how often there is something to decide about the marshal on the wing.
## godot --headless --path . -s tools/wing_probe.gd -- <diff> <first seed> <battles for each chapter> [chapter keys, comma separated] [log]
## CAMPS: the folder of armies tools/godot/story_probe.sh left with the same difficulty and seeds, so that the battles are fought by
## the armies that really get there. Set it for both.
## A turn counts when, before any one of our orders (at_open: before the first), one of our companies could save his men, take or leave a kill of his, or strike
## somebody and so make him likely to break them (Bot.chances). Borrowing is counted by itself. "blow": did he strike.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var keys: Array = Array((a[3] if a.size() > 3 else "eryxA,halycus,lily,tunis").split(","))
	var loud := a.size() > 4
	var sum := {}
	for key: String in keys:
		for k in int(a[2]):
			var s := int(a[1]) + k
			seed(s)
			var c := Campaign.from_json(FileAccess.get_file_as_string("%s/%s-%s-%d.json" % [OS.get_environment("CAMPS"), key, a[0], s]))
			if c == null: continue
			var b := Chapters.make(key).build(c, float(a[0]), s)
			b.auto = true
			var bot := Bot.new(b)
			bot.before()
			b.start()
			var who: String = Rivals.of(b).who
			if not sum.has(who): sum[who] = {"battles": 0, "won": 0, "turns": 0, "here": 0, "choice": 0, "at_open": 0, "with_borrow": 0, "blow": 0, "save": 0, "leave": 0, "theft": 0, "set": 0, "borrow": 0, "trouble": 0, "gone": 0, "saved": 0, "idle3": 0, "his": 0}
			var S: Dictionary = sum[who]
			S.battles += 1
			var line := []
			while not b.over and b.turn <= 30 and not Pursuit.on(b):
				var up: bool = Rivals.of(b).came and Rivals.men(b).any(func(u: Unit) -> bool: return u.alive() and not u.routed)
				var n := Bot.chances(b)
				S.at_open += 1 if n.save + n.leave + n.theft + n.set > 0 else 0
				bot.watch = func() -> void:
					var m := Bot.chances(b)
					for w: String in m: n[w] += m[w]
				S.turns += 1
				if up: S.here += 1
				if Rivals.men(b).any(func(u: Unit) -> bool: return Rivals.in_trouble(u) and b.in_contact(u)): S.trouble += 1
				var t := b.turn
				bot.turn()
				if n.save + n.leave + n.theft + n.set > 0: S.choice += 1
				if n.save + n.leave + n.theft + n.set + n.borrow > 0: S.with_borrow += 1
				for w: String in n: if n[w] > 0: S[w] += 1
				if not b.over: b.end_player_turn()
				var struck: int = Rivals.men(b).filter(func(u: Unit) -> bool: return u.struck_t == t).size()
				if struck: S.blow += 1
				if Rivals.men(b).any(func(u: Unit) -> bool: return Rivals.idle(b, u) >= 3): S.idle3 += 1
				line.append("%d:%s%s%s%s%s/%d" % [t, "S" if n.save else "", "L" if n.leave else "", "T" if n.theft else "", "F" if n.set else "", "b" if n.borrow else "", struck])
				b.take_events()
			var r := Rivals.of(b)
			if b.won or Pursuit.on(b): S.won += 1
			if int(r.broken) >= 2: S.gone += 1
			if r.saved: S.saved += 1
			S.his += Rivals.counts(b)[0]
			if loud: print("WING %s %s %d %s %s" % [who, key, s, "won" if b.won or Pursuit.on(b) else "lost", " ".join(line)])
	for who: String in sum: print("WINGSUM ", JSON.stringify({"who": who}.merged(sum[who])))
	quit()
