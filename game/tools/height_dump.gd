extends SceneTree
## Prints the baked ground height at each hex centre of a test map (tools/arch_scene.gd), for terrain work.
## godot --headless --path game -s res://tools/height_dump.gd -- <map>

const ArchScene := preload("res://tools/arch_scene.gd")

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var which: String = OS.get_cmdline_user_args()[0]
	var camp := Campaign.create()
	camp.data.ch = int(ArchScene.MAPS[which].ch)
	var sc := ArchScene.new()
	sc.which = which
	var b := sc.build(camp, 1.0, 7)
	var f := Field.new()
	root.add_child(f)
	f.build(b.map, "day")
	for r in b.map.rows:
		var line := ""
		for c in b.map.cols:
			var cell: Cell = b.map.at(c, r)
			line += "%s%5.1f " % [cell.t.substr(0, 1), f.stand_h(cell)]
		print(line)
	quit(0)
