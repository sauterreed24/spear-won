extends SceneTree
## Several looks at one story field in one run, for ground, light and foliage work.
## xvfb-run godot --path game --resolution 1280x720 -s res://tools/field_shot.gd -- <out> <chapter key> <quality> <shot>...
## A shot is name@x,z,dist,yaw (degrees) or name@all (the whole field) or name@lines (the opening view).
## Extras: marks (a move range, a path and targets round our first company), nounits, bare (no bars),
## e.fog_density=0.002 or s.light_energy=2 (tries a setting on the shots after it),
## tod=<dawn|day|dusk|night>, wx=<weather>, cost (print draw calls and triangles for every shot).

var v  # BattleView; untyped so this script compiles before the autoloads exist

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	Quality.level = int(a[2])
	Field.quality = int(a[2])
	Quality.apply(root)
	var camp := Campaign.create()
	camp.data.ch = {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8}[a[1]]
	var b := Chapters.make(a[1]).build(camp, 1.0, 11)
	b.take_events()
	v = load("res://view/battle_view.gd").new()
	root.add_child(v)
	var t0 := Time.get_ticks_msec()
	v.setup(b, camp, true)
	print("FIELD build_ms=%d" % (Time.get_ticks_msec() - t0))
	if "nounits" in a:
		for n in v.nodes.values(): n.visible = false
	var tod: String = v.field.tod
	var wx: String = v.field.wx
	for s in a:
		if s.begins_with("tod="): tod = s.substr(4)
		if s.begins_with("wx="): wx = s.substr(3)
	if tod != v.field.tod or wx != v.field.wx: v.field.set_mood(tod, wx)
	if "marks" in a: _marks(b)
	for s in a.slice(3):
		# e.<property>=<value> and s.<property>=<value> change the environment or the sun for the shots after
		if s.begins_with("e.") or s.begins_with("s."):
			var o: Object = v.field.env.environment if s[0] == "e" else v.field.sun
			o.set(s.substr(2).split("=")[0], str_to_var(s.split("=")[1]))
		if not "@" in s: continue
		var spec: String = s.split("@")[1]
		if spec == "all": v.rig.frame_all()
		elif spec == "lines":
			v.rig.frame_lines(v._centre("A"), v._centre("B"), 50.0)
			if b.scenario: v.rig._goal_yaw += deg_to_rad(b.scenario.view_turn())
		else:
			var p := spec.split(",")
			var x := float(p[0]); var z := float(p[1])
			v.rig.look_at_point(Vector3(x, maxf(v.field.height_at(x, z), 0.3), z), float(p[2]))
			v.rig._goal_yaw = deg_to_rad(float(p[3]))
		v.rig.snap()
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, s.split("@")[0]], 0.92)
		if "cost" in a:
			var g := func(k: int) -> int: return RenderingServer.get_rendering_info(k)
			print("COST %s draws=%d objects=%d prims=%d tex_mb=%d" % [s, g.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), g.call(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), g.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), int(g.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) >> 20])
	print("CAPTURE DONE")
	quit(0)

func _marks(b: Battle) -> void:
	var u: Unit = b.side_units("A")[0]
	var at: Cell = b.hex_of(u)
	v.field.mark(at, "sel", "sel")
	var reach := {}
	for c in b.map.cells:
		if HexMap.dist(c, at) <= 4 and not (c.t in ["sea", "mount"]) and c.i % 11 != 0: reach[c.i] = true; v.field.mark(c, "move", "range")
	var c := at
	for k in 3:
		for n in b.map.neighbors(c):
			if reach.has(n.i) and HexMap.dist(n, at) == k + 1: c = n; break
		v.field.mark(c, "dest" if k == 2 else "path", "path")
	for n in b.map.neighbors(c):
		if HexMap.dist(n, at) >= 4: v.field.mark(n, "target", "range"); break
	print("MARKS at ", b.map.world(at))
