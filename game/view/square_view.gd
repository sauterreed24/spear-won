class_name SquareView
extends Node3D
## What War writes on the ground and beside the names of the towns. In front of the town where the enemy general is making
## ready lie his stores: under canvas until a company of yours has been near enough to see, and then mules, empty carts,
## hulls on the slips or a gate left open. His road in red once you've named what he's after. Roads that no longer lead
## home in grey. And a town's gift as a small picture by its name, dim while it sleeps.
## Nothing here changes the rules, and it only shows what Scheme.goods, road and rings say the player may know.

const BIG := 1.3                 ## the stores are drawn a little large, like the men seen from up there
const RED := Color("#ff4a30")
const GREY := Color("#8e8b86")
const LINEN := Color("#fff0cc")
const GROUP := 90072

var v: BattleView
var w: War
var _what := ""                  ## the stores standing there now: "base/kind"
var _store: Node3D = null
var _beasts: Array[int] = []
var _road: MeshInstance3D = null
var _road_of := ""
var _dead: MeshInstance3D = null
var _dead_of := ""
var _pics := {}                  ## town cell -> {gift, crown}: what hangs beside its name
var _ways := {}                  ## the road between two towns, as laid, by "a/b"
var _at := -1                    ## the hex the stores lie in
var sign: Sign = null            ## the drawing of them that hangs over the town
static var _mat: StandardMaterial3D
static var _mound: ArrayMesh

static func release() -> void: _mat = null; _mound = null; _cart = null; _coins.clear()

func _init(view: BattleView) -> void:
	v = view
	w = v.b.scenario as War
	name = "SquareView"

## a round drawing with a point under it, over the town where his stores are. His men crowd round them, and from up there
## it's this that says what they are
class Sign extends Control:
	const D := 60.0
	const TALL := 74.0
	var kind := "canvas"
	var hot := false
	func _init() -> void:
		custom_minimum_size = Vector2(D, TALL)
		size = custom_minimum_size
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_entered.connect(func() -> void: hot = true; queue_redraw())
		mouse_exited.connect(func() -> void: hot = false; queue_redraw())
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(D * 0.5 - 9, D - 5), Vector2(D * 0.5 + 9, D - 5), Vector2(D * 0.5, TALL)]), Color("#ff5a3c"))
		draw_texture_rect(PlanTablet.badge(kind), Rect2(0, 0, D, D), false, Color(1.2, 1.15, 1.0) if hot else Color.WHITE)

func _ready() -> void:
	sign = Sign.new()
	sign.visible = false
	v.hud.add_child(sign)
	v.hud.move_child(sign, 0)
	sign.mouse_entered.connect(func() -> void:
		if v.busy: return
		var t := v.war_ui.town_words(_under())
		v.hud.hover_tip(t + base_words(_under(), t != "")))
	sign.mouse_exited.connect(func() -> void: v.hud.hover_tip(""))
	sign.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not v.busy and not v.b.over:
			sign.accept_event()
			v.hud.hover_tip("")
			v._deselect()
			v._war_tap(_under()))
	# one mule nobody sees, so that the first real ones aren't modelled in the middle of a turn
	var h := v.crowd.add("horse_bare", Color.WHITE, 0.4, GROUP)
	v.crowd.place(h, Transform3D(Basis.from_scale(Vector3.ZERO), v.field.cell_pos(w.cell(w.state.towns[0]))))
	for t: Dictionary in w.state.towns: hang(War._i(t.i))
	sync()

## what the drawing hangs over: the thing he has staked everything on, or else the town he is making ready in
func _under() -> Cell: return LastThrow.at(w, "B") if LastThrow.live(w, "B") else _base()

## the town he is making ready in, while there's anything to see there
func _base() -> Cell: return v.b.map.cells[int(_what.get_slice("/", 0))] if _what != "" else null

func _exit_tree() -> void:
	if is_instance_valid(sign): sign.queue_free()
	if is_instance_valid(v) and is_instance_valid(v.crowd): for h in _beasts: v.crowd.remove(h)
	_beasts.clear()

func sync() -> void:
	var g := Scheme.goods(w)
	put(int(g.i), g.kind)
	red_road(_throw_road() if LastThrow.live(w, "B") else Scheme.road(w))
	grey_roads()
	for t: Dictionary in w.state.towns: _tone(War._i(t.i))

