extends GutTest
## The enemy general across the field: what he looks at can be seen, clicking him shows it and brings out the tablet,
## and the bar at the top says how much heart each army has left.

func _view(kind := "envelop", ch := "beach") -> BattleView:
	seed(7)
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if ch.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(ch).build(c, 1.0, 7)
	if kind != "":
		Plan.end(b)
		b.plan.used = []
		Plan.take(b, Plan.lay(b, kind, 1))
	FieldPrompts.enabled = false
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.hud.auto = true
	v.spd = 400.0
	b.start()
	await v.play(b.take_events())
	v._refresh()
	await wait_process_frames(2)
	return v

func test_his_men_and_his_standard_turn_to_what_he_looks_at() -> void:
	var v: BattleView = await _view()
	var b := v.b
	var g := Plan.general(b)
	var n: UnitNode = v.nodes[g.id]
	var facing := g.facing
	await wait_seconds(2.0)
	var to := v.field.cell_pos(Plan.look(b)) - n.position
	var way := Vector3(to.x, 0, to.z).normalized()
	var flag := v.general._flag
	assert_gt(flag._way.dot(way), 0.9, "the ribbons fly that way")
	assert_gt((flag._body.global_basis.y * Vector3(1, 0, 1)).normalized().dot(way), 0.9, "and the pole leans that way")
	assert_lt(flag.limp, 0.1)
	assert_gt((-Basis(Vector3.UP, n.body.global_rotation.y + n.gaze).z).dot(way), 0.97, "his men have turned")
	assert_eq(g.facing, facing, "the way the company faces is a matter for the rules")

func test_the_flags_on_the_walls_go_with_the_walls_while_we_look_over_his_shoulder() -> void:
	var v: BattleView = await _view()
	var cloths: Array = v.field.find_children("Arch_banner*", "Node3D", true, false)
	assert_gt(cloths.size(), 0)
	var were := v.general._hide_signs(true)
	assert_false(cloths.any(func(x: Node3D) -> bool: return x.visible), "nothing hangs in the air")
	v.general._hide_signs(false, were)
	assert_true(cloths.all(func(x: Node3D) -> bool: return x.visible), "and they fly again after it")

func test_his_standard_is_seen_through_walls_but_not_in_a_film() -> void:
	var v: BattleView = await _view()
	var flag := v.general._flag
	v.general._walled = true
	await wait_process_frames(2)
	assert_not_null(flag._through)
	v.hud.modulate.a = 0.0
	await wait_process_frames(2)
	assert_null(flag._through, "a film is on")
	v.hud.modulate.a = 1.0
	await wait_process_frames(2)
	assert_not_null(flag._through)

func test_clicking_him_brings_out_the_tablet_once_for_each_plan() -> void:
	var v: BattleView = await _view()
	var b := v.b
	var g := Plan.general(b)
	var gs := v.general
	assert_true(gs.takes(g))
	assert_false(gs.takes(b.side_units("B").filter(func(u: Unit) -> bool: return u != g)[0]), "only him")
	await gs.tap(g)
	assert_false(v.busy)
	assert_eq(v.rig.shoulder_k, 0.0, "and the view is back where it was")
	assert_true(v.rig.enabled)
	assert_true(gs.tablet.visible)
	var leaves: Array = gs.tablet._grid.get_children().filter(func(c: Node) -> bool: return c is Button)
	assert_eq(leaves.size(), 5)
	assert_true(gs.back_out(), "a right click puts it away")
	assert_false(gs.tablet.visible)
	await gs.tap(g)
	var had := b.mom
	await gs.guess("envelop")
	assert_eq(b.plan.called, "right")
	assert_eq(b.mom, had + 1)
	assert_eq(gs.signs.rings(), Plan.rings(b).size(), "it's ringed on the ground")
	await gs.tap(g)
	assert_false(gs.tablet.visible, "one guess")

func _led(v: BattleView) -> int: return v.field.marks.get_children().filter(func(n: Node) -> bool: return n.get_meta("layer", "") == "advice").size()

func test_a_guess_is_saved_the_moment_it_is_made() -> void:
	for right: bool in [true, false]:
		var v: BattleView = await _view()
		DirAccess.remove_absolute(Main.BATTLE_SAVE)
		v.general.guess("envelop" if right else "hammer")
		# the game is closed while his words are still on the screen
		assert_true(v.busy)
		assert_true(FileAccess.file_exists(Main.BATTLE_SAVE), "saved before anything is shown")
		var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Main.BATTLE_SAVE))
		var b := Battle.from_dict(o.battle)
		assert_eq(b.plan.called, "right" if right else "wrong")
		assert_eq(int(b.plan.get("hold", 0)), int(v.b.plan.get("hold", 0)))
		assert_eq(b.mom, v.b.mom)
		assert_eq(b.foe_mom, v.b.foe_mom)
		assert_false(Plan.can_call(b), "one guess, after loading too")
		await wait_until(func() -> bool: return not v.busy, 10)
		DirAccess.remove_absolute(Main.BATTLE_SAVE)

