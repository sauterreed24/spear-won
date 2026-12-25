extends GutTest
## The light and the land in War: the sun always stands where it lights what the player looks at, the story keeps its own
## hours, a town isn't pulled down to show a march, and the ground is cleared of what a fight leaves on it.

func after_each() -> void: Landing.by_itself = true

func _field(war: bool) -> Field:
	var f := Field.new()
	f.war = war
	add_child_autofree(f)
	f.build(HexMap.parse(PackedStringArray(["sssss", "s...s", "s...s", "sssss"])), "dawn", "clear")
	return f

func test_every_hour_of_war_lights_the_side_of_the_land_we_see() -> void:
	var f := _field(true)
	for tod: String in ["morning", "dawn", "day", "dusk"]:
		for wx: String in ["clear", "mist", "rain", "storm"]:
			f.set_mood(tod, wx)
			var to := f.sun.basis.z.normalized()
			assert_gt(to.z, 0.2, "%s, %s: the sun is on our side of the mountains" % [tod, wx])
			assert_gt(rad_to_deg(asin(to.y)), 25.0, "%s, %s: and high enough to get over them" % [tod, wx])
			assert_gt(f.env.environment.ambient_light_energy, 0.6)
	assert_true(f._water_mat.get_shader_parameter("isle"))

func test_the_story_keeps_its_light_its_marks_and_its_sea() -> void:
	var f := _field(false)
	f.set_mood("dusk", "clear")
	assert_lt(f.sun.basis.z.z, 0.0, "the Halycus has its sun behind the far bank")
	assert_almost_eq(f.env.environment.tonemap_exposure, 0.66, 0.001)
	assert_false(f._water_mat.get_shader_parameter("isle"))
	assert_eq(float(f._ground_mat.get_shader_parameter("lie_flat")), 0.0)
	assert_eq(float(Structures.material(true).get_shader_parameter("town")), 0.0)

func test_the_beach_is_chosen_by_morning_and_the_war_has_its_own_hour() -> void:
	Landing.by_itself = false
	var b := War.create("mac", "car", "s", 1.0, 7, "Menon", {})
	var w := b.scenario as War
	w.state.tod = "dusk"
	assert_eq(LandingView.hour(w), "morning")
	assert_eq(LandingView.hour(Battle.from_dict(JSON.parse_string(JSON.stringify(b.to_dict()))).scenario as War), "morning", "a saved war too")
	Landing.land(w, Landing.bot_pick(w))
	assert_eq(LandingView.hour(w), "dusk")
	var his := War.create("rom", "mac", "s", 1.0, 7, "Menon", {}).scenario as War
	assert_eq(LandingView.hour(his), str(his.state.tod), "his landing is seen by the war's own light")
	his.state.erase("tod")
	assert_eq(LandingView.hour(his), "day", "an old save that has no hour in it")

func _view() -> BattleView:
	seed(7)
	Landing.by_itself = false
	var b := War.create("rom", "car", "s", 1.0, 7, "Menon", {})
	b.take_events()
	FieldPrompts.enabled = false
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, Campaign.create())
	v.hud.auto = true
	await wait_process_frames(2)
	return v

func test_a_march_past_a_town_leaves_it_standing() -> void:
	var v: BattleView = await _view()
	assert_true(v.field.war)
	var town: Cell = null
	for t: Dictionary in v.b.scenario.state.towns: if v.b.unit_at(v.b.map.cells[int(t.i)]) == null: town = v.b.map.cells[int(t.i)]
	if town == null: town = v.b.map.cells[int(v.b.scenario.state.towns[0].i)]
	v.field.mark(town, "move", "range")
	for c in v.b.map.neighbors(town): v.field.mark(c, "move", "range")
	v.field._flush_marks()
	assert_eq(v.field._sight_orders.size(), 0, "no house opens for somewhere we could go")
	var open: Cell = null
	for c in v.b.map.cells: if c.t == "plain" and not v.field._by_town(c): open = c
	v.field.mark(open, "move", "range")
	v.field._flush_marks()
	assert_eq(v.field._sight_orders.size(), 1, "a tree still does")

func test_the_ground_is_gone_over_after_a_fight() -> void:
	var v: BattleView = await _view()
	var fx := Fx.of(v)
	var dry := Vector3.INF               # a shield that would land in the sea goes to the bottom, so somewhere with land all round it
	for c in v.b.map.cells:
		var p := v.field.cell_pos(c)
		if range(8).all(func(k: int) -> bool: return not fx.wet(fx.ground(p + Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 8.0) * 0.8))): dry = p; break
	fx.drop_shield(dry, Color.RED, -0.75)
	await wait_seconds(0.1)
	assert_eq(fx._dropped.size(), 1)
	fx.gather()
	assert_eq(fx._lying.size(), 1, "it lies there for the turn that follows")
	fx.gather()
	assert_eq(fx._lying.size(), 0)

func test_the_wheel_at_the_end_of_a_list_leaves_the_map_alone() -> void:
	var v: BattleView = await _view()
	var s := ScrollContainer.new()
	s.position = Vector2(300, 300); s.size = Vector2(200, 100); s.z_index = 50
	var l := Label.new(); l.text = "Akragas"; l.mouse_filter = Control.MOUSE_FILTER_PASS; l.custom_minimum_size = Vector2(180, 40)
	s.add_child(l)
	var layer := CanvasLayer.new(); layer.layer = 90
	layer.add_child(s)
	add_child_autofree(layer)
	await wait_process_frames(2)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(340, 320); m.global_position = m.position
	get_viewport().push_input(m, true)
	assert_true(v.rig._on_a_list())
	m.position = Vector2(700, 380); m.global_position = m.position
	get_viewport().push_input(m, true)
	assert_false(v.rig._on_a_list())

func test_our_flags_are_the_purple_of_the_plates() -> void:
	var c := Structures.dye("mac")
	assert_gt(c.b, c.r * 2.0, "purple, and nowhere near pink")
	assert_lt(c.get_luminance(), 0.12)
