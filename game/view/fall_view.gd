class_name FallView
extends Node3D
## Towns that fall in War, as the player sees them (Fall): the walls gone over, the three cards, the fire and the smoke that stands over a burnt town
## for as long as it's burnt, and what is said about it.

const HOT := 2                 ## turns there are flames, and after them only smoke
const BLACK := 0.82

var v: BattleView
var w: War
var _fires := {}               ## cell index -> {node, hot}
var _black := {}               ## cell index -> how black it is
var _shine: Node3D

func _init(view: BattleView) -> void:
	v = view
	w = v.b.scenario as War
	name = "FallView"

# ------------------------------------------------------------------ the order

func actions(u: Unit) -> Array:
	var t := w.town_at(v.b.hex_of(u))
	if t.is_empty() or t.siege.is_empty() or t.siege.side != "A" or u.side != "A": return []
	var no := Fall.cant_carry(w, u)
	var left := War._i(t.siege.left)
	return [["Over the walls", _carry, no == "", no + "." if no != "" else "Take %s now, for about %d men in strength, and not in %d turn%s. %s" % [t.name, Fall.toll(w, u), left, "s" if left > 1 else "",
		"The general is near enough to hold them afterwards." if Fall.held_back(w, u) else "They'll sack it, because the general isn't within %d hexes to stop them." % Fall.NEAR], "wall"]]

func _carry() -> void:
	var u := v.sel
	if u == null or v.busy: return
	v._simple(func() -> void: Fall.carry(w, u))

func teach() -> void:
	if v.prompts == null: return
	if v.b.side_units("A").any(func(u: Unit) -> bool: return Fall.cant_carry(w, u) == "" and w.town_at(v.b.hex_of(u)).size() and w.town_at(v.b.hex_of(u)).siege.size()): v.prompts.ask("walls")

# ------------------------------------------------------------------ the question

func ask() -> void:
	while not Fall.asking(w).is_empty() and not v.b.over:
		var x := Fall.asking(w)
		var at := v.field.cell_pos(v.b.map.cells[int(x.i)])
		v._autosave()
		if not v.hud.auto:
			await v._let_finish(3.0)
			if v.war_ui: v.war_ui.close()
			if v._saved_view.is_empty(): v._saved_view = {"t": v.rig._goal_target, "d": v.rig._goal_dist, "y": v.rig._goal_yaw}
			v.rig.look_at_point(at + Vector3(0, 0, 3.0), 23.0)
			Audio.sfx("camp_taken", at)
			if v.nodes.has(int(x.id)): (v.nodes[int(x.id)] as UnitNode).anim_cheer()
			await v.wait(0.7)
		Fall.answer(w, await FallCards.put(v, x))
		v._refresh()
		await v.play(v.b.take_events())
		v._sync()

## a card is under the pointer: a red light on the town for the torch, its own flag for the rest
func point(i: int, k: String) -> void:
	if is_instance_valid(_shine): _shine.queue_free()
	_shine = null
	if k != "sack": return
	_shine = _burning(i, true)

# ------------------------------------------------------------------ what happens

func play(e: Dictionary) -> bool:
	if e.e != "fall": return false
	var quick := KingCharge.quick(v)
	var ours: bool = e.get("side", "") == "A"
	var at := v.field.cell_pos(v.b.map.cells[int(e.i)]) if e.has("i") else Vector3.ZERO
	var t := w.town_at(v.b.map.cells[int(e.i)]) if e.has("i") else {}
	match str(e.what):
		"walls":
			if quick: return true
			if not ours and not v._on_screen(at): await v._follow(at)
			await WallFilm.play(v, e)
			v.hud.banner("Over the walls", str(t.name), "gold" if ours else "red")
		"spare": if ours: v._pop(at + Vector3(0, 4, 0), "Spared", UIKit.GOLD, 1.2)
		"sack":
			point(-1, "")
			# one of yours gone up in smoke is seen as close as one of his
			var close: bool = not quick and (ours or e.get("was", "") == "A")
			if not close and not quick: await v._follow(at)
			if not close:
				_burn(int(e.i), true)
				Audio.sfx("town_burns", at)
				Audio.sfx("fear_cry", at, -6.0)
			if close: await _film(int(e.i), int(e.id))
			v.hud.banner("%s is burning" % t.name, ("%s drachmae" % War.dr(int(e.gold))) if ours else "%s sacked it" % War.FAC[w.fac_of(e.side)].n, "gold" if ours else "red")
			if not quick: await v.wait(2.2)
		"free":
			v.hud.banner("%s is free" % t.name, "Their own men are back on the wall" if ours else "%s gave it back to its people" % War.FAC[w.fac_of(e.side)].n, "gold" if ours else "red")
			Audio.sfx("spear_won", at, -4.0)
			if not quick and (ours or v._on_screen(at)): await _freed(int(e.i))
			elif not quick: await v.wait(1.0)
		"out":
			v._pop(at + Vector3(0, 4, 0), "Some of them got out", UIKit.CREAM, 1.1)
			if v.nodes.has(int(e.id)): v._pop((v.nodes[int(e.id)] as UnitNode).position + Vector3(0, 4, 0), v.b.unit_by_id(int(e.id)).name, UIKit.GOLD, 1.3)
			await v.wait(0.5)
		"join":
			if v.nodes.has(int(e.id)):
				var m := v.nodes[int(e.id)] as UnitNode
				m.anim_cheer()
				v._pop(m.position + Vector3(0, 4, 0), "%s march with %s" % [v.b.unit_by_id(int(e.id)).name, "you" if ours else "them"], UIKit.GOLD if ours else UIKit.RED, 1.4)
			await v.wait(0.8)
		"again": _burn(int(e.i), false)
		"drunk":
			if v.nodes.has(int(e.id)): v._pop((v.nodes[int(e.id)] as UnitNode).position + Vector3(0, 4.2, 0), "Still drunk", UIKit.CREAM, 1.6)
			if ours: v.hud.say_hint("%s are still drunk and won't take an order until tomorrow" % v.b.unit_by_id(int(e.id)).name); v._hint_until = Time.get_ticks_msec() + 9000
		"name":
			v.hud.say_hint("You were %s on this island. Now you're %s" % [str(e.was).to_lower(), str(e.now).to_lower()])
			v._hint_until = Time.get_ticks_msec() + 12000
		"feared":
			v.hud.banner("They're afraid of you" if ours else "The island is afraid of %s" % w.leader("B"), "Small towns will open their gates. Walled ones won't, and they'll fight harder" if ours else "Small towns will open to them", "gold" if ours else "red")
			await v.wait(1.8)
		"trusted":
			v.hud.banner("They trust you" if ours else "The island trusts %s" % w.leader("B"), "Your envoys get twice as far, and his towns may send for you" if ours else "Their envoys get twice as far", "gold" if ours else "red")
			await v.wait(1.8)
	return true

