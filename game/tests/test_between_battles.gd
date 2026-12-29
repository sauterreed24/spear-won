extends GutTest
## What happens between the battles, with a real mouse: the king's word and the shout, a lost army got away, the evening's
## answers, the standing, the wing at Carthage and the road a marshal picks. And the game closed in the middle of it.

const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}
var _keep := {}

var _window := Vector2i.ZERO

## a laptop's window, with the scale the game sets itself
func before_all() -> void:
	_window = get_window().size
	_size(Vector2i(1366, 768))
	# (the test runner's own window lies over the corner where the buttons are)
	var out: Node = get_tree().root.find_child("TestOutput", true, false)
	while out and not out is CanvasLayer: out = out.get_parent()
	_runner = out
	if _runner: _runner.visible = false

func after_all() -> void:
	_size(_window)
	if _runner: _runner.visible = true

var _runner: CanvasLayer = null

func _size(s: Vector2i) -> void:
	var w := get_window()
	w.size = s
	var k := maxf(minf(s.x / 1600.0, s.y / 900.0), minf(minf(s.x / 440.0, s.y / 560.0), 1.0))
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(roundi(s.x / k), roundi(s.y / k))

func before_each() -> void:
	UIKit.init()
	for p in [Main.BATTLE_SAVE, Main.FIELD_SAVE, Campaign.SAVE_PATH]:
		_keep[p] = FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
		DirAccess.remove_absolute(p)

func after_each() -> void:
	for p: String in _keep:
		if _keep[p] == "": DirAccess.remove_absolute(p)
		else: FileAccess.open(p, FileAccess.WRITE).store_string(_keep[p])

func _camp(ch: int, more := {}) -> Campaign:
	var c := Campaign.create()
	c.data.ch = ch
	c.data.wears = "menon"
	c.data.rivals.seleucus.bone = 0
	c.data.merge(more, true)
	return c

func _battle(key: String, c: Campaign) -> Battle:
	var b := Chapters.make(key).build(c, 1.0, 5)
	b.auto = true
	b.start()
	b.take_events()
	return b

func _mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = get_viewport().get_screen_transform() * p
	e.global_position = e.position
	get_viewport().push_input(e)

func _over(c: Control) -> void:
	var m := InputEventMouseMotion.new()
	m.position = get_viewport().get_screen_transform() * c.get_global_transform_with_canvas() * (c.size * 0.5)
	m.global_position = m.position
	get_viewport().push_input(m)

func _click(c: Control) -> void:
	_over(c)
	await wait_process_frames(1)
	var p := c.get_global_transform_with_canvas() * (c.size * 0.5)
	_mouse(p, true)
	await wait_process_frames(1)
	_mouse(p, false)
	await wait_process_frames(2)

func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	get_viewport().push_input(e)
	await wait_process_frames(2)

