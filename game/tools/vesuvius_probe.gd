extends SceneTree
## Vesuvius alone (docs/r25-vesuvius.md), fought by the armies that came to Luceria in whole stories.
## godot --headless --path . -s tools/vesuvius_probe.gd -- make <folder for the camps> <camp before Luceria> [...]
##   fights Luceria with each of them, does one of the three things with the consul, and keeps the army that came to Vesuvius
## godot --headless --path . -s tools/vesuvius_probe.gd -- <how> <diff> <tries> <camp before Vesuvius> [...]
##   how: ChapterVesuvius.bot_how. One line of JSON for each battle, each starting with VESUVIUS. SAY=1 prints every turn.
## SHIFT: added to the seeds. tools/godot/vesuvius_probe.sh runs many.

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "make": _make(a[1], a.slice(2)); quit(); return
	for at in a.slice(3):
		var c := Campaign.from_json(FileAccess.get_file_as_string(at))
		var name := at.get_file().get_basename()
		var s := int(name.get_slice("-", 2)) * 1000 + 900 + int(OS.get_environment("SHIFT"))
		for attempt in int(a[2]):
			s += 1
			seed(s)
			var b := Chapters.make("vesuvius").build(c, float(a[1]), s)
			b.scenario.bot_how = a[0]
			var o := play(b, OS.get_environment("SAY") != "")
			o.merge({"how": a[0], "diff": float(a[1]), "camp": name, "try": attempt + 1})
			print("VESUVIUS ", JSON.stringify(o))
			if b.won: break
			c.data.fails["vesuvius"] = int(c.data.fails.get("vesuvius", 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()

func _make(to: String, list: Array) -> void:
	for at: String in list:
		var c := Campaign.from_json(FileAccess.get_file_as_string(at))
		var name := at.get_file().get_basename()
		var diff := float(name.get_slice("-", 1))
		var n := int(name.get_slice("-", 2))
		var fate := name.get_slice("-", 3)
		var i := (n + ["free", "kill", "yoke"].find(fate)) % 3
		var s := n * 1000 + 800
		for t in 6:
			s += 1
			seed(s)
			var b := Chapters.make("luceria").build(c, diff, s)
			b.auto = true
			var bot := Bot.new(b)
			bot.before()
			b.start()
			while not b.over and b.turn <= 30:
				bot.turn()
				if not b.over: b.end_player_turn()
			if not b.won and t < 5: continue
			var res: Dictionary = b.scenario.choose(i)
			Rivals.judge(c, b, Rivals.bot_shout(c, b, ""))
			c.win_battle(b, res)
			break
		Roads.take(c, "vesuvius", randi() % 2)
		c.bot_camp()
		FileAccess.open("%s/vesuvius-%s-%s-%s-%s.json" % [to, name.get_slice("-", 1), n, fate, ["home", "held", "fabius"][i]], FileAccess.WRITE).store_string(c.to_json())
		print(name, " ", i, " ch ", c.data.ch, " roster ", c.data.roster.size(), " purse ", c.data.talents)

static func play(b: Battle, say: bool) -> Dictionary:
	var bot := Bot.new(b)
	b.auto = true
	var foes := b.side_units("B").size()
	var ours := b.side_units("A").size()
	bot.before()
	b.start()
	var lead := 0
	var swaps := 0
	var why := {"A": {}, "B": {}}
	var lied := 0            # (a bot's idle companies wander off by an older rule that has no lines on the screen, so a few of these are theirs)
	var end_t := 0
	var at := []             # who he rode at each time, and what came of it: [what they are, "lanes" / "wound" / "hit"]
	var blows := [0, 0]      # [ours on him, his on us]
	var slow := 0
	var at_end := [0, 0]
	while not b.over and b.turn <= 30:
		if say:
			print("== turn ", b.turn, " bar ", Army.bar(b), " vow ", Vow.of(b).stage, " ", Vow.of(b).end, " left ", Vow.left(b), " mom ", b.mom)
			for u in b.units: if u.alive(): print("   ", u.side, " ", u.name, " ", u.hp, "/", u.maxhp, " at ", b.hex_of(u).col, ",", b.hex_of(u).row, " ran" if u.routed else "")
		bot.turn()
		var x := Vow.next(b, true)
		var rides := int(Vow.of(b).rides)
		if say and x.size(): print("   rides at ", x.t.name if x.t else "nobody", " kills ", x.get("kills"))
		var t0 := Time.get_ticks_msec()
		if not b.over: b.end_player_turn()
		slow = maxi(slow, Time.get_ticks_msec() - t0)
		for e in b.take_events():
			if e.e == "ledger": why[e.side][e.why] = why[e.side].get(e.why, 0.0) + e.n
			if e.e == "strike":
				if Vow.is_he(b, b.unit_by_id(e.d)): blows[0] += 1
				if Vow.is_he(b, b.unit_by_id(e.a)): blows[1] += 1
			if e.e == "vow" and e.what == "ride" and int(e.t) > 0:
				var o := b.unit_by_id(int(e.t))
				at.append(["wing" if o.wing != "" else "king" if o.king else "menon" if o.hero else o.cls, "hit"])
			if e.e == "lanes" and e.what == "through" and at.size(): at[-1][1] = "lanes"
			if e.e == "strike" and Vow.is_he(b, b.unit_by_id(e.d)) and at.size(): at[-1][1] = "wound"
			if e.e == "vow" and e.what == "ride" and x.size() and int(e.n) == rides + 1 and int(e.t) != (x.t.id if x.t else 0): lied += 1
			if say and e.e in ["rout", "die", "end", "vow", "lanes"]: print("      ", e.e, " ", b.unit_by_id(e.id).name if e.has("id") and b.unit_by_id(e.id) else "", " ", e)
		if end_t == 0 and Vow.ended(b) != "": end_t = b.turn; at_end = Army.bar(b)
		var bar := Army.bar(b)
		var now := 1 if bar[0] > bar[1] + 2 else -1 if bar[1] > bar[0] + 2 else 0
		if now and lead and now != lead: swaps += 1
		if now: lead = now
	var by := b.unit_by_id(int(Vow.of(b).by))
	return {"win": b.won, "turns": b.turn, "swaps": swaps, "lost": b.lost_own, "slain": b.slain, "bar": Army.bar(b), "why": why, "end": b.end_text, "foes": foes, "ours": ours,
		"vow": Vow.ended(b), "vow_t": end_t, "rides": int(Vow.of(b).rides), "wing": by != null and by.side == "A" and by.wing != "", "lied": lied, "blows": blows, "at": at, "slow": slow, "at_end": at_end, "hero": b.hero_dead if "hero_dead" in b else false}
