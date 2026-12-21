extends SceneTree
## Every architecture piece in a row under a plain sun, for checking the models and their textures.
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 1600x900 -s res://tools/arch_lineup.gd -- <out.png> [piece,piece,...] [yaw]

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	Structures.mesh("wall_P")
	var names: Array = Structures._meshes.keys()
	if args.size() > 1 and args[1] != "all": names = Array(args[1].split(","))
	var cam_yaw := float(args[2]) if args.size() > 2 else 30.0
	if args.size() > 3: Structures.set_param("debug_view", int(args[3]))
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.65, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	root3.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.5, 0.45, 0.38)
	ground.material_override = gm
	root3.add_child(ground)
	var x := 0.0
	var mat := Structures.material(true)
	var centres: Array[float] = []
	for nm in names:
		var m := Structures.mesh(nm)
		if m == null: continue
		var w := m.get_aabb().size.x
		x += w * 0.5 + 1.5
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true   # the Compatibility renderer multiplies COLOR by the instance colour, so set it
		mm.mesh = m
		mm.instance_count = 1
		var spin := deg_to_rad(float(centres.size() * 90)) if "spin" in args else 0.0
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, spin), Vector3(x - m.get_aabb().get_center().x, 0, 0)))
		mm.set_instance_custom_data(0, Color(1, 1, 1, 0.5))
		mm.set_instance_color(0, Color.WHITE)
		if "single" in args:
			var si := MeshInstance3D.new()
			si.mesh = m
			si.material_override = Structures.material(false)
			si.position = Vector3(x - m.get_aabb().get_center().x, 0, 0)
			root3.add_child(si)
		else:
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			root3.add_child(mi)
		var lab := Label3D.new()
		lab.text = nm
		lab.font_size = 96
		lab.position = Vector3(x, -0.0, 6.0)
		lab.rotation_degrees.x = -60
		root3.add_child(lab)
		centres.append(x)
		x += w * 0.5 + 1.5
	var cam := Camera3D.new()
	cam.fov = 40
	root3.add_child(cam)
	var mid := x * 0.5
	var d := maxf(x * 0.95, 12.0)
	var yaw := deg_to_rad(cam_yaw)
	cam.position = Vector3(mid + sin(yaw) * d * 0.5, d * 0.45, cos(yaw) * d)
	cam.look_at(Vector3(mid, 2.0, 0), Vector3.UP)
	cam.far = 2000
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit(0)
