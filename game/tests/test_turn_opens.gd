extends GutTest
## Where the view is as one of our turns opens, what is said when they all come at us, and the wreath's cards.

const G := preload("res://tests/field_ground.gd")

func _view(ch: String) -> BattleView:
	seed(7)
	FieldPrompts.enabled = false
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if ch.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(ch).build(c, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 400.0
	b.auto = true
	b.start()
	v.hud.auto = true
	await v.play(b.take_events())
	v._refresh()
	v._sync()
	await wait_process_frames(3)
	v.hud.auto = false
	return v

func after_each() -> void: await wait_process_frames(2)

## some of ours far from Menon, hard up against some of theirs
func _join(v: BattleView, n: int) -> Array[Unit]:
	var b := v.b
	var out: Array[Unit] = []
	var foes := b.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and not Tablet.idle(b, u))
	var ours := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not u.king)
	for o: Unit in foes:
		if out.size() >= n: break
		for c in b.map.within(b.hex_of(o), 1):
			if b.unit_at(c) == null and c.cost() < 3:
				b.place_unit(ours[out.size()], c); out.append(ours[out.size()]); break
	v._sync()
	return out

func test_a_turn_opens_on_the_fight_and_not_on_menon_in_the_grass() -> void:
	var v: BattleView = await _view("luceria")
	var hero := v.b.hero_of("A")
	var men := _join(v, 3)
	assert_eq(men.size(), 3)
	v.rig.look_at_point(v.nodes[hero.id].position, 40.0)
	v._turn_view(v.nodes[hero.id].position)
	var vs := v.get_viewport().get_visible_rect().size
	var seen := v.rig.seen_from_goal(v._thick(v.nodes[hero.id].position))
	assert_gt(seen.size(), 3)
	for p in seen: assert_true(Rect2(Vector2.ZERO, vs).has_point(p), "%s of %s" % [p, vs])
	assert_eq(v._covered(seen, v._panels()), 0, "and nobody under a panel")

func test_a_view_that_has_the_fight_in_it_is_left_alone() -> void:
	var v: BattleView = await _view("luceria")
	var hero: Vector3 = v.nodes[v.b.hero_of("A").id].position
	_join(v, 2)
	v.show_all(v._thick(hero), 45.0)
	var was := [v.rig._goal_target, v.rig._goal_dist, v.rig._goal_yaw]
	v._turn_view(hero)
	assert_eq([v.rig._goal_target, v.rig._goal_dist, v.rig._goal_yaw], was)

func test_only_a_garrison_sallies() -> void:
	for ch: String in ["luceria", "lily"]:
		var v: BattleView = await _view(ch)
		var b := v.b
		b.turn = 9
		var ours := b.side_units("A").filter(func(u: Unit) -> bool: return not u.hero)
		for u: Unit in ours.slice(1): G.kill(b, u)
		b.take_events()
		await b.run_ai("B")
		var said: Array = b.take_events().filter(func(e: Dictionary) -> bool: return e.e == "banner").map(func(e: Dictionary) -> String: return e.text)
		assert_eq("The garrison sallies" in said, ch == "lily", ch)
		assert_eq("They're all coming" in said, ch == "luceria", ch)

func test_a_wreath_card_holds_all_that_is_on_it() -> void:
	var c := Campaign.create()
	var men := MenScreen.new()
	add_child_autofree(men)
	var noms := []
	for i in 3:
		var r: Dictionary = c.data.roster[i]
		r.wr = [1, 2]
		noms.append({"rec": r, "gift": {"atk": 2}, "t": "Hit them from the side or behind four times before anybody else had moved." if i == 1 else "Broke two."})
	men.wreath(noms, 1, "Menon")
	await wait_process_frames(8)
	assert_gt(men._cards[1][1].find_children("*", "Label", true, false)[2].get_line_count(), 1, "long enough to wrap")
	for x: Array in men._cards:
		var box: Rect2 = (x[0] as Control).get_global_rect()
		for l: Label in (x[1] as Control).find_children("*", "Label", true, false):
			assert_true(box.grow(-6.0).encloses(l.get_global_rect()), "%s: %s in %s" % [l.text, l.get_global_rect(), box])
