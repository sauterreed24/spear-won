extends SceneTree
## Headless: how long the battlefield takes to build.  godot --headless --path game -s res://tools/time_build.gd
func _init() -> void:
	var camp := Campaign.create()
	var sc := Chapters.make("beach")
	var b := sc.build(camp, 1.0, 1)
	var t0 := Time.get_ticks_msec()
	var f := Field.new()
	root.add_child(f)
	f.build(b.map, "dawn")
	print("field built in %d ms" % (Time.get_ticks_msec() - t0))
	quit(0)
