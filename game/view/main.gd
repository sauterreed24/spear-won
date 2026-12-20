class_name Main
extends Node
## The game's front door: the title over a live view of the Beach, then the battle, then the outcome.
## R2 plays Chapter I with placeholder figures; the full campaign comes back in later milestones.

const BATTLE_SAVE := "user://battle-in-progress.json"

var view: BattleView
var ui: Control
var layer: CanvasLayer
var camp: Campaign
var diff := 1.0

func _ready() -> void:
	UIKit.init()
	Quality.apply(get_viewport())
	_make_fps()
	get_window().size_changed.connect(_fit_ui)
	_fit_ui()
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var args := OS.get_cmdline_user_args()
	if "--capture" in args:
		_capture.call_deferred(args)
		return
	_title()

## keep text readable on every screen: a desktop at 1600x900 is scale 1, and a phone never shows the
## interface smaller than a 440 by 560 point layout
func _fit_ui() -> void:
	var w := get_window()
	var s := Vector2(w.size)
	if s.x < 10 or s.y < 10: return
	var k := minf(s.x / 1600.0, s.y / 900.0)
	var dpr := maxf(1.0, DisplayServer.screen_get_scale())
	k = maxf(k, minf(minf(s.x / 440.0, s.y / 560.0), dpr))
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(roundi(s.x / k), roundi(s.y / k))

func _clear() -> void:
	if view: view.queue_free(); view = null
	if ui: ui.queue_free(); ui = null

func _root_ui() -> Control:
	var c := Control.new()
	c.theme = UIKit.theme
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

# ------------------------------------------------------------------ title

func _title() -> void:
	_clear()
	var c := Campaign.create()
	var sc := Chapters.make("beach")
	var pb := sc.build(c, 1.0, 1)
	pb.take_events()
	view = BattleView.new()
	add_child(view)
	view.setup(pb, c, true)
	view.rig.dist *= 0.8
	view.rig._goal_dist = view.rig.dist
	Audio.music("theme")
	Audio.ambience(0.45, 0.6)
	ui = _root_ui()
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.04, 0.03, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.86), Color(UIKit.TERRA, 0.8), 1, 14, 26))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size.x = minf(520.0, get_viewport().get_visible_rect().size.x - 90)
	p.add_child(vb)
	var t := UIKit.title("Spear-Won", 64)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var st := UIKit.title("Sons of Opis Tactics", 22, UIKit.CREAM)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)
	var blurb := UIKit.label("323 BC. Alexander lived. He turned west, and his army has landed on Sicily. You are Menon, a file leader of the hypaspists.", 17, UIKit.MUTED)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(blurb)
	vb.add_child(HSeparator.new())
	if FileAccess.file_exists(BATTLE_SAVE):
		vb.add_child(UIKit.button("Continue the battle", _continue, 22))
	var ch := UIKit.title("Chapter I. The Beach at Lilybaeum", 20, UIKit.GOLD)
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ch)
	for d in [["Recruit", 0.8, "Forgiving. The enemy hits softer."], ["Veteran", 1.0, "The game as intended."], ["Companion", 1.25, "Hard. Extra Numidians and sharper blows."]]:
		var bt := UIKit.button("%s\n%s" % [d[0], d[2]], func(): _new_battle(d[1]), 18)
		bt.custom_minimum_size.y = 60
		vb.add_child(bt)
	var gfx := UIKit.button("Graphics: %s" % Quality.NAMES[Quality.get_level()], func(): pass, 15)
	gfx.pressed.connect(func():
		Quality.set_level((Quality.get_level() + 1) % 3, get_viewport())
		gfx.text = "Graphics: %s" % Quality.NAMES[Quality.get_level()]
		_title())
	vb.add_child(gfx)
	var snd := UIKit.button("", func(): pass, 15)
	var snd_text := func(): return "Music: %s    Sound: %s" % ["On" if Audio.music_on else "Off", "On" if Audio.sfx_on else "Off"]
	snd.text = snd_text.call()
	snd.pressed.connect(func():
		# cycles: both on, music off, both off
		if Audio.music_on and Audio.sfx_on: Audio.set_music(false)
		elif Audio.sfx_on: Audio.set_sfx(false)
		else: Audio.set_music(true); Audio.set_sfx(true)
		snd.text = snd_text.call())
	vb.add_child(snd)
	var note := UIKit.label("Godot rebuild, milestone R3a: real soldiers drawn as crowds. Press F3 in battle to see the frame rate.", 14, Color(UIKit.MUTED, 0.8))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)