# ------------------------------------------------------------------ the last throw

var _throw_key := ""             ## the turn and the places the road below was found for
var _throw_way: Array = []
## the way he is coming. Found once a turn, since it takes a walk over the whole map
func _throw_road() -> Array:
	var c := LastThrow.at(w, "B")
	var key := "%d/%s/%s/%d" % [v.b.turn, v.b.phase, LastThrow.of(w, "B").stage, c.i if c else -1]
	if key != _throw_key: _throw_key = key; _throw_way = LastThrow.road(w, "B")
	return _throw_way

## a ring round what each side has staked everything on: his red, yours gold
func throw_rings() -> Array:
	var out := []
	for side: String in ["B", "A"]:
		var c := LastThrow.at(w, side) if LastThrow.live(w, side) else null
		if c: out.append({"i": c.i, "r": 1, "what": "wants" if side == "B" else "hinge"})
	return out

## it has been called, he has marched, or it's over
func thrown(e: Dictionary) -> void:
	if v.general: v.general.sync()
	else: sync()
	if v.hud.auto: return
	var c := LastThrow.at(w, e.side)
	if c == null or e.what == "off": return
	v.rig.ease_k = 5.0
	if e.side == "B" and e.what == "called" and _throw_road().size() > 1:
		# his army and the place it's coming for, in one picture
		var pts: Array[Vector3] = [v.field.cell_pos(c)]      # (the road can end short of it, where men stand in the way)
		for i: int in _throw_road(): pts.append(v.field.cell_pos(v.b.map.cells[i]))
		v.show_all(pts, 44.0)
		Audio.sfx("horn", v.field.cell_pos(c))
	elif e.what == "out": return
	else: v.rig.look_at_point(v.field.cell_pos(c), 40.0)
	await v.wait(1.2)

# ------------------------------------------------------------------ the stores

func put(i: int, kind: String) -> void:
	var key := "%d/%s" % [i, kind] if kind != "" and i >= 0 else ""
	if key == _what and (_at < 0 or not _taken(v.b.map.cells[_at])): return
	if key != _what: _at = -1
	_what = key
	for h in _beasts: v.crowd.remove(h)
	_beasts.clear()
	if _store: _store.queue_free(); _store = null
	if key != "":
		sign.kind = kind
		sign.queue_redraw()
		_store = Node3D.new()
		add_child(_store)
		var c: Cell = v.b.map.cells[i]
		if kind == "coast" and _slip(c): pass
		else:
			var on := _yard(c)
			_at = on.i if on else -1
			_store.position = v.field.cell_pos(on if on else c)
			_store.rotation.y = 0.0
			_store.visible = on != null          # no room among his own men. The drawing over the town still says it
		if _store.visible: call("_" + kind)

## does somebody stand there, so that the stores would be under their feet?
func _taken(c: Cell) -> bool: return v.b.unit_at(c) != null or c.t == "town"

## the nearest open ground to the town with nobody on it, and of those the one toward the eye
func _yard(c: Cell) -> Cell:
	var best: Cell = null
	var top := -INF
	for n: Cell in v.b.map.within(c, 2):
		if n == c or _taken(n) or n.t in ["sea", "mount", "river", "wall", "fort", "gate"]: continue
		var d := v.field.cell_pos(n) - v.field.cell_pos(c)
		var mark := d.z / HexMap.HW - HexMap.dist(n, c) * 3.0 - (1.5 if n.t in ["forest", "hill", "marsh"] else 0.0)
		if mark > top: top = mark; best = n
	return best

## hulls lie half in the water at the nearest shore, where nobody can stand on them. False when there's no shore near
func _slip(c: Cell) -> bool:
	var best := Vector3.ZERO
	var top := -INF
	for a in 24:
		var d := Vector3(cos(TAU * a / 24.0), 0, sin(TAU * a / 24.0))
		for k in range(4, 13):
			var p := v.field.cell_pos(c) + d * k
			if v.field.height_at(p.x, p.z) > Field.WATER_Y - 0.1: continue
			var on := v.field.cell_at_world(p.x, p.z)
			var open := 0
			for m: float in [2.0, 4.0, 6.0]: if v.field.height_at(p.x + d.x * m, p.z + d.z * m) < Field.WATER_Y - 0.2: open += 1
			var mark := d.z * 2.0 - k * 0.7 + open * 1.5 - (4.0 if on and _taken(on) else 0.0)
			if mark > top: top = mark; best = Vector3(d.x, k, d.z)
			break
	if best == Vector3.ZERO: return false
	_at = -1
	_store.position = v.field.cell_pos(c) + Vector3(best.x, 0, best.z) * (best.y + 0.6)
	_store.rotation.y = atan2(best.x, best.z)
	return true