func _button(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and b.is_visible_in_tree() and not b.is_queued_for_deletion(): return b
	return null

func _one(root: Node, kind: Variant) -> Node:
	for n in root.find_children("*", "", true, false): if is_instance_of(n, kind) and not n.is_queued_for_deletion(): return n
	return null

func _until(f: Callable, secs := 30.0) -> bool:
	await wait_until(f, secs)
	return f.call()

func _inside(c: Control, what: String) -> void:
	var r := Rect2(c.get_global_transform_with_canvas() * Vector2.ZERO, c.size)
	assert_true(get_viewport().get_visible_rect().grow(1.0).encloses(r), "%s is on the screen: %s" % [what, r])

# ------------------------------------------------------------------ the shout

func _scene(c: Campaign, b: Battle) -> ShoutScene:
	var page := Rivals.settle(c, b)
	var over := CanvasLayer.new()
	over.layer = 80
	add_child_autofree(over)
	var film := ShoutScene.new(c, b, page, Story.heard(GamesTalk.judgement(c, b, page), Story.now(b.scenario)))
	over.add_child(film)
	film.play()
	return film

func _asked(film: ShoutScene, got: Array) -> void: got.append(await film.ask())

func test_the_names_are_there_in_every_chapter_and_a_click_shouts_one() -> void:
	for key: String in AT:
		for dead: bool in [false, true]:
			for mine: bool in [false, true]:
				var c := _camp(AT[key])
				if dead: King.of(c).alive = false; c.data.flags.kingDead = true
				var b := _battle(key, c)
				Rivals.of(b).my_x = 6 if mine else 1
				Rivals.of(b).his_x = 1 if mine else 6
				var film := _scene(c, b)
				var got := []
				_asked(film, got)
				var where := "%s, %s" % [key, "dead" if dead else "alive"]
				assert_eq(film.page.reader, "perdiccas" if dead else "alexander", where)
				# hurried along with the mouse, to the names
				for i in 400:
					if film._cards.size(): break
					film._go = true
					await wait_process_frames(1)
				assert_eq(film._cards.size(), film.page.options.size(), where)
				await wait_seconds(0.7)
				for n in film._cards.size():
					_inside(film._cards[n], where)
					assert_gt(film.page.options[n].d.length(), 8, "it says what it brings")
				var pick: int = film._cards.size() - 1
				if film.page.options[pick].ok: await _click(film._cards[pick])
				else: await _click(film._cards[pick]); assert_eq(got, [], "a name you can't have isn't shouted"); pick = 0; await _click(film._cards[0])
				assert_eq(got, [film.page.options[pick].k], where)
				if got.is_empty(): continue
				# and the cry, with a click to hurry it
				var said := GamesTalk.shouted(c, b, film.page, got[0])
				Rivals.judge(c, b, got[0])
				var done := []
				var go := func() -> void: await film.shout(got[0], said); done.append(1)
				go.call()
				assert_true(await _until(func() -> bool: return film._now == 1, 8.0), where)
				film._pressed_skip()
				assert_true(await _until(func() -> bool: return done.size() == 1, 8.0), "skipped, it is over: " + where)
				film.get_parent().queue_free()

func test_the_shout_by_the_keyboard_and_it_lasts_ten_seconds_or_so() -> void:
	var c := _camp(2)
	var b := _battle("halycus", c)
	Rivals.of(b).his_x = 6
	var film := _scene(c, b)
	var got := []
	_asked(film, got)
	for i in 400:
		if film._cards.size(): break
		await _key(KEY_SPACE)
	assert_eq(got, [], "hurrying the king along doesn't choose")
	await wait_seconds(0.7)
	await _key(KEY_ENTER)
	assert_eq(got, [], "nor does Enter with nobody picked")
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	assert_eq(got, ["craterus"])
	var said := GamesTalk.shouted(c, b, film.page, "craterus")
	var t := film.t
	await film.shout("craterus", said)
	assert_between(film.t - t, 7.0, 15.0)

func test_two_running_are_never_the_same_picture() -> void:
	for ch in range(1, 6):
		assert_ne(VaseGames.Answer.new("menon", "Menon", ch).way(), VaseGames.Answer.new("menon", "Menon", ch + 1).way())
		assert_ne(VaseGames.Table.new("alexander", "", ch).flipped(), VaseGames.Table.new("alexander", "", ch + 1).flipped())

# ------------------------------------------------------------------ through the game's own screens

func _main() -> Main:
	var m: Main = load("res://view/main.tscn").instantiate()
	add_child(m)
	await wait_process_frames(2)
	m._clear()
	return m

func _field(m: Main, c: Campaign, b: Battle) -> void:
	c.save()
	m.camp = c
	m.view = BattleView.new()
	m.add_child(m.view)
	m.view.setup(b, c)
	m._pages()

func _through(m: Main) -> void:
	for h in m.find_children("*", "Control", true, false): if h is Hud and h.dlg and h.dlg.visible: h._next_line()

func _gone(m: Main) -> void:
	m.queue_free()
	await wait_process_frames(2)

func test_a_win_closed_during_the_shout_is_still_won_and_the_name_still_stands() -> void:
	var m := await _main()
	var c := _camp(2)
	var b := _battle("halycus", c)
	Rivals.of(b).his_x = 6
	_field(m, c, b)
	b.over = true; b.won = true; b.phase = "idle"
	m._on_finished(true)
	assert_true(await _until(func() -> bool:
		_through(m)
		var o: Button = null
		if is_instance_valid(m.view.hud.modal): o = m.view.hud.modal.find_children("*", "Button", true, false)[0]
		if o: o.pressed.emit()
		var f: ShoutScene = _one(m, ShoutScene)
		if f and f._cards.is_empty(): f._go = true
		return f != null and f._cards.size() > 0, 40.0))
	# closed before a name is picked. The battle isn't fought again, and nor is the island given away twice
	await _gone(m)
	assert_eq(int(Campaign.load_from().data.ch), 2)
	assert_true(FileAccess.file_exists(Main.BATTLE_SAVE))
	m = await _main()
	m._continue()
	var film: ShoutScene = null
	assert_true(await _until(func() -> bool:
		var f: ShoutScene = _one(m, ShoutScene)
		if f and f._cards.is_empty(): f._go = true
		return f != null and f._cards.size() > 0, 60.0), "back at the same table")
	film = _one(m, ShoutScene)
	assert_eq(film.page.his, 6)
	await wait_seconds(0.7)
	await _click(film._cards[1])
	assert_true(await _until(func() -> bool: return film._now >= 1, 10.0))
	# and closed again while they're shouting: the name has been said
	await _gone(m)
	m = await _main()
	m._continue()
	var men: MenScreen = null
	assert_true(await _until(func() -> bool: return _one(m, MenScreen) != null, 60.0), "the company's wreath comes next")
	assert_null(_one(m, ShoutScene), "nobody is asked twice")
	men = _one(m, MenScreen)
	await wait_seconds(0.3)
	await _click(men._cards[0][0])
	assert_true(await _until(func() -> bool: return _button(m, "Good") != null, 10.0))
	assert_eq(int(m.camp.data.ch), 3)
	assert_eq(m.camp.data.wears, "menon")
	assert_eq(int(m.camp.data.rivals.craterus.bone), -1, "it was his, and he's owed for it")
	assert_false(FileAccess.file_exists(Main.BATTLE_SAVE))
	assert_eq(int(Campaign.load_from().data.ch), 3)
	await _gone(m)

func test_a_lost_army_is_got_away_with_the_mouse_and_the_road_goes_on() -> void:
	var m := await _main()
	var c := _camp(1)
	var b := _battle("eryxA", c)
	_field(m, c, b)
	b.over = true; b.won = false; b.phase = "idle"; b.end_text = "Lost."
	m._on_finished(false)
	assert_true(await _until(func() -> bool: _through(m); return _button(m, "Sound the retreat") != null))
	# closed on the page, it opens on the page
	await _gone(m)
	m = await _main()
	m._continue()
	assert_true(await _until(func() -> bool: _through(m); return _button(m, "Sound the retreat") != null, 60.0))
	assert_not_null(_button(m, "Fight again"))
	await wait_process_frames(4)
	await _click(_button(m, "Sound the retreat"))
	var pg: RearPage = _one(m, RearPage)
	assert_not_null(pg)
	await wait_process_frames(8)
	assert_true(pg._go.disabled, "somebody has to be picked")
	for x in pg._btns: _inside(x, "a card")
	_inside(pg._go, "the button")
	await _click(_button(pg, "Not yet"))
	assert_true(await _until(func() -> bool: return _button(m, "Fight again") != null, 5.0), "and it can be thought better of")
	await wait_process_frames(4)
	await _click(_button(m, "Sound the retreat"))
	pg = _one(m, RearPage)
	await wait_process_frames(8)
	var uid: String = pg.pg.cards[0].k
	await _click(pg._btns[0])
	await _click(pg._go)
	assert_eq(int(Campaign.load_from().data.ch), 2, "it's written down before the goodbye")
	assert_false(FileAccess.file_exists(Main.BATTLE_SAVE))
	assert_false(m.camp.data.roster.any(func(r: Dictionary) -> bool: return r.uid == uid), "they stayed")
	assert_true(await _until(func() -> bool: return _one(m, Telling) != null, 5.0))
	(_one(m, Telling) as Telling)._pressed_skip()
	assert_true(await _until(func() -> bool: _through(m); return _button(m, "To camp") != null, 40.0))
	await _click(_button(m, "To camp"))
	assert_true(await _until(func() -> bool: return _one(m, RoadMap) != null, 10.0), "the war goes on")
	await _gone(m)

func test_fight_again_after_a_defeat_goes_back_to_the_camp_as_it_was() -> void:
	var m := await _main()
	var c := _camp(3)
	c.data.talents = 77
	var b := _battle("lily", c)
	_field(m, c, b)
	c.data.talents = 5
	b.over = true; b.won = false; b.phase = "idle"; b.end_text = "Lost."
	m._on_finished(false)
	assert_true(await _until(func() -> bool: _through(m); return _button(m, "Back to camp") != null))
	assert_eq(int(m.camp.data.fails.get("lily", 0)), 0, "counted when he goes, and not before")
	await _key(KEY_1)
	await wait_process_frames(4)
	assert_eq(int(m.camp.data.fails.lily), 1)
	assert_eq(int(m.camp.data.talents), 77)
	assert_false(FileAccess.file_exists(Main.BATTLE_SAVE))
	await _gone(m)

func test_every_lost_chapter_has_a_page_that_fits_and_says_the_odds() -> void:
	for key: String in ["eryxA", "eryxB", "halycus", "lily", "landing", "tunis"]:
		var c := _camp(AT[key])
		var b := _battle(key, c)
		b.over = true; b.won = false; b.phase = "idle"
		assert_true(Retreat.offered(b), key)
		var pg := RearPage.new()
		add_child_autofree(pg)
		var got := []
		var ask := func() -> void: got.append(await pg.ask(b))
		ask.call()
		await wait_process_frames(10)
		assert_eq(pg._btns.size(), 4, key)
		for x in pg._btns: _inside(x, key)
		_inside(pg._go, key)
		await _key(KEY_ENTER)
		assert_eq(got, [], "nobody picked yet")
		await _key(KEY_4)
		assert_eq(pg.sel, 3)
		await _key(KEY_RIGHT)
		assert_eq(pg.sel, 0)
		await _key(KEY_ENTER)
		assert_eq(got, [pg.pg.cards[0].k], key)
		pg.queue_free()

# ------------------------------------------------------------------ in camp

func _camp_screen(c: Campaign, settled := true) -> CampScreen:
	var cs := CampScreen.new(c, "Next")
	add_child_autofree(cs)
	await wait_process_frames(8)
	if settled: await wait_seconds(0.8)
	return cs

func test_clicking_on_through_the_talk_agrees_to_nothing() -> void:
	var c := _camp(3)
	c.data.rivals.perdiccas.bone = -1
	c.data.rivals.perdiccas.since = 1
	var cs := await _camp_screen(c, false)
	for i in 5:
		await _click(_button(cs._talk, "All right"))
		await wait_seconds(0.15)
	assert_eq(int(c.data.favour.get("ans", 0)), 0, "he was still clicking the talk away")
	await wait_seconds(0.8)
	await _click(_button(cs._talk, "All right"))
	assert_eq(int(c.data.favour.ans), 1)

func test_a_favour_is_answered_with_a_click_and_kept() -> void:
	for id: String in ["perdiccas", "craterus", "ptolemy"]:
		var c := _camp(3)
		c.data.rivals[id].bone = -1
		c.data.rivals[id].since = 1
		var cs := await _camp_screen(c)
		var yes := _button(cs._talk, "All right")
		assert_not_null(yes, id)
		_inside(yes, id)
		await _click(yes)
		assert_eq(int(Campaign.load_from().data.favour.ans), 1, id)
		var other := _button(cs._talk, "Change your mind")
		assert_not_null(other)
		await wait_process_frames(6)
		await _click(other)
		assert_eq(int(Campaign.load_from().data.favour.ans), -1, id)
		await _key(KEY_1)
		assert_eq(int(c.data.favour.ans), 1, "and by the keyboard")
		cs.queue_free()

func test_the_envoy_is_paid_once_and_the_man_walks_in() -> void:
	for pay: bool in [true, false]:
		var c := _camp(2)
		var r: Dictionary = c.data.roster.pop_back()
		c.data.rear = {"fate": "captured", "due": 2, "told": 2, "n": r.get("name", DB.unit(r.t).n), "cap": Company.title(r), "company": r, "led": "perdiccas"}
		c.data.last_retreat = 1
		c.data.talents = 400
		var n: int = c.data.roster.size()
		var cs := await _camp_screen(c)
		var home := [0]
		cs.came_home.connect(func() -> void: home[0] += 1)
		await _click(_button(cs._talk, "Pay" if pay else "Send him away"))
		assert_eq(home[0], 1)
		var back := Campaign.load_from()
		assert_eq(back.data.roster.size(), n + (1 if pay else 0))
		assert_eq(int(back.data.talents), 400 - (Retreat.RANSOM if pay else 0))
		assert_null(_button(cs._talk, "Pay"))
		cs.queue_free()

func test_an_empty_chest_cant_pay_him() -> void:
	var c := _camp(2)
	var r: Dictionary = c.data.roster.pop_back()
	c.data.rear = {"fate": "captured", "due": 2, "told": 2, "n": r.get("name", DB.unit(r.t).n), "cap": Company.title(r), "company": r, "led": "perdiccas"}
	c.data.talents = Retreat.RANSOM - 1
	var cs := await _camp_screen(c)
	assert_true(_button(cs._talk, "Pay").disabled)
	await _key(KEY_1)
	assert_eq(c.data.rear.fate, "captured")

func test_the_standing_says_it_all_when_you_point_at_a_face() -> void:
	var c := _camp(3)
	c.data.rivals.craterus.wreaths = [{"ch": 1, "why": "Broke three at Eryx"}]
	c.data.rivals.craterus.bone = 1
	c.data.wears = "craterus"
	var cs := await _camp_screen(c)
	var g: GamesStrip = _one(cs, GamesStrip)
	assert_eq(g.faces.size(), 5)
	assert_string_contains(g._line.text, "Perdiccas has the wing")
	assert_string_contains(g._more.text, "Craterus wears the wreath")
	for f in g.faces: _inside(f, f.x.id)
	var his: GamesStrip.Face = g.faces.filter(func(f: GamesStrip.Face) -> bool: return f.x.id == "craterus")[0]
	_over(his)
	await wait_process_frames(2)
	assert_string_contains(g._line.text, "Broke three at Eryx")
	assert_string_contains(g._line.text, "Craterus owes you one")

func test_the_wing_at_carthage_is_given_with_a_click() -> void:
	var c := _camp(6)
	c.data.rivals.craterus.wreaths = [{"ch": 1, "why": "Broke three at Eryx"}]
	var cs := await _camp_screen(c)
	for id: String in ["seleucus", "ptolemy", "perdiccas"]:
		await wait_process_frames(4)
		var g: GamesStrip = _one(cs, GamesStrip)
		var f: GamesStrip.Face = g.faces.filter(func(x: GamesStrip.Face) -> bool: return x.x.id == id)[0]
		await _click(f)
		assert_eq(Rivals.wing_of(Campaign.load_from()), id)
		assert_string_contains((_one(cs, GamesStrip) as GamesStrip)._more.text, "Craterus")
	var g2: GamesStrip = _one(cs, GamesStrip)
	await _click(g2.faces.filter(func(x: GamesStrip.Face) -> bool: return x.x.id == "menon")[0])
	assert_eq(Rivals.wing_of(c), "perdiccas", "you can't stand on both ends of the line")

func test_before_eryx_the_games_are_announced_and_nobody_has_a_strip_on_the_beach() -> void:
	assert_false(GamesStrip.due(Campaign.create()))
	var said := " ".join(Story.interlude("eryx", {}, []).map(func(l: Dictionary) -> String: return str(l.t)))
	for l: Dictionary in GamesTalk.SUPPER + GamesTalk.RULES: assert_string_contains(said, l.t)

func test_a_secret_is_told_once_and_the_answer_is_written_down() -> void:
	for keep: bool in [true, false]:
		var m := await _main()
		var c := _camp(3)
		c.data.rivals.craterus.secret = "due"
		c.data.rivals.craterus.wreaths = [{"ch": 1, "why": "Broke three at Eryx"}]
		c.save()
		m.camp = c
		m.ui = m._root_ui()
		var talk := m._talker()
		var done := []
		var go := func() -> void: await m._secret(talk); done.append(1)
		go.call()
		assert_true(await _until(func() -> bool: _through(m); return is_instance_valid(talk.modal), 20.0))
		await wait_process_frames(4)
		var bs := talk.modal.find_children("*", "Button", true, false)
		assert_eq(bs.size(), 2)
		await _click(bs[0 if keep else 1])
		assert_true(await _until(func() -> bool: _through(m); return done.size() == 1, 10.0))
		var back := Campaign.load_from()
		assert_eq(Rivals.secret(back), "")
		assert_eq(int(back.data.rivals.craterus.bone), 1 if keep else 0)
		assert_eq(back.data.rivals.craterus.wreaths.size(), 1 if keep else 0)
		await _gone(m)

# ------------------------------------------------------------------ the road

func test_a_marshal_with_the_wreath_picks_the_road_and_a_click_cant_change_it() -> void:
	for id: String in Rivals.IDS:
		for key: String in ["halycus", "lily", "landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]:
			var c := _camp(AT[key], {"wears": id})
			var map := RoadMap.new(c)
			add_child_autofree(map)
			await wait_process_frames(4)
			assert_eq(map.sel, Rivals.road(c, key))
			assert_eq(map.his, id)
			assert_true(map._panel.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return Rivals.NAMES[id] in l.text), "it says whose it is")
			await _click(map._cards[1 - map.sel])
			await _key(KEY_1 if map.sel == 1 else KEY_2)
			assert_eq(map.sel, Rivals.road(c, key))
			map.queue_free()
	var c := _camp(3)
	var map := RoadMap.new(c)
	add_child_autofree(map)
	assert_eq(map.his, "")
	assert_eq(map.sel, -1, "with the wreath on you it's yours to pick")

# ------------------------------------------------------------------ War: his captains at the table

## a war he is asking to end, and two of his captains in your hands
static func with_prisoners() -> War:
	var w := War.create("mac", "car", "m", 1.0, 31, "Menon", {}, []).scenario as War
	var b := w.battle
	b.auto = true
	b.start()
	b.events.clear()
	for t: Dictionary in w.towns_of("N").slice(0, 3): w.join_town(t, "B")
	for c in b.map.cells:
		if c.t != "plain" or c.edge or b.unit_at(c) != null: continue
		var u := b.mk_unit("libyan", "B", c.q, c.r, {"fac": "car", "lvl": 9})
		w.state.scheme.merge({"kind": "cut", "stage": "march", "due": 99, "base": int(w.state.capB), "targets": [int(w.cap_town("A").i)]}, true)
		w.state.scheme.roles = {u.id: "strike"}
		WarCaptains.lead(w)
		WarCaptains._taken(w, w.state.captains[-1], u)
		b.withdraw([u], "")
		if w.state.captains.size() == 2: break
	b.events.clear()
	w.state.will.B = 40
	w.state.peace.herald = true
	return w

func test_a_captain_is_handed_back_and_kept_after_all_with_a_click() -> void:
	Peace.path = "user://test_treaties.json"
	var w := with_prisoners()
	assert_eq(WarCaptains.prisoners(w).size(), 2)
	var v := PeaceView.new()
	v.w = w
	v.mode = "herald"
	add_child_autofree(v)
	await wait_process_frames(12)
	await wait_seconds(0.8)
	assert_eq(v._held.size(), 2)
	for c: Control in v._held: _inside(c, "a captain")
	var had := v.purse()
	await _click(v._held[0])
	assert_eq(v.purse(), had + 2)
	assert_eq(v._pile.where.size(), had + 2, "two more pebbles on the table")
	assert_string_contains(v._said.text, v._held[0].cap.name)
	await _click(v._held[0])
	assert_eq(v.purse(), had, "and he can be kept")
	# what he brought can't be taken away again once it's spent
	await _click(v._held[0])
	for t: Dictionary in Peace.towns(w, "A"): if not War._i(t.i) in v.terms.towns and v._stones("town", t) <= v.left(): v.pick_town(War._i(t.i))
	for k: String in ["hostages", "oath", "tribute"]: if v._stones(k) <= v.left(): v.pick(k)
	if v.left() < 2:
		await _click(v._held[0])
		assert_true(v._held[0].cap.freed)
		assert_gte(v.left(), 0)
	Peace.path = "user://treaties.json"

func test_the_peace_table_by_the_keyboard() -> void:
	Peace.path = "user://test_treaties.json"
	var v := PeaceView.new()
	v.w = with_prisoners()
	v.mode = "herald"
	add_child_autofree(v)
	await wait_process_frames(12)
	await wait_seconds(0.8)
	await _key(KEY_4)
	assert_true(v._held[0].cap.freed)
	await _key(KEY_4)
	assert_false(v._held[0].cap.freed)
	Peace.path = "user://treaties.json"

func test_whoever_remembers_you_says_so_when_the_next_war_begins_by_land_or_by_sea() -> void:
	Peace.path = "user://test_treaties.json"
	for side: Array in [["mac", "car"], ["car", "mac"], ["car", "syr"]]:
		var old := [{"name": "Hanno", "face": "", "tricks": [], "met": 2, "by": {}}]
		var m := await _main()
		m._start_war({"pfac": side[0], "foe": side[1], "size": "s", "diff": 1.0, "seed": 31, "treaty": {}, "captains": old})
		var heard := []
		var sea := [false]
		await _until(func() -> bool:
			if is_instance_valid(m.view) and m.view.hud and m.view.hud.dlg and m.view.hud.dlg.visible:
				var h: Hud = m.view.hud
				var n := str(h._lines[h._li].get("n", ""))
				if not n in heard: heard.append(n)
				if not "Hanno" in n: h._next_line()
			var land: LandingView = m.view.landing if is_instance_valid(m.view) else null
			if land:
				land._skip = true
				if land.choosing: sea[0] = true; land._picked.emit(Landing.bot_pick(land.w))
			return heard.any(func(n: String) -> bool: return "Hanno" in n), 90.0)
		assert_true(heard.any(func(n: String) -> bool: return "Hanno" in n), "%s against %s: %s" % [side[0], side[1], heard])
		assert_eq(sea[0], side[0] == "mac")
		await _gone(m)
	Peace.path = "user://treaties.json"

# ------------------------------------------------------------------ every button in camp
# press and release in different frames. The drills were lit and took no click for as long as there have been drills

func _at_point(root: Control, p: Vector2) -> void:
	var at := root.get_global_transform_with_canvas() * p
	var m := InputEventMouseMotion.new()
	m.position = get_viewport().get_screen_transform() * at
	m.global_position = m.position
	get_viewport().push_input(m)
	await wait_process_frames(1)
	_mouse(at, true)
	await wait_process_frames(2)
	_mouse(at, false)
	await wait_process_frames(3)

func _screen(c: Campaign) -> CampScreen:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child_autofree(root)
	var cs := CampScreen.new(c, "The River Halycus")
	root.add_child(cs)
	await wait_process_frames(3)
	return cs

func _board(cs: CampScreen) -> DrillBoard: return _one(cs, DrillBoard) as DrillBoard

func test_every_drill_can_be_chosen_with_a_click() -> void:
	for t: String in ["hypaspist", "hoplite", "phalanx", "agrianian", "archer", "companion", "prodromoi", "elephantM", "lithobolos"]:
		var c := _camp(2)
		c.data.talents = 1000
		c.data.roster = [Campaign.rec(t, 9)]
		c.muster()
		var r: Dictionary = c.data.roster[0]
		var cs := await _screen(c)
		await _click(_button(cs, "Choose a drill"))
		assert_not_null(_board(cs), t)
		for tier in 3:
			var pair: Array = DB.drills(DB.unit(t).cls)[tier]
			# the first of the pair, and then the other one in its place, for the money
			for i in 2:
				var bd := _board(cs)
				var col: Dictionary = bd._cols.filter(func(x: Dictionary) -> bool: return x.tier == tier)[0]
				var chest := int(c.data.talents)
				await _at_point(bd, bd._pos(col, i) + Vector2(20, 14))
				assert_true(pair[i] in r.get("tr", []), "%s takes %s" % [t, pair[i]])
				assert_eq(int(c.data.talents), chest - (Campaign.RETRAIN if i else 0), "%s %s, the price" % [t, pair[i]])
		assert_eq(r.tr.size(), 3, t)
		if DB.unit(t).get("promo"):
			var bd := _board(cs)
			await _at_point(bd, bd._pos(bd._cols.filter(func(x: Dictionary) -> bool: return x.kind == "p")[0], DB.unit(t).promo.size() - 1) + Vector2(20, 14))
			assert_eq(str(r.t), str(DB.unit(t).promo[-1]), t)
		await _click(_button(cs, "Close"))
		assert_null(_button(cs, "Choose a drill"), "%s have nothing left to learn" % t)
		cs.get_parent().free()

func test_a_drill_too_early_for_them_says_so_and_changes_nothing() -> void:
	var c := _camp(1)
	c.data.roster = [Campaign.rec("hypaspist", 3)]
	c.muster()
	var cs := await _screen(c)
	await _click(_button(cs, "Choose a drill"))
	var bd := _board(cs)
	for n in range(1, bd._cols.size()):
		await _at_point(bd, bd._pos(bd._cols[n], 0) + Vector2(20, 14))
		assert_eq(c.data.roster[0].get("tr", []).size(), 0)
	await _at_point(bd, bd._pos(bd._cols[0], 1) + Vector2(60, 40))
	assert_eq(c.data.roster[0].get("tr", []), ["flankers"], "a click on the words does it too")
	assert_eq(_button(cs, "Close") != null, true)

## what the camp looks like and what is in the campaign, as one string
func _state(cs: CampScreen, said: Array) -> String:
	var words := []
	for l: Label in cs.get_parent().find_children("*", "Label", true, false): if l.is_visible_in_tree() and not l.is_queued_for_deletion(): words.append(l.text)
	return JSON.stringify([cs.camp.data, cs.tab, cs.sel, cs.want, words, cs._back.visible, said])

func _all(cs: CampScreen) -> Array:
	return cs.get_parent().find_children("*", "Control", true, false).filter(func(b: Control) -> bool: return (b is Button and not b.disabled or b is UIKit.PickRow and b.live) and b.is_visible_in_tree() and not b.is_queued_for_deletion())

func test_every_button_in_camp_does_something() -> void:
	var n := 0
	for tab: String in ["army", "recruit", "stores", "hero"]:
		var i := 0
		while true:
			# a camp of its own for each of them
			var c := _camp(2)
			c.data.talents = 2000
			c.data.hero.sp = 3
			c.data.roster[1].dep = false
			c.data.roster[2].short = 20
			for r: Dictionary in c.data.roster: r.lvl = 5
			c.data.unlocked.append_array(["companion", "elymian"])
			var cs := await _screen(c)
			cs._frames = 9; cs._still_from = -9999
			var said := []
			cs.march.connect(func() -> void: said.append("march"))
			cs.to_title.connect(func() -> void: said.append("title"))
			cs._go_tab(tab)
			await wait_process_frames(2)
			var list := _all(cs)
			if i >= list.size(): cs.get_parent().free(); break
			var b: Control = list[i]
			var called := "%s: %s" % [tab, b.text if b is Button and b.text != "" else (b.find_children("*", "Label", true, false)[0] as Label).text]
			i += 1
			# the tab you're on, and the company or kind that is picked already
			if b is Button and b.toggle_mode and b.button_pressed or b is UIKit.PickRow and b.on: cs.get_parent().free(); continue
			for p: Node in [b.get_parent(), b.get_parent().get_parent()]: if p and p.get_parent() is ScrollContainer: p.get_parent().ensure_control_visible(b)
			if cs._scroll.is_ancestor_of(b): cs._scroll.ensure_control_visible(b)
			await wait_process_frames(2)
			var was := _state(cs, said)
			await _click(b)
			await wait_process_frames(2)
			assert_ne(_state(cs, said), was, called)
			n += 1
			cs.get_parent().free()
	gut.p("%d buttons clicked" % n)
	assert_gt(n, 30)
