extends Node
## The king's spear and the king's charge, shot or filmed on the real battlefields. Run with --fixed-fps so that a slow
## renderer still plays them in even steps:
## xvfb-run godot --path game --rendering-driver opengl3 --fixed-fps 30 --resolution 1366x768 res://tools/king_show.tscn -- <out_dir> <what>
##   spear <chapter> <distance> ...              the spear standing in each of its three states at those distances
##   throw <chapter>                             the throw, a frame every tenth of a second
##   charge <chapter> <companies> [every] [last] [fast] the charge through so many companies; a frame kept every n-th
##                                               (chapter "drill": an empty field, quick to make)
##   fallen <chapter> [every]                    the riderless horse
##   king <chapter> <distance> ...               him and his Companions, from in front and from behind
##   hand                                        what he sees of his own hand at the end
## Frames are named f0000.jpg and on, for ffmpeg.

var v: BattleView
var out := ""
var _keep := 0
var _n := 0

func _ready() -> void: _run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	FieldPrompts.enabled = false
	var a := OS.get_cmdline_user_args()
	out = a[0]
	if OS.has_environment("LEVEL"): Quality.level = int(OS.get_environment("LEVEL"))
	match a[1]:
		"spear": await _spear(a)
		"throw": await _throw(a)
		"charge": await _charge(a)
		"fallen": await _fallen(a)
		"hand": await _hand()
		"king": await _king(a)
	print("CAPTURE DONE")
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("saved ", name)

func _put(bt: Battle, t: String, side: String, c: int, r: int, o := {}) -> Unit:
	var h := bt.map.at(c, r)
	return bt.mk_unit(t, side, h.q, h.r, o)

func _drill() -> Battle:
	var bt := Battle.new()
	var rows := PackedStringArray()
	for i in 9: rows.append("...............")
	bt.map = HexMap.parse(rows)
	bt.mode = "drill"
	bt.auto = true
	_put(bt, "hero", "A", 1, 5, {"hero": true, "name": "Menon"})
	_put(bt, "hypaspist", "A", 2, 2)
	_put(bt, "phalanx", "A", 2, 6)
	_put(bt, "hypaspist", "A", 3, 7)
	_put(bt, "king", "A", 1, 3, {"king": true, "name": "Alexander", "fac": "mac"})
	_put(bt, "libyan", "B", 9, 1)
	_put(bt, "hoplite", "B", 9, 7)
	_put(bt, "libyan", "B", 10, 2)
	_put(bt, "iberian", "B", 10, 6)
	bt.king = {"left": 7, "used": false, "dead": false, "how": ""}
	bt.cp = 3; bt.phase = "player"
	bt.take_events()
	return bt

func _open(key: String) -> Battle:
	if key == "drill": return _drill()
	var camp := Campaign.create()
	camp.data.ch = {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8}[key]
	var bt := Chapters.make(key).build(camp, 1.0, 11)
	bt.take_events()
	return bt

func _show(bt: Battle) -> void:
	v = BattleView.new()
	add_child(v)
	v.setup(bt, null)

func _film(every: int) -> void:
	_keep = every
	var i := 0
	while _keep > 0:
		await RenderingServer.frame_post_draw
		if i % every == 0:
			get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, _n], 0.9)
			_n += 1
		i += 1

func _aim(p: Vector3, dist: float, yaw: float) -> void:
	v.rig.look_at_point(p, dist)
	v.rig._goal_yaw = deg_to_rad(yaw)
	v.rig.snap()

func _spear(a: PackedStringArray) -> void:
	var bt := _open(a[2])
	_show(bt)
	v.hud.visible = false
	var at := v.field.cell_pos(KingSpear.pick(bt))
	var s := SpearNode.make()
	v.add_child(s)
	s.stand(at)
	for side in ["", "A", "B"]:
		s.set_own(side)
		await _frames(14)
		for d in a.slice(3):
			_aim(at, float(d), 15)
			await _frames(5)
			await _shot("spear-%s-%s-%s" % [a[2], side if side != "" else "0", d])

func _throw(a: PackedStringArray) -> void:
	var bt := _open(a[2])
	_show(bt)
	v.hud.visible = false
	var h := bt.hero_of("A")
	var from := v.field.cell_pos(bt.hex_of(h))
	var at := v.field.cell_pos(KingSpear.pick(bt))
	var s := SpearNode.make()
	v.add_child(s)
	_aim((from + at) * 0.5, 26, 40)
	await _frames(5)
	_film(3)
	await s.fly(from + Vector3(0, 2, 0), at, 1.1)
	await _frames(20)
	s.set_own("A")
	await _frames(30)
	_keep = 0

