extends SceneTree
## Quick look at the battlefield without the HUD or the turn playback, for environment work.
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 1600x900 -s res://tools/env_shot.gd -- <out_dir> [quality]
## Writes env_wide.png (whole field), env_near.png (close on the beach line), env_low.png (low, toward the sun),
## env_close.png (melee close-up in a wood, to check the trees thin out in front of the fight).

var v_rig: CamRig

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() else "/tmp"
	if args.size() > 1: Field.quality = int(args[1])
	var camp := Campaign.create()
	var b := Chapters.make("beach").build(camp, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	root.add_child(v)
	v.setup(b, camp, true)
	v.set_process(false)
	v_rig = v.rig
	for c in [b.map.at(9, 9), b.map.at(10, 9), b.map.at(8, 8)]:
		v.field.mark(c, "move", "range")
	v.field.mark(b.map.at(9, 8), "target", "range")
	v.field.mark(b.map.at(10, 8), "path", "path")
	if "day" in args:
		v.field.env.free(); v.field.sun.free()
		v.field.tod = "day"
		v.field._build_light()
	if "nofog" in args: v.field.env.environment.fog_enabled = false
	await _frames(8)
	if "perf" in args:
		# the environment alone: hide the companies, then count what's left
		for n in v.nodes.values(): n.visible = false
		for a in args:
			if a.begins_with("hide="):
				for nm in a.substr(5).split(","):
					for ch in v.field.get_children():
						if ch.name.begins_with(nm): ch.visible = false
			if a == "noshadow": v.field.sun.shadow_enabled = false
		await _frames(4)
		var acc := Vector4()
		var t0 := Time.get_ticks_usec()
		for i in 20:
			await process_frame
			acc += Vector4(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), 0)
		var ms := (Time.get_ticks_usec() - t0) / 20000.0
		print("ENVPERF draw_calls=%.0f objects=%.0f triangles=%.0f frame_ms=%.1f" % [acc.x / 20, acc.y / 20, acc.z / 20, ms])
		quit(0)
		return
	await _shot(out + "/env_wide.png")
	v.rig.look_at_point(v.field.cell_pos(b.map.at(9, 9)), 32)
	v.rig.target = v.rig._goal_target; v.rig.dist = v.rig._goal_dist
	await _frames(6)
	await _shot(out + "/env_near.png")
	v.rig.pitch = deg_to_rad(14)
	v.rig._goal_yaw = deg_to_rad(40); v.rig.yaw = v.rig._goal_yaw
	v.rig.look_at_point(v.field.cell_pos(b.map.at(10, 4)), 40)
	v.rig.target = v.rig._goal_target; v.rig.dist = v.rig._goal_dist
	await _frames(6)
	await _shot(out + "/env_low.png")
	# melee close-up into a wood: the trees in front of the fight must thin out
	var wood: Cell = null
	for c in b.map.cells:
		if c.t == "forest" and (wood == null or absi(c.col - 9) + absi(c.row - 6) < absi(wood.col - 9) + absi(wood.row - 6)):
			wood = c
	if wood:
		v.rig.pitch = deg_to_rad(22)
		v.rig._goal_yaw = deg_to_rad(10); v.rig.yaw = v.rig._goal_yaw
		v.rig.look_at_point(v.field.cell_pos(wood), 13)
		v.rig.target = v.rig._goal_target; v.rig.dist = v.rig._goal_dist
		await _frames(6)
		await _shot(out + "/env_close.png")
	quit(0)

func _frames(n: int) -> void:
	for i in n:
		# what the main camera does every frame: tell the tree shaders where the fight is
		if v_rig: RenderingServer.global_shader_parameter_set("focus_pt", v_rig.target)
		await process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
