extends SceneTree
## The Caudine Forks alone (docs/r23-the-forks.md), fought by the armies that came to it in whole stories (story_probe.gd with
## CAMPS set), up to `tries` times each as a player would.
## how: "good", the bot as it is. "loose": the same, but any company will do to stand on a path. "still": four ways shown for good and everybody behind the other two. "hold": every way
## shown and nothing else done, waiting for them to starve (Ring.bot).
## godot --headless --path . -s tools/forks_probe.gd -- <how> <diff> <tries> <kept camp> [...]
## ROAD: 0 round by Tarentum, 1 straight over to Neapolis, anything else no road at all.
## One line of JSON for each battle, each starting with FORKS. SAY=1 prints every turn. tools/godot/forks_probe.sh runs many.

const Story := preload("res://tools/story_probe.gd")

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for at in a.slice(3):
		var c := Campaign.from_json(FileAccess.get_file_as_string(at))
		var n := int(at.get_basename().get_slice("-", at.get_basename().get_slice_count("-") - 1))
		var s := n * 1000 + 500 + int(OS.get_environment("SHIFT"))
		for attempt in int(a[2]):
			s += 1
			seed(s)
			var road := OS.get_environment("ROAD")
			c.data.flags.erase("road_forks")
			if road in ["0", "1"]: c.data.flags.road_forks = int(road)
			var b := Chapters.make("forks").build(c, float(a[1]), s)
			b.scenario.bot_how = a[0]
			var o := play(b, OS.get_environment("SAY") != "")
			o.merge({"how": a[0], "diff": float(a[1]), "road": road, "n": n, "try": attempt + 1})
			print("FORKS ", JSON.stringify(o))
			if b.won: break
			c.data.fails["forks"] = int(c.data.fails.get("forks", 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()

static func play(b: Battle, say: bool) -> Dictionary:
	var bot := Bot.new(b)
	b.auto = true
	bot.before()
	b.start()
	var lead := 0
	var swaps := 0
	var looks := 0
	var found := 0
	var went := {}      # what they went up for, a turn at a time
	var slow := 0
	var why := {}
	while not b.over and b.turn <= 30:
		if say: print("== turn ", b.turn, " bar ", Army.bar(b), " out ", Ring.out(b), " laid ", Ring.laid(b), " mom ", b.mom, " cp ", b.cp)
		bot.turn()
		var e := Ring.eyes(b)
		for id: int in e: went[e[id].how] = went.get(e[id].how, 0) + 1
		if say: _board(b)
		var t0 := Time.get_ticks_usec()
		var stood := {}
		for u in b.side_units("A"): stood[u] = [Ring.post(b, u), b.hex_of(u)]
		if not b.over: b.end_player_turn()
		if say: for u: Unit in stood: if u.alive() and Ring.post(b, u) != stood[u][0]: print("      ", u.name, " left ", stood[u][0], " for ", Ring.post(b, u), " wing ", u.wing, " order ", u.order, " at ", b.hex_of(u).col, ",", b.hex_of(u).row, " ", Ring.stands(b, u), " low ", Ring.ground(b).low.has(b.hex_of(u).i))
		slow = maxi(slow, (Time.get_ticks_usec() - t0) / 1000)
		for x in b.take_events():
			if x.e == "ledger" and x.side == "B": why[x.why] = why.get(x.why, 0.0) + x.n
			if x.e == "ring":
				looks += int(x.what == "look"); found += int(x.what == "found")
				if say and not x.what in ["look", "show"]: print("   ", x)
			elif say and x.e == "strike" and not x.counter: print("      ", b.unit_by_id(x.a).name, " lvl ", b.unit_by_id(x.a).lvl, " on ", b.unit_by_id(x.d).name, " lvl ", b.unit_by_id(x.d).lvl, " -", x.dmg, " leaves ", x.hp, "/", b.unit_by_id(x.d).maxhp, " at ", Ring.stands(b, b.unit_by_id(x.d)))
			elif say and x.e in ["rout", "die", "end"]: print("   ", x)
		var bar := Army.bar(b)
		var now := 1 if bar[0] > bar[1] + 2 else -1 if bar[1] > bar[0] + 2 else 0
		if now and lead and now != lead: swaps += 1
		if now: lead = now
	var r := Ring.of(b)
	var traps := []
	for w: int in r.used.size(): if r.fell[w]: traps.append(r.used[w])
	return {"win": b.won, "turns": b.turn, "out": Ring.out(b), "laid": Ring.laid(b), "traps": traps, "swaps": swaps, "lost": b.lost_own, "slain": b.slain - Ring.laid(b), "bar": Army.bar(b), "looks": looks, "found": found,
		"went": went, "slow": slow, "why": why, "end": b.end_text, "consuls": r.gone.filter(func(l: Dictionary) -> bool: return l.t in ForksTalk.NAMES).size()}

static func _board(b: Battle) -> void:
	for w in Ring.ways(b):
		print("  ", w.n.rpad(18), "up   " if w.shown else "lying", " shields ", w.shields, " there ", w.there, " band" if w.band else "", " spent" if w.spent else "", " open" if w.open else "", " ", Ring._in_path(b, w.k).map(func(u: Unit) -> String: return "%s %d" % [u.name, u.hp]))
	var e := Ring.eyes(b)
	for id: int in e: print("  > ", b.unit_by_id(id).name, " ", e[id].way, " ", e[id].how, " stage ", e[id].stage)
