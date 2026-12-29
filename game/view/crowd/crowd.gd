class_name Crowd
extends Node3D
## Every soldier on the field, drawn in batches: one MultiMesh per kit (hoplite, pikeman, ...) with
## the animation played on the graphics card from a baked table (see tools/art/humans.py).
## A soldier is a handle; callers move it with place() and animate it with play().
## Each soldier's clip and start time live in a small float texture read by INSTANCE_ID, because the
## web renderer stores MultiMesh custom data at half precision, too coarse for times and table rows.

const DIR := "res://assets/units/"
const CAP := 64           ## first allocation per kit; grows by doubling
const FPS := 24.0
## every kit in three weights: about 4,300 triangles, 1,300 and 330 (tools/art/crowd_lod.py)
const LODS := ["", "@far", "@dot"]

static var meta: Dictionary = {}
static var fill := 0.3                 ## see soldier.gdshader; the field sets it for the hour
static var shade := 0.0               ## the light of their own on the side of them turned from the sun, near or far
static var sunward := Vector3.UP      ## and which way the sun is
static var lit := 1.0                  ## and how many times that the men take, when they'd be too dark to tell apart
static var anim_tex: ImageTexture
static var meshes: Dictionary = {}      ## kit -> ArrayMesh
static var shader: Shader
static var shader_far: Shader           ## men seen from above: the same look at a fraction of the work
static var shader_cast: Shader          ## stand-ins that only throw a shadow
static var textures: Dictionary = {}
static var clips: Dictionary = {}       ## name -> packed float for the shader
static var kit_names: Array = []
## other data sets drawn by the same crowd and shader, each with its own bones, clips and table:
## the horses (tools/art/horses.py), the two elephants (tools/art/elephants.py), the chariot and the
## stone-thrower (tools/art/machines.py) and the crews who work them (tools/art/humans.py --crew).
## Kits of every set live in one Crowd side by side.
const SETS := {"horses": "res://assets/horses/horses.json",
	"african": "res://assets/elephants/african.json", "indian": "res://assets/elephants/indian.json",
	"chariot": "res://assets/machines/chariot.json", "engine": "res://assets/machines/engine.json",
	"crew": "res://assets/crew/crew.json"}
static var sets: Dictionary = {}        ## set name -> {meta, anim_tex, clips, dir, seats}
static var kit_set: Dictionary = {}     ## kit -> set name, for kits outside humans.json

## how many men of a kit show each optional part: badge (army sign), beards, hair
const PARTS := {
	"hoplite": [0.0, 0.8, 1.0], "hoplite_mac": [1.0, 0.0, 1.0], "hero_mac": [1.0, 0.0, 1.0], "pikeman": [0.0, 0.0, 1.0],
	"swordsman": [0.0, 0.5, 1.0], "skirmisher": [0.0, 0.6, 1.0], "archer": [0.0, 0.7, 1.0], "slinger": [0.0, 0.7, 1.0],
	"silver": [1.0, 0.8, 1.0], "agema": [1.0, 0.0, 1.0], "libyan": [0.0, 0.8, 1.0], "sacred": [0.0, 0.7, 1.0], "iberian": [0.0, 0.5, 1.0],
	"celt": [0.0, 0.75, 1.0], "hastatus": [0.0, 0.0, 1.0], "princeps": [0.0, 0.4, 1.0], "triarius": [0.0, 0.9, 1.0], "militia": [0.0, 0.6, 1.0],
	"cav_king": [0.0, 0.0, 1.0], "foot_king": [0.0, 0.0, 1.0], "king_carried": [0.0, 0.0, 1.0],
}

## the devices men of a kit paint on their shields, four to draw from (see device() in soldier.gdshader), and
## how many of the men paint the field a colour of their own choosing instead of the army's
const DEVICES := {
	"hoplite": [3.0, 2.0, 4.0, 5.0, 0.35], "hoplite_mac": [1.0, 1.0, 1.0, 2.0, 0.12], "hero_mac": [1.0, 1.0, 1.0, 1.0, 0.0],
	"pikeman": [1.0, 1.0, 2.0, 1.0, 0.1], "silver": [1.0, 1.0, 1.0, 1.0, -1.0], "agema": [1.0, 1.0, 1.0, 1.0, -2.0],
	"libyan": [6.0, 6.0, 2.0, 4.0, 0.3], "sacred": [6.0, 6.0, 6.0, 6.0, -3.0], "swordsman": [7.0, 5.0, 7.0, 2.0, 0.3],
	"iberian": [7.0, 5.0, 2.0, 7.0, 0.35], "celt": [5.0, 8.0, 3.0, 7.0, 0.75], "hastatus": [9.0, 9.0, 9.0, 9.0, 0.0],
	"princeps": [9.0, 9.0, 9.0, 9.0, 0.0], "triarius": [9.0, 9.0, 9.0, 9.0, -3.0], "militia": [0.0, 7.0, 0.0, 2.0, 0.8],
	"skirmisher": [0.0, 2.0, 4.0, 0.0, 0.4], "cav": [2.0, 0.0, 4.0, 2.0, 0.2], "numidian": [0.0, 0.0, 2.0, 0.0, 0.9],
}