func test_no_hex_is_marked_to_go_to_when_nobody_can_be_there_in_time() -> void:
	var v: BattleView = await _view("refuse", "halycus")
	var b := v.b
	await v.general.guess("refuse")
	assert_false(v.general.advice().late)
	assert_gt(_led(v), 0)
	var c: Cell = b.map.cells[int(v.general.advice().cells[0])]
	assert_true(v.general.breaks_from(c))
	# all but one have gone home, he is slow, and the general has waited as long as he will
	var ours := Plan._ours(b)
	for i in range(1, ours.size()): b.remove_unit(ours[i])
	ours[0].mv = 1
	b.turn = 5
	b.plan.stage = "poised"
	v.general.sync()
	assert_true(v.general.advice().late, v.general.advice().text)
	assert_string_contains(v.general._note_l.text, "Nobody can get")
	assert_eq(_led(v), 0)
	assert_false(v.general.breaks_from(c))

func test_a_company_that_can_strike_him_strikes_him() -> void:
	var v: BattleView = await _view()
	var b := v.b
	var g := Plan.general(b)
	var u: Unit = b.side_units("A").filter(func(x: Unit) -> bool: return not x.hero and not x.king)[0]
	b.place_unit(u, b.map.neighbors(b.hex_of(g)).filter(func(c: Cell) -> bool: return b.unit_at(c) == null)[0])
	v._refresh()
	await v._select(u)
	assert_true(v.atk_set.has(b.hex_of(g).i))
	assert_false(v.general.takes(g))

func test_the_bar_says_what_has_been_lost_and_why() -> void:
	var v: BattleView = await _view()
	var b := v.b
	var bar := v.hud.army
	assert_true(bar.visible)
	assert_false(v.hud.obj_l.text.contains("100"), "the numbers are off the objective")
	Army.hit(b, "B", 9, "camp")
	await v.play(b.take_events())
	assert_almost_eq(float(bar._val[1]), float(Army.bar(b)[1]), 0.01)
	assert_true(bar.words().contains("The camp: 9"), bar.words())
	assert_true(bar.words().contains("theirs has %d" % Army.bar(b)[1]))
	assert_true(bar.words().contains("3 or less at the end"), bar.words())
	assert_false(bar.words().contains("breaks when this turn ends"))
	b.army.B.ledger = 98.0
	assert_true(bar.words().contains("Theirs breaks when this turn ends."), bar.words())
	b.army.B.ledger = 9.0
	var sum := 0
	for x: Array in ArmyBar.reasons(b, "B", {}): sum += int(x[1])
	assert_almost_eq(100 - sum, int(Army.bar(b)[1]), 1, "the reasons add up to what is gone")
	for x: Dictionary in Foe.card(b): assert_true(ArmyBar.his_hand(b).contains(x.n))

func test_every_sign_of_him_can_be_drawn() -> void:
	for x: Dictionary in Plan.choices():
		var t := PlanTablet.drawing(x.k)
		assert_not_null(t, x.k)
		assert_gt(t.get_width(), 200)
	for w: String in ArmyBar.WHY: assert_not_null(Icons.tex(ArmyBar.WHY[w][0], 20), w)

func test_the_standard_drops_when_his_plan_is_broken() -> void:
	var v: BattleView = await _view("hammer")
	var b := v.b
	assert_not_null(v.general.signs._birds)
	assert_true(v.general.signs._birds.visible, "birds up from the wood")
	Plan._break(b, 0, "ground")
	b.check_end()
	await v.play(b.take_events())
	v._refresh()
	assert_false(v.general.signs._birds.visible)
	assert_eq(v.general._at, -1)
	assert_eq(v.general.signs.rings(), 0)
	assert_true(v.general._stay.is_empty(), "the view is ours again")
	assert_eq(Engine.time_scale, 1.0)
	await wait_process_frames(2)

func test_a_chosen_company_makes_way_for_the_drawings_and_comes_back() -> void:
	var v: BattleView = await _view()
	var u: Unit = v.b.side_units("A").filter(func(x: Unit) -> bool: return v.b.can_order(x))[0]
	await v._select(u)
	assert_true(v.hud.card.visible)
	await v.general.tap(Plan.general(v.b))
	await wait_process_frames(2)
	assert_true(v.general.tablet.visible)
	assert_false(v.hud.card.visible or v.hud.actp.visible)
	assert_gt(v.general.tablet.get_global_rect().end.y, v.hud.get_viewport_rect().size.y - 24.0)
	assert_true(v.general.back_out())
	await wait_process_frames(2)
	assert_eq(v.sel, u)
	assert_true(v.hud.card.visible and v.hud.actp.visible, "he can be given his orders again")

func test_it_all_fits_on_a_small_screen() -> void:
	var v: BattleView = await _view()
	await v.general.tap(Plan.general(v.b))
	await wait_process_frames(2)
	var s := v.general.tablet.get_combined_minimum_size()
	assert_lt(s.y, v.hud.get_viewport_rect().size.y * 0.27, "the drawings lie in one low strip, and the field is seen over them")
	assert_true(v.hud.get_viewport_rect().encloses(v.general.tablet.get_global_rect()))
	assert_false(v.general.tablet.get_global_rect().intersects(v.hud.ord.get_global_rect()), "and End turn is left alone")
	assert_gt(v.general.tablet.get_global_rect().end.y, v.hud.get_viewport_rect().size.y - 24.0, "it lies at the very foot, with no card under it")
	assert_false(v.hud.card.visible)
	var vs := v.hud.get_viewport_rect().size
	var r := v.hud.army.get_global_rect()
	assert_false(r.intersects(v.hud.top.get_global_rect()))
	assert_false(r.intersects(v.hud.tools.get_global_rect()))
	assert_true(r.end.x <= vs.x)
