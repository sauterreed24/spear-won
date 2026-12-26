class_name SeaView
extends Fleet
## War mode's ships: one hull for each company at sea, its course in dots on the water, and a few words over
## it saying who is aboard and where they're making for. BattleView calls show_ships after every change.

const SIZE := 0.36

var _by_id := {}        ## company id -> {node, words, at}
var _course: MultiMeshInstance3D

func begin(f: Field) -> void:
	setup(f, [])
	name = "SeaView"
	_course = MultiMeshInstance3D.new()
	var dot := CylinderMesh.new()
	dot.top_radius = 0.34; dot.bottom_radius = 0.34; dot.height = 0.06
	dot.radial_segments = 10; dot.rings = 1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = dot
	_course.multimesh = mm
	_course.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_course)

func _water(i: int) -> Vector3:
	var w := field.map.world(field.map.cells[i])
	return Vector3(w.x, Field.WATER_Y, w.y)

## put every ship where the rules say it is. `plan` is a voyage the player is weighing up ({path, to}), if any
func show_ships(w: War, sec := 0.0, plan := {}) -> void:
	var here := {}
	var dots: Array = []
	var taken: Array[Vector3] = []
	for s: Dictionary in Sea.ships(w):
		var id := War._i(s.id)
		here[id] = true
		var mine: bool = s.side == "A"
		var col := UIKit.GOLD if mine else Color("#ff9d86")
		var at := Sea.at(s)
		var k := -1
		for j in s.path.size(): if War._i(s.path[j]) == at: k = j
		var ahead := _water(War._i(s.path[mini(k + 1, s.path.size() - 1)])) if k < s.path.size() - 1 else _water(War._i(s.to))
		var p := _water(at)
		var d := (ahead - p).normalized() if ahead.distance_to(p) > 0.1 else Vector3.RIGHT
		# ships close together keep a hull's width apart, and their words one above the other
		var crowd_n := 0
		for tries in 4:
			var near: Array = taken.filter(func(q: Vector3) -> bool: return q.distance_to(p) < 6.0)
			if near.is_empty(): break
			crowd_n = maxi(crowd_n, near.size())
			var off := Vector3(-d.z, 0, d.x) * 4.4
			var c := field.cell_at_world(p.x + off.x, p.z + off.z)
			p += off if c and c.t == "sea" else -off
		taken.append(p)
		var to := Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)).scaled(Vector3.ONE * SIZE), Vector3(p.x, Field.WATER_Y - float(DRAFT.war) * SIZE, p.z))
		if not _by_id.has(id): _launch(id, _water(War._i(s.path[0])), to)
		var o: Dictionary = _by_id[id]
		_sail(o, to, sec)
		var left := War._i(s.left)
		(o.words as Label3D).text = "%s\n%s" % [s.unit.name, "ashore next turn" if left <= 1 else "%d turns out" % left]
		(o.words as Label3D).modulate = col
		(o.words as Label3D).position.y = 11.0 + 9.0 * crowd_n
		for j in range(k + 1, s.path.size()): dots.append([_water(War._i(s.path[j])), Color(col, 0.75)])
		dots.append([field.cell_pos(field.map.cells[War._i(s.to)]) + Vector3(0, 0.25, 0), col])
	for id: int in _by_id.keys():
		if here.has(id): continue
		var o: Dictionary = _by_id[id]
		_by_id.erase(id)
		ships.erase(o.node)
		_rowing.erase(o.node)
		(o.node as Node3D).queue_free()
	if plan.size():
		for i in plan.path: dots.append([_water(War._i(i)), Color(1, 0.9, 0.55, 0.95)])
	var mm := _course.multimesh
	mm.instance_count = dots.size()
	for i in dots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), dots[i][0] + Vector3(0, 0.12, 0)))
		mm.set_instance_color(i, dots[i][1])

func _launch(id: int, from: Vector3, to: Transform3D) -> void:
	_add({"kind": "war", "at": [0, 0], "rig": true})
	var n: Node3D = ships.back()
	var t := to
	t.origin = Vector3(from.x, to.origin.y, from.z)
	n.set_meta("base", t)
	n.set_meta("afloat", true)
	n.set_meta("ph", id * 1.7)
	n.transform = t
	var l := Label3D.new()
	l.font = UIKit.heavy_font
	l.font_size = 40
	l.pixel_size = 0.042
	l.outline_size = 12
	l.outline_modulate = Color(0.08, 0.05, 0.03, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 11.0, 0)
	n.add_child(l)
	_oars(n, true)
	_by_id[id] = {"node": n, "words": l}

func _sail(o: Dictionary, to: Transform3D, sec: float) -> void:
	var n: Node3D = o.node
	var from: Transform3D = n.get_meta("base")
	if sec <= 0.0 or from.origin.distance_to(to.origin) < 0.1:
		n.set_meta("base", to)
		return
	var tw := n.create_tween()      # hers, so it stops if she's sunk or lands before she gets there
	tw.tween_method(func(k: float) -> void: n.set_meta("base", from.interpolate_with(to, k)), 0.0, 1.0, sec).set_trans(Tween.TRANS_SINE)

## where a company's ship is on the map, for the camera
func ship_pos(id: int) -> Vector3:
	return (_by_id[id].node.get_meta("base") as Transform3D).origin if _by_id.has(id) else Vector3.INF

## relief seen off the coast: the ships are drawn already (show_ships), and this goes and looks at them
func sighted(i: int, w: War) -> void:
	var v := get_parent() as BattleView
	show_ships(w)
	Audio.sfx("horn", _water(i), -3.0)
	v.rig.look_at_point(field.cell_pos(field.map.cells[i]), 52.0)
	await v.wait(1.8)
