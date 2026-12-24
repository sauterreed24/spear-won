extends SceneTree
## One story battle many times over, from camps made by taking every earlier battle as won. For tuning: it's quicker than
## a whole story and every battle gets as many games as the next. Its lines read like story_probe's.
## godot --headless --path . -s tools/battle_probe.gd -- <battle key> <diff> <games> [first seed] [both]
## both: play each battle twice, once with a bot that goes for the hinge and once with one that takes no notice of it.
## KEEP: a folder to keep the camps in, so two versions of the rules can be tried with the same armies.
## tools/godot/battle_probe.sh runs all eight.

const Camps := preload("res://tools/plan_probe.gd")
const Story := preload("res://tools/story_probe.gd")
const CAMPS := 4             ## different armies to fight it with

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var key: String = a[0]
	var diff := float(a[1])
	var first := int(a[3]) if a.size() > 3 else 100
	var both := a.size() > 4 and a[4] == "both"
	var keep := OS.get_environment("KEEP")
	for i in int(a[2]):
		var at := "%s/%s-%d.json" % [keep, key, i % CAMPS]
		var kept := ""
		if keep != "" and FileAccess.file_exists(at): kept = FileAccess.get_file_as_string(at)
		else:
			kept = Camps.camp_at(key, diff, 7 + i % CAMPS).to_json()
			if keep != "": FileAccess.open(at, FileAccess.WRITE).store_string(kept)
		for hinges: bool in [true, false] if both else [true]:
			seed(first + i)
			var b := Chapters.make(key).build(Campaign.from_json(kept), diff, first + i)
			var bot := Bot.new(b)
			bot.hinges = hinges
			var o := Story.play(b, bot)
			o.merge({"key": key, "diff": diff, "seed": (first + i) * 10 + 1, "try": 1})
			if both: o.hinges = hinges
			print("STORY ", JSON.stringify(o))
	quit()
