extends GutTest
## Elephants, chariots and the stone-thrower (tools/art/elephants.py, tools/art/machines.py) and the
## crews that work them (tools/art/humans.py --crew) load into the crowd beside the soldiers: their
## clips are all there and fit the shader's packing, seats are given for every frame, the meshes keep
## to their budgets, and a company of each builds its beasts and crews and can lose them.

const SETS := {
	"african": {"kits": ["elephant_afr"], "clips": {"idle": true, "walk": true, "charge": true, "attack": false, "rear": false, "hit": false, "die": false},
		"seats": ["neck", "back"], "budget": [7000, 1500]},
	"indian": {"kits": ["elephant_ind"], "clips": {"idle": true, "walk": true, "charge": true, "attack": false, "rear": false, "hit": false, "die": false},
		"seats": ["neck", "tower_l", "tower_r"], "budget": [7000, 1500]},
	"chariot": {"kits": ["chariot"], "clips": {"idle": true, "roll": true, "attack": false, "hit": false, "die": false},
		"seats": ["driver", "warrior"], "budget": [3000, 1000]},
	"engine": {"kits": ["engine"], "clips": {"idle": true, "roll": true, "shoot": false, "hit": false, "die": false},
		"seats": [], "budget": [3000, 1000]},
	"crew": {"kits": ["crew_driver", "crew_jav", "crew_pike", "crew_crew"],
		"clips": {"drive": true, "drive_whip": false, "crew_idle": true, "push": true, "wind": true, "load": false, "release": false,
			"ride": true, "ride_throw": false, "throw": false, "die": false},
		"seats": [], "budget": [4600, 1600]},
}

func before_all() -> void:
	for name: String in SETS: Crowd.load_set(name)

func test_beast_data_fits_together() -> void:
	for name: String in SETS:
		var want: Dictionary = SETS[name]
		assert_true(Crowd.sets.has(name), name + " loaded")
		if not Crowd.sets.has(name): continue
		var m: Dictionary = Crowd.sets[name].meta
		assert_eq(int(m.anim_floats_per_row), m.bones.size() * 12, name + ": a 3x4 matrix per bone per row")
		var rows := 0
		for c: String in m.clips:
			var cl: Dictionary = m.clips[c]
			assert_lt(int(cl.frames), 256, name + " " + c + " fits the shader's packing")
			rows += int(cl.frames)
		assert_eq(rows, int(m.anim_rows), name + ": every row belongs to a clip")
		for c: String in want.clips:
			assert_true(m.clips.has(c), name + " has clip " + c)
			if m.clips.has(c): assert_eq(bool(m.clips[c].loop), want.clips[c], name + " " + c + " loops as it should")
		for k: String in want.kits:
			assert_true(Crowd.has_kit(k), k + " is there")
			for lod: String in [k, k + "@far"]:
				var tris := 0
				for s: Dictionary in m.kits[lod].surfaces: tris += int(s.tris)
				var cap: int = want.budget[1] if lod.ends_with("@far") else want.budget[0]
				assert_lt(tris, cap, lod + " keeps to its budget")
		var seats: Dictionary = Crowd.sets[name].seats
		for s: String in want.seats:
			assert_true(seats.has(s), name + " seat " + s)
			if not seats.has(s): continue
			for c: String in m.clips:
				assert_eq((seats[s][c] as Array).size(), int(m.clips[c].frames), "%s seat %s has every frame of %s" % [name, s, c])

## every baked matrix is a rotation and stays near the beast; the engine's bowstring bones are
## stretched on purpose (they span the gap between the arm tips and the claw) and its stone shrinks
## away while the real one is in flight
func test_beast_matrices_are_sound() -> void:
	for name: String in ["african", "indian", "chariot", "engine"]:
		if not Crowd.sets.has(name): continue
		var m: Dictionary = Crowd.sets[name].meta
		var raw := FileAccess.get_file_as_bytes(Crowd.sets[name].dir + str(m.anim)).to_float32_array()
		var stretched: Array[int] = []
		for b in m.bones.size():
			if str(m.bones[b]).begins_with("string") or str(m.bones[b]) == "stone": stretched.append(b)
		var bad := 0
		for r in range(0, int(m.anim_rows), 5):
			for b in m.bones.size():
				var o: int = r * int(m.anim_floats_per_row) + b * 12
				var t := Vector3(raw[o + 3], raw[o + 7], raw[o + 11])
				if t.length() > 8.0: bad += 1
				if b in stretched: continue
				var x := Vector3(raw[o], raw[o + 4], raw[o + 8]); var y := Vector3(raw[o + 1], raw[o + 5], raw[o + 9])
				if absf(x.length() - 1.0) > 0.05 or absf(y.length() - 1.0) > 0.05 or absf(x.dot(y)) > 0.05: bad += 1
		assert_eq(bad, 0, name + ": no broken matrices")

func test_engine_says_when_and_where_it_shoots() -> void:
	var m: Dictionary = Crowd.sets.engine.meta
	var rel := float(m.get("release", -1.0))
	assert_between(rel, 0.05, Crowd.clip_len("shoot", "engine") * 0.5, "the stone leaves early in the shot")
	var mz: Array = m.get("muzzle", [])
	assert_eq(mz.size(), 3, "the stone's place in the trough")
	if mz.size() == 3: assert_between(float(mz[1]), 0.8, 2.5, "the trough is about chest height")

func test_companies_build_and_lose_their_beasts() -> void:
	var crowd := Crowd.new()
	add_child_autofree(crowd)
	var was := UnitNode.field_crowd
	UnitNode.field_crowd = crowd
	var cases := {"elephant": ["car", "elephant_afr", 2, 2], "elephantM": ["mac", "elephant_ind", 2, 3], "chariot": ["car", "chariot", 3, 2], "lithobolos": ["mac", "engine", 1, 4]}
	var id := 900
	for t: String in cases:
		var c: Array = cases[t]
		var d := DB.unit(t)
		var v := {"id": id, "t": t, "side": "B", "fac": c[0], "name": t, "title": "", "cls": d.cls, "m": d.get("m", ""), "N": int(d.N),
			"q": 0, "r": 0, "facing": 0, "hp": 30.0, "maxhp": 30.0, "boss": "", "hero": false, "ally": false, "mounted": false, "lvl": 1}
		id += 1
		assert_eq(UnitNode.kit_for(v), c[1], t + " uses its own model")
		var n := UnitNode.new()
		add_child_autofree(n)
		n.setup(v)
		assert_true(n.beasts, t + " is drawn as beasts")
		assert_eq(n.men.size(), c[2], t + " shows the right number")
		var rig: BeastRig = n.men[0].rig
		assert_eq(rig.crew.size(), c[3], t + " has its crew")
		n.anim_move(true, 7.0)
		n.anim_attack(t == "lithobolos")
		n.anim_hurt()
		n._process(0.016)
		for cm: Dictionary in rig.crew:
			assert_lt(crowd.transform_of(cm.h).origin.distance_to(rig.xf.origin), 6.0, t + ": the crew stay with their beast")
		if n.men.size() > 1:
			n.set_hp(30.0 * ((n.men.size() - 1.0) / n.men.size() - 0.05))
			assert_eq(n.men.filter(func(m: Dictionary) -> bool: return m.alive).size(), n.men.size() - 1, t + ": a heavy blow brings one down")
		n.set_hp(0.0)
		assert_eq(n.men.filter(func(m: Dictionary) -> bool: return m.alive).size(), 0, t + ": every beast falls")
		assert_false(rig.alive, t + ": the rig is down")
	UnitNode.field_crowd = was