## the screen catches up with the rules: a save opened, or a turn that has gone by
func sync() -> void:
	for t: Dictionary in w.state.towns:
		var i := War._i(t.i)
		var on := Fall.burnt(w, t)
		if on != _black.has(i): _burn(i, on)
		elif on and _fires.has(i) and _fires[i].hot and v.b.turn - War._i(t.burnt.turn) >= HOT: _burn(i, true)

## the street outside, then the roofs, and then the smoke from high up where the rest of the island can see it
func _film(i: int, id: int) -> void:
	var at := v.field.cell_pos(v.b.map.cells[i])
	var homes := Structures.house_spots(v.field, v.b.map.cells[i])
	var to := at + Vector3(0, 2.6, 0)
	if homes.size():
		to = Vector3.ZERO
		for h in homes: to += h / homes.size()
		to = to.lerp(at, 0.4) + Vector3(0, 2.6, 0)
	var f := PieceFilm.open(v)
	var eye := _find(f, to, homes)
	await f.go_in(eye, to, 0.9, 46.0)
	if not f.on(): return
	Audio.sfx("town_burns")
	Audio.sfx("fear_cry", at, -4.0)
	_burn(i, true)
	if v.nodes.has(id): (v.nodes[id] as UnitNode).anim_cheer()
	f.move(eye.lerp(to, 0.18), to + Vector3(0, 0.8, 0), 2.9)
	await f.rest(2.0)
	if not f.on(): return
	f.jolt(0.3)
	await f.rest(0.9)
	if not f.on(): return
	var back := (eye - to) * Vector3(1, 0, 1)
	f.move(f.ground(to + back * 2.4, 15.0), to + Vector3(0, 6.0, 0), 2.6)
	await f.rest(2.7)
	await f.close(0.9)

## his flag comes down and the men of the place stand in their own street again
func _freed(i: int) -> void:
	var c: Cell = v.b.map.cells[i]
	var u := v.b.unit_at(c)
	var n: UnitNode = v.nodes.get(u.id) if u else null
	if n == null: await v.wait(1.4); return
	var to := n.position + Vector3(0, 1.8, 0)
	var f := PieceFilm.open(v)
	var eye := _find(f, to, [to] as Array[Vector3], n)
	await f.go_in(eye, to, 0.9, 44.0)
	if not f.on(): return
	Audio.sfx("drill_shout", n.position)
	n.anim_cheer()
	# and whoever let them have it back, a moment later
	for h in v.b.map.neighbors(c):
		var o := v.b.unit_at(h)
		if o and v.nodes.has(o.id): get_tree().create_timer(randf_range(0.5, 1.1)).timeout.connect((v.nodes[o.id] as UnitNode).anim_cheer)
	f.move(f.ground(to + (eye - to) * Vector3(1.5, 0, 1.5), 7.0), to + Vector3(0, 1.5, 0), 2.6)
	await f.rest(2.4)
	await f.close(0.8)

