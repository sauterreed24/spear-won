extends GutTest
## The road between battles: every road does on the field what the map says it does, pays once, and the map
## can be walked with the mouse or the keyboard.

func _camp(ch: int, road := -1) -> Campaign:
	var c := Campaign.create()
	c.data.ch = ch
	if road >= 0: c.data.flags["road_" + str(Campaign.CHAPTERS[ch].id)] = road
	return c

func _build(ch: int, road := -1) -> Battle:
	var c := _camp(ch, road)
	return Chapters.make(Chapters.key_for(Campaign.CHAPTERS[ch].id, c.data.flags)).build(c, 1.0, 7)

func _gates(b: Battle) -> int:
	var n := 0
	for c in b.map.cells: if c.has_gate() and c.gate_side == "B" and c.gate_hp > 0: n += c.gate_hp
	return n

func test_every_battle_after_eryx_has_two_roads_from_where_the_last_one_ended() -> void:
	for ch in range(1, Campaign.CHAPTERS.size()):
		var id: String = Campaign.CHAPTERS[ch].id
		assert_eq(Roads.asks(id), ch >= 2, "%s asks which road" % id)
		assert_true(Roads.NEWS.has(id), id + " says where things stand")
		for r: Dictionary in Roads.of(id):
			assert_eq(r.line[-1], Roads.AT[id], "%s: %s ends at the battle" % [id, r.n])
			if id != "landing": assert_eq(r.line[0], Roads.AT[Campaign.CHAPTERS[ch - 1].id], "%s: %s starts at the last one" % [id, r.n])
			if not Roads.asks(id): continue
			var good := false
			var bad := false
			for e: Array in Roads.effects(r):
				if e[1]: good = true
				else: bad = true
			assert_true(good and bad, "%s: %s gives something and costs something" % [id, r.n])

func test_a_road_pays_once_and_is_kept_in_the_save() -> void:
	var c := _camp(3)
	var t0 := int(c.data.talents)
	var k0 := int(c.data.sup.get("kit", 0))
	Roads.take(c, "lily", 1)
	assert_eq(int(c.data.talents), t0 + 90)
	assert_eq(int(c.data.sup.kit), k0 + 1)
	Roads.take(c, "lily", 1)
	Roads.take(c, "lily", 0)
	assert_eq(int(c.data.talents), t0 + 90, "no second payment")
	var back := Campaign.new()
	back.data = JSON.parse_string(JSON.stringify(c.data))
	assert_eq(Roads.picked(back, "lily"), 1)
	assert_eq(Roads.arrival(back, "lily").size(), 1, "somebody mentions it")

## every company he has here, with the two he may be hiding for a plan
func _all_his(b: Battle) -> int: return b.units.filter(func(u: Unit) -> bool: return u.side == "B" and (u.alive() or u.hid)).size()

func test_each_road_changes_the_field_as_written() -> void:
	for ch in range(2, Campaign.CHAPTERS.size()):
		var id: String = Campaign.CHAPTERS[ch].id
		var plain := _build(ch)
		for i in 2:
			var r: Dictionary = Roads.of(id)[i]
			var b := _build(ch, i)
			var why := "%s: %s" % [id, r.n]
			var want: int = _all_his(plain) + r.get("foes", []).size() - r.get("late", []).size()
			assert_eq(_all_his(b), want, why + ", enemy companies")
			if r.has("gate"): assert_almost_eq(float(_gates(b)), _gates(plain) * float(r.gate), 2.0, why + ", gates")
			else: assert_eq(_gates(b), _gates(plain), why + ", gates")
			for u in b.side_units("A"):
				if u.ally: continue
				assert_gte(u.fat, float(r.get("fat", 0)), why + ", tired")
				if r.has("mor"): assert_lt(u.mor, float(u.mor_max), why + ", shaken")

func test_companies_you_got_ahead_of_arrive_and_only_once() -> void:
	for ch in range(2, Campaign.CHAPTERS.size()):
		var id: String = Campaign.CHAPTERS[ch].id
		for i in 2:
			var late: Array = Roads.of(id)[i].get("late", [])
			if late.is_empty(): continue
			var b := _build(ch, i)
			# they are still owed after a save in the middle of the battle
			var data: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
			b = Battle.from_dict(data, [], {})
			var sc: Scenario = b.scenario
			var n := b.side_units("B").size()
			Roads.turn(sc, Roads.LATE - 1, "B")
			assert_eq(b.side_units("B").size(), n, id + ": not yet")
			Roads.turn(sc, Roads.LATE, "A")
			assert_eq(b.side_units("B").size(), n, id + ": not on our turn")
			Roads.turn(sc, Roads.LATE, "B")
			assert_eq(b.side_units("B").size(), n + late.size(), id + ": here they are")
			Roads.turn(sc, Roads.LATE + 1, "B")
			assert_eq(b.side_units("B").size(), n + late.size(), id + ": and no more")

