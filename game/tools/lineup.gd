extends SceneTree
## Renders every soldier kit in a few clips for a close look: godot --path game -s tools/lineup.gd -- <out.png> [clip] [t]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://lineup.png"
	var clip: String = args[1] if args.size() > 1 else "idle"
	var at := float(args[2]) if args.size() > 2 else 0.4
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	var crowd := Crowd.new()
	root.add_child(crowd)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#b8a47a"); gm.roughness = 1.0
	ground.material_override = gm
	root.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 210, 0); sun.light_energy = 1.4; sun.shadow_enabled = true
	sun.light_color = Color("#ffe0c0")
	root.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("#9fb4c8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("#9aaac0"); env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env
	root.add_child(we)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 30
	cam.look_at_from_position(Vector3(0.0, 1.7, 11.0), Vector3(0, 1.0, 0))
	var kits := ["hero_mac", "hoplite_mac", "hoplite", "pikeman", "swordsman", "skirmisher", "archer", "slinger"]
	if args.size() > 3: kits = Array(args[3].split(","))
	var yaw := float(args[4]) if args.size() > 4 else 0.45
	var tints := [Color("#8a2a3c"), Color("#7a2a4a"), Color("#e6e1d6"), Color("#7a2a4a"), Color("#9e2233"), Color("#7a2a4a"), Color("#7a2a4a"), Color("#9e2233")]
	crowd.frozen = 10.0
	for i in kits.size():
		var h := crowd.add(kits[i], tints[i], float(i) / kits.size() + 0.05)
		crowd.place(h, Transform3D(Basis(Vector3.UP, PI + yaw + (0.0 if i > 0 or args.size() > 3 else 0.9)), Vector3(-7.0 + i * 2.0, 0, 0)))
		crowd.play(h, clip)
	crowd.frozen = 10.0 + Crowd.clip_len(clip) * at
	for f in 6: await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png(out)
	quit()
