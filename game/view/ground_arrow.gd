class_name GroundArrow
extends MeshInstance3D
## A road drawn on the ground: arrowheads one behind another between two thin lines, lying over the rise and fall of it.
## It shows where something is going to go, whoever's order it is: the wagon's lane, the guard on his way to the boat, a
## chariot that will run through.

const STEP := 1.15           ## metres from one arrowhead to the next
const RED := Color(1.0, 0.3, 0.16, 0.85)
const GOLD := Color(1.0, 0.8, 0.34, 0.85)
const PALE := Color(0.97, 0.93, 0.8, 0.92)

static var _mat: StandardMaterial3D

static func paint() -> StandardMaterial3D:
	if _mat: return _mat
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.render_priority = 6       # over the blue and the red of the hexes
	# what lies behind trees and men still shows, faintly
	var under := _mat.duplicate() as StandardMaterial3D
	under.no_depth_test = true
	under.render_priority = 5
	under.albedo_color = Color(1, 1, 1, 0.42)
	_mat.next_pass = under
	return _mat

## `pts` in the world; `ground` gives the height at (x, z). `wide` is half the width in metres, `lines` the edges
static func make(pts: Array[Vector3], ground: Callable, col: Color, wide := 0.8, lines := true) -> GroundArrow:
	var out := GroundArrow.new()
	out.material_override = paint()
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var road := Curve3D.new()
	road.bake_interval = 0.4
	road.up_vector_enabled = false
	for p in pts: road.add_point(Vector3(p.x, 0, p.z))
	var whole := road.get_baked_length()
	if whole < 0.5: return out
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a point `s` metres along and `x` to the side
	var at := func(s: float, x: float) -> Vector3:
		var p := road.sample_baked(clampf(s, 0.0, whole))
		var d := road.sample_baked(minf(whole, s + 0.4)) - road.sample_baked(maxf(0.0, s - 0.4))
		d = d.normalized()
		p += Vector3(-d.z, 0, d.x) * x + d * (s - clampf(s, 0.0, whole))
		return Vector3(p.x, float(ground.call(p.x, p.z)) + 0.13, p.z)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, k: float) -> void:
		var tint := Color(col, col.a * k)
		for p: Vector3 in [a, b, c, b, d, c]:
			st.set_color(tint)
			st.add_vertex(p)
	var n := maxi(1, int(whole / STEP))
	for i in n:
		var s := (i + 0.5) * whole / n
		# brighter toward the far end, so it reads as going that way even from high up
		var k := lerpf(0.65, 1.0, (i + 1.0) / n)
		for side: float in [-1.0, 1.0]:
			for j in 3:
				var x0 := wide * 0.74 * j / 3.0
				var x1 := wide * 0.74 * (j + 1) / 3.0
				quad.call(at.call(s + 0.3 - x0 * 0.8, x0 * side), at.call(s + 0.3 - x1 * 0.8, x1 * side), at.call(s - 0.08 - x0 * 0.8, x0 * side), at.call(s - 0.08 - x1 * 0.8, x1 * side), k)
	if lines:
		var m := maxi(2, ceili(whole / 0.8))
		for i in m:
			for j in 4:
				var x0 := wide * (j - 2) * 0.5
				quad.call(at.call(whole * i / m, x0), at.call(whole * i / m, x0 + wide * 0.5), at.call(whole * (i + 1) / m, x0), at.call(whole * (i + 1) / m, x0 + wide * 0.5), 0.2)
			for side: float in [-1.0, 1.0]:
				quad.call(at.call(whole * i / m, wide * side), at.call(whole * i / m, (wide + 0.12) * side), at.call(whole * (i + 1) / m, wide * side), at.call(whole * (i + 1) / m, (wide + 0.12) * side), 0.55)
	out.mesh = st.commit()
	return out
