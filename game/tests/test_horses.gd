extends GutTest
## The horses (tools/art/horses.py) load into the same crowd as the soldiers: their kits, clips and
## animation table fit together, a rider's seat is given for every frame, and the crowd plays horse
## clips from the horses' own table without disturbing the men's.

const CLIPS := {"idle": true, "walk": true, "trot": true, "gallop": true, "rear": false, "hit": false, "die": false}

func test_horse_data_fits_together() -> void:
	assert_true(Crowd.has_kit("horse"), "the Greek cavalry horse is there")
	assert_true(Crowd.has_kit("horse_bare"), "the Numidian horse is there")
	var m: Dictionary = Crowd.sets.horses.meta
	assert_eq(int(m.anim_floats_per_row), m.bones.size() * 12, "a 3x4 matrix per bone per row")
	var rows := 0
	for c: String in CLIPS:
		assert_true(m.clips.has(c), "clip " + c)
		var cl: Dictionary = m.clips[c]
		assert_eq(bool(cl.loop), CLIPS[c], c + " loops as it should")
		assert_lt(int(cl.frames), 256, c + " fits the shader's packing")
		rows += int(cl.frames)
	assert_eq(rows, int(m.anim_rows), "every row belongs to a clip")
	for k: String in ["horse", "horse_bare", "horse@far", "horse_bare@far"]:
		var tris := 0
		for s: Dictionary in m.kits[k].surfaces: tris += int(s.tris)
		assert_lt(tris, 1600 if k.ends_with("@far") else 4600, k + " keeps to the crowd budget")
	# every baked matrix is a rotation (the ribs may widen a little when breathing) and stays near the horse
	var raw := FileAccess.get_file_as_bytes("res://assets/horses/anim.bin").to_float32_array()
	var bad := 0
	for r in range(0, int(m.anim_rows), 7):
		for b in m.bones.size():
			var o: int = r * int(m.anim_floats_per_row) + b * 12
			var x := Vector3(raw[o], raw[o + 4], raw[o + 8]); var y := Vector3(raw[o + 1], raw[o + 5], raw[o + 9])
			var t := Vector3(raw[o + 3], raw[o + 7], raw[o + 11])
			if absf(x.length() - 1.0) > 0.03 or absf(y.length() - 1.0) > 0.03 or absf(x.dot(y)) > 0.03 or t.length() > 4.0: bad += 1
	assert_eq(bad, 0, "no broken matrices")

func test_saddle_has_every_frame() -> void:
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/horses/saddle.json"))
	var m: Dictionary = Crowd.sets.horses.meta
	for c: String in CLIPS:
		assert_eq(s.clips[c].size(), int(m.clips[c].frames), "a seat for every frame of " + c)
		assert_eq(s.clips[c][0].size(), 12, "a 3x4 transform")
	var seat: Array = s.clips.idle[0]
	assert_almost_eq(float(seat[7]), 1.42, 0.08, "the seat is on the back, about withers height")

func test_crowd_plays_horses_beside_men() -> void:
	var crowd := Crowd.new()
	add_child_autofree(crowd)
	var h := crowd.add("horse", Color(0.6, 0.1, 0.1), 0.3)
	crowd.place(h, Transform3D(Basis(), Vector3(1, 0, 2)))
	crowd.play(h, "gallop")
	crowd.play(h, "die", 0.2)
	assert_gt(Crowd.clip_len("gallop", "horse"), 0.3, "a gallop stride")
	assert_almost_eq(Crowd.clip_len("die", "horse"), 2.5, 0.01, "the horse's own die clip, not a man's")
	if Crowd.has_kit("hoplite"):
		var man := crowd.add("hoplite", Color(0.6, 0.1, 0.1), 0.3)
		crowd.play(man, "march")
		assert_ne(Crowd.clip_len("die"), Crowd.clip_len("die", "horse"), "men keep their own clips")
		assert_eq(crowd.transform_of(h).origin, Vector3(1, 0, 2))