## kits made out of another's mesh: the king wears a Companion's kit with the bronze gilded and rides a pale horse.
## foot_king is him on foot with nothing in his hands, king_carried is him taken off the field across a saddle
const MADE_FROM := {"cav_king": "cav_mac", "foot_king": "cav_mac", "king_carried": "cav_mac", "horse_king": "horse"}
static func _source(kit: String) -> String:
	var base := kit.get_slice("@", 0)
	if base.ends_with(EMPTY): return kit.replace(EMPTY, "")
	return kit.replace(base, MADE_FROM[base]) if MADE_FROM.has(base) else kit

## the same man once he has thrown down his shield and whatever he held in his other hand (see BreakShow)
const EMPTY := "_empty"
const HELD := ["w_spear", "w_pike", "w_jav", "w_lance"]
## his kit with nothing in his hands, or "" for those who have nothing to throw away
static func emptied(kit: String) -> String:
	if not ready_data() or "|" in kit or "@" in kit or kit.ends_with(EMPTY) or kit_set.has(kit) or not meta.kits.has(kit): return ""
	return kit + EMPTY if meta.get("shields", {}).has(kit) or kit in ["cav_mac", "lcav"] else ""

static func _let_fall(idx: PackedInt32Array, cu: Array[PackedFloat32Array]) -> PackedInt32Array:
	var arm := float((meta.bones as Array).find("lowerarm_l"))
	var held := {}
	for n: String in HELD: held[float((meta.bones as Array).find(n))] = true
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var v := idx[t] * 4
		var on := cu[0][v]
		# what hangs whole on his left arm and isn't skin is the shield
		if cu[1][v] > 0.4 and held.has(on) or on == arm and cu[1][v] > 0.95 and cu[2][v + 3] < 0.5: continue
		out.append(idx[t]); out.append(idx[t + 1]); out.append(idx[t + 2])
	return out

class Batch:
	var kit: String
	var group: int
	var lod := 1                          ## 0 close, 1 middle, 2 far off (see LODS)
	var hide_at := Vector3.ZERO
	var mm: MultiMesh
	var mmi: MultiMeshInstance3D
	var mat: ShaderMaterial
	var mat_far: ShaderMaterial
	var mat_cast: ShaderMaterial
	var cast: MultiMesh                   ## the same men in the simplest mesh, drawn only into the shadows
	var cast_mi: MultiMeshInstance3D
	func param(k: String, v: Variant) -> void:
		mat.set_shader_parameter(k, v)
		mat_far.set_shader_parameter(k, v)
	func put(i: int, t: Transform3D) -> void:
		mm.set_instance_transform(i, t)
		if cast: cast.set_instance_transform(i, t)
	var xf: Array[Transform3D] = []
	var color: PackedColorArray = PackedColorArray()
	var state: Image
	var state_tex: ImageTexture
	var dirty := false
	var free_slots: Array[int] = []
	var used := 0

var batches: Dictionary = {}            ## "kit|group" -> Batch (each company draws and culls on its own)
var blist: Array = []                   ## index in a handle -> Batch
var _t0 := 0.0
var frozen := -1.0                      ## when >= 0, time stands still at this value (captures)

static func ready_data() -> bool:
	if not meta.is_empty(): return true
	var f := FileAccess.open(DIR + "humans.json", FileAccess.READ)
	if not f: return false
	meta = JSON.parse_string(f.get_as_text())
	kit_names = meta.kits.keys()
	# the animation table: one row per frame, three RGBA float texels per bone
	var raw := FileAccess.get_file_as_bytes(DIR + "anim.bin")
	var w := int(meta.anim_floats_per_row) / 4
	var img := Image.create_from_data(w, int(meta.anim_rows), false, Image.FORMAT_RGBAF, raw)
	anim_tex = ImageTexture.create_from_image(img)
	kit_names = meta.kits.keys().filter(func(k: String): return not "@" in k)
	for name in meta.clips:
		var c: Dictionary = meta.clips[name]
		clips[name] = float((int(c.row) * 256 + int(c.frames)) * 2 + (1 if c.loop else 0))
	_load_shaders()
	for k in ["light", "dark", "normal", "rough"]:
		textures[k] = load(DIR + "body_%s.%s" % [k, "png" if k == "normal" else "jpg"])
	for set_name: String in SETS: load_set(set_name)
	return true