func _ground(p: Vector3) -> Vector3:
	var q := _store.transform * p
	return Vector3(p.x, maxf(v.field.height_at(q.x, q.z), Field.WATER_Y + 0.05) - _store.position.y, p.z)

func _mesh(m: Mesh, p: Vector3, yaw := 0.0, s := Vector3.ONE, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat if mat else v.fleet._hull_mat
	mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s * BIG), _ground(p))
	_store.add_child(mi)
	return mi

## three heaps roped down under sailcloth
func _canvas() -> void:
	_mesh(mound(), Vector3(-1.75, 0, 0.1), 0.2, Vector3(1.05, 1.15, 0.95), cloth())
	_mesh(mound(), Vector3(0.65, 0, -0.35), 1.3, Vector3(1.25, 1.45, 1.05), cloth())
	_mesh(mound(), Vector3(2.35, 0, 0.55), 2.6, Vector3(0.75, 0.8, 0.8), cloth())

## a string of mules, loaded
func _cut() -> void:
	for k in 5:
		var p := _ground(Vector3(-2.7 + k * 1.35, 0, 0.45 if k % 2 else -0.6))
		var yaw := _store.rotation.y + 0.25 + 0.12 * (k % 3)
		var at := _store.transform * p
		var h := v.crowd.add("horse_bare", [Color("#8d7a66"), Color("#6f5f50"), Color("#9b8c79")][k % 3], [0.12, 0.05, 0.16, 0.26, 0.12][k], GROUP)
		var s := BIG * 0.82
		v.crowd.place(h, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at))
		v.crowd.play(h, "idle", 0.0, k * 0.7)
		_beasts.append(h)
		# a pack on either side and a roll across the top
		var b := Basis(Vector3.UP, yaw - _store.rotation.y)
		for x: float in [-0.42, 0.42]:
			_pack(p + b * Vector3(x, 0.98, 0.05) * s, b, Vector3(0.2, 0.5, 0.36) * s)
		_pack(p + b * Vector3(0, 1.38, 0.05) * s, b, Vector3(0.3, 0.3, 0.34) * s)

func _pack(p: Vector3, b: Basis, s: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mound()
	mi.material_override = cloth()
	mi.transform = Transform3D(b * Basis.from_scale(s), p)
	_store.add_child(mi)

## grain carts with nothing in them, their poles on the ground
func _starve() -> void:
	for k in 3:
		var p := _ground(Vector3(-2.7 + k * 2.7, 0, 0.3 if k == 1 else -0.2))
		var n := Node3D.new()
		_store.add_child(n)
		n.transform = Transform3D(Basis(Vector3.UP, [0.35, -0.1, -0.45][k] + PI) * Basis.from_scale(Vector3.ONE * BIG * 0.74), p)
		var add := func(part: String, at: Vector3) -> void:
			var mi := MeshInstance3D.new()
			mi.mesh = empty_cart() if part == "wagon_body" else WagonNode.part(part)
			mi.material_override = v.fleet._hull_mat
			mi.position = at
			n.add_child(mi)
		add.call("wagon_body", Vector3.ZERO)
		for z: float in WagonNode.AXLES: for x: float in [-1.0, 1.0]: add.call("wagon_wheel", Vector3(x * WagonNode.HALF, WagonNode.RADIUS, z))

## the cart that is let go outside Eryx carries stones. This is the same one without them: whatever lies between its sides
## above the boards is left out
static var _cart: ArrayMesh
static func empty_cart() -> ArrayMesh:
	if _cart: return _cart
	_cart = ArrayMesh.new()
	var from := WagonNode.part("wagon_body")
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var was: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, was.size(), 3):
			var stone := false
			var inside := true
			for k in 3:
				var q := p[was[i + k]]
				if q.y > 0.87: stone = true
				if absf(q.x) > 0.72 or q.z < -1.45: inside = false
			if not (stone and inside): kept.append_array([was[i], was[i + 1], was[i + 2]])
		a[Mesh.ARRAY_INDEX] = kept
		_cart.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _cart

