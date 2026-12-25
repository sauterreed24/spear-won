class_name WarSound
extends RefCounted
## What War's own events sound like: the herald's horn, ships running in, canvas coming off, mules, the spear in the sand,
## the pen and the seal. BattleView hands every event here before it is shown, and nothing waits for a sound. A screen that
## wants one of these at its own moment plays it with Audio.sfx() by the name in ALL, and this one then keeps quiet.
## They are made by tools/audio/war.py.

const ALL := ["war_herald", "war_sails", "war_canvas", "war_mules", "war_spear", "war_pen", "war_seal"]
const FAR := -9.0            ## how much quieter it is when it happens off the screen
const HERE := -4.0           ## and when it happens at your own tent, right beside the ear
const AGAIN := 5.0           ## seconds in which the same one isn't started twice

static func heard(v: BattleView, e: Dictionary) -> void:
	if v.preview or v.b.auto: return
	match e.e:
		"scheme":
			match e.what:
				"prepare": _at(v, "war_mules", int(e.i))
				"seen", "named": if e.kind != "" and (e.what == "seen" or e.get("right", false)): _at(v, "war_canvas", int(e.i))
		"sails": _at(v, "war_sails", int(e.i))
		"spear_in":
			_at(v, "war_sails", int(e.i))
			_later(v, "war_spear", int(e.i), 2.4)
		"herald": _at(v, "war_herald", -1)
		"peace":
			_at(v, "war_pen", -1)
			_later(v, "war_seal", -1, 1.6)
		"gift": _at(v, "coin_cup", int(e.i))

## `i` is the cell it happens at, -1 for right here
static func _at(v: BattleView, n: String, i: int) -> void:
	if Audio.lately(n, AGAIN): return
	if i < 0: Audio.sfx(n, Vector3.INF, HERE); return
	var at := v.field.cell_pos(v.b.map.cells[i])
	if v._on_screen(at): Audio.sfx(n, at, 3.0)
	else: Audio.sfx(n, Vector3.INF, FAR)

static func _later(v: BattleView, n: String, i: int, secs: float) -> void:
	await v.get_tree().create_timer(secs / clampf(v.spd, 1.0, 3.0)).timeout
	if is_instance_valid(v) and v.is_inside_tree(): _at(v, n, i)