## loads another data set (its json, animation table and clips); true when it is ready
static func load_set(set_name: String) -> bool:
	if sets.has(set_name): return true
	var path: String = SETS[set_name]
	var f := FileAccess.open(path, FileAccess.READ)
	if not f: return false
	var m: Dictionary = JSON.parse_string(f.get_as_text())
	var dir := path.get_base_dir() + "/"
	var raw := FileAccess.get_file_as_bytes(dir + str(m.get("anim", "anim.bin")))
	var img := Image.create_from_data(int(m.anim_floats_per_row) / 4, int(m.anim_rows), false, Image.FORMAT_RGBAF, raw)
	var cl := {}
	for name: String in m.clips:
		var c: Dictionary = m.clips[name]
		cl[name] = float((int(c.row) * 256 + int(c.frames)) * 2 + (1 if c.loop else 0))
	# crew seats: per seat and clip, a transform for every frame (where a mahout or a driver rides)
	var seats := {}
	for seat: String in m.get("seats", {}):
		var by_clip := {}
		for c: String in m.seats[seat]:
			var arr: Array[Transform3D] = []
			for r: Array in m.seats[seat][c]: arr.append(_xf12(r))
			by_clip[c] = arr
		seats[seat] = by_clip
	m.erase("seats")
	sets[set_name] = {"meta": m, "anim_tex": ImageTexture.create_from_image(img), "clips": cl, "dir": dir, "seats": seats}
	for k: String in m.kits: kit_set[k] = set_name
	for k: String in MADE_FROM: if m.kits.has(MADE_FROM[k]): kit_set[k] = set_name
	_load_shaders()
	return true

static func _load_shaders() -> void:
	if shader != null: return
	shader = load("res://view/crowd/soldier.gdshader")
	shader_far = load("res://view/crowd/soldier_far.gdshader")
	shader_cast = load("res://view/crowd/soldier_shadow.gdshader")

static func _xf12(r: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(r[0], r[4], r[8]), Vector3(r[1], r[5], r[9]), Vector3(r[2], r[6], r[10])), Vector3(r[3], r[7], r[11]))

static func _clips_of(kit: String) -> Dictionary:
	return sets[kit_set[kit]].clips if kit_set.has(kit) else clips

## let go of the shared meshes and textures before the engine shuts its servers down; GDScript frees
## static variables after that, and freeing GPU resources then corrupts memory on exit
static func release() -> void:
	meta = {}; anim_tex = null; meshes = {}; shader = null; shader_far = null; shader_cast = null; textures = {}; clips = {}; kit_names = []
	sets = {}; kit_set = {}; saddle = {}; saddle_speed = {}
	SpearNode.release()

static func has_kit(kit: String) -> bool:
	if "@" in kit: return false
	if ready_data() and meta.kits.has(_source(kit)): return true
	for set_name: String in SETS: load_set(set_name)
	return kit_set.has(kit)

## a clip's length in seconds; `kit` picks the data set (a horse's clips are not a man's)
static func clip_len(name: String, kit := "") -> float:
	var c: Dictionary = (sets[kit_set[kit]].meta if kit_set.has(kit) else meta).clips[name]
	return (float(c.frames) - 1.0) / FPS