## hulls on the slips
func _coast() -> void:
	for k in 2: _mesh(Structures.mesh("ship_cargo"), Vector3(-1.9 + k * 3.8, -0.15, 0.2), -PI * 0.5 + (0.12 if k else -0.1), Vector3.ONE * 0.36)

## a gate with its doors thrown back and nobody at it
func _bleed() -> void:
	var s := 0.33
	var st := Structures.style_of(v.b.map.cells[int(_what.get_slice("/", 0))])
	var stone := v.fleet._hull_mat          # never thinned out for the men behind it
	_mesh(Structures.mesh("gate_" + st), Vector3(0, -0.1, -0.6), 0.0, Vector3.ONE * s, stone)
	for x: float in [-1.0, 1.0]:
		_mesh(Structures.mesh("door_intact"), Vector3(x * 0.83, 0, 0.32), (-1.9 if x < 0 else PI + 1.9), Vector3(1, 1, 1) * s * 1.05)

## sailcloth: a heap with folds in it, darker toward the ground and where the ropes lie. Six sides of it to a rope
static func mound() -> ArrayMesh:
	if _mound: return _mound
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 7
	var around := 24
	var at := func(r: int, a: int) -> Array:
		var k := float(r) / rings
		var g := TAU * a / around
		var fold := 0.07 * sin(g * 5.0 + 0.6) * k + 0.05 * sin(g * 11.0) * k * k
		var out := (0.2 + 0.8 * pow(k, 0.8)) * (1.0 + fold) if r else 0.0
		var y := (1.0 - pow(k, 2.4)) * 0.92 * (1.0 + 0.1 * sin(g * 2.0 + 1.0))
		var rope := a % 6 == 0 and r > 0 or r == 4
		var c := LINEN * (0.62 + 0.38 * pow(1.0 - k, 0.45)) * (0.9 + fold * 1.6)
		if rope: c = Color("#6b4d30")
		c.a = 1.0
		return [Vector3(cos(g) * out, y + (0.02 if rope else 0.0), sin(g) * out), c]
	for r in rings:
		for a in around:
			for q: Array in [[r, a], [r + 1, a + 1], [r, a + 1], [r, a], [r + 1, a], [r + 1, a + 1]]:
				var x: Array = at.call(q[0], q[1])
				st.set_color(x[1])
				st.set_smooth_group(0)
				st.add_vertex(x[0])
	st.index()
	st.generate_normals()
	_mound = st.commit()
	return _mound

static func cloth() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.95
		# sailcloth lets a little of the day through it, so it doesn't go blue in its own shade
		_mat.emission_enabled = true
		_mat.emission = Color("#6e5a38")
		_mat.emission_energy_multiplier = 0.4
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat

# ------------------------------------------------------------------ roads

func red_road(cells: Array) -> void:
	var key := str(cells)
	if key == _road_of: return
	_road_of = key
	if _road: _road.queue_free(); _road = null
	if cells.size() > 1: _road = _ribbon([_line(cells)], RED, 0.42, true)

## the ground under the road between two towns, found the way War lays one
func _way(a: int, z: int) -> Array:
	var key := "%d/%d" % [a, z]
	if _ways.has(key): return _ways[key]
	var m := v.b.map
	var cost := {a: 0.0}
	var from := {}
	var todo: Array = [a]
	while todo.size():
		var at: int = todo[0]
		for i: int in todo: if cost[i] < cost[at]: at = i
		todo.erase(at)
		if at == z: break
		for n: Cell in m.neighbors(m.cells[at]):
			if n.t in ["mount", "sea"]: continue
			var c: float = cost[at] + (1.0 if n.t in ["road", "town", "ford", "bridge"] else 6.0)
			if c < float(cost.get(n.i, INF)):
				cost[n.i] = c; from[n.i] = at
				if not n.i in todo: todo.append(n.i)
	var out: Array = []
	if from.has(z):
		out = [z]
		while out[-1] != a: out.append(from[out[-1]])
	_ways[key] = out
	return out

