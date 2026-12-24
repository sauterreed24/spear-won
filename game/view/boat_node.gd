class_name BoatNode
extends Node3D
## The boat with the sixth company in it (Feint): a transport's hull under oars, men standing in it, riding the swell
## outside the line of beached ships until it's told to come in. It stays on the sand afterwards.

const S := 0.62               ## the hull of a transport, made to carry one company
const HALF := 7.4 * S
const DRAFT := 1.3 * S
const OUT := 18.1             ## the row of the map it waits on, out past the ships that are beached already
const OARS := 5
const MEN := 11

var v: BattleView
var pulling := 0.0            ## how hard they're rowing, 0 to 1
var crew: Array[Dictionary] = []      ## {h, off, yaw, scl}, in the hull's own measure
var _hull: Node3D
var _oars: MultiMesh
var _p := Vector2.ZERO
var _yaw := PI * 0.5          ## 0 is toward +x; this is bow to the shore
var _t := 0.0
var _beat := 0.0

func _init(view: BattleView) -> void: v = view

func _ready() -> void:
	name = "Boat"
	_hull = Node3D.new()
	_hull.scale = Vector3.ONE * S
	add_child(_hull)
	var mi := MeshInstance3D.new()
	mi.mesh = Structures.mesh("ship_cargo")
	mi.material_override = v.fleet._hull_mat
	_hull.add_child(mi)
	_oars = MultiMesh.new()
	_oars.transform_format = MultiMesh.TRANSFORM_3D
	_oars.mesh = Structures.mesh("oar")
	_oars.instance_count = OARS * 2
	var om := MultiMeshInstance3D.new()
	om.multimesh = _oars
	om.material_override = v.fleet._hull_mat
	om.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull.add_child(om)
	var r := RandomNumberGenerator.new()
	r.seed = 61
	for i in MEN:
		var last := i == MEN - 1
		# two files in the waist and the bow, and one man aft of the cabin with the steering oars
		var off := Vector3(-6.45, 2.95, 0) if last else Vector3(4.6 - (i / 2) * 1.62, 2.25 if i / 2 < 4 else 2.35, (0.92 if i % 2 else -0.92) * (0.72 if i < 2 else 1.0)) + Vector3(r.randf_range(-0.16, 0.16), 0, r.randf_range(-0.1, 0.1))
		var h := v.crowd.add("hoplite_mac", UnitNode.CLOTH.mac, r.randf(), 90061)
		v.crowd.play(h, "idle", 0.0, r.randf() * 3.0)
		crew.append({"h": h, "off": off, "yaw": -PI * 0.5 + r.randf_range(-0.3, 0.3), "scl": r.randf_range(0.94, 0.99)})
	_settle()

static func column(col: float) -> float: return col * HexMap.HW
static func wait_z() -> float: return OUT * HexMap.HR * 1.5

## lying off this column, bow to the shore
func lie(col: float) -> void:
	_p = Vector2(column(col), wait_z())
	_yaw = PI * 0.5
	pulling = 0.0
	_settle()

## where between the ships already on the sand there's room to come in, nearest to `x`
func gap(x: float) -> float:
	var hulls: Array = v.fleet.ships.filter(func(n: Node3D) -> bool: return n.position.z < wait_z() - 4.0).map(func(n: Node3D) -> float: return n.position.x)
	var best := x
	var bd := 1e9
	for i in 121:
		var q := x + (i - 60) * 0.4
		if hulls.any(func(h: float) -> bool: return absf(h - q) < 4.7): continue
		if absf(q - x) < bd: bd = absf(q - x); best = q
	return best

## how far in it can run before the bow is on dry sand
func beach_z(x: float) -> float:
	var z := wait_z()
	while z > 20.0 and v.field.height_at(x, z - HALF * 0.9) < Field.WATER_Y + 0.25: z -= 0.25
	return z

func aground(x: float) -> void:
	_p = Vector2(x, beach_z(x))
	_yaw = PI * 0.5
	pulling = 0.0
	_settle()

func set_out(p: Vector2, yaw: float) -> void:
	_p = p; _yaw = yaw
	_settle()

func bow() -> Vector3: return global_transform * Vector3(HALF * 0.8, 0.6, 0)

func empty() -> void:
	for m in crew: v.crowd.remove(int(m.h))
	crew.clear()

func _exit_tree() -> void:
	if is_instance_valid(v) and is_instance_valid(v.crowd): empty()

func _keel(p: Vector2) -> float: return maxf(v.field.height_at(p.x, p.y) - 0.1, Field.WATER_Y - DRAFT)

func _settle() -> void:
	if not is_inside_tree(): return
	var f := Vector2(cos(_yaw), -sin(_yaw))
	var l := HALF * 0.72
	var a := _keel(_p + f * l); var z := _keel(_p - f * l)
	var float_ := maxf(a, z) <= Field.WATER_Y - DRAFT + 0.02
	var bas := Basis(Vector3.UP, _yaw) * Basis(Vector3.BACK, atan2(a - z, l * 2.0))
	var up := 0.0
	if float_:
		bas = bas * Basis.from_euler(Vector3(sin(_t * 0.9) * 0.05, 0, sin(_t * 0.7 + 1.0) * 0.02 + pulling * 0.02 * sin(_beat * 2.0)))
		up = sin(_t * 0.8) * 0.06
	transform = Transform3D(bas, Vector3(_p.x, (a + z) * 0.5 + up, _p.y))
	# in the water on the pull, clear of it on the way back; at rest they trail
	for k in OARS:
		var x := lerpf(-2.6, 4.2, k / float(OARS - 1))
		var a0 := _beat - k * 0.05
		var sweep := sin(a0) * 0.5 * pulling
		var dip := -0.4 + cos(a0) * 0.16 * pulling
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			_oars.set_instance_transform(k * 2 + s, Transform3D(Basis(Vector3.UP, (0.0 if s == 0 else PI) + sweep * side) * Basis(Vector3.RIGHT, -dip), Vector3(x, 2.85, 2.35 * side)))
	for m in crew:
		v.crowd.place(int(m.h), Transform3D((global_transform.basis.orthonormalized() * Basis(Vector3.UP, m.yaw)).scaled(Vector3.ONE * float(m.scl)), _hull.global_transform * (m.off as Vector3)))

func _process(d: float) -> void:
	_t += d
	_beat += d * v.spd * TAU / 0.8 * (1.0 if pulling > 0.0 else 0.0)
	_settle()
