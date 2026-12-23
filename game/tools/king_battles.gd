extends Node
## Every moment of the king's and the spear's in the real chapters, played through the battle screen the way a player
## gets to them, and looked at from the lens as well: a frame where the camera is too near the ground, or inside a
## wall or a tree, is printed. Run with --fixed-fps so that a slow renderer still plays them in even steps:
## xvfb-run -a -s "-screen 0 1366x768x24" godot --path game --rendering-driver opengl3 --fixed-fps 30 --resolution 1366x768 res://tools/king_battles.tscn -- <out> <what> <chapter> [word=value ...]
##   throw                       the throw step, the flight and the first turn (stills, and a film with every=)
##   spear                       won, lost, won back, thrown on
##   charge n=3 by=open          through n companies, on open ground, by=forest or by=wall
##   eighth                      from the warning to the field again
##   out  dead                   struck down and carried off, or cut down
##   every=3                     keep a frame every so many; none for no film
##   teach=1 hurry=1 speed=2 scale=0.6 level=1 quick=1 (no shadows, to look at the camera cheaply)

const TALK := 40                 ## frames a line of talk is left up

var v: BattleView
var b: Battle
var c: Campaign
var out := ""
var o := {"every": 0, "n": 1, "by": "open", "teach": 0, "hurry": 0, "speed": 1.0, "scale": 0.7, "level": -1, "seed": 11, "quick": 0}
var _on := false
var _n := 0
var _i := 0
var _talk := 0
var _bad := 0
var _lens := 99.0
var _trees: Array[Vector3] = []

func _ready() -> void: _run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	var a := OS.get_cmdline_user_args()
	out = a[0]
	for w in a.slice(3):
		var p := w.split("=")
		o[p[0]] = p[1] if p.size() > 1 else "1"
	if int(o.level) >= 0: Quality.level = int(o.level)
	FieldPrompts.path = "user://king-battles-prompts.json"
	FieldPrompts.enabled = int(o.teach) > 0
	FieldPrompts.forget()
	if int(o.teach) > 0:
		for k: String in FieldPrompts.STORY: if not k in ["spear", "king", "throwon"]: FieldPrompts.mark_seen(k)
	await _open(a[2], 0 if a[1] == "eighth" else 1 if a[1] == "dead" else 7)
	if o.has("tell"): _tell()
	match a[1]:
		"throw": await _throw()
		"spear": await _spear()
		"charge", "eighth": await _charge(a[1] == "eighth")
		"out", "dead": await _fall()
	await _after(a[1])
	print("lens never nearer the ground than %.2f, %d bad frames" % [_lens, _bad])
	print("CAPTURE DONE")
	get_tree().quit()

func _open(key: String, charges: int) -> void:
	c = Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	King.of(c).charges = charges
	b = Chapters.make(key).build(c, 1.0, int(o.seed))
	b.take_events()
	v = BattleView.new()
	add_child(v)
	v.setup(b, c)
	get_viewport().scaling_3d_scale = float(o.scale)
	if int(o.quick): v.field.sun.shadow_enabled = false
	for n in v.field.get_children():
		if n is MultiMeshInstance3D and str(n.name).to_lower().begins_with("veg_") and not ("bush" in str(n.name).to_lower() or "grass" in str(n.name).to_lower() or "shrub" in str(n.name).to_lower()):
			for i in n.multimesh.instance_count: _trees.append(n.global_transform * n.multimesh.get_instance_transform(i).origin)
	v.begin([])
	await _until(func() -> bool: return v.drawing and v.field.is_painted)
	await _frames(2)
	RenderingServer.render_loop_enabled = false

func _until(f: Callable) -> void:
	while not f.call(): await get_tree().process_frame

func _tell() -> void:
	while true:
		await get_tree().create_timer(0.35).timeout
		printerr("t ", _i, " at ", Time.get_ticks_msec() / 1000, " busy ", v.busy, " play ", v._playing, " talk ", v.hud.dialogue_open(), " step ", v._step, " modal ", v.hud.modal)

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

## drawing is slow on a machine with no graphics chip, so only the frames that are kept are drawn
var _want := 0
func _drawn() -> void:
	_want += 1
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	_want -= 1
	if _want == 0: RenderingServer.render_loop_enabled = false

func _shot(n: String) -> void:
	if DisplayServer.get_name() == "headless": print("shot ", n); await get_tree().process_frame; return
	await _drawn()
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)

func _hush() -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0

## on every frame: talk goes on by itself, the film is kept, the lens is watched
func _process(_d: float) -> void:
	_i += 1
	if v and v.hud and v.hud.dialogue_open():
		_talk += 1
		if _talk == TALK - 8: _shot("talk-%02d" % _i)
		if _talk >= TALK: _talk = 0; v.hud._next_line()
	if not _on: return
	_watch()
	if int(o.every) > 0 and _i % int(o.every) == 0: _keep()