## somewhere the houses can be seen from, with no tree across them. Men in front of them are welcome
func _find(f: PieceFilm, to: Vector3, homes: Array[Vector3], who: UnitNode = null) -> Vector3:
	var stone := f._stone_near(to)
	var best := f.ground(to + Vector3(0, 0, 12), 3.0)
	var least := INF
	for i in 24:
		var out := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		for r: float in [11.0, 14.0]: for high: float in [2.2, 3.6, 5.2]:
			var p := f.ground(to + out * r, high)
			var s := (high - 2.2) * 0.15 + f._bad(p, to, false) * 0.4
			for t in f._trees:
				var at := Geometry2D.get_closest_point_to_segment(Vector2(t.x, t.z), Vector2(p.x, p.z), Vector2(to.x, to.z))
				var gap := at.distance_to(Vector2(t.x, t.z))
				if gap < 2.6: s += 1.4 * (1.0 - gap / 3.4)
			# it's about these men, so nobody else's backs are in the way
			if who: for o: UnitNode in v.nodes.values():
				if not is_instance_valid(o) or o == who: continue
				var by := Vector2(o.position.x, o.position.z)
				var gap := by.distance_to(Geometry2D.get_closest_point_to_segment(by, Vector2(p.x, p.z), Vector2(to.x, to.z)))
				if gap < 3.6: s += 2.5 * (1.0 - gap / 5.0)
			for h in homes: if KingCharge._shut(stone, h.lerp(p, 0.3) + Vector3(0, 1.0, 0), p): s += 0.8
			if s < least: least = s; best = p
	return best

# ------------------------------------------------------------------ fire

func _burn(i: int, on: bool) -> void:
	if _fires.has(i):
		if is_instance_valid(_fires[i].node): _fires[i].node.queue_free()
		_fires.erase(i)
	if not on: _black.erase(i); _paint(); return
	var t := w.town_at(v.b.map.cells[i])
	var hot: bool = t.has("burnt") and v.b.turn - War._i(t.burnt.turn) < HOT
	_fires[i] = {"node": _burning(i, hot), "hot": hot}
	if not _black.has(i):
		_black[i] = 0.0
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void: if _black.has(i): _black[i] = k; _paint(), 0.0, BLACK, 0.1 if KingCharge.quick(v) else 2.5)

func _paint() -> void:
	var a: Array[Vector4] = []
	for i: int in _black:
		var p := v.field.cell_pos(v.b.map.cells[i])
		if a.size() < 12: a.append(Vector4(p.x, p.z, HexMap.HR * 1.16, _black[i]))
	var n := a.size()
	while a.size() < 12: a.append(Vector4.ZERO)
	Structures.set_param("ash", a)
	Structures.set_param("n_ash", n)
func _exit_tree() -> void: Structures.set_param("n_ash", 0)

## flames along the roofs while it's hot, and a column of smoke that can be seen from the other side of the island
func _burning(i: int, hot: bool) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var c: Cell = v.b.map.cells[i]
	var at := v.field.cell_pos(c)
	root.position = at
	var r := RandomNumberGenerator.new()
	r.seed = i * 31
	var homes := Structures.house_spots(v.field, c)
	if hot:
		var list := []
		for h in homes:
			for k in 8 if Field.quality > 0 else 6:
				var p := h - at + Vector3(r.randf_range(-1.3, 1.3), 0, r.randf_range(-1.1, 1.1))
				list.append([p + Vector3(0, r.randf_range(1.0, 4.4), 0), r.randf_range(0.9, 2.3)])
		if list.size():
			var fl := Field.flame_mesh(list, 0.1)
			(fl.material_override as ShaderMaterial).set_shader_parameter("intensity", 1.25)
			root.add_child(fl)
		if Field.quality > 0:
			var li := OmniLight3D.new()
			li.light_color = Color(1.0, 0.52, 0.2)
			li.light_energy = 3.0
			li.omni_range = HexMap.HW * 1.6
			li.position.y = 4.0
			root.add_child(li)
	var s := Fleet._smoke(HexMap.HR * 0.75)
	# it goes nearly straight up, black at the foot, and spreads out where the wind has it
	s.lifetime = 14.0 if hot else 9.0
	s.preprocess = 0.0 if v.busy else s.lifetime
	s.amount = (70 if hot else 18) if Field.quality > 0 else (38 if hot else 12)
	s.position.y = 3.0
	s.direction = Vector3(0.12, 1, 0.04)
	s.spread = 7.0
	s.gravity = Vector3(0.2, 0.05, 0.0)
	s.initial_velocity_min = 2.6 if hot else 1.8
	s.initial_velocity_max = 3.8 if hot else 2.4
	s.scale_amount_min = 6.0 if hot else 2.6
	s.scale_amount_max = 11.0 if hot else 5.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.06, 0.45, 1.0])
	var k := 0.85 if hot else 0.5
	g.colors = PackedColorArray([Color(0.3, 0.13, 0.05, 0.0), Color(0.085, 0.07, 0.06, k), Color(0.16, 0.145, 0.135, k * 0.75), Color(0.3, 0.29, 0.28, 0.0)])
	s.color_ramp = g
	root.add_child(s)
	return root
