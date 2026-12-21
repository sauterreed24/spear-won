extends SceneTree
## Turn-by-turn trace of one chapter for balance work: the gate's strength, both armies' strength, events.
## godot --headless --path . -s tools/lily_probe.gd -- <key> <ch> <seed> [flags]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var c := Campaign.create()
	for f in (a[3].split(",") if a.size() > 3 else []): c.data.flags[f] = 1
	var ch := int(a[1])
	for i in ch:
		c.data.ch = i; c.bot_camp()
		for r in c.data.roster: r.lvl = mini(5, int(r.lvl) + 1)
	c.data.ch = ch; c.bot_camp()
	var b := Chapters.make(a[0]).build(c, 1.0, int(a[2]))
	var bot := Bot.new(b)
	b.auto = true
	b.start()
	b.take_events()
	while not b.over and b.turn <= 30:
		bot.turn()
		var ev := b.take_events()
		var gates := []
		for cell in b.map.cells:
			if cell.t == "gate": gates.append("%s %d" % [cell.name, cell.gate_hp])
		var hpA := 0; var hpB := 0; var nA := 0; var nB := 0
		for u in b.units:
			if not u.alive(): continue
			if u.side == "A": hpA += u.hp; nA += 1
			else: hpB += u.hp; nB += 1
		var hits := 0
		for e in ev: if e.type == "gate": hits += 1
		print("T%d A %d/%d  B %d/%d  gates %s  gate hits %d" % [b.turn, nA, hpA, nB, hpB, gates, hits])
		if b.over: break
		b.end_player_turn()
		b.take_events()
	print("END ", b.end_text)
	quit()