func _keep() -> void:
	if DisplayServer.get_name() == "headless": return
	var k := _n
	_n += 1
	await _drawn()
	get_viewport().get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, k], 0.92)

func _watch() -> void:
	var cam := v.rig.cam
	var p := cam.global_position + cam.global_basis.y * cam.v_offset
	var up := p.y - maxf(v.field.height_at(p.x, p.z), Field.WATER_Y)
	_lens = minf(_lens, up)
	var why := ""
	if up < 0.5: why = "ground %.2f" % up
	var at := v.field.cell_at_world(p.x, p.z)
	if at and at.t in ["wall", "gate", "town", "temple", "fort"] and up < 7.5: why += " in a %s, %.1f up" % [at.t, up]
	for t in _trees:
		if Vector2(t.x - p.x, t.z - p.z).length() < 0.8 and p.y < t.y + 7.0: why += " in a tree"; break
	if why != "": _bad += 1; print("BAD f%04d: %s" % [_n, why])

func _begin_turn() -> void:
	v._end_turn()
	await _until(func() -> bool: return v.royal.throwing)
	v.royal.go()
	v.spd = 6.0
	await _until(func() -> bool: return not v.busy)
	v.spd = float(o.speed)
	v.rig.snap()
	await _frames(20)

func _throw() -> void:
	v._end_turn()
	await _until(func() -> bool: return v.royal.throwing)
	_on = true
	await _frames(50)
	if int(o.teach) == 0: _hush()
	await _frames(2)
	await _shot("throw-chosen")
	var far: Cell = null
	for i: int in v.royal.zone: if v.royal.zone[i] == 6 and (far == null or v.royal.risk[i] > v.royal.risk[far.i]): far = b.map.cells[i]
	if far:
		_point(far)
		v.royal.hover(far)
		await _frames(4)
		await _shot("throw-far")
	v.royal.aim(v.royal.pick)
	v.hud.hover_tip("")
	v.royal.go()
	await _until(func() -> bool: return not v.busy)
	await _frames(30)
	await _shot("throw-landed")

func _point(h: Cell) -> void:
	Input.warp_mouse(v.rig.cam.unproject_position(v.field.cell_pos(h)) * get_window().size.x / get_viewport().get_visible_rect().size.x)
	await _frames(1)

func _spear() -> void:
	await _begin_turn()
	var at := KingSpear.cell(b)
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return KingSpear.fetches(x))[0]
	var foe: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return KingSpear.fetches(x) and x.boss == "")[0]
	_on = true
	await _shot("spear-nobodys")
	b.place_unit(u, at)
	v._sync()
	KingSpear.on_move(b, u)
	await _show("won", 24)
	b.place_unit(u, b.free_near(b.map.within(at, 2).back()))
	b.place_unit(foe, at)
	v._sync()
	KingSpear.foe_holds(b)
	await _show("lost", 24)
	b.place_unit(foe, b.free_near(b.map.within(at, 3).back()))
	b.place_unit(u, at)
	v._sync()
	KingSpear.on_move(b, u)
	await _show("back", 24)
	await v._select(u)
	await _frames(30)
	_hush()
	await _shot("ours-card")
	await v.royal.start("spear")
	var to: Cell = KingSpear.again_cells(b).back()
	v.royal.aim_hover(to)
	await _point(to)
	await _frames(4)
	await _shot("throw-on-aim")
	await v.royal.aim_tap(to)
	await _frames(20)
	await _shot("thrown-on")

func _show(n: String, after: int) -> void:
	v.play(b.take_events())
	await _frames(after)
	await _shot(n)
	await _until(func() -> bool: return v._playing == 0)
	v._refresh()
	await _frames(12)
	await _shot(n + "-after")

