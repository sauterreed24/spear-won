extends SceneTree
## Elephants, chariots and stone-throwers with their crews, for a close look:
## godot --path game -s tools/beast_lineup.gd -- <out.png> <kits> [clip] [t] [view] [yaw] [dist]
## kits: comma-separated (elephant_afr, elephant_ind, chariot, engine, or any soldier or horse kit).
## t: how far through the clip (0..1). view: side, front, three (three-quarter), top (the battle camera).
## Each beast carries the crew the game gives it (see BeastRig in view/beast_rig.gd).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://beasts.png"
	var kits: PackedStringArray = (args[1] if args.size() > 1 else "elephant_afr").split(",")
	var clip: String = args[2] if args.size() > 2 else "idle"
	var at := float(args[3]) if args.size() > 3 else 0.4
	var view: String = args[4] if args.size() > 4 else "three"
	var yaw := float(args[5]) if args.size() > 5 else 0.0
	var dist := float(args[6]) if args.size() > 6 else 1.0
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	var crowd := Crowd.new()
	root.add_child(crowd)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(80, 80)
	ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#a08c64"); gm.roughness = 1.0
	ground.material_override = gm
	root.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 210, 0); sun.light_energy = 1.4; sun.shadow_enabled = true
	sun.light_color = Color("#ffe0c0")
	sun.directional_shadow_max_distance = 60.0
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
	var n := kits.size()
	var gap := 6.5
	var w := (n - 1) * gap
	var tints := {"mac": Color("#7a2a4a"), "car": Color("#9e2233")}
	crowd.frozen = 20.0
	var rigs: Array = []
	for i in n:
		var kit := kits[i]
		var fac := "mac" if kit in ["elephant_ind", "engine"] or kit.ends_with("_mac") else "car"
		var pos := Vector3(-w / 2 + i * gap, 0, 0)
		var xf := Transform3D(Basis(Vector3.UP, PI * 0.5 + yaw), pos)
		var rig := BeastRig.make(crowd, kit, tints[fac], 0.2 + i * 0.27, 0, fac)
		if rig:
			rig.xf = xf
			rig.play(clip, 0.0)
			rigs.append(rig)
		else:
			var h := crowd.add(kit, tints[fac], 0.3 + i * 0.2)
			crowd.place(h, xf)
			crowd.play(h, clip)
	var length := 2.0
	for r: BeastRig in rigs: length = r.clip_len(clip)
	crowd.frozen = 20.0 + length * at
	for r: BeastRig in rigs: r.update(0.0)
	var tall := kits[0].begins_with("elephant")
	var tgt := Vector3(0, 1.8 if tall else 1.0, 0)
	var d := (16.0 + w * 0.9) * dist
	match view:
		"side": cam.look_at_from_position(tgt + Vector3(0, 0.6, d), tgt)
		"front": cam.look_at_from_position(tgt + Vector3(d * 0.75, 0.8, d * 0.3), tgt)
		"top": cam.fov = 40; cam.look_at_from_position(tgt + Vector3(0, d * 1.6, d * 1.35), tgt)
		_: cam.look_at_from_position(tgt + Vector3(d * 0.45, 2.2, d * 0.9), tgt)
	for f in 6: await process_frame
	get_root().get_texture().get_image().save_png(out)
	quit()
