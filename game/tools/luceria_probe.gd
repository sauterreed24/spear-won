extends SceneTree
## Luceria alone (docs/r24-luceria.md), fought by the armies that came to the Forks in whole stories (story_probe.gd with CAMPS set).
## godot --headless --path . -s tools/luceria_probe.gd -- make <folder for the camps> <camp before the Forks> [...]
##   fights the Forks with each of them, once for each thing you can do with the prisoners, and keeps the army that came to Luceria
## godot --headless --path . -s tools/luceria_probe.gd -- <how> <diff> <tries> <camp before Luceria> [...]
##   how: ChapterLuceria.bot_how. One line of JSON for each battle, each starting with LUCERIA. SAY=1 prints every turn.
## SHIFT: added to the seeds. TOP: what he opens ready for, whatever he has read. tools/godot/luceria_probe.sh runs many.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "make": _make(a[1], a.slice(2)); quit(); return
	for at in a.slice(3):
		var c := Campaign.from_json(FileAccess.get_file_as_string(at))
		var name := at.get_file().get_basename()
		var s := int(name.get_slice("-", 2)) * 1000 + 700 + int(OS.get_environment("SHIFT"))
		for attempt in int(a[2]):
			s += 1
			seed(s)
			# ARMY: everybody but Menon is of these kinds, at the level he was, for asking what one habit costs
			var army := OS.get_environment("ARMY")
			if army != "" and attempt == 0:
				var ks := army.split(",")
				for i in c.data.roster.size():
					var r: Dictionary = c.data.roster[i]
					c.data.roster[i] = Campaign.rec(ks[i % ks.size()], int(r.lvl), {"dep": r.get("dep", true)})
				c.data.erase("ways")
			var b := Chapters.make("luceria").build(c, float(a[1]), s)
			b.scenario.bot_how = a[0]
			if OS.get_environment("TOP") != "": b.scenario.state.tab.ready = OS.get_environment("TOP")
			var o := play(b, OS.get_environment("SAY") != "")
			o.merge({"how": a[0], "diff": float(a[1]), "camp": name, "did": name.get_slice("-", 3), "try": attempt + 1})
			print("LUCERIA ", JSON.stringify(o))
			if b.won: break
			c.data.fails["luceria"] = int(c.data.fails.get("luceria", 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()

func _make(to: String, list: Array) -> void:
	for at: String in list:
		for i in 3:
			var c := Campaign.from_json(FileAccess.get_file_as_string(at))
			var name := at.get_file().get_basename()
			var diff := float(name.get_slice("-", 1))
			var s := int(name.get_slice("-", 2)) * 1000 + 500
			for t in 4:
				s += 1
				seed(s)
				var b := Chapters.make("forks").build(c, diff, s)
				b.auto = true
				var bot := Bot.new(b)
				bot.before()
				b.start()
				while not b.over and b.turn <= 30:
					bot.turn()
					if not b.over: b.end_player_turn()
				if not b.won and t < 3: continue
				var res: Dictionary = b.scenario.choose(i)
				Rivals.judge(c, b, Rivals.bot_shout(c, b, ""))
				c.win_battle(b, res)
				break
			Roads.take(c, "luceria", randi() % 2)
			c.bot_camp()
			FileAccess.open("%s/luceria-%s-%s-%s.json" % [to, name.get_slice("-", 1), name.get_slice("-", 2), ["free", "kill", "yoke"][i]], FileAccess.WRITE).store_string(c.to_json())
			print(name, " ", i, " ", c.data.get("ways"), " roster ", c.data.roster.size(), " purse ", c.data.talents)

static func play(b: Battle, say: bool) -> Dictionary:
	var bot := Bot.new(b)
	b.auto = true
	var foes := b.side_units("B").size()
	var ours := b.side_units("A").size()
	bot.before()
	b.start()
	var lead := 0
	var swaps := 0
	var t := Tablet.of(b)
	var kinds := [t.ready]
	var sent := [0, 0]
	var why := {"A": {}, "B": {}}
	var harm := Tablet.none()
	var fell := {"ready": [0, 0], "bare": [0, 0], "else": [0, 0]}      # [blows, harm] by what he was ready for
	var unread := 0
	while not b.over and b.turn <= 30:
		if say:
			print("== turn ", b.turn, " bar ", Army.bar(b), " ready ", t.ready, " now ", t.now, " last ", t.last, " ends ", t.ends, " mom ", b.mom)
			for u in b.units: if u.alive() and u.side == "B": print("   ", u.name, " ", u.hp, "/", u.maxhp, " at ", b.hex_of(u).col, ",", b.hex_of(u).row, " ", Tablet.role(b, u), " ran" if u.routed else "")
		var r: String = t.ready
		var g := Tablet.bare(b)
		bot.turn()
		if say: print("   next ", Tablet.next(b), " goes ", Tablet.goes(b), " end ", Tablet.end(b), " now ", t.now)
		if not b.over: b.end_player_turn()
		for x in b.take_events():
			if x.e == "ledger": why[x.side][x.why] = why[x.side].get(x.why, 0.0) + x.n; unread += int(x.why == "unread")
			if x.e == "strike" and not x.counter and b.unit_by_id(x.a).side == "A":
				var k := Tablet.kind(b.unit_by_id(x.a), x.ranged, x.flank)
				var f: Array = fell["ready" if k == r else "bare" if k == g else "else"]
				f[0] += 1; f[1] += int(x.dmg)
			if x.e == "tablet": kinds.append(x.k)
			if x.e == "reserve": sent = [b.turn - 1, x.end]
			if say and x.e in ["rout", "die", "end", "tablet", "reserve"]: print("      ", x.e, " ", b.unit_by_id(x.id).name if x.has("id") and b.unit_by_id(x.id) else "", " ", x)
		var bar := Army.bar(b)
		var now := 1 if bar[0] > bar[1] + 2 else -1 if bar[1] > bar[0] + 2 else 0
		if now and lead and now != lead: swaps += 1
		if now: lead = now
	return {"win": b.won, "turns": b.turn, "swaps": swaps, "lost": b.lost_own, "slain": b.slain, "bar": Army.bar(b), "kinds": kinds, "sent": sent, "why": why, "end": b.end_text, "foes": foes, "ours": ours, "unread": unread, "fell": fell, "open": int(b.scenario.state.get("open", 0)), "boss": int(b.army.get("B", {}).get("gen", 0))}