# ------------------------------------------------------------------ battle

func _new_battle(d: float) -> void:
	diff = d
	camp = Campaign.create()
	DirAccess.remove_absolute(BATTLE_SAVE)
	_start(camp)

func _start(c: Campaign) -> void:
	_clear()
	var sc := Chapters.make(Campaign.CHAPTERS[int(c.data.ch)].id)
	var bt := sc.build(c, diff, randi() % 1000000 + 1)
	bt.take_events()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, c)
	view.finished.connect(_on_finished)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	var intro := []
	for l in sc.intro_lines(): intro.append(l)
	view.hud.banner(Campaign.CHAPTERS[bt.chapter].n, Campaign.CHAPTERS[bt.chapter].date, "gold")
	await get_tree().create_timer(1.6).timeout
	view.begin(intro)

func _continue() -> void:
	var f := FileAccess.open(BATTLE_SAVE, FileAccess.READ)
	if not f: _title(); return
	var o = JSON.parse_string(f.get_as_text())
	if not o is Dictionary: _title(); return
	camp = Campaign.new()
	camp.data = o.camp
	camp.upgrade()
	var bt := Battle.from_dict(o.battle, camp.data.roster, camp.data.hero)
	if bt.scenario: bt.scenario.camp = camp
	diff = bt.diff
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.finished.connect(_on_finished)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	view.resume()

func _on_finished(won: bool) -> void:
	DirAccess.remove_absolute(BATTLE_SAVE)
	var b := view.b
	var sc: Scenario = b.scenario
	var hud := view.hud
	Audio.sting("victory" if won else "defeat")
	if won:
		var o := sc.outro()
		await hud.say(o.lines)
		var ops := []
		for x in o.options: ops.append([x.t, x.s])
		var i := 0
		if ops.size(): i = await hud.choose("Victory", o.prompt, ops)
		var res := sc.choose(i)
		await hud.say(res.lines)
		camp.absorb(b)
		camp.data.talents = int(camp.data.talents) + int(res.talents)
		for k in res.unlock:
			if not k in camp.data.unlocked: camp.data.unlocked.append(k)
		camp.data.log.append(res.log)
		camp.save()
	else:
		var id: String = Campaign.CHAPTERS[b.chapter].id
		camp.data.fails[id] = int(camp.data.fails.get(id, 0)) + 1
	_end_screen(won, b)

func _end_screen(won: bool, b: Battle) -> void:
	var c := _root_ui()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.96), UIKit.GOLD if won else UIKit.RED, 2, 14, 24))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size.x = minf(520.0, get_viewport().get_visible_rect().size.x - 90)
	p.add_child(vb)
	var t := UIKit.title("The fort is taken" if won else "Defeat", 44, UIKit.GOLD if won else UIKit.RED)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var s := UIKit.rich(18)
	var txt := ""
	if won: txt = "Bostar's garrison is broken and the harbour road is open. You won on turn %d.\n" % b.turn
	else: txt = b.end_text + "\n"
	txt += "Enemy companies destroyed: [b]%d[/b]   Your companies lost: [b]%d[/b]" % [b.slain, b.lost]
	if won: txt += "\n\nThe next chapters, the camp and the campaign come across in later milestones. For now, try the Beach on another difficulty."
	s.text = txt
	vb.add_child(s)
	vb.add_child(UIKit.button("Fight it again", func(): c.queue_free(); _new_battle(diff), 20))
	vb.add_child(UIKit.button("Back to the title", func(): c.queue_free(); _title(), 18))

