extends SceneTree
## Renders the horses for a close look, one of each coat, both kits:
## godot --path game -s tools/horse_lineup.gd -- <out.png> [clip] [t] [close]
## t is how far through the clip (0..1); "close" frames two horses near the camera instead of six.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://horse_lineup.png"
	var clip: String = args[1] if args.size() > 1 else "idle"
	var at := float(args[2]) if args.size() > 2 else 0.4
	var close := args.size() > 3 and args[3] == "close"
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	var crowd := Crowd.new()
	root.add_child(crowd)
	if not Crowd.has_kit("horse"):
		push_error("no horses: run tools/art/horses.py")
		quit(1)
		return
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#8c7b58"); gm.roughness = 1.0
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
	if close: cam.look_at_from_position(Vector3(0.6, 1.9, 7.2), Vector3(0.6, 1.0, 0))
	else: cam.look_at_from_position(Vector3(0.0, 2.6, 14.0), Vector3(0, 0.9, 0))
	# one horse of each coat: the shader picks the coat from floor(fract(seed * 7 + 0.13) * 6)
	var tints := [Color("#9b2a3a"), Color("#c8a030")]
	crowd.frozen = 9.0
	var n := 2 if close else 6
	for i in n:
		var c := float(i * 3 if close else i)
		var seed := fmod(((c + 0.5) / 6.0 + 0.87) / 7.0, 1.0)
		var kit := "horse" if i % 2 == 0 else "horse_bare"
		var h := crowd.add(kit, tints[i % 2], seed)
		var x := -1.0 + i * 3.0 if close else -6.5 + i * 2.6
		crowd.place(h, Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.35), Vector3(x, 0, -1.5 * i if close else 0.0)))
		crowd.play(h, clip)
	# past the crossfade from idle: whole strides later for a loop
	var length := Crowd.clip_len(clip, "horse")
	var loop: bool = Crowd.sets.horses.meta.clips[clip].loop
	crowd.frozen = 9.0 + length * at + (length * ceilf(0.4 / length) if loop else 0.0)
	for f in 6: await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png(out)
	quit()
