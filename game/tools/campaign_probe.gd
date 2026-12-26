extends SceneTree
## Plays the story with the bot (camp spending between battles, as the campaign test does) and reports every
## battle: tries, turns, how it ended, and for a lost one the army at the end and what killed whom.
## godot --headless --path . -s tools/campaign_probe.gd -- <picks e.g. 00000000> <seed> [diff] [tries] [verbose chapter id] [repeat]
## With a repeat count, the named chapter is played that many times from the same camp (fresh seeds, no
## defeats counted) and the win rate printed; the run stops there.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var picks: String = a[0] if a.size() > 0 else "00000000"
	var s := int(a[1]) if a.size() > 1 else 100
	var diff := float(a[2]) if a.size() > 2 else 1.0
	var tries := int(a[3]) if a.size() > 3 else 3
	var verbose: String = a[4] if a.size() > 4 else ""
	var repeat := int(a[5]) if a.size() > 5 else 0
	var c := Campaign.create()
	var pi := 0
	while int(c.data.ch) < Campaign.CHAPTERS.size():
		var id: String = c.chapter_meta().id
		var way := OS.get_environment("ROADS")   # which road to take every time: 0, 1 or r (random)
		if way != "": Roads.take(c, id, randi() % 2 if way == "r" else int(way))
		c.bot_camp()
		if id == "eryx":
			c.data.flags.eryxPath = "eryxB" if pi < picks.length() and picks[pi] == "1" else "eryxA"
			pi += 1
		var key := Chapters.key_for(id, c.data.flags)
		if repeat and key == verbose:
			var wins := 0
			var turns := []
			var lost2 := []
			for k in repeat:
				var c2 := Campaign.from_json(c.to_json())
				var b2 := Chapters.make(key).build(c2, diff, s + 1000 + k)
				var bot2 := Bot.new(b2)
				if OS.get_environment("PROBE_PLAN") != "": bot2.plan = OS.get_environment("PROBE_PLAN")
				var r2 := bot2.play(30)
				if r2.win: wins += 1
				if not b2.scenario.state.get("quarters", []).is_empty(): lost2.append("%d/%d" % [b2.lost, 3 - b2.scenario.quarters_held().size()])
				turns.append("%s%d" % ["W" if r2.win else "S" if r2.stall else "L", r2.turns])
				if not r2.win and k < 4:
					var hh := b2.hero_of("A")
					var bs := ""
					for g in b2.units: if g.boss != "" and g.alive(): bs = "%s hp %d" % [g.name, g.hp]
					print("  seed %d lost: %s  Menon hp %d  %s  enemies left %d" % [s + 1000 + k, r2.get("text", ""), hh.hp if hh else 0, bs, b2.side_units("B").size()])
					if k == 0 and OS.get_environment("PROBE_CHRON") != "":
						for e in b2.chron: print("     t%d %s %s" % [e.t, e.ph, e.txt])
						for u in b2.units: if u.alive(): print("     %s %s @%d,%d hp %d %s ai=%s" % [u.side, u.name, b2.hex_of(u).col, b2.hex_of(u).row, u.hp, "ROUTED" if u.routed else "", u.ai])
			print("REPEAT %s: %d of %d won  %s   lost/quarters %s" % [key, wins, repeat, " ".join(turns), " ".join(lost2)])
			break
		var won := false
		for attempt in tries:
			s += 1
			var b := Chapters.make(key).build(c, diff, s)
			var bot := Bot.new(b)
			var army := []
			for u in b.side_units("A"): army.append("%s L%d" % [u.t, u.lvl])
			var r: Dictionary
			if verbose == key:
				# turn by turn: Menon, the generals and how many companies stand
				b.auto = true
				b.start()
				while not b.over and b.turn <= 30:
					var hh := b.hero_of("A")
					var line := "  T%d Menon %s hp %d/%d  army %d  foes %d" % [b.turn, "@%d,%d" % [b.hex_of(hh).col, b.hex_of(hh).row] if hh else "dead", hh.hp if hh else 0, hh.maxhp if hh else 0, b.side_units("A").size() - 1, b.side_units("B").size()]
					for g in b.units: if g.boss != "" and g.alive(): line += "  %s @%d,%d hp %d ph %d" % [g.name, b.hex_of(g).col, b.hex_of(g).row, g.hp, g.ph]
					print(line)
					bot.turn()
					b.events.clear()
					if not b.over: b.end_player_turn()
					b.events.clear()
				r = {"win": b.won, "stall": not b.over, "turns": b.turn, "text": b.end_text}
			else: r = bot.play(30)
			print("%s try %d seed %d: %s in %d turns, lost %d, slain %d, hero lvl %d, %s %s" % [key, attempt + 1, s, "WON" if r.win else "lost", r.turns, b.lost, b.slain, int(c.data.hero.lvl), r.get("text", ""), "STALL" if r.stall else ""])
			if verbose == key or verbose == "all":
				print("   army: ", ", ".join(army))
				for u in b.units:
					if u.alive() or u.side == "A": print("   %s %s %s L%d @%d,%d hp %d/%d %s%s" % [u.side, u.t, u.name, u.lvl, b.hex_of(u).col, b.hex_of(u).row, u.hp, u.maxhp, "dead " if not u.alive() else "", "ROUTED" if u.routed else ""])
				for e in b.chron: print("     t%d %s %s" % [e.t, e.ph, e.txt])
				for cl in b.map.cells: if cl.t == "gate": print("   gate %d,%d hp %d" % [cl.col, cl.row, cl.gate_hp])
			if r.win:
				var opts: Array = b.scenario.outro().options
				var i: int = int(picks[pi]) if pi < picks.length() and opts.size() else 0
				if opts.size(): pi += 1
				var best := Company.nominees(b)
				var res: Dictionary = b.scenario.choose(mini(i, opts.size() - 1) if opts.size() else 0)
				print("   ", Rivals.report(Rivals.judge(c, b, Rivals.bot_shout(c, b))))
				c.win_battle(b, res)
				if best.size(): Company.award(best[0], b.chapter)
				if OS.get_environment("PROBE_MEN") != "":
					print("   asked: ", c.data.get("ask", {}), "  ", c.data.roster.filter(func(r: Dictionary) -> bool: return int(r.get("sour", -1)) == int(c.data.ch)).size(), " sour")
					print("   money %d  fill %d  dead %d  wreath: %s" % [c.data.talents, c.fill_all_cost(), c.data.dead.size(), " | ".join(best.map(func(n: Dictionary) -> String: return "%s: %s %s" % [n.rec.get("name", n.rec.t), n.t, Company.gift_text(n.gift)]))])
				won = true
				break
			c.data.fails[id] = int(c.data.fails.get(id, 0)) + 1
		if not won:
			print("CAMPAIGN STOPS at ", key)
			break
		c = Campaign.from_json(c.to_json())
	print("flags: ", c.data.flags.keys())
	quit()