## the roads of a town that can't reach its capital any more
func dead_roads() -> Array:
	var cut := {}
	for t: Dictionary in w.state.towns: if t.side != "N" and w.cut_off(t): cut[War._i(t.i)] = true
	return w.state.links.filter(func(x: Array) -> bool: return cut.has(War._i(x[0])) or cut.has(War._i(x[1])))

func grey_roads() -> void:
	var all := dead_roads()
	var key := str(all)
	if key == _dead_of: return
	_dead_of = key
	if _dead: _dead.queue_free(); _dead = null
	var lines: Array = []
	for x: Array in all:
		var way := _way(War._i(x[0]), War._i(x[1]))
		if way.size() > 1: lines.append(_line(way))
	if lines.size(): _dead = _ribbon(lines, GREY, 0.42, false)

## a smooth line through the middles of the hexes, clear of the towns at its ends
func _line(cells: Array) -> PackedVector2Array:
	var p: Array[Vector2] = []
	for i in cells: p.append(v.b.map.world(v.b.map.cells[int(i)]))
	p[0] = p[0].move_toward(p[1], HexMap.HR * 0.85)
	p[-1] = p[-1].move_toward(p[-2], HexMap.HR * 0.95)
	var out := PackedVector2Array()
	for k in p.size() - 1:
		var a := p[maxi(k - 1, 0)]; var d := p[mini(k + 2, p.size() - 1)]
		for s in 6: out.append(p[k].cubic_interpolate(p[k + 1], a, d, s / 6.0))
	out.append(p[-1])
	return out