func test_the_map_walks_the_road_you_pick() -> void:
	UIKit.init()
	var c := _camp(2)
	var t0 := int(c.data.talents)
	var m := RoadMap.new(c)
	add_child_autofree(m)
	await wait_process_frames(3)
	assert_true(m._go.disabled, "nothing to march on yet")
	m._march()
	assert_eq(Roads.picked(c, "halycus"), -1, "no road, no march")
	var k := InputEventKey.new()
	k.keycode = KEY_1
	k.pressed = true
	m._unhandled_key_input(k)
	assert_eq(m.sel, 0)
	watch_signals(m)
	m._march()
	m.pick(1)
	assert_eq(m.sel, 0, "no changing your mind on the road")
	assert_eq(int(c.data.talents), t0 + 80)
	m.skip = true
	for i in 90:
		m._process(0.05)
	assert_signal_emit_count(m, "arrived", 1)

# ------------------------------------------------------------------ the mainland

func _map(ch: int) -> RoadMap:
	UIKit.init()
	var m := RoadMap.new(_camp(ch))
	add_child_autofree(m)
	return m

func _index(id: String) -> int:
	for i in Campaign.CHAPTERS.size(): if Campaign.CHAPTERS[i].id == id: return i
	return -1

func _on_land(m: RoadMap, p: Vector2) -> bool:
	for coast: Array in [RoadMap.ITALY, RoadMap.SICILY, RoadMap.AFRICA]:
		var pts := PackedVector2Array()
		for q: Array in coast: pts.append(m.at(q))
		if Geometry2D.is_point_in_polygon(p, pts): return true
	return false

func test_the_coasts_are_drawn_without_crossing_themselves() -> void:
	for coast: Array in [RoadMap.ITALY, RoadMap.SICILY, RoadMap.AFRICA, RoadMap.EPIRUS] + RoadMap.FAR_ISLES + RoadMap.ISLES:
		var pts := PackedVector2Array()
		for q: Array in coast: pts.append(Vector2(q[0], q[1]))
		assert_gt(Geometry2D.triangulate_polygon(pts).size(), 0, "the coast from %s" % str(coast[0]))

func test_only_the_maps_that_reach_italy_have_the_mainland_on_them() -> void:
	for ch in range(1, Campaign.CHAPTERS.size()):
		var id: String = Campaign.CHAPTERS[ch].id
		assert_true(RoadMap.FRAME.has(id), id + " has a map")
		var m := _map(ch)
		assert_eq(m._far, id in ["forks", "luceria", "vesuvius", "rome"], id)
		assert_eq(m._towns.any(func(t: Array) -> bool: return t[0] == "Luceria"), id in ["forks", "luceria", "vesuvius"], id)

func test_the_ships_keep_to_the_water_and_the_army_to_the_land_on_the_way_to_the_forks() -> void:
	var m := _map(_index("forks"))
	await wait_process_frames(2)
	for i in m.roads.size():
		var r: Dictionary = m.roads[i]
		var line: Array = r.line
		for j in line.size():
			var on := _on_land(m, m.at(line[j]))
			if j > 0 and j < int(r.ashore): assert_false(on, "%s: point %d is at sea" % [r.n, j])
			elif j > int(r.ashore): assert_true(on, "%s: point %d is ashore" % [r.n, j])
		# and between them, once they're clear of the harbour
		for j in range(RoadMap.STEPS, (int(r.ashore) - 1) * RoadMap.STEPS): assert_false(_on_land(m, m._paths[i][j]), "%s: %d" % [r.n, j])

func test_everything_named_on_the_way_through_italy_is_on_dry_land_and_in_the_window(p: Array = use_parameters([["forks", 10], ["luceria", 4], ["vesuvius", 4]])) -> void:
	var m := _map(_index(p[0]))
	await wait_process_frames(2)
	assert_gt(m._towns.size(), int(p[1]))
	for t: Array in m._towns:
		assert_true(_on_land(m, m._town_at(t)), t[0])
		assert_true(m._free.grow(10).has_point(m._town_at(t)), t[0])
	for i in m._paths.size(): for q: Vector2 in m._paths[i]: assert_true(m._free.has_point(q), "%s stays on the map" % m.roads[i].n)
