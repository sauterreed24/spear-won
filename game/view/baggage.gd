class_name Baggage
extends Node3D
## The wagons a broken army leaves behind in War, where its general stood (Fields). Two loaded carts drawn up to go and
## some of the load already on the ground. Whoever has beaten them may march into the hex for what is in it, and it is
## gone when the pursuit is.

var v: BattleView
var whose := "B"
var at: Cell

func _init(view: BattleView, side: String, c: Cell) -> void:
	v = view
	whose = side
	at = c
	name = "Baggage"

func _ready() -> void:
	position = v.field.cell_pos(at)
	# pointing home, the way it would have gone
	var way := _home()
	var side := Vector3(-way.z, 0, way.x)
	for x: Array in [[-0.95, 0.35, 0.10], [1.15, -0.55, -0.22]]:
		var p := position + side * float(x[0]) + way * float(x[1])
		_cart(p, way.rotated(Vector3.UP, float(x[2])))
	var sacks := _part("wagon_spill")
	var p := position + way * 2.05 - side * 0.3
	_set_down(sacks, p, way.rotated(Vector3.UP, 0.7))
	# it stands among houses and trees and is no bigger than a cart is, so it says what it is
	var name_ := v._place_name("Their baggage" if whose == "B" else "Our baggage", UIKit.GOLD if whose == "B" else Color("#ff9d86"), 40)
	name_.reparent(self, false)
	name_.position = Vector3(0, 3.4, 0)

func _part(k: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = WagonNode.part(k)
	mi.material_override = v.fleet._hull_mat
	add_child(mi)
	return mi

func _set_down(n: Node3D, p: Vector3, way: Vector3) -> void:
	var a := p + way; var z := p - way
	a.y = _floor(a); z.y = _floor(z)
	n.position = (a + z) * 0.5 - position
	n.basis = Basis.looking_at(a - z, Vector3.UP)

func _floor(p: Vector3) -> float: return float(v._height.call(p.x, p.z))

func _cart(p: Vector3, way: Vector3) -> void:
	var c := Node3D.new()
	add_child(c)
	_set_down(c, p, way)
	var body := _part("wagon_body")
	body.reparent(c, false)
	for z: float in WagonNode.AXLES:
		for s: float in [-1.0, 1.0]:
			var w := _part("wagon_wheel")
			w.reparent(c, false)
			w.position = Vector3(s * WagonNode.HALF, WagonNode.RADIUS, z)

## towards the nearest town of theirs
func _home() -> Vector3:
	var best := Vector3(0, 0, -1)
	var bd := INF
	for t: Dictionary in (v.b.scenario as War).towns_of(whose):
		var d := v.field.cell_pos(v.b.map.cells[int(t.i)]) - position
		d.y = 0.0
		if d.length() > 1.0 and d.length() < bd: bd = d.length(); best = d.normalized()
	return best

## `fresh`: seen as the men who stood round it run
func come(fresh: bool) -> void:
	if not fresh or DisplayServer.get_name() == "headless": return
	scale = Vector3.ONE * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6: Fx.of(v).dust(position + Vector3(randf_range(-2.0, 2.0), 0.2, randf_range(-2.0, 2.0)), 1.6, 0.5, 1.0, 1.2, 0.0, Vector3.ZERO, 0.6)

func go() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless": queue_free(); return
	for i in 5: Fx.of(v).dust(position + Vector3(randf_range(-2.0, 2.0), 0.2, randf_range(-2.0, 2.0)), 1.4, 0.5, 1.0, 1.2, 0.0, Vector3.ZERO, 0.5)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.02, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func words() -> String:
	var s := "[b]Their baggage[/b]" if whose == "B" else "[b]Our baggage[/b]"
	if whose == "A": return s + "\nLeft where the army broke. They can come for it this turn."
	if WarPursuit.running(v.b) and v.b.scenario.state.chase.k == "baggage": return s + "\nEnd a march here for %s drachmae and one of their officers." % War.dr(WarPursuit.BAGGAGE)
	return s + "\nLeft where their army broke."
