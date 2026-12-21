extends SceneTree
## Plays one chapter with the bot and prints how it ended, and what is left on the field after a stall.
## godot --headless --path . -s tools/chapter_probe.gd -- <key> <campaign chapter> <seed> [flags,comma]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var key: String = a[0]
	var ch := int(a[1])
	var seed0 := int(a[2])
	var c := Campaign.create()
	for f in (a[3].split(",") if a.size() > 3 else []): c.data.flags[f] = 1
	for i in ch:
		c.data.ch = i; c.bot_camp()
		for r in c.data.roster: r.lvl = mini(5, int(r.lvl) + 1)
	c.data.ch = ch; c.bot_camp()
	var b := Chapters.make(key).build(c, 1.0, seed0)
	var bot := Bot.new(b)
	var r := bot.play(30)
	print("PROBE %s seed %d: %s turns %d duels %d" % [key, seed0, "won" if r.win else "STALL" if r.stall else "lost", r.turns, bot.duels_fought])
	if not r.win:
		for u in b.units:
			if u.alive(): print("  %s %s %s@%d,%d hp %d %s order=%s guard=%d" % [u.side, u.t, u.name, b.hex_of(u).col, b.hex_of(u).row, u.hp, "ROUTED" if u.routed else "", u.order, u.guard])
	quit()
