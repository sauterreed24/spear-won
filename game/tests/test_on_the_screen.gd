extends GutTest
## What has to be on the screen, and clear of what: the first view of each battle, the king's charge, the line of advice
## at the top, the figure for how much danger a man is in, and the prisoner's name.

const W := 1366
const H := 768

var _was_size: Vector2i
var _was_mode: int

func before_all() -> void:
	_was_size = get_window().size
	_was_mode = get_window().content_scale_mode
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(W, H)
	FieldPrompts.path = "user://test-screen-prompts.json"

func after_all() -> void:
	get_window().size = _was_size
	get_window().content_scale_mode = _was_mode
	FieldPrompts.forget()
	FieldPrompts.path = "user://field-prompts.json"

func _view(key := "beach") -> BattleView:
	var c := Campaign.create()
	for i in Campaign.CHAPTERS.size(): if key.begins_with(Campaign.CHAPTERS[i].id): c.data.ch = i
	var b := Chapters.make(key).build(c, 1.0, 7)
	b.take_events()
	var v := BattleView.new()
	add_child_autofree(v)
	v.setup(b, c)
	v.spd = 400.0
	FieldPrompts.enabled = false
	b.start()
	await v.play(b.take_events())
	await wait_process_frames(2)
	return v

func _at(v: BattleView, u: Unit) -> Vector2:
	return v.rig.cam.unproject_position(v.nodes[u.id].position)

