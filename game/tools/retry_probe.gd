extends SceneTree
## One story battle fought by the armies that came to it in whole stories (story_probe.gd with CAMPS set), up to `tries`
## times each as a player would. Its lines read like story_probe's.
## PIECES=0: a bot that leaves the chapter's own set piece alone (at Lilybaeum, sends nobody up the wall).
## SHIFT: a number added to the seeds, for a second look with the same armies.
## godot --headless --path . -s tools/retry_probe.gd -- <battle key> <diff> <tries> <kept camp> [...]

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
			var b := Chapters.make(a[0]).build(c, float(a[1]), s)
			var bot := Bot.new(b)
			bot.pieces = OS.get_environment("PIECES") != "0"
			var o := Story.play(b, bot)
			o.merge({"key": a[0], "diff": float(a[1]), "seed": s, "try": attempt + 1})
			if b.won:
				# (the campaign goes no further than this, so it's only to see who the king would name)
				b.scenario.choose(0)
				o.shout = Rivals.judge(c, b, Rivals.bot_shout(c, b))
			print("STORY ", JSON.stringify(o))
			if b.won: break
			var id: String = c.chapter_meta().id
			c.data.fails[id] = int(c.data.fails.get(id, 0)) + 1
			c = Campaign.from_json(c.to_json())
	quit()
