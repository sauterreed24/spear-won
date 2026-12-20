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

static var meta: Dictionary = {}
static var anim_tex: ImageTexture
static var meshes: Dictionary = {}      ## kit -> ArrayMesh
static var shader: Shader
static var textures: Dictionary = {}
static var clips: Dictionary = {}       ## name -> packed float for the shader
static var kit_names: Array = []
## other data sets drawn by the same crowd and shader, each with its own bones, clips and table:
## the horses (tools/art/horses.py). Kits of every set live in one Crowd side by side.
const SETS := {"horses": "res://assets/horses/horses.json"}
static var sets: Dictionary = {}        ## set name -> {meta, anim_tex, clips, dir}
static var kit_set: Dictionary = {}     ## kit -> set name, for kits outside humans.json

## how many men of a kit show each optional part: badge (army sign), beards, hair
const PARTS := {
	"hoplite": [0.0, 0.8, 1.0], "hoplite_mac": [1.0, 0.0, 1.0], "hero_mac": [1.0, 0.0, 1.0], "pikeman": [0.0, 0.0, 1.0],
	"swordsman": [0.0, 0.5, 1.0], "skirmisher": [0.0, 0.6, 1.0], "archer": [0.0, 0.7, 1.0], "slinger": [0.0, 0.7, 1.0],
}

class Batch:
	var kit: String
	var group: int
	var far := false
	var hide_at := Vector3.ZERO
	var mm: MultiMesh
	var mmi: MultiMeshInstance3D
	var mat: ShaderMaterial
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
	kit_names = meta.kits.keys().filter(func(k: String): return not k.ends_with("@far"))
	for name in meta.clips:
		var c: Dictionary = meta.clips[name]
		clips[name] = float((int(c.row) * 256 + int(c.frames)) * 2 + (1 if c.loop else 0))
	shader = load("res://view/crowd/soldier.gdshader")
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
	var raw := FileAccess.get_file_as_bytes(dir + "anim.bin")
	var img := Image.create_from_data(int(m.anim_floats_per_row) / 4, int(m.anim_rows), false, Image.FORMAT_RGBAF, raw)
	var cl := {}
	for name: String in m.clips:
		var c: Dictionary = m.clips[name]
		cl[name] = float((int(c.row) * 256 + int(c.frames)) * 2 + (1 if c.loop else 0))
	sets[set_name] = {"meta": m, "anim_tex": ImageTexture.create_from_image(img), "clips": cl, "dir": dir}
	for k: String in m.kits: kit_set[k] = set_name
	if shader == null: shader = load("res://view/crowd/soldier.gdshader")
	return true

static func _clips_of(kit: String) -> Dictionary:
	return sets[kit_set[kit]].clips if kit_set.has(kit) else clips

## let go of the shared meshes and textures before the engine shuts its servers down; GDScript frees
## static variables after that, and freeing GPU resources then corrupts memory on exit
static func release() -> void:
	meta = {}; anim_tex = null; meshes = {}; shader = null; textures = {}; clips = {}; kit_names = []
	sets = {}; kit_set = {}

static func has_kit(kit: String) -> bool:
	if kit.ends_with("@far"): return false
	if ready_data() and meta.kits.has(kit): return true
	for set_name: String in SETS: load_set(set_name)
	return kit_set.has(kit)

## a clip's length in seconds; `kit` picks the data set (a horse's clips are not a man's)
static func clip_len(name: String, kit := "") -> float:
	var c: Dictionary = (sets[kit_set[kit]].meta if kit_set.has(kit) else meta).clips[name]
	return (float(c.frames) - 1.0) / FPS

static func mesh(kit: String) -> ArrayMesh:
	if meshes.has(kit): return meshes[kit]
	var m: Dictionary = meta
	var dir := DIR
	if kit_set.has(kit):
		m = sets[kit_set[kit]].meta; dir = sets[kit_set[kit]].dir
	if not m.kits.has(kit) and kit.ends_with("@far"): return mesh(kit.trim_suffix("@far"))
	var k: Dictionary = m.kits[kit]
	var raw := FileAccess.get_file_as_bytes(dir + k.file)
	var am := ArrayMesh.new()
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
	for s in k.surfaces:
		var a: Dictionary = s.arrays
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _v3(_floats(raw, a.pos))
		arrays[Mesh.ARRAY_NORMAL] = _v3(_floats(raw, a.nrm))
		arrays[Mesh.ARRAY_TEX_UV] = _v2(_floats(raw, a.uv))
		arrays[Mesh.ARRAY_CUSTOM0] = _floats(raw, a.bones)
		arrays[Mesh.ARRAY_CUSTOM1] = _floats(raw, a.weights)
		arrays[Mesh.ARRAY_CUSTOM2] = _floats(raw, a.extra)
		# the material colour of each vertex: COLOR is left to the soldier's own colour
		arrays[Mesh.ARRAY_CUSTOM3] = _floats(raw, a.col)
		var ib: Array = a.idx
		arrays[Mesh.ARRAY_INDEX] = raw.slice(int(ib[0]), int(ib[0]) + int(ib[1])).to_int32_array()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	# animated men reach well outside their rest pose (pikes, falling bodies)
	am.custom_aabb = AABB(Vector3(-6, -0.5, -6), Vector3(12, 3.5, 12))
	meshes[kit] = am
	return am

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
	RenderingServer.global_shader_parameter_set("crowd_time", now())
	for b: Batch in batches.values():
		if b.dirty:
			b.state_tex.update(b.state)
			b.dirty = false