const STEEP := 0.9               ## the climb between two steps of it at which the ground is a cliff
## painted on the ground with the paint that goes round the companies. `march`: broken into strokes, with a head on the end
func _ribbon(lines: Array, col: Color, wide: float, march: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var on := func(p: Vector3, edge: float) -> void:
		st.set_uv(Vector2(0, 0.74 + 0.34 * edge))
		st.add_vertex(p)
	var up := func(p: Vector2) -> float: return maxf(v.field.height_at(p.x, p.y), Field.WATER_Y)
	for l: PackedVector2Array in lines:
		# three points across it at each step, all as high as the highest, or a steep place would swallow one side
		var rows: Array = []
		for k in l.size():
			var n := (l[mini(k + 1, l.size() - 1)] - l[maxi(k - 1, 0)]).normalized().orthogonal() * wide
			var y: float = maxf(up.call(l[k]), maxf(up.call(l[k] + n), up.call(l[k] - n))) + 0.2
			rows.append([Vector3(l[k].x, y, l[k].y), Vector3(l[k].x + n.x, y, l[k].y + n.y), Vector3(l[k].x - n.x, y, l[k].y - n.y)])
		for k in l.size() - 1:
			if march and (k % 4 > 2 or k > l.size() - 4): continue
			if absf(rows[k][0].y - rows[k + 1][0].y) > STEEP: continue      # it isn't drawn up the face of a cliff
			for s in [1, 2]:
				on.call(rows[k][0], 0.0); on.call(rows[k + 1][0], 0.0); on.call(rows[k + 1][s], 1.0)
				on.call(rows[k][0], 0.0); on.call(rows[k + 1][s], 1.0); on.call(rows[k][s], 1.0)
		if march and l.size() > 6:
			var tip := l[-1]
			var d := (tip - l[-4]).normalized()
			var y: float = maxf(up.call(tip), up.call(tip - d * 2.2)) + 0.25
			var at := func(q: Vector2) -> Vector3: return Vector3(q.x, y, q.y)
			var back := tip - d * 2.2
			for s: float in [-1.0, 1.0]:
				on.call(at.call(tip), 0.0); on.call(at.call(back + d * 0.5), 0.0); on.call(at.call(back + d.orthogonal() * 1.5 * s), 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/unit_ring.gdshader")
	mat.set_shader_parameter("army", col)
	mat.set_shader_parameter("fade", 1.0 if march else 0.8)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

# ------------------------------------------------------------------ beside the names

## the name over a town, which BattleView makes anew whenever the town changes
func _label(i: int) -> Label3D:
	var m: Array = v._town_marks.get(i, [])
	return m.back() as Label3D if m.size() and is_instance_valid(m.back()) else null

func hang(i: int) -> void:
	_pics.erase(i)
	var l := _label(i)
	var t: Dictionary = w.town_at(v.b.map.cells[i])
	if l == null or t.is_empty(): return
	var wide := (l.font if l.font else ThemeDB.fallback_font).get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
	var x := {}
	_pics[i] = x
	var left := wide * 0.5
	if t.cap: x.crown = _pic(l, Icons.tex("crown", 96), 62.0, -left - 36.0); left += 66.0
	if Icons.has(Icons.of_town(t.name)): x.gift = _pic(l, coin(Icons.of_town(t.name)), 72.0, -left - 42.0)
	_tone(i)

## a gift's picture on a dark round, so that it reads over sea, rock and wood alike
static var _coins := {}
static func coin(id: String) -> Texture2D:
	if _coins.has(id): return _coins[id]
	var img := Image.new()
	Icons.has(id)
	img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><circle cx="256" cy="256" r="238" fill="#20150e" fill-opacity="0.95" stroke="#ffffff" stroke-width="22"/><g transform="translate(66 66) scale(0.74)">%s</g></svg>' % Icons._d[id], 96.0 / 512.0)
	img.generate_mipmaps()
	_coins[id] = ImageTexture.create_from_image(img)
	return _coins[id]

func _pic(l: Label3D, tex: Texture2D, high: float, x: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = l.pixel_size * high / tex.get_height()
	s.set_meta("k", tex.get_height() / high)
	s.offset = Vector2(x, l.offset.y) * float(s.get_meta("k"))
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.render_priority = 9
	l.add_child(s)
	return s

## bright while the gift is in use, plain on a free town, dim and grey while it sleeps
func _tone(i: int) -> void:
	var x: Dictionary = _pics.get(i, {})
	if not x.has("gift") or not is_instance_valid(x.gift): return
	var t := w.town_at(v.b.map.cells[i])
	var tone := Color("#fff6e0") if t.side == "N" else Color(0.62, 0.6, 0.57, 0.65) if Gifts.asleep(w, t) != "" else UIKit.GOLD if t.side == "A" else (_label(i).modulate as Color)
	if (x.gift as Sprite3D).modulate != tone: (x.gift as Sprite3D).modulate = tone
	if x.has("crown"): (x.crown as Sprite3D).modulate = _label(i).modulate

func _process(_d: float) -> void:
	_hold_up()
	# the names are moved clear of each other (BattleView._spread_plates), and the pictures go with them
	for i: int in _pics:
		var l := _label(i)
		if l == null: continue
		for s in l.get_children():
			var y := l.offset.y * float(s.get_meta("k", 1.0))
			if absf((s as Sprite3D).offset.y - y) > 0.2: (s as Sprite3D).offset.y = y

## the drawing over the town, and room for it among the name bars
func _hold_up() -> void:
	var c := _under()
	var all_in := LastThrow.live(w, "B")
	var on := c != null and not v.b.over and not v.hud.dialogue_open() and not v.hud.modal and v.rig.shoulder_k < 0.1 and v.rig.cam.current and v.war_ui.hall == null
	if on:
		var man: UnitNode = v.nodes.get(v.b.hero_of("A").id) if all_in and LastThrow.of(w, "B").k == "general" and v.b.hero_of("A") else null
		var p := (man.position if man else v.field.cell_pos(c)) + Vector3(0, 8.0, 0)      # over the name
		var what := "throw" if all_in else _what.get_slice("/", 1)
		if sign.kind != what: sign.kind = what; sign.queue_redraw()
		var vs := v.get_viewport().get_visible_rect().size
		on = not v.rig.cam.is_position_behind(p)
		if on:
			var at := v.rig.cam.unproject_position(p) - Vector2(Sign.D * 0.5, Sign.TALL)
			on = Rect2(Vector2(-10, v.hud.under() - 40), vs + Vector2(0, 40)).has_point(at + Vector2(Sign.D * 0.5, Sign.D * 0.5))
			sign.position = at.max(Vector2(4, v.hud.under()))
			if v.war_ui.side.visible and v.war_ui.side.get_global_rect().intersects(Rect2(sign.position, sign.size)): on = false
	sign.visible = on
	if v.landing and v.landing.choosing: return
	v.kept.clear()
	if on: v.kept.append(Rect2(sign.position, sign.size))

# ------------------------------------------------------------------ what the pointer says

## is this the town he is making ready in, or the ground his stores lie on?
func is_base(c: Cell) -> bool: return c != null and _what != "" and (c.i == int(_what.get_slice("/", 0)) or c.i == _at)

## the hexes where a click brings out the tablet: his capital, the base, and the stores
func asks(c: Cell) -> bool:
	if c == null or not Scheme.can_name(w): return false
	var home := w.cap_cell("B")
	return is_base(c) or home != null and home.i == c.i

const LIES := {
	"canvas": "Stores under canvas. End a turn within %d hexes and you'll see what they are",
	"cut": "Mules with packs", "starve": "Empty grain carts", "coast": "Hulls on the slips", "bleed": "Nothing in the square, and the gate stands open"}
func base_words(c: Cell, more := true) -> String:
	if c and LastThrow.live(w, "B") and LastThrow.at(w, "B") == c: return ("\n" if more else "") + throw_words(w)
	if not asks(c) and not is_base(c): return ""
	var t := ""
	if is_base(c):
		var kind := _what.get_slice("/", 1)
		t = "[color=#ff9d86]%s[/color]" % (LIES[kind] % Scheme.sight(w) if kind == "canvas" else LIES[kind])
		if kind == "bleed": t += "\n" + Scheme.trap_words(w)
		elif Scheme.out(w): t += "\n%d of your companies within %d hexes of the town would carry off his stores" % [Scheme.robbers(w), Scheme.ROB_NEAR]
	if asks(c): t += ("\n" if t != "" else "") + "[color=#eabd45]%s to say what he's after[/color]" % ("Tap" if v.touch else "Click")
	return ("\n" if more else "") + t

static func throw_words(war: War) -> String:
	var x := LastThrow.of(war, "B")
	var when := "He marches next turn" if x.stage == "called" else "He has until turn %d" % War._i(x.due)
	return "[color=#ff9d86]%s has staked everything on %s. %s[/color]\nIf he gets %s he has %d will back and you lose %d. Beat his army and he'll ask for terms" % [war.leader("B"), x.name, when,
		"him" if x.k == "general" else "it", LastThrow.WON, -LastThrow.WON_FROM]

# ------------------------------------------------------------------ what happens

func told(e: Dictionary) -> void:
	sync()
	if v.hud.auto: return
	match e.what:
		"prepare", "seen":
			if _store == null: return
			v.rig.ease_k = 5.0
			v.rig.look_at_point(_store.position, 40.0)
			Audio.sfx("order", _store.position, -4.0)
			if e.what == "seen": Fx.of(v).dust(Fx.ground(_store.position), 5.0, 1.2)
			await v.wait(1.7)
		"named":
			# with his hostages in your camp it wasn't you who worked it out
			v.hud.banner("Your hostages talked" if not e.has("said") else "You've read him" if e.right else "That isn't it", Scheme.NAMES[e.get("said", e.kind)] if e.right else "Now he knows you're guessing", "gold" if e.right else "red")
			Audio.sfx("spear_won" if e.right else "rear", Vector3.INF, -3.0)

## his road and the towns he wants, in one picture
func show_road() -> void:
	if v.hud.auto: return
	var pts: Array[Vector3] = []
	for i: int in Scheme.road(w) + Scheme.rings(w) + [int(Scheme.goods(w).i)]: pts.append(v.field.cell_pos(v.b.map.cells[i]))
	if pts.is_empty(): return
	v.rig.ease_k = 5.0
	v.show_all(pts, 44.0)

## once behind the curtain: everything that may turn up later is drawn there first
func warm(stage: Node3D, at: Vector3) -> void:
	for k: String in Scheme.KINDS: PlanTablet.drawing(k); PlanTablet.badge(k)
	PlanTablet.badge("canvas")
	PlanTablet.badge("throw")
	for m: Array in [[mound(), cloth()], [Structures.mesh("ship_cargo"), v.fleet._hull_mat], [empty_cart(), v.fleet._hull_mat], [WagonNode.part("wagon_wheel"), v.fleet._hull_mat],
			[Structures.mesh("gate_G"), v.fleet._hull_mat], [Structures.mesh("gate_P"), v.fleet._hull_mat], [Structures.mesh("door_intact"), v.fleet._hull_mat]]:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.material_override = m[1]
		stage.add_child(mi)
		mi.position = at
		mi.scale = Vector3.ONE * 0.1