static func mesh(kit: String) -> ArrayMesh:
	if meshes.has(kit): return meshes[kit]
	if "|" in kit:
		meshes[kit] = Regalia.build(kit.get_slice("@", 0))
		return meshes[kit]
	var m: Dictionary = meta
	var dir := DIR
	if kit_set.has(kit):
		m = sets[kit_set[kit]].meta; dir = sets[kit_set[kit]].dir
	var src := _source(kit)
	if not m.kits.has(src) and "@" in kit:
		# elephants and machines have two weights, not three
		return mesh(kit.replace("@dot", "@far") if kit.ends_with("@dot") else kit.trim_suffix("@far"))
	var k: Dictionary = m.kits[src]
	var raw := FileAccess.get_file_as_bytes(dir + k.file)
	if raw.size() > 2 and raw[0] == 0x1f and raw[1] == 0x8b: raw = raw.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var am := ArrayMesh.new()
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	# skin and kit share one material, so they go to the card as one surface: one draw instead of two
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var pos := PackedVector3Array(); var nrm := PackedVector3Array(); var uv := PackedVector2Array()
	var cu: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var idx := PackedInt32Array()
	for s in k.surfaces:
		var a: Dictionary = s.arrays
		var base := pos.size()
		pos.append_array(_v3(_floats(raw, a.pos)))
		nrm.append_array(_v3(_floats(raw, a.nrm)))
		uv.append_array(_v2(_floats(raw, a.uv)))
		# CUSTOM3 is the material colour of each vertex: COLOR is left to the soldier's own colour
		var from: Array = [a.bones, a.weights, a.extra, a.col]
		for i in 4: cu[i].append_array(_floats(raw, from[i]))
		var ib: Array = a.idx
		var own := raw.slice(int(ib[0]), int(ib[0]) + int(ib[1])).to_int32_array()
		if base > 0: for i in own.size(): own[i] += base
		idx.append_array(own)
	if EMPTY in kit: idx = _let_fall(idx, cu)
	elif src != kit: _regild(kit, cu)
	if kit.begins_with("foot_king"): idx = _without("w_lance", idx, cu[0], cu[1])
	if kit.begins_with("king_carried"): idx = _without("w_lance", idx, cu[0], cu[1]); slump(pos, nrm, cu[0], cu[1])
	if "@" in kit: _fewer_bones(cu[0], cu[1], 1 if kit.ends_with("@dot") else 2)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_TEX_UV] = uv
	for i in 4: arrays[Mesh.ARRAY_CUSTOM0 + i] = cu[i]
	arrays[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	# animated men reach well outside their rest pose (pikes, falling bodies); elephants are tall
	am.custom_aabb = AABB(Vector3(-6, -0.5, -6), Vector3(12, 6.0 if kit.begins_with("elephant") else 3.5, 12))
	meshes[kit] = am
	return am

## the king's own: every plate of bronze on him gilded, and a horse near white all over
static func _regild(kit: String, cu: Array[PackedFloat32Array]) -> void:
	for v in range(0, cu[2].size(), 4):
		if kit.begins_with("horse"):
			if cu[2][v + 2] > 3.5 and cu[2][v + 2] < 4.5: cu[3][v] *= 1.32; cu[3][v + 1] *= 0.55
		elif cu[2][v] > 0.3 and cu[3][v] > cu[3][v + 2] * 1.35:
			# steel is left as it is, so the lance keeps its point
			var lit := clampf(cu[3][v] * 1.5, 0.55, 1.0)
			cu[3][v] = 0.98 * lit; cu[3][v + 1] = 0.76 * lit; cu[3][v + 2] = 0.34 * lit
			cu[2][v] = 0.9; cu[2][v + 1] = 0.26

## A man hung face down across a saddle, his head to the right of the horse: the last picture of his fall, turned over
## and bent round what he lies on. All of him is hung on one bone, so he is right only while he holds that picture
## (play "die" from its end), and he is placed by the middle of his belly
const WAIST := Vector3(0.0, 0.2, 0.82)
static func slump(pos: PackedVector3Array, nrm: PackedVector3Array, bones: PackedFloat32Array, weights: PackedFloat32Array) -> void:
	var f := FileAccess.open(DIR + "anim.bin", FileAccess.READ)
	var wide := int(meta.anim_floats_per_row) * 4
	f.seek((int(meta.clips.die.row) + int(meta.clips.die.frames) - 1) * wide)
	var row := f.get_buffer(wide).to_float32_array()
	var hang: Array[Transform3D] = []
	for b in row.size() / 12: hang.append(_xf12(Array(row.slice(b * 12, b * 12 + 12))))
	var home := hang[0].affine_inverse()
	const R := 0.3
	for i in pos.size():
		var p := Vector3.ZERO; var n := Vector3.ZERO
		for k in 4:
			var w: float = weights[i * 4 + k]
			if w <= 0.0: continue
			var t := hang[int(bones[i * 4 + k])]
			p += w * (t * pos[i]); n += w * (t.basis * nrm[i])
			bones[i * 4 + k] = 0.0; weights[i * 4 + k] = 1.0 if k == 0 else 0.0
		weights[i * 4] = 1.0
		p -= WAIST
		p = Vector3(p.z, -p.y, p.x); n = Vector3(n.z, -n.y, n.x)
		if p.y > 0.32: p.y = 0.32 + (p.y - 0.32) * 0.2         # the cloak lies on his back
		var a := clampf(p.x / R, -1.15, 1.1)
		var past := p.x - a * R
		var turn := Basis(Vector3.BACK, -a)
		pos[i] = home * (Vector3(0, -R, 0) + turn * Vector3(past, R + p.y, p.z))
		nrm[i] = (home.basis * (turn * n)).normalized()

## the faces of a mesh that don't hang on one bone
static func _without(bone: String, idx: PackedInt32Array, bones: PackedFloat32Array, weights: PackedFloat32Array) -> PackedInt32Array:
	var gone := float((meta.bones as Array).find(bone))
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var on := false
		for k in 4: if bones[idx[t] * 4 + k] == gone and weights[idx[t] * 4 + k] > 0.4: on = true
		if not on: for k in 3: out.append(idx[t + k])
	return out

## the lighter meshes hang each point on its heaviest one or two bones: nobody sees the difference from there,
## and every bone let go saves the graphics card six reads a point
static func _fewer_bones(bones: PackedFloat32Array, weights: PackedFloat32Array, keep: int) -> void:
	for v in range(0, weights.size(), 4):
		var a := 0
		for k in range(1, 4): if weights[v + k] > weights[v + a]: a = k
		var z := -1
		if keep > 1:
			for k in 4: if k != a and weights[v + k] > 0.12 and (z < 0 or weights[v + k] > weights[v + z]): z = k
		var ba := bones[v + a]
		var bz := bones[v + z] if z >= 0 else 0.0
		var wa := weights[v + a]
		var wz := weights[v + z] if z >= 0 else 0.0
		var s := maxf(wa + wz, 1e-5)
		bones[v] = ba; bones[v + 1] = bz; bones[v + 2] = 0.0; bones[v + 3] = 0.0
		weights[v] = wa / s; weights[v + 1] = wz / s; weights[v + 2] = 0.0; weights[v + 3] = 0.0

static func _floats(raw: PackedByteArray, at: Array) -> PackedFloat32Array:
	return raw.slice(int(at[0]), int(at[0]) + int(at[1])).to_float32_array()

static func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(f.size() / 3)
	for i in out.size(): out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out

static func _v2(f: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(f.size() / 2)
	for i in out.size(): out[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return out

func _ready() -> void:
	ready_data()
	_t0 = 0.0

func now() -> float:
	if frozen >= 0.0: return frozen
	return _t0

## game time, so the soldiers slow down and stop with the rest of the game
func _process(_d: float) -> void:
	_t0 += _d
	_sink(_d)
	RenderingServer.global_shader_parameter_set("crowd_time", now())
	for b: Batch in blist:
		if b.dirty:
			b.state_tex.update(b.state)
			b.dirty = false
	_look = (_look + 1) % 5
	if _look == 0: _weigh()

var _look := 0
var close := 1.0                 ## how near a man has to be to get the heaviest mesh. A film that shows whole armies asks for less

## each batch takes the weight of mesh its distance deserves, the fallen as well as the living
func _weigh() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if not cam: return
	var eye := cam.global_position
	var far: float = Quality.far_at()
	var near := far * 0.4 * close
	for b: Batch in blist:
		var d := eye.distance_to(b.hide_at)
		var beast := kit_set.has(b.kit) and not b.kit.begins_with("horse")
		var n := near * (2.0 if beast else 1.0)
		# a little slack either side so a company on the border doesn't flicker between the two
		var want := 0 if d < n + (1.5 if b.lod == 0 else -1.5) else 1 if d < far + (2.0 if b.lod <= 1 else -2.0) else 2
		if want != b.lod:
			b.lod = want
			b.mm.mesh = mesh(b.kit + str(LODS[want]))
			b.mmi.material_override = b.mat if want == 0 else b.mat_far
			if b.cast: b.cast.mesh = mesh(b.kit + ("@far" if want == 0 else "@dot"))

func _batch(kit: String, group: int) -> Batch:
	var key := "%s|%d" % [kit, group]
	if batches.has(key): return batches[key]
	var b := Batch.new()
	b.kit = kit
	b.group = group
	b.mm = MultiMesh.new()
	b.mm.transform_format = MultiMesh.TRANSFORM_3D
	b.mm.use_colors = true
	b.mm.mesh = mesh(kit + str(LODS[b.lod]))
	b.mat = ShaderMaterial.new()
	b.mat.shader = shader
	b.mat_far = ShaderMaterial.new()
	b.mat_far.shader = shader_far
	b.param("fill", fill * lit)
	b.param("shade_fill", shade)
	b.param("sunward", sunward)
	b.param("anim_tex", sets[kit_set[kit]].anim_tex if kit_set.has(kit) else anim_tex)
	if not kit_set.has(kit) or kit_set[kit] == "crew":
		b.param("tex_light", textures.light)
		b.param("tex_dark", textures.dark)
		b.param("tex_normal", textures.normal)
		b.param("tex_rough", textures.rough)
	var parts: Array = PARTS.get(kit.replace(EMPTY, ""), [0.0, 0.5, 1.0])
	b.param("badge", parts[0])
	b.param("beards", parts[1])
	b.param("hair", parts[2])
	var sh: Dictionary = meta.get("shields", {}).get(kit, {})
	if not sh.is_empty() and DEVICES.has(kit):
		b.param("shield_bone", float((meta.bones as Array).find("lowerarm_l")))
		for ax: String in ["c", "u", "v", "n"]: b.param("shield_" + ax, Vector3(sh[ax][0], sh[ax][1], sh[ax][2]))
		b.param("shield_r", Vector2(sh.r[0], sh.r[1]))
		var dv: Array = DEVICES[kit]
		b.param("dev_a", Vector4(dv[0], dv[1], dv[2], dv[3]))
		b.param("dev_own", dv[4])
	if kit.begins_with("pikeman"): b.param("pike_bone", float((meta.bones as Array).find("w_pike")))
	if kit.begins_with("std|") or kit.begins_with("king|") or kit.begins_with("veil|"):
		var fd: Array = Regalia.DEVICE.get(kit.get_slice("|", 1), [2.0, 0.0])
		b.param("dev_a", Vector4(fd[0], fd[0], fd[0], fd[0]))
	b.mmi = MultiMeshInstance3D.new()
	b.mmi.multimesh = b.mm
	b.mmi.material_override = b.mat if b.lod == 0 else b.mat_far
	add_child(b.mmi)
	if Quality.get_level() == 0: b.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif not "|" in kit:
		# a shadow needs the pose and nothing else, so stand-ins of a few hundred faces throw it
		b.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.mat_cast = ShaderMaterial.new()
		b.mat_cast.shader = shader_cast
		b.mat_cast.set_shader_parameter("anim_tex", b.mat.get_shader_parameter("anim_tex"))
		b.cast = MultiMesh.new()
		b.cast.transform_format = MultiMesh.TRANSFORM_3D
		b.cast.mesh = mesh(kit + "@dot")
		b.cast_mi = MultiMeshInstance3D.new()
		b.cast_mi.multimesh = b.cast
		b.cast_mi.material_override = b.mat_cast
		b.cast_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(b.cast_mi)
	batches[key] = b
	blist.append(b)
	_grow(b, CAP)
	return b

func _grow(b: Batch, cap: int) -> void:
	var old := b.xf.size()
	b.xf.resize(cap)
	b.color.resize(cap)
	var st := Image.create_empty(cap, 2, false, Image.FORMAT_RGBAF)
	if b.state: st.blit_rect(b.state, Rect2i(0, 0, old, 2), Vector2i.ZERO)
	for i in range(old, cap): st.set_pixel(i, 1, Color(1, 1, 0, 0))
	b.state = st
	b.state_tex = ImageTexture.create_from_image(st)
	b.param("state_tex", b.state_tex)
	if b.mat_cast: b.mat_cast.set_shader_parameter("state_tex", b.state_tex)
	for i in range(old, cap):
		b.xf[i] = Transform3D(Basis.from_scale(Vector3.ZERO), b.hide_at)
		b.color[i] = Color(1, 1, 1, 0)
	for i in range(cap - 1, old - 1, -1): b.free_slots.append(i)
	b.mm.instance_count = cap
	b.mm.visible_instance_count = b.used
	if b.cast:
		b.cast.instance_count = cap
		b.cast.visible_instance_count = b.used
	for i in cap:
		b.put(i, b.xf[i])
		b.mm.set_instance_color(i, b.color[i])

## a new soldier of a kit; tint is the army's colour and seed (0..1) varies his face, skin and beard
func add(kit: String, tint: Color, seed: float, group := 0) -> int:
	var b := _batch(kit, group)
	if b.free_slots.is_empty(): _grow(b, b.xf.size() * 2)
	var i: int = b.free_slots.pop_back()
	b.used = maxi(b.used, i + 1)
	b.mm.visible_instance_count = b.used
	if b.cast: b.cast.visible_instance_count = b.used
	var c := Color(tint.r, tint.g, tint.b, clampf(seed, 0.0, 0.999))
	b.color[i] = c
	b.mm.set_instance_color(i, c)
	_set_state(b, i, _clips_of(kit).idle, now() - randf() * 2.5, 0.0, 0.0)
	return (blist.find(b) << 16) | i

## things a man carries as a mesh of its own (the standard, the trumpet, an officer's crest): they go where he
## goes and do what he does. Handle -> handle
var worn := {}
func wear(h: int, kit: String, tint: Color, seed: float, group := 0) -> void:
	worn[h] = add(kit, tint, seed, group)

## the pikes and the standard of a whole company come down out of the way, 0 not at all to 1 (skipped where it has none)
func lower(group: int, k: float) -> void:
	for b: Batch in blist: if b.group == group and (b.kit.begins_with("pikeman") or b.kit.begins_with("std|")): b.param("lowered", k)

## a light over a whole company, for a moment
func glow(group: int, c: Color) -> void:
	for b: Batch in blist: if b.group == group: b.param("glow", c)

## the fallen, oldest first
var corpses: Array[int] = []
var _fell := {}                       ## handle -> how many of our turns have begun since
var _sinking: Array[Dictionary] = []  ## {h, xf, wait, t}: on their way into the ground
const SINK := 1.6                     ## seconds one of them takes to go

## one of our turns begins: the dead of the turn before are thinned to half, those of the one before that to a few, and
## then the ground is clear. Where the lines meet for five turns there would be no telling the living from the rest
func thin_dead() -> void:
	var stay: Array[int] = []
	for i in corpses.size():
		var h := corpses[i]
		_fell[h] = int(_fell.get(h, 0)) + 1
		var pick := (h * 7919 + (h >> 16) * 31) % 12
		if _fell[h] >= 3 or _fell[h] == 2 and pick > 1 or _fell[h] == 1 and pick > 5:
			_fell.erase(h)
			_sinking.append({"h": h, "xf": transform_of(h), "wait": randf() * 1.4, "t": 0.0})
		else: stay.append(h)
	corpses = stay

func _sink(d: float) -> void:
	if _sinking.is_empty(): return
	for x in _sinking:
		if x.wait > 0.0: x.wait -= d; continue
		x.t += d / SINK
		if x.t >= 1.0: remove(int(x.h)); continue
		var xf: Transform3D = x.xf
		xf.origin.y -= 0.75 * x.t * x.t
		place(int(x.h), xf)
	_sinking = _sinking.filter(func(x: Dictionary) -> bool: return x.t < 1.0)

func remove(h: int) -> void:
	_fell.erase(h)
	var b: Batch = blist[h >> 16]
	var i := h & 0xffff
	# park it at the company so the batch's bounds stay tight
	b.xf[i] = Transform3D(Basis.from_scale(Vector3.ZERO), b.hide_at)
	b.put(i, b.xf[i])
	b.free_slots.append(i)
	track.erase(h)
	if worn.has(h):
		remove(worn[h])
		worn.erase(h)

func place(h: int, xf: Transform3D) -> void:
	var b: Batch = blist[h >> 16]
	var i := h & 0xffff
	b.xf[i] = xf
	b.hide_at = xf.origin
	b.put(i, xf)
	if worn.has(h): place(worn[h], xf)

func kit_of(h: int) -> String:
	return blist[h >> 16].kit

func transform_of(h: int) -> Transform3D:
	return blist[h >> 16].xf[h & 0xffff]

## start a clip now, or `delay` seconds from now (the current clip holds until then), crossfading
## from whatever was playing. `phase` starts a looping clip part way through so men don't move in step.
## `rate` plays it faster or slower (a run matched to the ground a company covers).
func play(h: int, clip: String, delay := 0.0, phase := 0.0, rate := 1.0) -> void:
	var b: Batch = blist[h >> 16]
	var i := h & 0xffff
	var cur := b.state.get_pixel(i, 0)
	var cr := b.state.get_pixel(i, 1)
	var packed: float = _clips_of(b.kit)[clip]
	if cur.r == packed and is_equal_approx(cr.r, rate) and int(packed) % 2 == 1 and delay == 0.0:
		return     # already looping this clip (the table's loop bit)
	var start := now() + delay - phase / rate
	_set_state(b, i, packed, start, cur.r, cur.g, rate, cr.r)
	var was: Array = track.get(h, ["", 0.0, 1.0])
	track[h] = [clip, start, rate, was[0], was[1], was[2]]
	if worn.has(h): _follow(worn[h], h)

## the same clip from the same moment, so a pole stays in the fist that holds it
func _follow(w: int, h: int) -> void:
	var from: Batch = blist[h >> 16]
	var to: Batch = blist[w >> 16]
	for row in 2: to.state.set_pixel(w & 0xffff, row, from.state.get_pixel(h & 0xffff, row))
	to.dirty = true

# ------------------------------------------------------------------ riders

## the clip each soldier plays, by handle: [clip, start, rate, previous clip, its start, its rate]
var track := {}
static var saddle := {}                 ## horse clip -> Array[Transform3D], the seat for each frame
static var saddle_speed := {}           ## horse clip -> ground speed in m/s it was animated for

static func load_saddle() -> bool:
	if not saddle.is_empty(): return true
	var f := FileAccess.open("res://assets/horses/saddle.json", FileAccess.READ)
	if not f: return false
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	saddle_speed = d.speed
	for c: String in d.clips:
		var arr: Array[Transform3D] = []
		for r: Array in d.clips[c]:
			arr.append(Transform3D(Basis(Vector3(r[0], r[4], r[8]), Vector3(r[1], r[5], r[9]), Vector3(r[2], r[6], r[10])), Vector3(r[3], r[7], r[11])))
		saddle[c] = arr
	return true

## where crew seat `seat` is on beast or machine `h` right now, in its own space (a set's "seats":
## the mahout on an elephant's neck, the men in its tower, the driver and warrior in a chariot)
func mount(h: int, seat: String) -> Transform3D:
	var b: Batch = blist[h >> 16]
	var by_clip: Dictionary = sets[kit_set[b.kit]].seats.get(seat, {})
	var tr: Array = track.get(h, ["idle", 0.0, 1.0, "", 0.0, 1.0])
	var cur := _frame_of(by_clip, tr[0], tr[1], tr[2], h)
	if tr[3] != "":
		var k := clampf((now() - float(tr[1])) / 0.18, 0.0, 1.0)
		if k < 1.0: return _frame_of(by_clip, tr[3], tr[4], tr[5], h).interpolate_with(cur, k)
	return cur

## seat names a kit's set offers
static func seats_of(kit: String) -> Array:
	return sets[kit_set[kit]].seats.keys() if kit_set.has(kit) else []

## a set's own ground speed (m/s) for a clip, for matching a gait to the ground covered
static func speed_of(kit: String, clip: String) -> float:
	if not kit_set.has(kit): return 0.0
	return float(sets[kit_set[kit]].meta.get("speed", {}).get(clip, 0.0))

func _frame_of(by_clip: Dictionary, clip: String, start: float, rate: float, h: int) -> Transform3D:
	var frames: Array = by_clip.get(clip, by_clip.get("idle", []))
	if frames.is_empty(): return Transform3D()
	var f := maxf(0.0, (now() - start) * FPS * rate)
	var n := frames.size()
	var loop := int(_clips_of(blist[h >> 16].kit).get(clip, 0.0)) % 2 == 1
	f = fmod(f, float(n - 1)) if loop else minf(f, float(n - 1))
	var i := int(f)
	var j := mini(i + 1, n - 1)
	return (frames[i] as Transform3D).interpolate_with(frames[j], f - float(i))

## where the saddle is on horse `h` right now, in the horse's own space
func seat(h: int) -> Transform3D:
	load_saddle()
	var tr: Array = track.get(h, ["idle", 0.0, 1.0, "", 0.0, 1.0])
	var cur := _seat_at(tr[0], tr[1], tr[2], h)
	if tr[3] != "":
		var k := clampf((now() - float(tr[1])) / 0.18, 0.0, 1.0)
		if k < 1.0: return _seat_at(tr[3], tr[4], tr[5], h).interpolate_with(cur, k)
	return cur

func _seat_at(clip: String, start: float, rate: float, h: int) -> Transform3D:
	var frames: Array = saddle.get(clip, saddle.get("idle", []))
	if frames.is_empty(): return Transform3D(Basis(), Vector3(0, 1.42, 0))
	var f := maxf(0.0, (now() - start) * FPS * rate)
	var n := frames.size()
	var loop := int(_clips_of(blist[h >> 16].kit).get(clip, 0.0)) % 2 == 1
	f = fmod(f, float(n - 1)) if loop else minf(f, float(n - 1))
	var i := int(f)
	var j := mini(i + 1, n - 1)
	return (frames[i] as Transform3D).interpolate_with(frames[j], f - float(i))

func _set_state(b: Batch, i: int, packed: float, start: float, prev: float, prev_t: float, rate := 1.0, prev_rate := 1.0) -> void:
	b.state.set_pixel(i, 0, Color(packed, start, prev, prev_t))
	b.state.set_pixel(i, 1, Color(rate, prev_rate, 0, 0))
	b.dirty = true
