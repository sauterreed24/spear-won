class_name Poses
extends RefCounted
## What the men have to do at the Caudine Forks that nobody was filmed doing: lie flat on a hill with their shields on their
## backs, hold a spare shield up on a skyline, and sit down in the grass. Each is worked out from how they stand by turning
## whole limbs about the joints of the skeleton in humans.json, and added to the crowd's own table as a clip like the others.
## learn() is called before a field that needs them is built. It does nothing the second time.

const JOINT := {
	"thigh_l": Vector3(-0.1143, 0.9712, 0.036), "thigh_r": Vector3(0.1143, 0.9712, 0.036),
	"calf_l": Vector3(-0.1143, 0.5424, 0.0361), "calf_r": Vector3(0.1143, 0.5424, 0.0361),
	"foot_l": Vector3(-0.1143, 0.0865, 0.0875), "foot_r": Vector3(0.1143, 0.0865, 0.0875),
	"spine_01": Vector3(0.0, 1.0769, 0.0105), "neck_01": Vector3(0.0, 1.5205, 0.0414),
	"upperarm_l": Vector3(-0.212, 1.4555, 0.0654), "upperarm_r": Vector3(0.212, 1.4555, 0.0654),
	"lowerarm_l": Vector3(-0.463, 1.4555, 0.073), "lowerarm_r": Vector3(0.463, 1.4555, 0.073)}
## each joint and the one it hangs from
const FROM := {"spine_01": "", "neck_01": "spine_01", "upperarm_l": "spine_01", "lowerarm_l": "upperarm_l", "upperarm_r": "spine_01", "lowerarm_r": "upperarm_r",
	"thigh_l": "", "calf_l": "thigh_l", "foot_l": "calf_l", "thigh_r": "", "calf_r": "thigh_r", "foot_r": "calf_r"}
## the bone a joint's turning starts at takes everything after it in the list with it, up to here
const TO := {"spine_01": 54, "neck_01": 6, "upperarm_l": 30, "lowerarm_l": 30, "upperarm_r": 54, "lowerarm_r": 54, "thigh_l": 59, "calf_l": 59, "foot_l": 59, "thigh_r": 64, "calf_r": 64, "foot_r": 64}
const ARMS := ["w_spear", "w_pike", "w_jav", "w_lance"]      ## go with the right hand
const FULL := 14                                               ## pictures from standing to down

static func known() -> bool: return Crowd.clips.has("lie")

static func learn() -> void:
	if not Crowd.ready_data() or known(): return
	var rows: Array[PackedFloat32Array] = []
	var raw := FileAccess.get_file_as_bytes(Crowd.DIR + "anim.bin")
	var wide := int(Crowd.meta.anim_floats_per_row)
	var at := int(Crowd.meta.anim_rows)
	for c: String in ["lie", "lie_down", "lie_up", "sit", "sit_down", "hail", "kneel", "kneel_down", "roof", "roof_down"]:
		var n: int = {"lie": 2, "sit": 2, "hail": 25, "kneel": 2, "roof": 2}.get(c, FULL)
		for i in n:
			var k := smoothstep(0.0, 1.0, float(i) / (n - 1))
			match c:
				"lie": rows.append(_row(raw, wide, "idle", 0, _lie(1.0)))
				"lie_down": rows.append(_row(raw, wide, "idle", 0, _lie(k)))
				"lie_up": rows.append(_row(raw, wide, "idle", 0, _lie(1.0 - k)))
				"sit": rows.append(_row(raw, wide, "idle_free", 0, _sit(1.0)))
				"sit_down": rows.append(_row(raw, wide, "idle_free", 0, _sit(k)))
				"kneel": rows.append(_row(raw, wide, "ready", 0, _kneel(1.0)))
				"kneel_down": rows.append(_row(raw, wide, "ready", 0, _kneel(k)))
				"roof": rows.append(_row(raw, wide, "ready", 0, _roof(1.0)))
				"roof_down": rows.append(_row(raw, wide, "ready", 0, _roof(k)))
				"hail": rows.append(_row(raw, wide, "idle", 0, _hail(sin(TAU * i / (n - 1.0)))))
		var loop := c in ["lie", "sit", "hail", "kneel", "roof"]
		Crowd.meta.clips[c] = {"row": at, "frames": n, "loop": loop, "fps": 24}
		Crowd.clips[c] = float((at * 256 + n) * 2 + (1 if loop else 0))
		at += n
	for r in rows: raw.append_array(r.to_byte_array())
	Crowd.meta.anim_rows = at
	Crowd.anim_tex = ImageTexture.create_from_image(Image.create_from_data(wide / 4, at, false, Image.FORMAT_RGBAF, raw))

