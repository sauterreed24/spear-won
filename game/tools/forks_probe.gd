extends SceneTree
func _init() -> void:
	var c := Campaign.create()
	c.data.ch = 7
	c.data.talents = 3000
	c.data.unlocked.append_array(["companion"])
	for r in c.data.roster: r.lvl = 8; r.hp += 42; r.atk += 8; r.def += 5
	c.bot_camp()
	var b := Chapters.make("forks").build(c, 1.0, 5)
	var bot := Bot.new(b)
	b.auto = true
	bot.before(); b.start()
	while not b.over and b.turn < 25:
		print("== turn ", b.turn, " bar ", Army.bar(b), " out ", Ring.out(b), " laid ", Ring.laid(b), " mom ", b.mom, " cp ", b.cp)
		var t0 := Time.get_ticks_usec()
		bot.turn()
		var t1 := Time.get_ticks_usec()
		show(b)
		if not b.over: b.end_player_turn()
		print("   bot ", (t1 - t0) / 1000, " his ", (Time.get_ticks_usec() - t1) / 1000)
		for e in b.take_events():
			if e.e == "ring" and e.what != "look": print("   ", e)
			elif e.e in ["break", "end", "rout", "die"]: print("   ", e)
	quit()
static func show(b: Battle) -> void:
	var w := Ring.ways(b)
	for x in w: print("  ", x.n, " ", "up  " if x.shown else "down", " s", x.shields, " there ", x.there, " band ", x.band, " spent ", x.spent, " open ", x.open, " in ", Ring._in_path(b, x.k).map(func(u): return u.name))
	var e := Ring.eyes(b)
	for id in e: print("  > ", b.unit_by_id(id).name, " ", e[id].way, " ", e[id].how, " st ", e[id].stage)