func _batch(kit: String, group: int) -> Batch:
	var key := "%s|%d" % [kit, group]
	if batches.has(key): return batches[key]
	var b := Batch.new()
	b.kit = kit
	b.group = group
	b.mm = MultiMesh.new()
	b.mm.transform_format = MultiMesh.TRANSFORM_3D
	b.mm.use_colors = true
	b.mm.mesh = mesh(kit)
	b.mat = ShaderMaterial.new()
	b.mat.shader = shader
	b.mat.set_shader_parameter("anim_tex", sets[kit_set[kit]].anim_tex if kit_set.has(kit) else anim_tex)
	if not kit_set.has(kit):
		b.mat.set_shader_parameter("tex_light", textures.light)
		b.mat.set_shader_parameter("tex_dark", textures.dark)
		b.mat.set_shader_parameter("tex_normal", textures.normal)
		b.mat.set_shader_parameter("tex_rough", textures.rough)
	var parts: Array = PARTS.get(kit, [0.0, 0.5, 1.0])
	b.mat.set_shader_parameter("badge", parts[0])
	b.mat.set_shader_parameter("beards", parts[1])
	b.mat.set_shader_parameter("hair", parts[2])
	b.mmi = MultiMeshInstance3D.new()
	b.mmi.multimesh = b.mm
	b.mmi.material_override = b.mat
	if Quality.get_level() == 0: b.mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b.mmi)
	batches[key] = b
	blist.append(b)
	_grow(b, CAP)
	return b

## switch a company between its detailed and its distant meshes
func set_far(group: int, far: bool) -> void:
	for b: Batch in blist:
		if b.group == group and b.far != far:
			b.far = far
			b.mm.mesh = mesh(b.kit + ("@far" if far else ""))

func _grow(b: Batch, cap: int) -> void:
	var old := b.xf.size()
	b.xf.resize(cap)
	b.color.resize(cap)
	var st := Image.create(cap, 2, false, Image.FORMAT_RGBAF)
	if b.state: st.blit_rect(b.state, Rect2i(0, 0, old, 2), Vector2i.ZERO)
	for i in range(old, cap): st.set_pixel(i, 1, Color(1, 1, 0, 0))
	b.state = st
	b.state_tex = ImageTexture.create_from_image(st)
	b.mat.set_shader_parameter("state_tex", b.state_tex)
	for i in range(old, cap):
		b.xf[i] = Transform3D(Basis.from_scale(Vector3.ZERO), b.hide_at)
		b.color[i] = Color(1, 1, 1, 0)
	for i in range(cap - 1, old - 1, -1): b.free_slots.append(i)
	b.mm.instance_count = cap
	b.mm.visible_instance_count = b.used
	for i in cap:
		b.mm.set_instance_transform(i, b.xf[i])
		b.mm.set_instance_color(i, b.color[i])

## a new soldier of a kit; tint is the army's colour and seed (0..1) varies his face, skin and beard
func add(kit: String, tint: Color, seed: float, group := 0) -> int:
	var b := _batch(kit, group)
	if b.free_slots.is_empty(): _grow(b, b.xf.size() * 2)
	var i: int = b.free_slots.pop_back()
	b.used = maxi(b.used, i + 1)
	b.mm.visible_instance_count = b.used
	var c := Color(tint.r, tint.g, tint.b, clampf(seed, 0.0, 0.999))
	b.color[i] = c
	b.mm.set_instance_color(i, c)
	_set_state(b, i, _clips_of(kit).idle, now() - randf() * 2.5, 0.0, 0.0)
	return (blist.find(b) << 16) | i

func remove(h: int) -> void:
	var b: Batch = blist[h >> 16]
	var i := h & 0xffff
	# park it at the company so the batch's bounds stay tight
	b.xf[i] = Transform3D(Basis.from_scale(Vector3.ZERO), b.hide_at)
	b.mm.set_instance_transform(i, b.xf[i])
	b.free_slots.append(i)

func place(h: int, xf: Transform3D) -> void:
	var b: Batch = blist[h >> 16]
	var i := h & 0xffff
	b.xf[i] = xf
	b.hide_at = xf.origin
	b.mm.set_instance_transform(i, xf)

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
	_set_state(b, i, packed, now() + delay - phase / rate, cur.r, cur.g, rate, cr.r)

func _set_state(b: Batch, i: int, packed: float, start: float, prev: float, prev_t: float, rate := 1.0, prev_rate := 1.0) -> void:
	b.state.set_pixel(i, 0, Color(packed, start, prev, prev_t))
	b.state.set_pixel(i, 1, Color(rate, prev_rate, 0, 0))
	b.dirty = true