# ------------------------------------------------------------------ screenshots for the milestone notes

## godot --path game -- --capture out_dir [title|battle|forecast]
func _capture(args: Array) -> void:
	var out: String = args[args.find("--capture") + 1]
	var what: String = args[args.find("--capture") + 2] if args.size() > args.find("--capture") + 2 else "battle"
	if what == "perf":
		await _perf(out)
		get_tree().quit()
		return
	if what == "cavalry":
		await _cavalry(out)
		get_tree().quit()
		return
	if what == "clash":
		await _clash(out)
		get_tree().quit()
		return
	if what == "title":
		_title()
		await _frames(30)
		await _shot(out + "/title.png")
	else:
		camp = Campaign.create()
		var sc := Chapters.make("beach")
		var bt := sc.build(camp, 1.0, 7)
		bt.take_events()
		_clear()
		view = BattleView.new()
		add_child(view)
		view.setup(bt, camp)
		view.spd = 50.0
		bt.start()
		await view.play(bt.take_events())
		view._refresh()
		await _frames(20)
		await _shot(out + "/battle.png")
		# select the lead hypaspists and show their reach
		var u: Unit = null
		for x in bt.side_units("A"):
			if x.t == "hypaspist": u = x; break
		await view._select(u)
		view.rig.look_at_point(view.nodes[u.id].position, 45)
		await _frames(40)
		await _shot(out + "/select.png")
		# play turns until some company can strike, then show that forecast
		view._clear_sel()
		var pair := _find_fight(bt)
		var bot := Bot.new(bt)
		var guard := 0
		while pair.is_empty() and not bt.over and guard < 6:
			guard += 1
			bot.turn()
			await view.play(bt.take_events())
			await view._end_turn()
			pair = _find_fight(bt)
		if pair.size():
			u = pair[0]
			await view._select(u)
			view._plan_attack(u, pair[1])
		view.rig.look_at_point(view.nodes[u.id].position, 40)
		await _frames(40)
		await _shot(out + "/forecast.png")
		view._clear_sel()
		view.show_threats = true
		view.hud.threat_btn.button_pressed = true
		view._refresh()
		view.rig.frame_all()
		await _frames(30)
		await _shot(out + "/threats.png")
		view.show_threats = false
		view.hud.threat_btn.button_pressed = false
		view._refresh()
		view.hud.say(sc.intro_lines())
		await _frames(10)
		await _shot(out + "/dialogue.png")
	get_tree().quit()

func _find_fight(bt: Battle) -> Array:
	for a in bt.side_units("A"):
		if not bt.can_order(a): continue
		for t in bt.side_units("B"):
			if bt.attack_spot(a, t, false): return [a, t]
	return []

## play on until the Numidians ride in, then look at them close, at rest and on the move
func _cavalry(out: String) -> void:
	camp = Campaign.create()
	var bt := Chapters.make("beach").build(camp, 1.25, 7)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.spd = 50.0
	view.hud.auto = true
	bt.start()
	await view.play(bt.take_events())
	var bot := Bot.new(bt)
	var rider: Unit = null
	for i in 8:
		for u in bt.side_units("B"):
			if u.t == "numidian": rider = u
		if rider or bt.over: break
		bot.turn()
		await view.play(bt.take_events())
		await view._end_turn()
	if not rider: return
	var n: UnitNode = view.nodes[rider.id]
	view.rig._goal_yaw = view.rig.yaw + 0.9
	view.rig.look_at_point(n.position, 15.0)
	await _frames(40)
	await _shot(out + "/cavalry.png")
	Engine.time_scale = 0.05
	n.anim_move(true, 9.0)
	var t0 := view.crowd.now()
	while view.crowd.now() - t0 < 0.4: await get_tree().process_frame
	await _shot(out + "/cavalry_gallop.png")
	n.anim_attack(true)
	t0 = view.crowd.now()
	while view.crowd.now() - t0 < 0.5: await get_tree().process_frame
	await _shot(out + "/cavalry_throw.png")
	Engine.time_scale = 1.0