## stand him at one end of a clear row with `n` companies in it, on the kind of ground asked for
func _row(n: int) -> Cell:
	var k := King.unit(b)
	var by := str(o.by)
	var want: Array = {"forest": ["forest"], "wall": ["wall", "gate", "town", "fort", "temple"]}.get(by, [])
	var best: Array[Cell] = []
	var from: Cell = null
	var top := -1e9
	for x in b.map.cells:
		if x.edge or x.cost() >= 4 or not DB.is_open(x.t): continue
		for dir in 6:
			var line: Array[Cell] = []
			var y := x
			for i in n + 2:
				y = King._next(b, y, dir)
				if y == null or y.edge or not DB.is_open(y.t): break
				line.append(y)
			if line.size() < n + 1: continue
			var s := -HexMap.dist(x, k) * 1.0
			for l in line:
				for m in b.map.neighbors(l): if m.t in want: s += 3.0
				if by == "open":
					for m in b.map.within(l, 2): if m.water() or m.edge or absf(v.field.cell_pos(m).y - v.field.cell_pos(l).y) > 1.2 or m.t in ["forest", "wall", "gate", "town", "fort", "temple"]: s -= 1.0
			for w in line + [x]:
				var z := b.unit_at(w)
				if z and z != k: s -= 4.0
			if s > top: top = s; best = line; from = x
	var foes: Array = b.side_units("B").filter(func(z: Unit) -> bool: return z.boss == "" and z.cls != "siege").slice(0, n)
	for w in best + [from]:
		var z := b.unit_at(w)
		if z and z != k and not z in foes: b.place_unit(z, b.free_near(b.hex_of(z)))
	b.place_unit(k, from)
	k.facing = HexMap.dir_to(from, best[0])
	for i in n:
		b.place_unit(foes[i], best[i + (1 if best.size() > n + 1 else 0)])
		foes[i].facing = HexMap.dir_to(best[0], from)
	print("row from ", from.col, ",", from.row, " ", best.map(func(l: Cell) -> String: return l.t))
	return best[n + 1] if best.size() > n + 1 else best[n]

func _charge(last: bool) -> void:
	await _begin_turn()
	var to := _row(int(o.n))
	b.intent = {}
	v._sync()
	var k := King.unit(b)
	v.rig.look_at_point(v.nodes[k.id].position, 46.0)
	v.rig.snap()
	await v._select(k)
	await _frames(20)
	_hush()
	await _shot("king-card")
	if int(o.teach) > 0: return
	await v.royal.start("charge")
	var L: Dictionary = v.royal.line_to(to)
	v.royal.aim_hover(L.to)
	await _point(L.to)
	await _frames(4)
	await _shot("charge-aim")
	await v.royal.aim_tap(L.to)
	await _frames(4)
	await _shot("charge-panel")
	if int(o.hurry): v._hurried = true; v.spd *= 3.0
	_on = true
	var t0 := _i
	await v.royal.ride(L.to)
	print("rode for %d frames" % (_i - t0))
	await _frames(20)

func _fall() -> void:
	await _begin_turn()
	# by a real blow: one of theirs is brought up to him and strikes, and he hasn't much left
	var k := King.unit(b)
	var foe: Unit = b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "" and x.rng.y <= 1 and x.cls != "siege")[0]
	b.place_unit(foe, b.free_near(b.map.neighbors(b.hex_of(k)).filter(func(x: Cell) -> bool: return b.unit_at(x) == null and x.cost() < 4)[0]))
	b.intent = {}
	v._sync()
	k.hp = 6.0
	v.nodes[k.id].set_hp(24.0)
	v.rig.look_at_point(v.nodes[k.id].position, 40.0)
	v.rig.snap()
	await _frames(20)
	b.attack(foe, k)
	if k.alive(): print("BAD he lived: ", k.hp); b.apply_damage(k, 99.0, foe)
	_on = true
	if int(o.hurry): v._hurried = true; v.spd *= 3.0
	var t0 := _i
	await v.play(b.take_events())
	print("fell for %d frames" % (_i - t0))
	v._refresh()
	await _frames(20)

## the turn is still the player's, the save made now opens again, and the next turn comes round
func _after(what: String) -> void:
	_on = false
	if int(o.hurry): v._hurried = false; v.spd = float(o.speed)
	await _frames(30)
	_hush()
	await _shot("after")
	var hud := v.hud
	print("busy ", v.busy, " phase ", b.phase, " over ", b.over, " hud ", hud.modulate.a, " time ", Engine.time_scale, " rig ", v.rig.enabled, " ", v.rig.is_processing(), " fov ", v.rig.cam.fov)
	var d = JSON.parse_string(JSON.stringify({"camp": c.data, "battle": b.to_dict()}))
	var c2 := Campaign.new()
	c2.data = d.camp
	c2.upgrade()
	var b2 := Battle.from_dict(d.battle, c2.data.roster, c2.data.hero)
	if b2.scenario: b2.scenario.camp = c2
	print("save: king ", b2.king == b.king, " spear ", b2.spear == b.spear, " units ", b2.units.filter(func(u: Unit) -> bool: return u.alive()).size() == b.units.filter(func(u: Unit) -> bool: return u.alive()).size(), " hash ", b2.world_hash() == b.world_hash())
	if b.over or b.phase != "player": return
	v.spd = 6.0
	var t := b.turn
	v._end_turn()
	var n := 0
	while (v.busy or b.turn == t) and not b.over and n < 4000: await get_tree().process_frame; n += 1
	print("next turn ", b.turn, " busy ", v.busy, " over ", b.over)
	var w := BattleView.new()
	v.queue_free()
	await _frames(2)
	add_child(w)
	w.setup(b2, c2)
	v = w; b = b2
	w.resume()
	await _frames(40)
	await _shot("reloaded")
