extends SceneTree
## Plays every story chapter with the bot over many seeds and prints the spread: wins, turns, losses, duels.
## godot --headless --path . -s tools/pace_probe.gd -- [seeds=8] [diff=1.0] [only_key]

const RUNS := [["beach", 0, ""], ["eryxA", 1, "bostarSpared"], ["eryxB", 1, ""], ["halycus", 2, "elyAlly,agaHired"],
	["lily", 3, "bostarSpared,elyAlly,agaHired"], ["landing", 4, "elyAlly,agaHired"], ["tunis", 5, "numidAlly"], ["byrsa", 6, "numidAlly,fleetKept"]]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 8
	var diff := float(a[1]) if a.size() > 1 else 1.0
	var only: String = a[2] if a.size() > 2 else ""
	for run in RUNS:
		if only != "" and run[0] != only: continue
		var wins := 0
		var turns := []
		var lost := []
		var duels := 0
		for s in n:
			var c := Campaign.create()
			for f in str(run[2]).split(",", false): c.data.flags[f] = 1
			for i in int(run[1]):
				c.data.ch = i; c.bot_camp()
				for r in c.data.roster: r.lvl = mini(5, int(r.lvl) + 1)
			c.data.ch = int(run[1]); c.bot_camp()
			var b := Chapters.make(run[0]).build(c, diff, 300 + s)
			var bot := Bot.new(b)
			var r := bot.play(30)
			if r.win: wins += 1
			turns.append(r.turns if r.win else -r.turns)
			lost.append(b.lost)
			duels += bot.duels_fought
		print("PACE %-8s won %d/%d turns %s lost %s duels %d" % [run[0], wins, n, str(turns), str(lost), duels])
	quit()
