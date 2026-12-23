extends SceneTree
## What a story battle's set piece is worth: the same battles from the same camp, once with a bot that uses it and once
## with one that leaves it alone.
## godot --headless --path . -s tools/piece_probe.gd -- <battle key> <diff> <games> [first seed]
## One line of JSON each, starting with PIECE. KEEP=folder keeps the camps, as in plan_probe.gd

const Camps := preload("res://tools/plan_probe.gd")

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var key: String = a[0]
	var diff := float(a[1])
	var n := int(a[2])
	var first := int(a[3]) if a.size() > 3 else 700
	var at := "%s/%s.json" % [OS.get_environment("KEEP"), key]
	var kept := ""
	if FileAccess.file_exists(at): kept = FileAccess.get_file_as_string(at)
	else:
		kept = Camps.camp_at(key, diff, 7).to_json()
		if OS.get_environment("KEEP") != "": FileAccess.open(at, FileAccess.WRITE).store_string(kept)
	for with: bool in [true, false]:
		var out := {"key": key, "diff": diff, "with": with, "n": n, "won": 0, "seen": {}, "lost": 0}
		var turns := []
		for i in n:
			var b := Chapters.make(key).build(Campaign.from_json(kept), diff, first + i)
			var bot := Bot.new(b)
			bot.pieces = with
			b.auto = true
			bot.before()
			b.start()
			while not b.over and b.turn <= 30:
				bot.turn()
				if not b.over: b.end_player_turn()
				for e in b.take_events():
					if e.e in ["boat", "drill", "wagon", "lanes"]:
						var k: String = e.get("what", "shout")
						if k == "rolls": k = "rolls %d" % e.hits.size() + (" over" if e.hits.any(func(x: Dictionary) -> bool: return x.over) else "")
						if k == "row" and not e.id: k = "row, nobody"
						if k == "through" and e.to < 0: k = "no room"
						out.seen[k] = int(out.seen.get(k, 0)) + 1
						if k == "shout": out.seen.riders = int(out.seen.get("riders", 0)) + e.hits.size(); out.seen.ran = int(out.seen.get("ran", 0)) + e.hits.filter(func(x: Dictionary) -> bool: return x.runs).size()
			out.won += int(b.won)
			out.lost += b.lost
			turns.append(b.turn)
		turns.sort()
		out.median = turns[n / 2]
		print("PIECE ", JSON.stringify(out))
	quit()