## {joint: how far it is turned in all, not on top of what it hangs from, "all": the whole man, "at": and where he is put}
static func _lie(k: float) -> Dictionary:
	return {"all": Basis(Vector3.RIGHT, deg_to_rad(-86.0 * k)), "at": Vector3(0, 0.13 * k, 0.55 * k),
		"neck_01": Basis(Vector3.RIGHT, deg_to_rad(38.0 * k)), "upperarm_l": Basis(Vector3.UP, deg_to_rad(165.0 * k)), "lowerarm_l": Basis(Vector3.UP, deg_to_rad(165.0 * k))}

static func _sit(k: float) -> Dictionary:
	var x := func(a: float) -> Basis: return Basis(Vector3.RIGHT, deg_to_rad(a * k))
	return {"at": Vector3(0, -0.83 * k, 0.12 * k), "thigh_l": x.call(133.0), "calf_l": x.call(38.0), "foot_l": x.call(5.0), "thigh_r": x.call(126.0), "calf_r": x.call(30.0), "foot_r": x.call(5.0),
		"spine_01": x.call(-24.0), "neck_01": x.call(-46.0), "upperarm_l": x.call(34.0), "lowerarm_l": x.call(48.0), "upperarm_r": x.call(34.0), "lowerarm_r": x.call(48.0)}

## on one knee behind the shield, with the point out in front
static func _kneel(k: float) -> Dictionary:
	var x := func(a: float) -> Basis: return Basis(Vector3.RIGHT, deg_to_rad(a * k))
	return {"at": Vector3(0, -0.45 * k, 0), "thigh_l": x.call(80.0), "calf_l": x.call(0.0), "foot_l": x.call(0.0), "thigh_r": x.call(-8.0), "calf_r": x.call(-88.0), "foot_r": x.call(-60.0)}

## the shield flat over his head
static func _roof(k: float) -> Dictionary:
	var x := func(a: float) -> Basis: return Basis(Vector3.RIGHT, deg_to_rad(a * k))
	return {"upperarm_l": x.call(80.0), "lowerarm_l": x.call(88.0)}

static func _hail(s: float) -> Dictionary:
	var x := func(a: float) -> Basis: return Basis(Vector3.RIGHT, deg_to_rad(a))
	return {"upperarm_l": x.call(150.0 + 10.0 * s), "lowerarm_l": x.call(18.0 + 14.0 * s), "neck_01": x.call(8.0)}

static func _row(raw: PackedByteArray, wide: int, clip: String, frame: int, how: Dictionary) -> PackedFloat32Array:
	var bones: Array = Crowd.meta.bones
	var f := raw.slice((int(Crowd.meta.clips[clip].row) + frame) * wide * 4, (int(Crowd.meta.clips[clip].row) + frame + 1) * wide * 4).to_float32_array()
	var was: Array[Transform3D] = []
	for b in bones.size(): was.append(Crowd._xf12(Array(f.slice(b * 12, b * 12 + 12))))
	var moved := {"": Transform3D()}
	var on := {}
	for j: String in FROM:
		var first := bones.find(j)
		var p: Transform3D = moved[FROM[j]]
		var at: Vector3 = was[first] * (JOINT[j] as Vector3)
		var r: Basis = how.get(j, p.basis)
		moved[j] = Transform3D(r, p * at - r * at)
		for b in range(first, int(TO[j]) + 1): on[b] = j
	for w: String in ARMS: on[bones.find(w)] = "lowerarm_r"
	var all := Transform3D(how.get("all", Basis()), how.get("at", Vector3.ZERO))
	var out := PackedFloat32Array()
	for b in bones.size():
		var t: Transform3D = all * (moved[on.get(b, "")] as Transform3D) * was[b]
		for r in 3: out.append_array([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r]])
	return out
