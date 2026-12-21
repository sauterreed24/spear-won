extends Node
## Elephants, chariots and the stone-thrower on the real battlefield, through the battle view (a scene,
## not a -s script, so the Audio and App autoloads are there):
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 1600x900 res://tools/beast_battle.tscn -- <out_dir> [stills|action|stone]
## Writes beasts_field.png (the battle camera over the beast companies), a close look at each kind
## (beasts-elephant, beasts-elephant-african, beasts-chariot, beasts-engine) and action frames: elephants
## rearing and attacking, chariots charging, the engine's release, its stone at the top of its flight and landing.

var v: BattleView

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() else "/tmp"
	var part: String = args[1] if args.size() > 1 else "all"
	var camp := Campaign.create()
	var b := Chapters.make("beach").build(camp, 1.0, 7)
	# clear a patch of open ground in the middle of the field and put the beasts on it
	var centre := b.map.at(9, 7)
	var spots: Array[Cell] = []
	for c: Cell in b.map.cells:
		if c.t in ["water", "sea", "river", "forest", "town", "wall"]: continue
		if b.occ.has(c.i): continue
		spots.append(c)
	spots.sort_custom(func(a: Cell, c: Cell) -> bool:
		return absi(a.col - centre.col) + absi(a.row - centre.row) < absi(c.col - centre.col) + absi(c.row - centre.row))
	var made: Array[Unit] = []
	var want := [["elephant", "B"], ["chariot", "B"], ["elephantM", "A"], ["lithobolos", "A"], ["chariot", "B"]]
	for i in want.size():
		var c: Cell = spots[i * 2]
		made.append(b.mk_unit(str(want[i][0]), str(want[i][1]), c.q, c.r, {"facing": 2 if want[i][1] == "A" else 5}))
	b.take_events()
	v = BattleView.new()
	add_child(v)
	v.setup(b, camp, true)
	v.set_process(false)
	# preview mode slowly orbits the camera; the shots below place it themselves
	v.preview = false
	await _frames(8)
	var mid := Vector3.ZERO
	for u in made: mid += v.nodes[u.id].position
	mid /= made.size()
	if part == "all" or part == "stills":
		_look(mid, 46, deg_to_rad(30))
		await _frames(10)
		await _shot(out + "/beasts_field.png")
	# each kind close up, three-quarters from the front
	var afr: UnitNode = v.nodes[made[0].id]
	var ind: UnitNode = v.nodes[made[2].id]
	var cha: UnitNode = v.nodes[made[4].id]
	var eng: UnitNode = v.nodes[made[3].id]
	var tgt: UnitNode = v.nodes[made[1].id]
	# the engine turns to its target before it shoots
	var dv := tgt.position - eng.position
	eng.body.rotation.y = atan2(dv.x, dv.z) + PI
	await _frames(2)
	for shot: Array in [] if part in ["action", "stone"] else [[ind, "beasts-elephant.png", 0.75, 15.0], [afr, "beasts-elephant-african.png", 1.0, 14.0],
			[cha, "beasts-chariot.png", 1.15, 12.0], [eng, "beasts-engine.png", 1.25, 9.0]]:
		var n: UnitNode = shot[0]
		_look(n.position + Vector3(0, 1.0, 0), float(shot[3]), _facing(n) + float(shot[2]))
		await _frames(6)
		await _shot(out + "/" + str(shot[1]))
	if part == "stills":
		get_tree().quit(0)
		return
	# game time runs slow from here, so the software renderer's long frames still catch the action
	Engine.time_scale = 0.15
	if part != "stone":
		# the African elephants rear and trumpet; the Indian ones gore
		for m: Dictionary in afr.men: (m.rig as BeastRig).play("rear")
		_look(afr.position + Vector3(0, 2.0, 0), 13.0, _facing(afr) + 1.35)
		await _wait(1.15)
		await _shot(out + "/beasts-elephant-rear.png")
		for m: Dictionary in ind.men: (m.rig as BeastRig).play("attack")
		_look(ind.position + Vector3(0, 2.0, 0), 14.0, _facing(ind) + 0.9)
		await _wait(0.7)
		await _shot(out + "/beasts-elephant-attack.png")
		# the chariots charge
		for m: Dictionary in cha.men: (m.rig as BeastRig).move(true, 8.0)
		_look(cha.position + Vector3(0, 1.0, 0), 12.0, _facing(cha) + 1.4)
		await _wait(0.4)
		await _shot(out + "/beasts-chariot-charge.png")
	# the engine shoots at the nearest chariots: the arms snap forward and the stone flies; one car goes over
	_look(eng.position * 0.4 + tgt.position * 0.6 + Vector3(0, 2.0, 0), eng.position.distance_to(tgt.position) * 0.75 + 8.0, _facing(eng) + PI / 2)
	await _frames(4)
	var hp := float(made[1].maxhp) * 0.6
	v._play_one({"e": "strike", "a": made[3].id, "d": made[1].id, "ranged": true, "crit": false, "flank": 0, "dmg": 6, "hp": hp})
	var rock: MeshInstance3D = null
	while rock == null:
		await _frames(1)
		for ch in v.get_children():
			if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is SphereMesh: rock = ch
	await _wait(0.08)
	await _shot(out + "/beasts-engine-release.png")
	var top := rock.position.y
	while is_instance_valid(rock) and rock.position.y >= top - 0.01:
		top = rock.position.y
		await _frames(1)
	await _shot(out + "/beasts-stone.png")
	while is_instance_valid(rock): await _frames(1)
	await _wait(0.25)
	await _shot(out + "/beasts-stone-lands.png")
	_look(tgt.position + Vector3(0, 1.0, 0), 12.0, _facing(tgt) + 1.2)
	await _wait(1.6)
	await _shot(out + "/beasts-chariot-down.png")
	Engine.time_scale = 1.0
	get_tree().quit(0)

## the camera yaw that looks at a company from straight ahead (the rig's offset is (sin yaw, cos yaw))
func _facing(n: UnitNode) -> float:
	var fwd := -n.body.global_transform.basis.z
	if n.beasts: fwd = -(n.men[0].rig as BeastRig).xf.basis.z
	return atan2(fwd.x, fwd.z)

## the rig sets its own pitch from the distance (steep far out, low close in); yaw is in radians
func _look(p: Vector3, dist: float, yaw: float) -> void:
	v.rig._goal_yaw = yaw; v.rig.yaw = yaw
	v.rig.look_at_point(p, dist)
	v.rig.target = v.rig._goal_target; v.rig.dist = v.rig._goal_dist

## wait t seconds of game time (slowed by Engine.time_scale), drawing frames as it goes
func _wait(t: float) -> void:
	var timer := get_tree().create_timer(t)
	while timer.time_left > 0.0: await _frames(1)

func _frames(n: int) -> void:
	for i in n:
		if v and v.rig: RenderingServer.global_shader_parameter_set("focus_pt", v.rig.target)
		await get_tree().process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
