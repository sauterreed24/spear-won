extends SceneTree
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var b := Chapters.make("beach").build(Campaign.create(), float(args[0]), int(args[1]))
	var bot := Bot.new(b)
	b.auto = true
	b.start()
	while not b.over and b.turn < 30:
		bot.turn()
		if not b.over: b.end_player_turn()
	for c in b.chron: print("T%d %s %s" % [c.t, c.ph, c.txt])
	for e in b.events:
		if e.e in ["hurt", "say", "banner", "end"]: print(e)
	quit(0)
