class_name WagonNode
extends Node3D
## The loaded wagon outside the gate (Wagons): the cart, its four wheels turning over the ground it covers, the two men
## who let it go, and what's left of it at the bottom. Modelled by tools/art/env/build_wagon.py; it goes toward -z.

const GLB := "res://assets/env/structures/wagon.glb"
const RADIUS := 0.62
const AXLES := [-0.95, 1.0]
const HALF := 0.92

static var _parts := {}

var v: BattleView
var lift := 0.0               ## how far off the ground it is, going over something
var wrecked := false
var hands: Array[int] = []    ## the two men beside it
var _wheels: Array[MeshInstance3D] = []
var _tip := 0.0
var _turned := 0.0
var _spill: MeshInstance3D

func _init(view: BattleView) -> void: v = view

static func part(k: String) -> Mesh:
	if _parts.is_empty():
		var root := (load(GLB) as PackedScene).instantiate()
		for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false): _parts[String(n.name)] = n.mesh
		root.free()
	return _parts.get(k)

func _add(k: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = part(k)
	mi.material_override = v.fleet._hull_mat      # like the ships', never thinned out in front of the camera
	add_child(mi)
	return mi

func _ready() -> void:
	name = "Wagon"
	_add("wagon_body")
	for z: float in AXLES:
		for s: float in [-1.0, 1.0]:
			var w := _add("wagon_wheel")
			w.position = Vector3(s * HALF, RADIUS, z)
			_wheels.append(w)
	_spill = _add("wagon_spill")
	_spill.visible = false
	_spill.top_level = true

## standing at `p` with its pole along `way`, pitched to the ground under its axles
func stand(p: Vector3, way: Vector3) -> void:
	var f := Vector3(way.x, 0, way.z).normalized()
	var a := p + f * 1.1; var z := p - f * 1.1
	a.y = float(v._height.call(a.x, a.z)); z.y = float(v._height.call(z.x, z.z))
	var bas := Basis.looking_at(a - z, Vector3.UP)
	# going over: onto its side, about the wheels on the low side
	var over := Basis(Vector3.BACK, _tip * 1.72)
	transform = Transform3D(bas * over, (a + z) * 0.5 + Vector3(0, lift, 0) + bas * (Vector3(-HALF, 0, 0) - over * Vector3(-HALF, 0, 0)) + Vector3(0, sin(_tip * PI * 0.5) * 0.12, 0))

func rolled(metres: float) -> void:
	_turned += metres / RADIUS
	for w in _wheels: w.rotation.x = -_turned

## two of the garrison at the tail of it
func man_it() -> void:
	for s: float in [-1.0, 1.0]:
		var h := v.crowd.add("militia" if Crowd.has_kit("militia") else "hoplite", UnitNode.CLOTH.reb, 0.4 + s * 0.2, 90062)
		var p := transform * Vector3(s * 1.45, 0, 1.75)
		p.y = float(v._height.call(p.x, p.z))
		v.crowd.place(h, Transform3D(Basis(Vector3.UP, transform.basis.get_euler().y + s * 0.5), p))
		v.crowd.play(h, "idle_free", 0.0, 0.7 + s)
		hands.append(h)

func leave() -> void:
	for h in hands: v.crowd.remove(h)
	hands.clear()

## over it goes, and the load out of the front
func crash(p: Vector3, way: Vector3, sec: float) -> void:
	wrecked = true
	var f := Vector3(way.x, 0, way.z).normalized()
	var at := p + f * 1.4
	at.y = float(v._height.call(at.x, at.z))
	_spill.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), at)
	_spill.visible = true
	_spill.scale = Vector3(0.3, 1, 0.3)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(k: float) -> void: _tip = k; stand(p, way), 0.0, 1.0, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_spill, "scale", Vector3.ONE, sec * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _exit_tree() -> void:
	if is_instance_valid(v) and is_instance_valid(v.crowd): leave()
