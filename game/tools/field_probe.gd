extends SceneTree
## Plays single battles with the bot: every field from both ends, every pair of powers and all three purses in turn.
## godot --headless --path . -s tools/field_probe.gd -- <diff 0.8|1.0|1.25> [how many, default 40] [the first, default 0]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var diff := float(a[0])
	var n := int(a[1]) if a.size() > 1 else 40
	var from := int(a[2]) if a.size() > 2 else 0
	var won := 0
	var turns := []
	for i in range(from, from + n):
		var b := FieldBattle.create(setup(i, diff))
		seed(i)
		var r := Bot.new(b).play(40)
		won += int(r.win)
		turns.append(r.turns)
		var c: Dictionary = b.scenario.cfg()
		print("FIELD %d %s %s%d %s v %s %d: %s in %d" % [i, diff, c.field, c.end, c.pfac, c.foe, c.purse, "stalled" if r.stall else "won" if r.win else "lost", r.turns])
	turns.sort()
	print("FIELD at %s: won %d of %d, median %d turns, longest %d" % [diff, won, n, turns[n / 2], turns[-1]])
	quit()

static func setup(i: int, diff: float) -> Dictionary:
	var P: Array = War.POWERS
	var c := {"field": FieldBattle.FIELDS.keys()[i % 5], "end": (i / 5) % 2, "pfac": P[i % 4], "foe": P[(i + 1 + (i / 4) % 3) % 4], "purse": FieldBattle.PURSES[i % 3][0],
		"tod": "day", "wx": "clear", "diff": diff, "seed": 40 + i}
	c.army = FieldBattle.buy(c.pfac, c.purse, 41 + i)
	return c