## a melee exchange in slow motion, shot at fixed moments of game time
func _clash(out: String) -> void:
	camp = Campaign.create()
	var bt := Chapters.make("beach").build(camp, 1.0, 7)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.spd = 50.0
	bt.start()
	await view.play(bt.take_events())
	var pair := []
	var bot := Bot.new(bt)
	for i in 8:
		pair = []
		for a in bt.side_units("A"):
			if not bt.can_order(a) or a.rng.y > 1: continue
			for t in bt.side_units("B"):
				if bt.attack_spot(a, t, false): pair = [a, t]; break
			if pair.size(): break
		if pair.size() or bt.over: break
		bot.turn()
		await view.play(bt.take_events())
		await view._end_turn()
	if pair.is_empty(): return
	view.spd = 1.0
	view.rig.look_at_point(view.nodes[pair[0].id].position, 45)
	await _frames(20)
	Engine.time_scale = 0.04
	var spot: Cell = bt.attack_spot(pair[0], pair[1], false)
	bt.order_attack(pair[0], pair[1], spot, {})
	view.play(bt.take_events())
	var t0 := view.crowd.now()
	var k := 0
	for at in [0.5, 1.2, 1.7, 2.3, 3.0]:
		while view.crowd.now() - t0 < at: await get_tree().process_frame
		await _shot(out + "/clash%d.png" % k)
		k += 1
	Engine.time_scale = 1.0

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("saved ", path)

## frame cost report for the battle view: draw calls, objects, triangles, script time and picking
func _perf(out: String) -> void:
	camp = Campaign.create()
	var bt := Chapters.make("beach").build(camp, 1.0, 7)
	bt.take_events()
	_clear()
	var t0 := Time.get_ticks_usec()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	var setup_ms := (Time.get_ticks_usec() - t0) / 1000.0
	view.spd = 50.0
	bt.start()
	await view.play(bt.take_events())
	view._refresh()
	await _frames(30)
	var n := 60
	var acc := {"draw": 0.0, "obj": 0.0, "prim": 0.0, "proc": 0.0, "frame": 0.0}
	var last := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		acc.frame += (now - last) / 1000.0; last = now
		acc.draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		acc.obj += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		acc.prim += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		acc.proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var vs := get_viewport().get_visible_rect().size
	t0 = Time.get_ticks_usec()
	for i in 50: view.rig.ground_at(Vector2(vs.x * (0.2 + 0.012 * i), vs.y * 0.6))
	var pick_ms := (Time.get_ticks_usec() - t0) / 1000.0 / 50.0
	var nodes := 0
	var q: Array[Node] = [view]
	while q.size():
		var nd: Node = q.pop_back(); nodes += 1; q.append_array(nd.get_children())
	var rep := "setup_ms=%.0f frame_ms=%.1f draw_calls=%.0f objects=%.0f triangles=%.0f process_ms=%.2f pick_ms=%.2f nodes=%d" % [setup_ms, acc.frame / n, acc.draw / n, acc.obj / n, acc.prim / n, acc.proc / n, pick_ms, nodes]
	print("PERF ", rep)
	var f := FileAccess.open(out + "/perf.txt", FileAccess.WRITE)
	f.store_line(rep)

# ------------------------------------------------------------------ frame counter (F3)

var _fps: Label

func _make_fps() -> void:
	var l := CanvasLayer.new()
	l.layer = 50
	add_child(l)
	_fps = Label.new()
	_fps.position = Vector2(8, 6)
	_fps.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 4)
	_fps.visible = Quality.show_fps
	l.add_child(_fps)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_F3:
		Quality.show_fps = not Quality.show_fps
		_fps.visible = Quality.show_fps

func _process(_d: float) -> void:
	if _fps and _fps.visible:
		_fps.text = "%d fps  %.1f ms  %s" % [Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second()), Quality.NAMES[Quality.get_level()]]
