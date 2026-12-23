extends SceneTree
## Plays the whole story with the bot and reports every try at every battle: turns, how it was decided, what each side
## lost, and how often the lead changed hands. A chapter lost `tries` times is counted as failed and then passed over
## (as if won) so the later ones are measured too.
## godot --headless --path . -s tools/story_probe.gd -- <diff> <first seed> <count> [tries] [picks]
## One line of JSON for each battle, each starting with STORY. tools/godot/story_probe.sh runs many at once.

static func weight(b: Battle, side: String) -> float:
	var n := 0.0
	for u in b.units: if u.side == side and u.alive() and not u.routed: n += u.hp
	return n

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var diff := float(a[0])
	var tries := int(a[3]) if a.size() > 3 else 4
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
			for attempt in tries:
				s += 1
				var b := Chapters.make(key).build(c, diff, s)
				var bot := Bot.new(b)
				var own0 := b.side_units("A").size() - 1
				b.auto = true
				bot.before()
				b.start()
				var lead := 0
				var swaps := 0
				var sa := weight(b, "A")
				var sb := weight(b, "B")
				while not b.over and b.turn <= 30:
					bot.turn()
					b.events.clear()
					if not b.over: b.end_player_turn()
					b.events.clear()
					# who has the larger share of what he began with left
					var d := weight(b, "A") / maxf(sa, 1.0) - weight(b, "B") / maxf(sb, 1.0)
					var now := 1 if d > 0.04 else -1 if d < -0.04 else 0
					if now and lead and now != lead: swaps += 1
					if now: lead = now
				var boss_dead := b.units.any(func(u: Unit) -> bool: return u.boss != "" and u.hp <= 0 and u.side == "B") and str(b.scenario.state.get("general", "dead")) == "dead"
				var foes := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and not u.routed).size()
				var o := {"key": key, "diff": diff, "seed": s, "try": attempt + 1, "win": b.won, "stall": not b.over, "turns": b.turn, "lost": b.lost, "own": own0, "slain": b.slain, "left": foes,
					"boss_dead": boss_dead, "swaps": swaps, "text": b.end_text, "how": str(b.scenario.state.get("how", "")) if b.scenario else ""}
				if "king" in b: o.king = b.get("king")
				if "spear" in b: o.spear = b.get("spear")
				if "army" in b and b.army.size(): o.bar = Army.bar(b); o.camp = b.army.camps.has("B") and b.army.camps.B.lost; o.pursuit = b.pursuit.get("k", "")
				print("STORY ", JSON.stringify(o))
				if b.won or attempt == tries - 1:
					var opts: Array = b.scenario.outro().options
					var i := int(picks[pi]) if pi < picks.length() and opts.size() else 0
					if opts.size(): pi += 1
					var best := Company.nominees(b)
					c.win_battle(b, b.scenario.choose(mini(i, opts.size() - 1) if opts.size() else 0))
					if best.size(): Company.award(best[0], b.chapter)
					break
				c.data.fails[id] = int(c.data.fails.get(id, 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()
