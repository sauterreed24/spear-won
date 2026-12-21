extends SceneTree
## Captures of the architecture and chapter moods, for art work.
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 1600x900 -s res://tools/arch_shot.gd -- \
##     <out_dir> <map> <quality> <shot> [<shot> ...] [gate=<col>,<row>,<frac>] [perf] [nounits]
## nosee keeps every building whole (no see-through cut round the point the camera looks at).
## map is a key of tools/arch_scene.gd MAPS (lily, eryx, halycus, carthage, beach).
## A shot is name@col,row,dist,pitch,yaw[,height]: the camera looks at the centre of that hex from dist metres,
## pitch degrees above the ground, yaw degrees round from the south (0 looks north up the map).

const ArchScene := preload("res://tools/arch_scene.gd")

var v  # BattleView; untyped so this script compiles before the autoloads exist

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var which: String = args[1]
	Field.quality = int(args[2])
	Quality.level = int(args[2])   # BattleView reads the level from here
	var camp := Campaign.create()
	camp.data.ch = int(ArchScene.MAPS[which].ch)
	var sc := ArchScene.new()
	sc.which = which
	var b := sc.build(camp, 1.0, 7)
	b.take_events()
	v = load("res://view/battle_view.gd").new()
	root.add_child(v)
	var t0 := Time.get_ticks_msec()
	v.setup(b, camp, true)
	print("ARCH build_ms=%d" % (Time.get_ticks_msec() - t0))
	v.set_process(false)
	v.rig.set_process(false)
	if "nounits" in args:
		for n in v.nodes.values(): n.visible = false
	for a in args:
		if a.begins_with("gate="):
			var p := a.substr(5).split(",")
			var c: Cell = b.map.at(int(p[0]), int(p[1]))
			c.gate_hp = roundi(float(c.gate_hp) * float(p[2]))
			Structures.set_gate_state(v.field, c)
	await _frames(6)
	if "perf" in args:
		_cam(b, "perf@10,6,70,54,0".split("@")[1])
		for n in v.nodes.values(): n.visible = false
		await _frames(6)
		var acc := Vector3()
		var t1 := Time.get_ticks_usec()
		for i in 20:
			await process_frame
			acc += Vector3(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		print("ARCHPERF map=%s q=%d draw_calls=%.0f objects=%.0f triangles=%.0f frame_ms=%.1f" % [which, Field.quality, acc.x / 20, acc.y / 20, acc.z / 20, (Time.get_ticks_usec() - t1) / 20000.0])
		var tri := 0
		var n_arch := 0
		for ch in v.field.get_children():
			if ch.name.begins_with("Arch_"): n_arch += 1
			if ch.name.begins_with("Gate_"): n_arch += 4
		print("ARCHPERF architecture_meshes=%d (each one draw, plus its shadow passes)" % n_arch)
		for ch in v.field.get_children():
			if ch is MultiMeshInstance3D and ch.name.begins_with("Arch_"):
				var mm: MultiMesh = ch.multimesh
				var n := 0
				for s in mm.mesh.get_surface_count(): n += mm.mesh.surface_get_array_index_len(s) / 3
				tri += n * mm.instance_count
		print("ARCHPERF architecture_triangles=%d" % tri)
		quit(0)
		return
	for a in args.slice(3):
		if not "@" in a: continue
		var nm := a.split("@")[0]
		_cam(b, a.split("@")[1])
		await _frames(10)
		await _shot("%s/%s.png" % [out, nm])
	quit(0)

func _cam(b: Battle, spec: String) -> void:
	var p := spec.split(",")
	var c: Cell = b.map.at(int(p[0]), int(p[1]))
	var t: Vector3 = v.field.cell_pos(c)
	if p.size() > 5: t.y += float(p[5])
	var dist := float(p[2])
	var pitch := deg_to_rad(float(p[3]))
	var yaw := deg_to_rad(float(p[4]))
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	v.rig.target = t
	v.rig.cam.position = t + off
	v.rig.cam.look_at(t, Vector3.UP)
	# "nosee" turns off the see-through cut, for a clean look at a building itself
	RenderingServer.global_shader_parameter_set("focus_pt", Vector3(0, -2000, 0) if "nosee" in OS.get_cmdline_user_args() else t)

func _frames(n: int) -> void:
	for i in n: await process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
