extends SceneTree
## Riders on their horses for a close look: godot --path game -s tools/rider_lineup.gd -- <out.png> <horse clip> <rider clip> [t] [yaw]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var hclip: String = args[1] if args.size() > 1 else "idle"
	var rclip: String = args[2] if args.size() > 2 else "ride"
	var at := float(args[3]) if args.size() > 3 else 0.4
	var yaw := float(args[4]) if args.size() > 4 else 1.2
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	var crowd := Crowd.new()
	root.add_child(crowd)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#b8a47a"); gm.roughness = 1.0
	ground.material_override = gm
	root.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 210, 0); sun.light_energy = 1.4; sun.shadow_enabled = true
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
	cam.look_at_from_position(Vector3(0.0, 2.4, 17.0), Vector3(0, 1.3, 0))
	var kits := ["cav_mac", "cav", "lcav", "numidian"]
	var tints := [Color("#7a2a4a"), Color("#9e2233"), Color("#7a2a4a"), Color("#c06a28")]
	crowd.frozen = 10.0
	var pairs := []
	for i in kits.size():
		var hh := crowd.add("horse_bare" if kits[i] == "numidian" else "horse", tints[i], 0.15 + i * 0.22)
		var h := crowd.add(kits[i], tints[i], 0.1 + i * 0.2)
		crowd.place(hh, Transform3D(Basis(Vector3.UP, PI + yaw), Vector3(-6.0 + i * 4.0, 0, 0)))
		crowd.play(hh, hclip)
		crowd.play(h, rclip)
		pairs.append([h, hh])
	var t := maxf(Crowd.clip_len(hclip, "horse"), Crowd.clip_len(rclip)) * at
	crowd.frozen = 10.0 + t
	var rp: Array = Crowd.meta.ride_pelvis
	var lift := Vector3(0, 0.1, 0) - Vector3(rp[0], rp[1], rp[2])
	for p in pairs:
		crowd.place(p[0], crowd.transform_of(p[1]) * crowd.seat(p[1]) * Transform3D(Basis(), lift))
	for f in 6: await process_frame
	get_root().get_texture().get_image().save_png(out)
	quit()
