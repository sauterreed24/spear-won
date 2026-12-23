class_name SpearNode
extends Node3D
## The King's Spear standing on the field. A plain stand-in until the real one is merged: same calls, simple shapes.

var _shaft := MeshInstance3D.new()
var _flag := MeshInstance3D.new()
var _cloth := StandardMaterial3D.new()

static func make() -> SpearNode: return SpearNode.new()

func _init() -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.05; c.bottom_radius = 0.06; c.height = 4.6; c.radial_segments = 6
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#6a4a2c")
	c.material = wood
	_shaft.mesh = c
	_shaft.position.y = 2.1
	add_child(_shaft)
	var p := PrismMesh.new()
	p.size = Vector3(0.7, 1.5, 0.03)
	_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.material = _cloth
	_flag.mesh = p
	_flag.rotation.z = -PI / 2
	_flag.position = Vector3(0.8, 3.7, 0)
	add_child(_flag)
	set_own("")

func stand(at: Vector3) -> void:
	position = at
	rotation = Vector3(0.12, 0.4, 0.05)

func fly(from: Vector3, to: Vector3, secs: float) -> void:
	var up := clampf(from.distance_to(to) * 0.3, 3.0, 9.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		position = from.lerp(to, k) + Vector3(0, sin(k * PI) * up, 0)
		rotation = Vector3(lerpf(-1.1, 1.0, k), atan2(from.x - to.x, from.z - to.z), 0), 0.0, 1.0, secs)
	await tw.finished
	stand(to)

func set_own(side: String) -> void:
	_cloth.albedo_color = {"A": Color("#5a3078"), "B": Color("#a3201f")}.get(side, Color("#d8cba8"))

func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam: scale = Vector3.ONE * clampf(cam.global_position.distance_to(global_position) / 40.0, 0.6, 2.0)
