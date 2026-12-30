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
			if not ours: await v._follow(at)
			v.hud.banner("Over the walls", str(t.name), "gold" if ours else "red")
			Audio.sfx("horn")
			var n: UnitNode = v.nodes.get(int(e.id))
			if n: n.anim_cheer()
			for i in 3:
				Audio.sfx("clash%d" % (i + 1), at)
				Fx.burst(v, at + Vector3(randf_range(-2.0, 2.0), 0.5, randf_range(-2.0, 2.0)), "dust", 2.0)
				await v.wait(0.35)
		"spare": if ours: v._pop(at + Vector3(0, 4, 0), "Spared", UIKit.GOLD, 1.2)
		"sack":
			point(-1, "")
			if not ours and not quick: await v._follow(at)
			_burn(int(e.i), true)
			Audio.sfx("collapse", at)
			Audio.sfx("fear_cry", at, -4.0)
			v.hud.banner("%s is burning" % t.name, ("%s drachmae" % War.dr(int(e.gold))) if ours else "%s sacked it" % War.FAC[w.fac_of(e.side)].n, "gold" if ours else "red")
			if not quick: await v.wait(2.2)
		"free":
			v.hud.banner("%s is free" % t.name, "They'll fight for it, and for you" if ours else "%s gave it back to its people" % War.FAC[w.fac_of(e.side)].n, "gold" if ours else "red")
			Audio.sfx("spear_won", at, -4.0)
			if not quick: await v.wait(1.4)
		"out":
			v._pop(at + Vector3(0, 4, 0), "Some of them got out", UIKit.CREAM, 1.1)
			if v.nodes.has(int(e.id)): v._pop((v.nodes[int(e.id)] as UnitNode).position + Vector3(0, 4, 0), v.b.unit_by_id(int(e.id)).name, UIKit.GOLD, 1.3)
			await v.wait(0.5)
		"again": _burn(int(e.i), false)
		"drunk": if v.nodes.has(int(e.id)): v._pop((v.nodes[int(e.id)] as UnitNode).position + Vector3(0, 4.2, 0), "Still drunk", UIKit.CREAM, 1.0)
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
	if hot:
		var list := []
		for k in 18 if Field.quality > 0 else 11:
			var a := deg_to_rad(60 * (k % 6) - 30) + r.randf_range(-0.22, 0.22)
			var p := Vector2(cos(a), sin(a)) * HexMap.HR * r.randf_range(0.68, 0.95)
			list.append([Vector3(p.x, v.field.height_at(at.x + p.x, at.z + p.y) - at.y + r.randf_range(0.5, 2.3), p.y), r.randf_range(1.2, 2.7)])
		root.add_child(Field.flame_mesh(list, 0.14))
		if Field.quality > 0:
			var li := OmniLight3D.new()
			li.light_color = Color(1.0, 0.52, 0.2)
			li.light_energy = 3.0
			li.omni_range = HexMap.HW * 1.6
			li.position.y = 4.0
			root.add_child(li)
	var s := Fleet._smoke(HexMap.HR * 0.8)
	s.lifetime = 11.0 if hot else 8.0
	s.preprocess = 0.0 if v.busy else s.lifetime
	s.amount = (40 if hot else 14) if Field.quality > 0 else (22 if hot else 9)
	s.position.y = 2.4
	s.gravity = Vector3(0.22, 0.12, 0.0)
	s.initial_velocity_min = 2.2; s.initial_velocity_max = 3.2
	s.scale_amount_min = 3.6 if hot else 2.0
	s.scale_amount_max = 7.5 if hot else 4.0
	root.add_child(s)
	return root
