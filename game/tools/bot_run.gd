extends SceneTree
## Headless: the bot plays story chapters.  godot --headless --path game -s res://tools/bot_run.gd -- [diff] [games] [chapter]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var diff := float(args[0]) if args.size() > 0 else 1.0
	var games := int(args[1]) if args.size() > 1 else 5
	var ch := args[2] if args.size() > 2 else "beach"
	var wins := 0
	var t0 := Time.get_ticks_msec()
	for g in games:
		var camp := Campaign.create()
		var sc := Chapters.make(ch)
		var b := sc.build(camp, diff, 1000 + g)
		var r := Bot.new(b).play()
		if r.win: wins += 1
		print("game %d: %s in %d turns, lost %s, slain %s, hero %s %s" % [g, "WIN" if r.win else "LOSS", r.turns, r.get("lost"), r.get("slain"), r.get("hero_hp"), r.get("text", "")])
	print("%s diff %.2f: %d/%d wins, %.1fs" % [ch, diff, wins, games, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0)