func test_every_battle_opens_on_both_armies() -> void:
	for key: String in ["beach", "eryxA", "eryxB", "halycus", "lily", "landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]:
		var v: BattleView = await _view(key)
		v._open_view(true)
		var room := Rect2(20, v.hud.under(), W - 40, H - v.hud.under() - 40)
		var low := 0.0
		var ours := v.b.side_units("A")
		for u in ours:
			assert_true(room.has_point(_at(v, u)), "%s: %s is in the picture at %s" % [key, u.name, _at(v, u)])
			low += _at(v, u).y / ours.size()
		var g := v.general.general()
		if key != "rome": assert_true(v.general.marker.seen(v.nodes[g.id]), "%s: %s and his standard are in it at %s" % [key, g.name, _at(v, g)])
		var foes := v.b.side_units("B").filter(func(u: Unit) -> bool: return not u.unseen and room.has_point(_at(v, u)))
		assert_gt(foes.size(), 3, "%s: and the front of his army" % key)
		var high := 0.0
		for u: Unit in foes: high += _at(v, u).y / foes.size()
		if key == "forks":      # ours are all round him there, and what has to be in the picture is the six ways out
			assert_eq(foes.size(), v.b.side_units("B").size(), "both armies")
			for w: Dictionary in Ring.ways(v.b): for at: String in ["trees", "neck", "top"]: assert_true(room.has_point(v.rig.cam.unproject_position(v.field.cell_pos(v.b.map.cells[w[at]]))), "%s, %s" % [w.n, at])
			var eye := v.rig.cam.global_position
			assert_gt(eye.y - v.field.height_at(eye.x, eye.z), 20.0, "well clear of the hills")
		else:
			assert_gt(low, high, "%s: ours are below his" % key)
			assert_lt(v.rig._goal_dist, BattleView.OPEN_FAR + 0.1)
		if v.pieces.boat:
			var p := v.rig.cam.unproject_position(v.pieces.boat.position)
			assert_true(Rect2(0, 0, W, H).has_point(p), "the boat is in it: %s" % p)
			assert_true(p.x < W * 0.25 or p.x > W * 0.75 or p.y > H * 0.75, "near an edge: %s" % p)
		v.queue_free()
		await wait_process_frames(3)

func test_the_charge_brings_its_line_into_the_picture() -> void:
	var v: BattleView = await _view()
	var k := King.unit(v.b)
	# one of theirs in his way, and the view somewhere else
	var o: Unit = v.b.side_units("B").filter(func(x: Unit) -> bool: return x.boss == "")[0]
	var h := v.b.hex_of(k)
	var put := false
	for a: Cell in v.b.map.neighbors(h):
		if v.b.unit_at(a) or a.cost() > 4: continue
		var was := v.b.hex_of(o)
		v.b.occ.erase(was.i)
		o.q = a.q; o.r = a.r
		v.b.occ[a.i] = o
		if King.lines(v.b).values().any(func(L: Dictionary) -> bool: return o in L.hits): put = true; break
	assert_true(put, "there's a line to ride")
	v._sync()
	await v._select(k)
	assert_eq(v.sel, k)
	v.rig.look_at_point(v.nodes[k.id].position + Vector3(60, 0, -30), 26.0)
	v.rig.snap()
	v.royal.start("charge")
	assert_eq(v.aim_k, "charge")
	v.rig.snap()
	var room := Rect2(0, v.hud.under(), W, H - v.hud.under() - 190)
	assert_true(room.has_point(_at(v, k)), "the king: %s" % _at(v, k))
	for i: int in v.royal.lines:
		if v.royal.lines[i].hits.is_empty(): continue
		var p := v.rig.cam.unproject_position(v.field.cell_pos(v.b.map.cells[i]))
		assert_true(room.has_point(p), "where he comes out: %s" % p)
		for u: Unit in v.royal.lines[i].hits: assert_true(room.has_point(_at(v, u)), "%s: %s" % [u.name, _at(v, u)])
	# and when all of it is there already the view is left alone
	v.aim_stop()
	var stood := [v.rig._goal_target, v.rig._goal_dist]
	v.royal.start("charge")
	assert_eq([v.rig._goal_target, v.rig._goal_dist], stood)

func test_a_line_at_the_top_keeps_clear_of_the_lesson() -> void:
	var v: BattleView = await _view()
	v.prompts._body.text = "Click a blue hex to march there, or an enemy on a red one to see what a blow would do."
	v.prompts.visible = true
	v.hud.say_hint("They've marched and can still strike. Pick them again when you want them")
	v.hud.set_warning("Menon and the king could both fall this turn")
	await wait_process_frames(4)
	for c: Control in [v.hud.hint, v.hud.warn]:
		assert_true(c.visible)
		assert_false(c.get_global_rect().intersects(v.prompts.get_global_rect()), "%s and %s" % [c.get_global_rect(), v.prompts.get_global_rect()])
		assert_true(Rect2(0, 0, W, H).encloses(c.get_global_rect()), "and all of it can be read: %s" % c.get_global_rect())
	assert_false(v.hud.hint.get_global_rect().intersects(v.hud.warn.get_global_rect()))
	v.prompts.visible = false
	await wait_process_frames(3)
	assert_almost_eq(v.hud.hint.get_global_rect().get_center().x, W * 0.5, 2.0, "back in the middle after")

func test_one_figure_for_the_danger_he_is_in() -> void:
	var v: BattleView = await _view()
	for u: Unit in [v.b.hero_of("A"), King.unit(v.b)]:
		for hits: int in [0, 40, ceili(u.hp) + 7]:
			v.b.intent = Battle._no_intent()
			v.b.intent.hits[u.id] = hits
			var d := v.most_on(u)
			assert_gte(int(d.dmg), hits)
			assert_eq(int(d.dmg) >= u.hp, bool(d.fall))
			var over := v.could_fall(u, v.b.hex_of(u))
			if int(d.dmg): assert_string_contains(over, str(int(d.dmg)), "over the hex")
			assert_eq(v.royal.warning() != "", bool(d.fall), "the line at the top speaks up when the hex does")
			if d.fall: assert_string_contains(v.royal.warning(), str(int(d.dmg)), "with the same figure")
			v._intent_badges()
			if int(d.dmg): assert_true(v._badges.any(func(l: Label3D) -> bool: return l.text == "Threat %d" % int(d.dmg)), "and so does the sign over his head")

func test_the_threat_sign_is_clear_of_the_name_bars() -> void:
	var v: BattleView = await _view()
	var u := v.b.hero_of("A")
	v.b.intent.hits[u.id] = 44
	v._open_view(true)
	v._intent_badges()
	for i in 12: v._plates_in = 0; v._spread_plates(0.1)
	var l: Label3D = v._badges[0]
	assert_true(l.has_meta("placed"))
	assert_gt(l.render_priority, 10, "drawn over the bars")
	assert_ne(l.offset.y, 0.0, "and lifted off his own")

func test_the_prisoner_has_a_name() -> void:
	var v: BattleView = await _view()
	var g := v.general.general()
	var n: UnitNode = v.nodes[g.id]
	v.name_prisoner(n, g.name)
	assert_eq(v._prisoner.text, "%s, prisoner" % g.name)
	assert_eq(v._prisoner.get_parent(), n, "it goes where he goes")
	v._plates_in = 0
	v._spread_plates(0.1)
	n.free()
	v.nodes.erase(g.id)
	v._plates_in = 0
	v._spread_plates(0.1)
	assert_false(is_instance_valid(v._prisoner), "and goes with him")

## the red line is for when he may well go down. When they can reach him and it's likely to cost him something there is a quieter
## one, and under that there's nothing
func test_the_line_about_menon_says_how_bad_it_is() -> void:
	var v: BattleView = await _view()
	var h := v.b.hero_of("A")
	for x: Array in [[1, "", false], [ceili(h.hp * 0.5), "They can reach Menon", true], [ceili(h.hp) + 5, "Menon could fall this turn", false]]:
		v.b.intent = Battle._no_intent()
		v.b.intent.hits[h.id] = x[0]
		v._most[h.id] = [v._most[h.id][0], {"dmg": 0, "ids": [], "n": 0}] if v._most.has(h.id) else []
		if v._most[h.id].is_empty(): v._most.erase(h.id)
		v._show_intent()
		var says := v.hud.warn_l.text if v.hud.warn.visible else ""
		if x[1] == "": assert_eq(says, "")
		else:
			assert_true(says.begins_with(x[1]), says)
			assert_string_contains(says, "%d at worst" % int(v.most_on(h).dmg))
		assert_eq(v.hud._warn_soft, x[2] or x[1] == "")

func test_the_arrows_of_end_turn_are_there_in_a_story_battle() -> void:
	var v: BattleView = await _view("halycus")
	var stood := JSON.stringify(v.b.to_dict())
	assert_eq(v.wishes(), [], "only with the pointer on the button")
	v.hud.end_btn.mouse_entered.emit()
	var l := v.wishes()
	assert_eq(l.size(), v.b.on_their_own().size())
	assert_gt(l.size(), 2)
	for x: Array in l: assert_eq(x[1], Standing.will_do(v.b, x[0]).go)
	assert_eq(JSON.stringify(v.b.to_dict()), stood, "looking costs nothing")
	v.hud.end_btn.mouse_exited.emit()
	assert_eq(v.wishes(), [])
