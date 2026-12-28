extends Node
## Companies and fighting on the real battlefields, shot at fixed moments of game time. Run with --fixed-fps
## so a slow renderer still plays the fight in even steps:
## xvfb-run godot --path game --fixed-fps 30 --resolution 1280x720 res://tools/unit_shots.tscn -- <out_dir> <what>
##   look <chapter> <name>:<A|B|mid|x,z>:<distance>:<yaw degrees> ...
##   fight <chapter|drill> <attacker> <defender> <gap in hexes> <time> ...     one exchange, close
##   line <distance> <yaw> <unit> ...       kinds of company side by side on open ground
##   fx <kind> ...                          the effects by name, with the plates' chips and a flash
##   perf <chapter>                         draw calls and triangles at the overview, in the middle and close

var v: BattleView
var out := ""

func _ready() -> void: _run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	FieldPrompts.enabled = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	if OS.has_environment("LEVEL"): Quality.level = int(OS.get_environment("LEVEL"))
	match a[1]:
		"look": await _look(a)
		"fight": await _fight(a)
		"line": await _line(a)
		"fx": await _fx(a)
		"perf": await _perf(a)
	print("CAPTURE DONE")
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("saved ", name)

func _open(key: String) -> void:
	var camp := Campaign.create()
	camp.data.ch = {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8}[key]
	var bt := Chapters.make(key).build(camp, 1.0, 11)
	bt.take_events()
	_view(bt, camp)

func _view(bt: Battle, camp: Campaign) -> void:
	v = BattleView.new()
	add_child(v)
	v.setup(bt, camp)
	v.hud.visible = false

func _drill() -> Battle:
	var bt := Battle.new()
	bt.map = HexMap.parse(PackedStringArray(["...........", "...........", "...........", "...........", "...........", "...........", "..........."]))
	bt.mode = "drill"
	bt.auto = true
	return bt

func _aim(p: Vector3, dist: float, yaw: float) -> void:
	v.rig.look_at_point(p, dist)
	v.rig._goal_yaw = deg_to_rad(yaw)
	v.rig.snap()

func _look(a: PackedStringArray) -> void:
	_open(a[2])
	await _frames(6)
	for s in a.slice(3):
		var q := s.split(":")
		var p := Vector3.ZERO
		if "," in q[1]: p = Vector3(float(q[1].split(",")[0]), 2, float(q[1].split(",")[1]))
		elif q[1] == "mid": p = (v._centre("A") + v._centre("B")) * 0.5
		elif q[1].length() > 1:
			for u in v.b.units: if u.t == q[1] and v.nodes.has(u.id): p = v.nodes[u.id].position; break
		else: p = v._centre(q[1])
		_aim(p, float(q[2]), float(q[3]))
		await _frames(6)
		await _shot(q[0])

func _put(bt: Battle, t: String, side: String, c: int, r: int, o := {}) -> Unit:
	var h := bt.map.at(c, r)
	return bt.mk_unit(t, side, h.q, h.r, o)

func _fight(a: PackedStringArray) -> void:
	var camp := Campaign.create()
	var bt := _drill()
	var gap := int(a[5])
	_put(bt, "hero", "A", 1, 5, {"hero": true, "name": "Menon"})
	_put(bt, "hypaspist", "A", 3, 3)
	_put(bt, "phalanx", "A", 3, 1)
	_put(bt, "libyan", "B", 5 + gap, 3)
	_put(bt, "hoplite", "B", 5 + gap, 1)
	var x: Unit = _put(bt, a[3], "A", 4, 2)
	var d: Unit = _put(bt, a[4], "B", 4 + gap, 2)
	for u in bt.units: u.facing = HexMap.dir_to(u, d) if u.side == "A" else HexMap.dir_to(u, x)
	bt.cp = 3; bt.phase = "player"
	bt.take_events()
	_view(bt, camp)
	var mid: Vector3 = (v.nodes[x.id].position + v.nodes[d.id].position) * 0.5
	_aim(mid, 26 if gap < 2 else 30, 20)
	await _frames(20)
	await _shot("f_before")
	bt.attack(x, d)
	v.play(bt.take_events())
	var t0 := v.crowd.now()
	for t in a.slice(6):
		while v.crowd.now() - t0 < float(t): await get_tree().process_frame
		await _shot("f_" + t)

func _line(a: PackedStringArray) -> void:
	var camp := Campaign.create()
	var bt := _drill()
	var i := 0
	_put(bt, "hero", "A", 0, 6, {"hero": true, "name": "Menon"})
	for t in a.slice(4):
		_put(bt, t, "A" if i % 2 == 0 else "B", 2 + i % 7, 2 + i / 7 * 2, {"facing": 5 if i / 7 % 2 == 0 else 4})
		i += 1
	bt.take_events()
	_view(bt, camp)
	var c := Vector3.ZERO
	for u in bt.units: if u.t != "hero": c += v.nodes[u.id].position / i
	_aim(c, float(a[2]), float(a[3]))
	await _frames(14)
	await _shot("line")

func _fx(a: PackedStringArray) -> void:
	var camp := Campaign.create()
	var bt := _drill()
	_put(bt, "hero", "A", 0, 6, {"hero": true, "name": "Menon"})
	var i := 0
	for s in a.slice(2):
		_put(bt, ["hoplite", "phalanx", "iberian"][i % 3], "A", 2 + i % 4 * 2, 1 + i / 4 * 3)
		i += 1
	bt.take_events()
	_view(bt, camp)
	var c := Vector3.ZERO
	for u in bt.units: if u.t != "hero": c += v.nodes[u.id].position / i
	_aim(c, 34, 15)
	await _frames(10)
	i = 0
	var tags: Array = [["wall", "ready"], ["pinned", "duped"], ["taunted", "tired"], ["waver"], ["braced"], ["acted"], ["ready"]]
	for u in bt.units:
		if u.t == "hero": continue
		var n: UnitNode = v.nodes[u.id]
		Fx.burst(v, n.position, a[2 + i])
		n.flash(Color(1.0, 0.8, 0.4))
		n.set_morale(1.0 - i * 0.13)
		var t: Array[String] = []
		t.assign(tags[i % 7])
		n.set_status(t)
		n.set_hp(n.maxhp * (1.0 - i * 0.12))
		i += 1
	await _frames(12)
	await _shot("fx_a")
	await _frames(12)
	await _shot("fx_b")

func _perf(a: PackedStringArray) -> void:
	_open(a[2])
	var men := 0
	for id in v.nodes: men += v.nodes[id].men.size()
	print("PERF %s companies=%d figures=%d level=%d" % [a[2], v.nodes.size(), men, Quality.get_level()])
	for d: float in [90.0, 55.0, 28.0]:
		_aim((v._centre("A") * 0.6 + v._centre("B") * 0.4) if d > 30 else v._centre("A"), d, 0)
		await _frames(12)
		var on := _count()
		v.crowd.visible = false
		await _frames(4)
		var off := _count()
		v.crowd.visible = true
		await _frames(2)
		print("PERF dist %d: all draws=%d tris=%d; soldiers draws=%d tris=%d" % [d, on.x, on.y, on.x - off.x, on.y - off.y])

func _count() -> Vector2i:
	return Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