## the king at one end of an open row with `n` companies standing in it, one of ours among them if there's room
func _charge(a: PackedStringArray) -> void:
	var bt := _open(a[2])
	var n := int(a[3])
	var last := "last" in a
	var k := King.unit(bt)
	var foes: Array = bt.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "")
	var best: Array[Cell] = []
	var from: Cell = null
	for c in bt.map.cells:
		if c.edge or c.cost() >= 4 or bt.unit_at(c): continue
		for dir in 6:
			var line: Array[Cell] = []
			var x := c
			for i in 6:
				x = King._next(bt, x, dir)
				if x == null or x.edge or not DB.is_open(x.t) or bt.unit_at(x): break
				line.append(x)
			if line.size() > best.size(): best = line; from = c
	bt.place_unit(k, from)
	var mine: Array = bt.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king)
	if n < 4 and best.size() > 5: bt.place_unit(mine[0], best[0])
	for i in n: bt.place_unit(foes[i], best[i + (1 if n < 4 and best.size() > 5 else 0)]); foes[i].facing = HexMap.dir_to(best[0], from)
	k.facing = HexMap.dir_to(from, best[0])
	bt.auto = true
	if a[2] != "drill": bt.start()
	if last: bt.king.left = 0
	bt.take_events()
	var to: Cell = best[best.size() - 1]
	if best.size() > n + 2: to = best[n + 1]
	_show(bt)
	v.hud.auto = false
	if last: KingCharge.stand_in = {"eighth_after": [{"c": "alexander", "t": "Did we go all the way through?"}, {"c": "menon", "t": "All the way, Basileus. They're running."}]}
	v.view_lines(true)
	print("charge from ", from.i, " to ", to.i, " hits ", n)
	assert(King.charge(bt, to), "no charge")
	var evs := bt.take_events()
	var at := -1; var done := -1
	for i in evs.size():
		if evs[i].e == "king_charge": at = i
		if evs[i].e == "king_done": done = i
	await _frames(10)
	_film(int(a[4]) if a.size() > 4 else 2)
	if last:
		get_tree().create_timer(0.1).timeout.connect(_talk)
	if "fast" in a: get_tree().create_timer(0.8).timeout.connect(func() -> void:
		var ev := InputEventKey.new(); ev.pressed = true; ev.keycode = KEY_SPACE
		Input.parse_input_event(ev))
	var t0 := Engine.get_process_frames()
	await KingCharge.play(v, evs[at], evs.slice(at + 1, done + 1))
	print("T took ", Engine.get_process_frames() - t0, " frames")
	await v.play(evs.slice(done + 1))
	await _frames(20)
	_keep = 0

## click the talk along
func _talk() -> void:
	while is_inside_tree() and v:
		await _frames(66)
		if v.hud.dialogue_open(): v.hud._next_line()

func _fallen(a: PackedStringArray) -> void:
	var bt := _open(a[2])
	if a[2] != "drill": bt.start()
	bt.take_events()
	_show(bt)
	v.view_lines(true)
	bt.die(King.unit(bt), null)
	await _frames(10)
	_film(int(a[3]) if a.size() > 3 else 2)
	for e in bt.take_events():
		if e.e == "king_dead": await KingCharge.fallen(v, e)
		elif e.e == "die": await v._play_one(e)
	await _frames(20)
	_keep = 0

func _hand() -> void:
	await _show(_drill())
	var u: Unit
	for x in v.b.units: if x.king: u = x
	var n: UnitNode = v.nodes[u.id]
	var m: Dictionary = n.men[0]
	v.set_process(false); v.rig.set_process(false)
	var cam := v.rig.cam
	var p := n.man_pos(m)
	var ahead := -(n.body.global_basis * Basis(Vector3.UP, float(m.yaw))).z.normalized()
	n.crowd.play(m.h, "ride", 0.0, 0.0, 0.5)
	cam.near = 0.1; cam.v_offset = 0.0
	v.add_child(KingCharge.reins(p, ahead))
	await _frames(4)
	cam.global_transform = KingCharge.hand_view(p, ahead)
	cam.fov = KingCharge.HAND_FOV
	await _frames(2)
	await _shot("hand")

func _king(a: PackedStringArray) -> void:
	await _show(_open(a[2]))
	for x in v.b.units:
		if not x.king: continue
		var n: UnitNode = v.nodes[x.id]
		for d in a.slice(3):
			for yaw: float in [20.0, 200.0]:
				_aim(n.position, float(d), yaw)
				await _frames(6)
				await _shot("king-%s-%s-%d" % [a[2], d, int(yaw)])
