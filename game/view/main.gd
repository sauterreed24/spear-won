class_name Main
extends Node
## The game's front door: the title over a live battlefield, then the campaign: battle, victory, camp, march.

const BATTLE_SAVE := "user://battle-in-progress.json"
const WAR_SAVE := "user://war-in-progress.json"
const REIGN_SAVE := "user://war-for-the-island.json"      ## how the war for an island you hold began, to fight it over (Reign)
const FIELD_SAVE := "user://field-in-progress.json"

var view: BattleView
var ui: Control
var layer: CanvasLayer
var camp: Campaign
var diff := 1.0

var _capturing := false

func _ready() -> void:
	UIKit.init()
	add_child(Quality.make_pass())
	Quality.apply(get_viewport())
	_make_fps()
	get_window().size_changed.connect(_fit_ui)
	_fit_ui()
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var args := OS.get_cmdline_user_args()
	if "--capture" in args:
		_capturing = true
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

## a battle that has been left can still be playing its last blow, and how it ended is nobody's business any more
func _left() -> void:
	if view == null: return
	for heard: Array in [[view.finished, _on_finished], [view.finished, _on_field_finished], [view.finished, _on_war_finished], [view.retreat_asked, retreat_asked]]:
		if (heard[0] as Signal).is_connected(heard[1]): (heard[0] as Signal).disconnect(heard[1])

func _clear() -> void:
	Audio.duck(false)          # whatever was being shown held the music down, and it isn't there any more to let it go
	get_viewport().disable_3d = false
	_left()
	if view: view.queue_free(); view = null
	if ui: ui.queue_free(); ui = null
	for page: Node in get_tree().get_nodes_in_group("last_pages"): page.queue_free()      # the war they were about has been left

func _root_ui() -> Control:
	var c := Control.new()
	c.theme = UIKit.theme
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

# ------------------------------------------------------------------ title

## a live battlefield behind the menus: the chapter the campaign is at, or the Beach for a new player
func _backdrop(c: Campaign, key: String, heading := "") -> void:
	var sc := Chapters.make(key)
	var pb := sc.build(c, float(c.data.get("diff", 1.0)), 1)
	pb.take_events()
	await _open(pb, c, heading, true, func() -> void: view.title_view())

## Opens a battlefield behind a curtain: the field is made a step at a time, everything the fight will use is drawn once,
## and only then is it shown. False when it can't be (the art never came)
var _curtain: Curtain
func _open(bt: Battle, c: Campaign, heading := "", is_preview := false, dress := Callable(), film: WeakRef = null) -> bool:
	if _capturing:
		# the picture-taking scenes want it all at once
		_clear()
		view = BattleView.new()
		add_child(view)
		view.setup(bt, c, is_preview)
		if dress.is_valid(): dress.call()
		return true
	_left()          # the old field stands a moment longer, until the curtain hides it
	if not is_instance_valid(_curtain): _curtain = Curtain.raise(self, heading, film != null or view == null and ui == null)
	var cur := _curtain
	if film:
		# the film stands in front of it. If it is skipped, or the art never comes, the curtain is what's behind
		cur._all.visible = false
		var id := cur.get_instance_id()
		var f := _showing(film)
		if not f: cur._all.visible = true
		else: f.finished.connect(func(skipped: bool) -> void:
			if not skipped: return
			var c2 := instance_from_id(id) as Curtain
			if c2: c2._all.visible = true
			f.leave())
	await get_tree().create_timer(0.2).timeout
	if not is_inside_tree(): return false
	_clear()
	if not await Art.wait(cur, _hold_for.bind(film, cur)):
		if _showing(film): _showing(film).stop()
		return false
	await _hold_for(film, cur)
	view = BattleView.new()
	add_child(view)
	var v := view
	var last := [Time.get_ticks_msec()]
	var pace := func(k: float) -> void:
		cur.to(k * 0.75)
		await _hold_for(film, cur)
		if Time.get_ticks_msec() - last[0] < 30 or not is_inside_tree(): return
		await get_tree().process_frame
		last[0] = Time.get_ticks_msec()
	get_viewport().disable_3d = true          # nobody sees a half-made field, so the card needn't draw it
	await v.setup(bt, c, is_preview, pace)
	if dress.is_valid(): dress.call()
	await _hold_for(film, cur)
	get_viewport().disable_3d = false
	await v.warm_up(cur, func() -> void:
		var f := _showing(film)
		if f == null or f.still(): return
		get_viewport().disable_3d = true          # nothing of it is drawn while the film is moving
		await _hold_for(film, cur)
		get_viewport().disable_3d = false)
	if _showing(film): _asleep(true)
	Quality.rest()
	_curtain = null
	cur.lift()
	if OS.has_feature("web"): JavaScriptBridge.eval("if (window.SW) SW.fields = (SW.fields || 0) + 1", true)
	return true

## a field nobody can see yet is neither moved nor drawn
func _asleep(on: bool) -> void:
	get_viewport().disable_3d = on
	if view: view.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

## while the film is running, heavy work is only done where nothing on the screen moves
func _hold_for(film: WeakRef, cur: Curtain) -> void:
	if cur and _showing(film):
		var id := cur.get_instance_id()
		_showing(film).how_far = func() -> float: var c := instance_from_id(id) as Curtain; return c._k if c else 1.0
	while _showing(film) and not _showing(film).still(): await get_tree().process_frame

## the film, if it is still running
func _showing(film: WeakRef) -> Opening:
	var f: Opening = film.get_ref() if film else null
	return f if f and not f.over() else null

## a moment for the banner. False when the player has already gone somewhere else
func _still_here(secs: float) -> bool:
	var v := view
	await get_tree().create_timer(secs).timeout
	return is_instance_valid(v) and view == v

## dialogue and choices outside battle
func _talker() -> Hud:
	var h := Hud.new()
	h.talk_only = true
	h.hero_name = camp.data.name if camp else "Menon"
	h.add_child(KeyPicks.new(func() -> Control: return h.modal if is_instance_valid(h) and is_instance_valid(h.modal) else null))
	ui.add_child(h)
	return h

var _seen := false       ## the page has been told the game is on the screen
func _title() -> void:
	_clear()
	var saved := Campaign.load_from()
	Audio.music("theme")
	Audio.ambience(0.45, 0.6)
	ui = _root_ui()
	var t := TitleScreen.new()
	t.saved = saved
	t.has = {"battle": FileAccess.file_exists(BATTLE_SAVE), "war": FileAccess.file_exists(WAR_SAVE), "field": FileAccess.file_exists(FIELD_SAVE)}
	ui.add_child(t)
	t.act.connect(_from_title.bind(saved))
	_no_chip_note.call_deferred(ui)
	if OS.has_feature("web") and not _seen:
		_seen = true
		RenderingServer.frame_post_draw.connect(func() -> void: JavaScriptBridge.eval("SW.up && SW.up()", true), CONNECT_ONE_SHOT)

func _from_title(what: String, arg: Variant, saved: Campaign) -> void:
	match what:
		"battle": _continue()
		"campaign":
			camp = saved
			diff = float(saved.data.get("diff", 1.0))
			if int(saved.data.ch) == 0: _start(camp)
			elif int(saved.data.ch) >= Campaign.CHAPTERS.size(): _so_far()
			else: _open_camp()
		"new": _new_campaign(float(arg))
		"war_go": _continue_war()
		"war_new": _war_setup()
		"field_go": _continue_field()
		"field_new": _field_setup()
		"opening": _watch_opening()
		"library": _library()
		"deeds": _deeds()
		"credits": _credits()
		"graphics": Quality.set_level(int(arg), get_viewport())

const CREDITS := ["Bodies from MakeHuman. Ground, rock, sky and plants from Poly Haven and ambientCG. Movement from Quaternius. All given freely to the public domain.",
	"Icons by Lorc, Delapouite and the other artists of game-icons.net, licensed under Creative Commons BY 3.0. Recoloured for this game.",
	"Orchestral samples from Versilian Studios Chamber Orchestra 2, and from the Sonatina Symphonic Orchestra by Mattias Westlund, licensed under Creative Commons Sampling Plus 1.0.",
	"Lettering in Marcellus SC and Alegreya Sans, under the SIL Open Font License. Made with the Godot Engine, under the MIT licence."]
func _credits() -> void:
	await _modal("Credits", CREDITS, ["Back"])

## a centred panel with a heading, paragraphs and buttons; returns the button picked
func _modal(heading: String, paras: Array, buttons: Array, accent := UIKit.GOLD) -> int:
	var c := _root_ui()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.96), accent, 2, 14, 24))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size.x = minf(600.0, get_viewport().get_visible_rect().size.x - 60)
	p.add_child(vb)
	var t := UIKit.title(heading, 36, accent)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(t)
	for para in paras:
		var r := UIKit.rich(18)
		r.text = str(para)
		vb.add_child(r)
	var picked := [-1]
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	for i in buttons.size():
		var bt := UIKit.button(str(buttons[i]), func(): picked[0] = i, 20)
		bt.custom_minimum_size = Vector2(170, 48)
		if i == buttons.size() - 1: bt.add_theme_color_override("font_color", UIKit.GOLD)
		hb.add_child(bt)
	c.add_child(KeyPicks.new(func() -> Control: return hb))
	while picked[0] < 0:
		await get_tree().process_frame
	Audio.sfx("click")
	c.queue_free()
	return picked[0]

# ------------------------------------------------------------------ campaign

func _new_campaign(d: float) -> void:
	diff = d
	camp = Campaign.create()
	camp.data.diff = d
	DirAccess.remove_absolute(BATTLE_SAVE)
	camp.save()
	var film := _raise_film()
	film.play()
	_start(camp, weakref(film))

# ------------------------------------------------------------------ the opening

## the ferryman's coin, over whatever is on the screen
func _raise_film(film: Opening = null) -> Opening:
	var over := CanvasLayer.new()
	over.layer = 80
	add_child(over)
	if film == null: film = Opening.new()
	over.add_child(film)
	_film = weakref(film)
	film.tree_exited.connect(over.queue_free)
	Audio.music("")
	Audio.ambience(0.0, 0.0)
	Audio.hush(0.3)
	return film

var _film: WeakRef = null       ## the last one raised

## seen again from the title
func _watch_opening() -> void:
	var film := _raise_film()
	film.lone = true
	film.play()
	await film.finished
	Audio.music("theme")
	Audio.ambience(0.45, 0.6)
	film.leave(0.8)

## the hour by the king's bed, once, after the won battle he died in. The campaign has been saved owing it, so a game
## closed before the end of it shows it again when the campaign is carried on
func _the_hour() -> void:
	if not King.hour_due(camp): return
	# (he may have died on a field that was lost and got away from)
	var film := _raise_film(VaseHour.new(str(camp.data.name), int(camp.data.get("last_retreat", -1)) != int(camp.data.ch) - 1, int(King.of(camp).charges)))
	_asleep(true)
	film.play()
	await film.finished
	King.hour_seen(camp)
	camp.save()
	_asleep(false)
	film.leave(0.6)

## what the men say, once the king is dead
func _heard(lines: Array) -> Array:
	return Story.heard(lines, Story.now(view.b.scenario) if view and view.b and view.b.mode == "story" and view.b.scenario.camp else camp.data.flags)

## the camp before the next chapter: the road to Eryx, the evening's talk, then the camp screen
func _open_camp() -> void:
	if King.hour_due(camp):
		_clear()
		await _the_hour()
	diff = float(camp.data.get("diff", 1.0))
	var meta := camp.chapter_meta()
	var id: String = meta.id
	if int(camp.data.ch) > 0 and not camp.data.flags.has("map_" + id) and not camp.data.flags.has("int_" + id):
		_clear()
		await _open_map()
	await _backdrop(camp, Chapters.key_for(id, camp.data.flags), "The camp")
	if view == null: return
	view.rig.dist *= 0.85
	view.rig._goal_dist = view.rig.dist
	Audio.music("theme")
	Audio.ambience(0.5, 0.3)
	ui = _root_ui()
	var talk := _talker()
	# the lost field is spoken of before anything else is, and then the king, if they had to carry him off
	var after_loss := int(camp.data.get("last_retreat", -1)) == int(camp.data.ch) - 1 and int(camp.data.ch) > 0
	if after_loss: await _the_rear(talk)
	if Tale.struck(camp) > 0 and not camp.data.flags.has("struck_" + id):
		await talk.say(_heard(Tale.struck_lines(camp)))
		camp.data.flags["struck_" + id] = 1
		camp.save()
	if id == "eryx" and not camp.data.flags.has("eryxPath"):
		await talk.say(_heard(Story.eryx_lines(camp.data.flags)))
		var i := await talk.choose("The road to Eryx", "Eryx, or its gold?", Story.ERYX_OPTIONS)
		camp.data.flags.eryxPath = "eryxB" if i == 1 else "eryxA"
		camp.save()
		if i == 1: _open_camp(); return   # the storm road has its own field
	if not camp.data.flags.has("int_" + id):
		if id == "luceria": camp.data.flags.tablet = Tablet.record(camp)
		var lines := _heard(Story.interlude(id, camp.data.flags, Tale.wake(camp)))
		if lines.size():
			await talk.say(lines)
		camp.data.flags["int_" + id] = 1
		camp.save()
	if not after_loss: await _the_rear(talk)
	await _secret(talk)
	if view == null or not is_instance_valid(ui): return
	var cs := CampScreen.new(camp, "%s. %s" % [meta.n, meta.date])
	cs.view = view
	cs.remake = func() -> Battle:
		var pb := Chapters.make(Chapters.key_for(id, camp.data.flags)).build(camp, diff, 1)
		pb.take_events()
		return pb
	ui.add_child(cs)
	cs.march.connect(func(): camp.save(); _start(camp))
	cs.to_title.connect(_title)
	cs.came_home.connect(func() -> void:
		cs.visible = false
		await _the_rear(talk)
		if is_instance_valid(cs): cs.visible = true; cs.refresh())
	cs.scouting.connect(func(on: bool):
		view.preview_orbit = not on
		view.rig.enabled = on)

## a marshal who's square with you tells you something, and you keep it or you don't
func _secret(talk: Hud) -> void:
	var id := Rivals.secret(camp)
	if id == "": return
	await talk.say(_heard(GamesTalk.lines(camp, "secret", id)))
	var n: String = Rivals.NAMES[id]
	var buys := Rivals._step(Rivals._bones(camp), Rivals._done(camp), id, 1)
	var ways := [[GamesTalk.SECRET_KEEP, "%s will owe you one." % n if buys else "It buys you nothing. You hold enough half bones already."]]
	if Rivals.can_tell(camp): ways.append([GamesTalk.SECRET_TELL, ("The king takes %s last wreath away. " % Rivals.whose(id) if Rivals.wreaths(camp, id) else "") + "%s never does you a favour again." % n])
	var i := await talk.choose("What %s told you" % n, "", ways)
	var out := GamesTalk.heard_out(camp, id, i == 0)
	Rivals.hear(camp, id, i == 0)
	camp.save()
	await talk.say(_heard([out]))

## what became of the men who stayed behind, told once an evening
func _the_rear(talk: Hud) -> void:
	var t := Retreat.tonight(camp)
	if t.is_empty(): return
	var key := "%d%s" % [int(camp.data.ch), t.fate]
	if str(camp.data.rear.get("told_of", "")) == key: return
	# (the king has already had his say when the envoy came)
	if str(camp.data.rear.get("told_of", "")) == "%dcaptured" % int(camp.data.ch): t.lines = t.lines.slice(-1)
	if t.fate in ["back", "ransomed"]:
		await talk.say(_heard(t.lines.slice(0, -1)))
		t.lines = t.lines.slice(-1)
		await _walks_in(t)
	else: await talk.say(_heard(t.lines))
	camp.data.rear.told_of = key
	camp.save()

## the campaign map: where the army is, what is won, and which road to take to the next battle
func _open_map() -> void:
	ui = _root_ui()
	Audio.music("theme")
	Audio.ambience(0.4, 0.2)
	var map := RoadMap.new(camp)
	ui.add_child(map)
	await map.arrived
	ui.queue_free()
	ui = null

func _start(c: Campaign, film: WeakRef = null) -> void:
	camp = c
	diff = float(c.data.get("diff", diff))
	var meta := c.chapter_meta()
	var sc := Chapters.make(Chapters.key_for(meta.id, c.data.flags))
	var bt := sc.build(c, diff, randi() % 1000000 + 1)
	bt.take_events()
	var land: Array[Landfall] = []
	var dress := func() -> void: if _showing(film): land.append(Landfall.on(view))
	after = {}
	if not await _open(bt, c, meta.n, false, dress, film): return
	view.finished.connect(_on_finished)
	view.hud.menu_pressed.connect(_pause_menu)
	_pages()
	var intro := []
	for l in Tale.before(sc): intro.append(l)
	intro.append_array(Roads.arrival(c, meta.id))
	intro.append_array(Pursuit.arrival(sc))
	intro.append_array(Retreat.arrival(sc))
	intro.append_array(Captains.arrival(sc))
	intro = _heard(intro)
	if land.size():
		if await _land(film, land[0]): return
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	view.hud.banner(meta.n, meta.date, "gold")
	if await _still_here(1.6): view.begin(intro)

## the end of the film: its last picture opens onto the beach we've made behind it. True when the player has gone elsewhere
func _land(film: WeakRef, land: Landfall) -> bool:
	var v := view
	v.hud.visible = false
	v.rig.enabled = false
	# the first look from down there is taken behind the paint, so the turn doesn't wait for it
	await _hold_for(film, null)
	if not is_instance_valid(v) or view != v: return true
	_asleep(false)
	land.bare()
	land.eye.make_current()
	for i in 4: await get_tree().process_frame
	var f := _showing(film)
	if f:
		land.aim(f)
		land.film = f
		_asleep(true)
		f.on_turn = func() -> void:
			_asleep(false)
			land.go()
			Audio.ambience(0.5, 0.6)
		f.beach = true
		await f.finished
	if not is_instance_valid(v) or view != v: return true
	_asleep(false)
	v.hud.visible = true
	v.rig.enabled = true
	if is_instance_valid(f) and f.t >= Opening.LONG:
		land.home()
		f.leave()
	else: land.done()
	return false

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
	# closed on one of the pages after it: the battle is over already
	after = o.after if o.get("after") is Dictionary else {}
	if after.size(): bt.over = true; bt.won = after.won; bt.end_text = after.end; bt.phase = "idle"
	if not await _open(bt, camp, camp.chapter_meta().n): return
	view.finished.connect(_on_finished)
	view.hud.menu_pressed.connect(_pause_menu)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	_pages()
	if after.size():
		_was = JSON.stringify({"camp": o.camp, "battle": o.battle})
		view.view_lines(true)
		view.hud.all_over(after.won)
		_on_finished(after.won)
		return
	view.resume()

## What has been said and settled since the battle ended: {won, end: how, choice: what became of the place, hour: his last hour has
## been seen, shout: the name, heard: the bad news}. It is saved with the battle as it stood when it ended, so closing the
## game on any page after it opens it on the same one, and nothing is fought or shouted twice.
var after := {}
var _was := ""
func _keep_after() -> void:
	var f := FileAccess.open(BATTLE_SAVE, FileAccess.WRITE)
	if f: f.store_string("%s,\"after\":%s}" % [_was.left(-1), JSON.stringify(after)])

func _done_with_it() -> void:
	DirAccess.remove_absolute(BATTLE_SAVE)
	after = {}

## the battle's own dialogs answer to 1, 2 and 3 as well, and it may ask for the retreat
func _pages() -> void:
	var hud := view.hud
	view.add_child(KeyPicks.new(func() -> Control: return hud.modal if is_instance_valid(hud) and is_instance_valid(hud.modal) else null))
	view.retreat_asked.connect(retreat_asked)

func _on_finished(won: bool) -> void:
	var b := view.b
	if after.is_empty():
		after = {"won": won, "end": b.end_text}
		_was = JSON.stringify({"camp": camp.data, "battle": b.to_dict()})
		_keep_after()
	var sc: Scenario = b.scenario
	var hud := view.hud
	Audio.sting("victory" if won else "defeat")
	if not won: await _defeat(b); return
	# if he died in it, nobody has anything to say about anything until his hour is up
	await _his_hour(b)
	var i := int(after.get("choice", -1))
	var tent: TentScene = null
	if i < 0:
		var o := sc.outro()
		if o.has("tent") and not hud.auto:
			tent = _raise_film(TentScene.new(camp, o, _heard(o.lines), b.chapter, Story.now(sc).has("kingDead"))) as TentScene
			_asleep(true)
			tent.play()
			i = await tent.answer()
		else:
			await view.forks.evening()
			view.after_view()
			await hud.say(_heard(o.lines))
			var ops := []
			for x in o.options: ops.append([x.t, x.s])
			i = await hud.choose(str(o.get("head", "Victory")), o.prompt, ops) if ops.size() else 0
	var res := sc.choose(i)
	if not after.has("choice"):
		after.choice = i
		_keep_after()
		if res.has("fleet"): await view.watch_fleet(str(res.fleet))
		if tent == null: await hud.say(_heard(res.lines))
		else:
			await tent.go_on(_heard(res.lines))
			_asleep(false)
			Audio.ambience(0.4, 0.3)
			await tent.leave(0.5)
	await _shout(b)
	var noms := Company.nominees(b)
	var best := 0
	var men: MenScreen = null
	if noms.size():
		men = MenScreen.new()
		_root_ui().add_child(men)
		men.king_dead = Story.now(b.scenario).has("kingDead")
		best = await men.wreath(noms, int(camp.data.ch), camp.data.name)
	var fought := int(camp.data.ch)
	Tale.mark(camp, b)
	var sm := camp.win_battle(b, res)
	if men: Company.award(noms[best], fought)
	if after.has("hour"): King.hour_seen(camp)
	camp.save()
	_done_with_it()
	if men:
		await men.given(noms[best])
		men.get_parent().queue_free()
	var paras := []
	if str(sm.log) != "": paras.append(str(sm.log) + ".")
	if AfterBreak.how(b) != "": paras.append(AfterBreak.how(b))
	paras.append("%s [b]%s[/b]   %s" % [_honour(sm.swift), "Won by turn %d" % sm.par if sm.swift else "Missed: won by turn %d (it took you %d)" % [sm.par, sm.turns], "[color=#eabd45]+500[/color]" if sm.swift else ""])
	paras.append("%s [b]%s[/b]   %s" % [_honour(sm.whole), "Every company came home" if sm.whole else "Missed: no company lost", "[color=#eabd45]+500[/color]" if sm.whole else ""])
	paras.append("%sEnemies broken [b]%d[/b].%s" % ["[color=#eabd45][b]+%s[/b][/color] drachmae.   " % CampScreen._dr(int(sm.pay)) if int(sm.pay) else "", b.slain, "" if sm.whole and b.lost <= b.lost_own else "   " + str(sm.losses)])
	paras.append_array(AfterBreak.brought(sm.pursuit, b))
	if sm.unlock.size():
		var names := []
		for k in sm.unlock: names.append(DB.unit(k).n)
		paras.append("You can now recruit %s." % " and ".join(names))
	if Rivals.report(sm.judged) != "": paras.append(Rivals.report(sm.judged))
	for x: Dictionary in sm.captains: paras.append(x.says)
	if sm.ask.size(): paras.append("[color=%s]%s[/color]" % ["#8fcf6a" if sm.ask[2] else "#f08a78", sm.ask[1]])
	if sm.spoils.size() and not sm.final: paras.append("Found in the enemy baggage: %s." % " and ".join(sm.spoils))
	paras.append("\n".join(Deeds.report(Deeds.story(sm, camp) + Deeds.plans(b), "Story")))
	await _modal("%s · won" % sm.chapter, paras, ["%s ends" % ACTS[sm.act] if sm.act_end else "That night" if sm.final else "To camp"])
	await _the_hour()
	if sm.act_end: await _act_ends(sm.act)
	if sm.final: await _so_far(); return
	_open_camp()

## Rome is behind them: the Pillars, a name, what came of it, the men, and back to the title
func _so_far() -> void:
	camp.data.ended = ""
	camp.save()
	var film := _raise_film(PillarsScene.new(camp)) as PillarsScene
	_asleep(true)
	Audio.music("theme")
	film.play()
	var k := await film.ask()
	camp.data.ended = k
	camp.save()
	await film.shout(k, [])
	Audio.ambience(0.4, 0.3)
	# what came of it is read over the painting, with the battlefield left behind
	film.settle()
	if is_instance_valid(ui): ui.visible = false
	var over := layer.layer
	layer.layer = (film.get_parent() as CanvasLayer).layer + 1
	var lines := Pillars.ending(camp, k)
	lines.append("[color=#eabd45]That's the end of %s's story.[/color]" % camp.data.name)
	await _modal("The Pillars, autumn 319 BC", lines, ["The men"])
	var bye := MenScreen.new()
	_root_ui().add_child(bye)
	await bye.farewell(camp)
	bye.get_parent().queue_free()
	layer.layer = over
	_asleep(false)
	_title()
	await film.leave(0.6)

## he died in the battle that has just been won: his last hour, before anybody is named for anything
func _his_hour(b: Battle) -> void:
	if after.has("hour") or not b.king.get("dead", false) or view.hud.auto: return
	var then := Campaign.new()
	then.data = camp.data.duplicate(true)
	King.settle(then, b)
	if not King.hour_due(then): return
	var film := _raise_film(VaseHour.new(str(camp.data.name), true, int(King.of(then).charges)))
	_asleep(true)
	film.play()
	await film.finished
	after.hour = 1
	_keep_after()
	_asleep(false)
	await film.leave(0.5)

## the king says who earned it, and Menon tells the army
func _shout(b: Battle) -> void:
	var page := Rivals.settle(camp, b)
	if not page.on: return
	if after.has("shout") or view.hud.auto:
		var name_: String = after.shout if after.has("shout") else Rivals.bot_shout(camp, b)
		Rivals.judge(camp, b, name_)
		GamesTalk.remember(camp, b, page, name_)
		return
	var film := _raise_film(ShoutScene.new(camp, b, page, _heard(GamesTalk.judgement(camp, b, page)))) as ShoutScene
	_asleep(true)
	film.play()
	var k := await film.ask()
	var said := _heard(GamesTalk.shouted(camp, b, page, k))
	Rivals.judge(camp, b, k)
	GamesTalk.remember(camp, b, page, k)
	after.shout = k
	_keep_after()
	await film.shout(k, said)
	_asleep(false)
	Audio.ambience(0.4, 0.3)
	await film.leave(0.5)

# ------------------------------------------------------------------ a lost battle, and getting the army away from it

const RETREAT := "Sound the retreat"

func _defeat(b: Battle) -> void:
	if not after.has("heard"):
		await view.hud.say(_heard(Tale.lost(b)))
		after.heard = 1
		_keep_after()
	var id: String = camp.chapter_meta().id
	var first := int(camp.data.ch) == 0
	var nf := int(camp.data.fails.get(id, 0)) + 1
	while true:
		var can := Retreat.offered(b)
		var paras := [" ".join([b.end_text, Tale.why(b), "You can fight this chapter again."].filter(func(t: String) -> bool: return t != ""))]
		if nf <= 3: paras.append("[color=#bfae92]The enemy lost men too. Next time every enemy company is %s lower.[/color]" % ["one level", "two levels", "three levels"][nf - 1])
		paras.append("Enemy companies destroyed: [b]%d[/b].   %s" % [b.slain, Campaign.losses(b)])
		if can: paras.append("[color=#eabd45]Or sound the retreat. %s, and somebody has to stay behind and hold the road.[/color]" % ("The army leaves Rome where it is" if Retreat.last(id) else "The war goes on from here"))
		elif Retreat.sounded(b) == false and b.chapter >= Retreat.FIRST and b.chapter <= Retreat.LAST and int(camp.data.get("last_retreat", -1)) == b.chapter - 1:
			paras.append("[color=#bfae92]You got away from the last one. The army won't do it twice running.[/color]")
		var ways := ["Leave it for now" if first else "Back to camp"] + ([RETREAT] if can else []) + ["Fight again"]
		var way: String = ways[await _modal("Defeat", paras, ways, UIKit.RED)]
		if way == RETREAT:
			if await _rear(b): return
			continue
		# the campaign goes back to how it was before the battle, and the next try is a little easier
		var back := Campaign.load_from()
		if back:
			# a general who has just beaten us doesn't open with the same plan the next time
			if camp.data.has("opened"): back.data.opened = camp.data.opened
			camp = back
		camp.data.fails[id] = int(camp.data.fails.get(id, 0)) + 1
		Tale.remember(camp, id, b)
		camp.save()
		_done_with_it()
		if way == "Fight again": _start(camp)
		elif first: _title()
		else: _open_camp()
		return

## the retreat asked for in the middle of a battle (the button is the battle screen's). It may be thought better of
var _asking := false
func retreat_asked() -> void:
	if _asking or view == null or view.busy or not Retreat.offered(view.b): return
	_asking = true
	view.busy = true
	var v := view
	var gone := await _rear(v.b)
	_asking = false
	if not gone and is_instance_valid(v): v.busy = false

## who holds the rear, and the army goes. False when he'd rather not
func _rear(b: Battle) -> bool:
	var pg := RearPage.new()
	_root_ui().add_child(pg)
	var k := await pg.ask(b)
	pg.get_parent().queue_free()
	if k == "": return false
	var face: String = Retreat.leader(b)
	var called := ""
	var look := VaseGames.man_of(face)
	for u in b.units:
		if u.rec is Dictionary and u.rec.get("uid", "") == k and u.rec.get("cap") is Dictionary:
			face = Company.face(u.rec)
			called = Company.title(u.rec)
			look = VaseGames.like(face)
	var ch := b.chapter
	Tale.mark(camp, b)
	GamesTalk.remember(camp, b, {})
	var got := Retreat.sound(camp, b, k)
	if got.is_empty(): return false
	camp.save()
	_done_with_it()
	# the goodbye, and then how the army got past the field it lost
	var n := 2 if k == "wing" else 3
	var bye: Array = got.lines.slice(0, n)
	if called != "" and bye.size() > 1: bye[1] = {"c": face, "n": called, "t": bye[1].t}
	var film := _raise_film(Telling.new([VaseGames.Rear.new(look, ch)])) as Telling
	film.hero = camp.data.name
	film.wants(["shields_down", "march"])
	_asleep(true)
	film.play()
	await film.painted()
	film.voice("march", -9.0)
	film.voice("shields_down", -7.0)
	await film.show_for(0, 1.2)
	await film.tell(0, bye)
	await film.rest(0.8)
	_asleep(false)
	Audio.ambience(0.4, 0.3)
	await film.leave(0.7)
	# if he died on that field it comes before anything anybody has to say about it
	await _the_hour()
	if str(got.fleet) != "": await view.watch_fleet(str(got.fleet))
	await view.hud.say(_heard(got.lines.slice(n)))
	var paras := [str(got.log) + "."]
	if Retreat.fell(b): paras.append("You went down in the last of it and they carried you off on a shield.%s" % ("" if got.final else " You start the next battle at two thirds of your strength."))
	if got.stayed != "": paras.append(got.stayed)
	paras.append(("%s wears the wreath for it." if got.final else "%s got the army away. He wears the wreath and picks the next road.") % Rivals.NAMES[got.who])
	if got.unlock.size(): paras.append("You can now recruit %s." % " and ".join(got.unlock.map(func(x: String) -> String: return DB.unit(x).n)))
	for x: Dictionary in got.captains: paras.append(x.says)
	if got.final: paras.append("\n".join(Deeds.report(Deeds.ended(camp), "Story")))
	await _modal("%s · lost" % got.chapter, paras, ["%s ends" % ACTS[got.act] if got.act_end else "That night" if got.final else "To camp"], UIKit.RED)
	if got.act_end: await _act_ends(got.act)
	if got.final: await _so_far()
	else: _open_camp()
	return true

const ACTS := ["", "Act I", "Act II", "Act III"]
func _who_i_am() -> String: return "[font_size=22]%s, Companion of the King, level %d.[/font_size]" % [camp.data.name, int(camp.data.hero.lvl)]

func _act_ends(act: int) -> void:
	var first := act == 1
	var lines := [_who_i_am()]
	lines.append_array(Story.act_one_end(camp.data.flags) if first else Story.act_two_end(camp.data.flags))
	lines.append("[color=#eabd45]%s Your choices carry over.[/color]" % ("Act II begins in Africa." if first else "Act III begins in Italy."))
	await _modal("Act I · Sicily is spear-won" if first else "Act II · Carthage", lines, ["Sail for Africa" if first else "Sail for Italy"])

## somebody who was left behind walks into the firelight. `t` is Retreat.tonight's
func _walks_in(t: Dictionary) -> void:
	var look := VaseGames.man_of("menon")
	var face := "captain"
	for r: Dictionary in camp.data.roster: if r.get("cap") is Dictionary and Company.title(r) == t.cap: face = Company.face(r); look = VaseGames.like(face)
	var film := _raise_film(Telling.new([VaseGames.Home.new(look)])) as Telling
	film.hero = camp.data.name
	film.wants(["op_feet1", "op_murmur", "op_cup_drop"])
	_asleep(true)
	film.play()
	await film.painted()
	film.voice("op_murmur", -16.0)
	film.cut(0)
	await film.rest(VaseGames.Home.COMES)
	film.voice("op_feet1", -6.0, 0.85)
	await film.rest(2.3)
	film.voice("op_cup_drop", -12.0)
	await film.tell(0, _heard(t.lines).map(func(l: Dictionary) -> Dictionary: return {"c": face, "n": t.cap if t.cap != "" else t.n, "t": l.t} if l.c == "captain" else l))
	await film.rest(1.0)
	_asleep(false)
	Audio.music("theme")
	Audio.ambience(0.5, 0.3)
	await film.leave(0.7)

# ------------------------------------------------------------------ the War for Sicily

## the setup screen over a live map of the island: power, enemy, size and difficulty
func _war_setup(cfg := {}) -> void:
	var seed_v: int = int(cfg.get("seed", randi() % 1000000 + 1))
	var size: String = cfg.get("size", "m")
	await _war_backdrop(size, seed_v)
	if view == null: return
	Audio.music("theme")
	Audio.ambience(0.45, 0.5)
	ui = _root_ui()
	var ws := WarSetup.new()
	ws.isle = size
	ws.officer = _officer()
	if cfg.has("pfac"): ws.pfac = cfg.pfac; ws.foe = cfg.foe; ws.diff = float(cfg.diff)
	ui.add_child(ws)
	ws.back.connect(_title)
	ws.begin.connect(func(c: Dictionary):
		c.seed = seed_v
		DirAccess.remove_absolute(WAR_SAVE)
		_start_war(c))
	Art.tell("place", "choices")

# ------------------------------------------------------------------ single battles

func _field_setup(cfg := {}, page := 0) -> void:
	if cfg.is_empty(): cfg = FieldSetup.fresh()
	var pb := FieldBattle.create(cfg)
	var dress := func() -> void:
		# the armies stand in the part of the window the panel leaves free
		view.setup_view()
		if get_viewport().get_visible_rect().size.x > 1200: view.rig.cam.h_offset = -view.rig.dist * 0.3
	if not await _open(pb, Campaign.create(), FieldBattle.FIELDS[cfg.field].n, true, dress): return
	Audio.music("theme")
	Audio.ambience(0.45, 0.5)
	ui = _root_ui()
	var fs := FieldSetup.new(cfg, page)
	ui.add_child(fs)
	fs.back.connect(_title)
	fs.ground.connect(func(c: Dictionary): _field_setup(c, fs.page))
	fs.armies.connect(func(c: Dictionary): view.swap_armies(FieldBattle.create(c)))
	fs.begin.connect(_start_field)

func _start_field(cfg: Dictionary) -> void:
	DirAccess.remove_absolute(FIELD_SAVE)
	camp = Campaign.create()
	diff = float(cfg.diff)
	var bt := FieldBattle.create(cfg, _officer())
	if not await _field_view(bt): return
	view.hud.banner(FieldBattle.FIELDS[cfg.field].n, "%s against %s" % [War.FAC[cfg.pfac].n, War.FAC[cfg.foe].n], "gold")
	if await _still_here(1.6): view.begin(bt.scenario.intro_lines())

func _field_view(bt: Battle) -> bool:
	if not await _open(bt, camp, FieldBattle.FIELDS[bt.scenario.state.cfg.field].n): return false
	view.finished.connect(_on_field_finished)
	view.hud.menu_pressed.connect(_pause_menu)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	return true

func _continue_field() -> void:
	var o = JSON.parse_string(FileAccess.get_file_as_string(FIELD_SAVE))
	if not o is Dictionary or not o.has("battle"): _title(); return
	camp = Campaign.create()
	var bt := Battle.from_dict(o.battle)
	diff = bt.diff
	if await _field_view(bt): view.resume()

func _on_field_finished(won: bool) -> void:
	DirAccess.remove_absolute(FIELD_SAVE)
	var b := view.b
	var c: Dictionary = FieldBattle.tidy(b.scenario.state.cfg)
	Audio.sting("victory" if won else "defeat")
	var paras := ["%s's army has had enough. The field is yours." % DB.boss(FieldBattle.boss_of(c.foe)).n if won else (b.end_text + " " + Tale.why(b)).strip_edges()]
	if AfterBreak.how(b) != "": paras.append(AfterBreak.how(b))
	paras.append("Enemy companies broken: [b]%d[/b] of %d   Your companies lost: [b]%d[/b] of %d" % [b.slain, int(b.scenario.state.foes_all), b.lost, c.army.size()])
	paras.append("\n".join(Deeds.report(Deeds.field(b, won) + (Deeds.plans(b) if won else []), "Field")))
	var k := await _modal("Victory" if won else "Defeat", paras, ["Fight it again", "Another battle", "Back to the title"], UIKit.GOLD if won else UIKit.RED)
	if k == 0: _start_field(c)
	elif k == 1:
		c.seed = randi() % 1000000 + 1
		_field_setup(c)
	else: _title()

func _war_backdrop(size: String, seed_v: int) -> void:
	var pb := War.create("mac", "car", size, 1.0, seed_v)
	pb.take_events()
	await _open(pb, Campaign.create(), "War for Sicily", true, func() -> void:
		view.rig.dist *= 0.75
		view.rig._goal_dist = view.rig.dist)

func _officer() -> String:
	var saved := Campaign.load_from()
	return str(saved.data.name) if saved else "Menon"

func _start_war(cfg: Dictionary) -> void:
	camp = Campaign.create()
	diff = float(cfg.diff)
	Landing.by_itself = false      # their Macedon lands while you watch, and yours where you say
	# a war that is started again keeps the treaty it began with, which has been struck out of the file by now
	var sworn: Dictionary = cfg.treaty if cfg.has("treaty") else Peace.take(cfg.pfac, cfg.foe)
	WarTalk.another_war()
	var bt := War.create(cfg.pfac, cfg.foe, cfg.size, diff, int(cfg.get("seed", randi() % 1000000 + 1)), _officer(), sworn, cfg.captains if cfg.has("captains") else WarCaptains.recall(cfg.foe))
	bt.take_events()
	if not await _war_view(bt): return
	var w := bt.scenario as War
	if view.landing and view.landing.due(): _ashore(); return
	view.hud.banner("War for Sicily", "%s against %s" % [War.FAC[cfg.pfac].n, War.FAC[w.state.foe].n], "gold")
	if not await _still_here(1.6): return
	var lead: String = w.state.lead
	var lines := []
	if lead != "": lines.append(WarTalk.line(w, "begin"))
	lines.append({"c": lead if lead != "" else "menon", "t": w.intro_text()})
	var sworn_l := WarPanel.sworn(sworn, cfg.pfac)
	if sworn_l.size(): lines.append({"c": lead if lead != "" else "menon", "t": "The last peace still counts. " + " ".join(sworn_l)})
	var old := WarCaptains.greeting(w)
	if old.size(): lines.append(old)
	view.begin(lines)

## a war that opens at sea has its own title. Whoever remembers you has his say once they're ashore
func _ashore() -> void:
	var v := view
	await v.begin([])
	if not is_instance_valid(v) or view != v: return
	var old := WarCaptains.greeting(v.b.scenario as War)
	if old.size(): v.hud.say([old])

func _war_view(bt: Battle) -> bool:
	if not await _open(bt, camp, "War for Sicily"): return false
	view.finished.connect(_on_war_finished)
	view.hud.menu_pressed.connect(_pause_menu)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	return true

func _continue_war() -> void:
	var f := FileAccess.open(WAR_SAVE, FileAccess.READ)
	if not f: _title(); return
	var o = JSON.parse_string(f.get_as_text())
	if not o is Dictionary or not o.has("battle"): _title(); return
	camp = Campaign.create()
	var bt := Battle.from_dict(o.battle)
	diff = bt.diff
	if not await _war_view(bt): return
	if view.landing and view.landing.due(): _ashore()
	else: view.resume()

## true once the menu is shut, if this is still the field he's on. He may have left from the menu
func _still_his(v: Variant) -> bool:
	while get_tree().paused: await get_tree().process_frame
	return is_instance_valid(v) and v == view

func _on_war_finished(won: bool) -> void:
	var v := view
	var b := v.b
	var w := b.scenario as War
	Audio.sting("victory" if won else "defeat")
	await v._let_finish(5.0)
	if not await _still_his(v): return
	# the terms, unless they were agreed before it ended. The save stays until yours are signed
	if won and Peace.owed(w):
		v._autosave()
		var said := await PeaceView._over(v, "win")
		if not await _still_his(v): return
		Peace.sign(w, "A", said.terms)
		await v.play(b.take_events())
	elif not won and w.state.why != "asked": await PeaceView._over(v, "lost")
	if not await _still_his(v): return
	# an island you can still hold is there the next time you sit down, at this same page
	if Reign.can_hold(w): _keep(WAR_SAVE, b)
	else: DirAccess.remove_absolute(WAR_SAVE)
	var S: Dictionary = w.state
	var done := Deeds.war(b, won)
	if Reign.complete(w):
		var film := _raise_film(Telling.new(ReignFilm.shots(w))) as Telling
		_asleep(true)
		await ReignFilm.play(film, w)
		_asleep(false)
		Audio.music("theme")
		await film.leave(0.7)
		if not await _still_his(v): return
	var again := false
	var hold := false
	var vs := get_viewport().get_visible_rect().size
	if vs.x >= 900.0 and vs.y >= 480.0:
		var c := _root_ui()
		c.add_to_group("last_pages")
		var k := await WarPage.show_over(c, w, done)
		again = k == "again"
		hold = k == "hold"
		c.queue_free()
	else:
		var head := "Sicily is %s's" % War.FAC[S.pfac].n if won else "Sicily is lost"
		var ways: Array = (["Hold the island"] if Reign.can_hold(w) else []) + ["Fight it again" if WarPage.redo(w) else "Another war", "Back to the title"]
		var k: String = ways[await _modal(head, war_story(w, done), ways, UIKit.GOLD if won else UIKit.RED)]
		again = k in ["Another war", "Fight it again"]
		hold = k == "Hold the island"
	if hold and await _winter(w): return
	if again and WarPage.redo(w): _again_from_the_start(); return
	if again: _war_setup({"pfac": S.pfac, "foe": S.foe, "size": S.size, "diff": Reign.level(w)})
	else: _title()

## two winters, and the next of them comes for the same island (Reign). False when he'd rather leave it there
func _winter(w: War) -> bool:
	var pg := WinterPage.new()
	_root_ui().add_child(pg)
	pg.get_parent().add_to_group("last_pages")
	var said := await pg.ask(w)
	pg.get_parent().queue_free()
	if said.is_empty(): return false
	camp = Campaign.create()
	Landing.by_itself = false
	WarTalk.another_war()
	Peace.take(w.state.pfac, w.state.foe)      # what he signed is kept in this one
	var bt := Reign.next(w, said.keep, said.works)
	bt.take_events()
	_keep(REIGN_SAVE, bt)
	await _reign_begins(bt, true)
	return true

static func _keep(path: String, bt: Battle) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"battle": bt.to_dict()}))

## the war for the island you hold, from its first day
func _again_from_the_start() -> void:
	var f := FileAccess.open(REIGN_SAVE, FileAccess.READ)
	var o: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not o is Dictionary or not o.has("battle"): _title(); return
	camp = Campaign.create()
	Landing.by_itself = false
	WarTalk.another_war()
	var bt := Battle.from_dict(o.battle)
	bt.rng.randomize()
	await _reign_begins(bt)

func _reign_begins(bt: Battle, first := false) -> void:
	diff = bt.diff
	if not await _war_view(bt): return
	var n := bt.scenario as War
	view.hud.banner(Reign.title(n), "%s against %s" % [War.FAC[n.state.pfac].n, War.FAC[n.state.foe].n], "gold")
	if not await _still_here(1.6): return
	var v := view
	if first and v.reign: await v.reign.round()
	if not is_instance_valid(v) or view != v or not await _still_here(0.1): return      # he may have left on the way round, and be in some other war
	view.begin([{"c": WarTalk.lead(n), "t": Reign.news(n)}])

## the same page (WarPage) in plain words, for a screen too small to paint it on
static func war_story(w: War, done := []) -> Array:
	var out := [WarTale.how(w), "\n".join(WarTale.page(w).map(func(l: Dictionary) -> String: return "[color=#eabd45][b]%s[/b][/color]   %s" % [l.h, l.x])), "[color=#bfae92]%s[/color]" % WarPage.count(w)]
	if done.size(): out.append("\n".join(Deeds.report(done, "War")))
	return out

static func _honour(ok: bool) -> String:
	return "[color=#eabd45]◆[/color]" if ok else "[color=#6b5a48]◇[/color]"

# ------------------------------------------------------------------ screenshots for the milestone notes

## godot --path game -- --capture out_dir [title|battle|forecast]
func _capture(args: Array) -> void:
	if not Art.here():
		var c := Curtain.raise(self, "", true)
		JavaScriptBridge.eval("SW.up()", true)
		if not await Art.wait(c): return
		c.queue_free()
	var out: String = args[args.find("--capture") + 1]
	var what: String = args[args.find("--capture") + 2] if args.size() > args.find("--capture") + 2 else "battle"
	FieldPrompts.enabled = false
	if what == "teach":
		await _teach_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "choice":
		await _choice_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "perf":
		await _perf(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "war_ears":
		await _war_ears(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "cavalry":
		await _cavalry(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "tour":
		await _tour(out, args.slice(args.find("--capture") + 3))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "draw":
		await _draw_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "opening":
		# opening <seconds...>: stills of the film the campaign opens with
		await _opening_shots(out, args.slice(args.find("--capture") + 3))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "opening_clip":
		# opening_clip <from> <to> <pictures a second>: every picture of a stretch of it
		await _opening_clip(out, args.slice(args.find("--capture") + 3))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "opening_end":
		# opening_end <seconds...>: its last moments over the real beach
		await _opening_end(out, args.slice(args.find("--capture") + 3))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what in ["opening_run", "hour_run"]:
		# hour_run: the king's death scene the same way, and the camp after it
		await _opening_run(out, args.slice(args.find("--capture") + 3), what == "hour_run")
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "hour":
		# hour <seconds...>: stills of the king's death scene
		await _opening_shots(out, args.slice(args.find("--capture") + 3), VaseHour.new("Menon", true, 2), "hour")
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "look":
		# look <chapter key> <x> <z> <distance> <yaw degrees>: any spot on any story field
		# look <chapter key> king <distance> <yaw degrees>: the king where he starts
		await _look_shot(out, args.slice(args.find("--capture") + 3))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "men":
		if "battle" in args.slice(args.find("--capture") + 3): await _men_battle(out)
		else: await _men_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "field":
		await _field_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "map":
		# map [chapter ids...]: the campaign map before each chapter, with a road pointed at and on the march
		await _map_shots(out, args.slice(args.find("--capture") + 3))
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "carthage":
		await _carthage_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "ships":
		await _ship_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "fallen":
		await _fallen(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "wardrobe":
		await _wardrobe(out, args)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "clash":
		if "maniples" in args: await _maniples(out)
		elif "pairs" in args: await _pairs(out, args)
		else: await _clash(out, "rear" in args, "ground" in args)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "sea":
		await _sea_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "war":
		await _war_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "camp":
		await _camp_shots(out)
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "play":
		var at := args.find("--capture")
		await _play_shots(out, args[at + 3], int(args[at + 4]), args.size() > at + 5 and args[at + 5] == "fast")
		print("CAPTURE DONE")
		get_tree().quit()
		return
	if what == "library":
		_title()
		var c := _root_ui()
		var lib := LibraryScreen.new("lastplans")
		c.add_child(lib)
		await _frames(20)
		await _shot(out + "/library.png")
		lib._open("alexander")
		await _frames(10)
		await _shot(out + "/library-alexander.png")
		print("CAPTURE DONE")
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
		view.hud.dlg.visible = false
		_pause_menu()
		await _frames(10)
		await _shot(out + "/pause.png")
	print("CAPTURE DONE")
	get_tree().quit()

## War for Sicily: the setup screen, the island, a town's panel, the general, and a fight
## taking ship: the shores in reach, the voyage weighed up, the ships at sea and an enemy landing
func _sea_shots(out: String) -> void:
	camp = Campaign.create()
	var bt := War.create("mac", "car", "m", 1.0, 5, "Menon")
	bt.take_events()
	_war_view(bt)
	view.spd = 50.0
	view.hud.auto = true
	bt.start()
	await view.play(bt.take_events())
	var w := bt.scenario as War
	w.state.gold.A = 400
	var us := bt.side_units("A").filter(func(u: Unit) -> bool: return not u.hero and not Sea.port(w, u).is_empty())
	await view._select(us[0])
	view._take_ship(us[0])
	var red := -1
	for i: int in view.ways: if view.ways[i].towns.size() and (red < 0 or view.ways[i].path.size() < view.ways[red].path.size()): red = i
	view._plan_voyage(us[0], bt.map.cells[red])
	await _frames(25)
	await _shot(out + "/sea-choose.png")
	view._end_voyage()
	var way := Sea.landings(w, us[0])
	Sea.embark(w, us[0], red, way[red])
	var foes := bt.side_units("B").filter(func(u: Unit) -> bool: return u.boss == "" and not Sea.port(w, u).is_empty())
	await Sea.raid(w, "B", foes, 2)
	await view.play(bt.take_events())
	view._clear_sel()
	view._refresh()
	view.rig.look_at_point(view.sea.ship_pos(us[0].id), 48)
	await _frames(25)
	await _shot(out + "/sea-sail.png")

## each of War's own sounds as its event would play it, on the screen and off it, for webcheck.js to listen to
func _war_ears(out: String) -> void:
	camp = Campaign.create()
	Landing.by_itself = true
	var bt := War.create("mac", "car", "s", 1.0, 11, "Menon")
	bt.take_events()
	if not await _war_view(bt): return
	await _frames(20)
	await _shot(out + "/war-ears.png")
	var here := (bt.scenario as War).cap_cell("A").i
	var far := (bt.scenario as War).cap_cell("B").i
	view.rig.look_at_point(view.field.cell_pos(bt.map.cells[here]), 60)
	view.rig.snap()
	await _frames(5)
	get_viewport().disable_3d = true        # nothing to look at, and a browser drawing without a graphics card hardly gets round to anything else
	for x: Array in [["mules, off the screen", {"e": "scheme", "what": "prepare", "kind": "", "i": far}, 3.5], ["canvas", {"e": "scheme", "what": "seen", "kind": "cut", "i": here}, 2.5],
			["sails, then the spear", {"e": "spear_in", "i": here}, 5.0], ["herald", {"e": "herald"}, 3.5], ["pen, then the seal", {"e": "peace"}, 3.5]]:
		print("HEAR %s" % x[0])
		await get_tree().create_timer(0.3).timeout
		WarSound.heard(view, x[1])
		await get_tree().create_timer(x[2]).timeout

func _war_shots(out: String) -> void:
	_war_setup({"seed": 4242})
	await _frames(40)
	await _shot(out + "/war-setup.png")
	_clear()
	camp = Campaign.create()
	var bt := War.create("mac", "car", "m", 1.0, 4242, "Menon")
	bt.take_events()
	_war_view(bt)
	view.spd = 50.0
	view.hud.auto = true
	bt.start()
	await view.play(bt.take_events())
	view._refresh()
	view.rig.frame_all()
	await _frames(40)
	await _shot(out + "/war-map.png")
	var w := bt.scenario as War
	var cap := w.cap_cell("A")
	view.rig.look_at_point(view.field.cell_pos(cap), 60)
	view.war_ui.open_town(w.cap_town("A"))
	await _frames(40)
	await _shot(out + "/war-town.png")
	view.war_ui.tab = "raise"
	view.war_ui.refresh()
	await _frames(10)
	await _shot(out + "/war-raise.png")
	view.war_ui.close()
	# the bot plays on off screen (software rendering is slow) until two companies can fight, then the
	# war is shown again from where it stands, as a loaded save would be
	_clear()
	var bot := WarBot.new(bt)
	var pair := []
	var guard := 0
	while (pair.is_empty() or guard < 4) and not bt.over and guard < 14:
		guard += 1
		bot.turn()
		bt.take_events()
		bt.end_player_turn()
		bt.take_events()
		pair = []
		# a company of the line rather than the general, if one can strike
		for x in bt.side_units("A"):
			if not bt.can_order(x): continue
			for t in bt.side_units("B"):
				if bt.attack_spot(x, t, false) and (pair.is_empty() or (pair[0].hero and not x.hero)): pair = [x, t]
	_war_view(bt)
	view.spd = 50.0
	view.hud.auto = true
	view.resume()
	view.war_ui.page = "list"
	view.war_ui.refresh()
	view.rig.frame_all()
	await _frames(30)
	await _shot(out + "/war-towns.png")
	view.war_ui.close()
	if pair.size():
		var u: Unit = pair[0]
		await view._select(u)
		view._plan_attack(u, pair[1])
		view.rig.look_at_point(view.nodes[u.id].position, 40)
		await _frames(40)
		await _shot(out + "/war-battle.png")
		view._clear_sel()
	print("WAR SHOTS turn %d over %s towns %d/%d" % [bt.turn, bt.over, w.held("A"), w.held("B")])

## the camp before Eryx with a seasoned roster: the army, recruit and Menon tabs
func _camp_shots(out: String) -> void:
	camp = Campaign.create()
	camp.data.ch = 1
	camp.data.talents = 900
	camp.data.unlocked.append("prodromoi")
	camp.data.flags = {"bostarSpared": 1, "eryxPath": "eryxA", "int_eryx": 1}
	camp.data.roster[0].lvl = 5; camp.data.roster[0].kills = 4; camp.data.roster[0].tr = ["rally"]
	camp.data.roster[2].lvl = 3; camp.data.roster[2].kills = 2
	camp.data.hero.lvl = 3; camp.data.hero.sp = 2; camp.data.hero.skills = ["c1"]
	camp.data.flags.map_eryx = 1
	camp.data.king = {"charges": 6, "alive": true, "spent": ["beach"], "fell": ""}
	_open_camp()
	await _frames(4)
	await _shot(out + "/camp-army.png")
	var cs: CampScreen = null
	for c in ui.get_children(): if c is CampScreen: cs = c
	for t in ["recruit", "hero", "stores"]:
		cs._go_tab(t)
		await _frames(4)
		view.rig.snap()
		await _shot(out + "/camp-%s.png" % t)

## the men: a bubble in battle, the wreath, the camp, a company's record and the farewell
func _men_shots(out: String) -> void:
	seed(5)
	camp = Campaign.create()
	var pages: bool = not "camp" in OS.get_cmdline_user_args()   # "men camp" takes only the camp page
	for i in 3:
		# play three battles with the bot so the companies have something behind them
		camp.data.ch = i
		if i == 1: camp.data.flags.eryxPath = "eryxA"
		camp.bot_camp()
		var wb: Battle
		for t in 4:
			wb = Chapters.make(Chapters.key_for(Campaign.CHAPTERS[i].id, camp.data.flags)).build(camp, 1.0, 40 + i + t * 9)
			if Bot.new(wb).play(30).win: break
		var ns := Company.nominees(wb)
		if i == 2 and pages:
			ui = _root_ui()
			var m := MenScreen.new()
			ui.add_child(m)
			m.wreath(ns, i, camp.data.name)
			await _frames(6)
			await _shot(out + "/men-wreath.png")
			camp.win_battle(wb, wb.scenario.choose(0))
			Company.award(ns[0], i)
			m.given(ns[0])
			await _frames(6)
			await _shot(out + "/men-given.png")
			ui.queue_free()
			ui = null
			await _frames(2)
		else:
			camp.win_battle(wb, wb.scenario.choose(0))
			Company.award(ns[0], i)
	camp.data.flags["int_lily"] = 1
	_open_camp()
	await _frames(40)
	await _shot(out + "/men-camp.png")
	if not pages: return
	for c in ui.get_children(): if c is CampScreen: c.show_record(camp.data.roster[0])
	await _frames(6)
	await _shot(out + "/men-record.png")
	ui.get_child(-1).queue_free()
	var f := MenScreen.new()
	ui.add_child(f)
	f.farewell(camp)
	await _frames(6)
	await _shot(out + "/men-farewell.png")

## a single battle: both setup pages, then Rome's line on the north bank
func _field_shots(out: String) -> void:
	seed(3)
	var c := FieldSetup.fresh()
	c.merge({"field": "tunis", "end": 1, "pfac": "rom", "foe": "mac", "tod": "dusk", "seed": 12}, true)
	c.army = FieldBattle.buy("rom", 1000, 5)
	for p in 2:
		_field_setup(c, p)
		await _frames(30)
		await _shot(out + "/field-%s.png" % ["ground", "army"][p])
	_clear()
	await _frames(2)
	camp = Campaign.create()
	var bt := FieldBattle.create(c)
	_field_view(bt)
	view.hud.auto = true
	bt.auto = true
	bt.start()
	bt.take_events()
	view.view_lines(true)
	view._select(bt.side_units("A")[1])
	await _frames(20)
	await _shot(out + "/field-battle.png")

## a company marching under strength with a wreath, its captain on the card and in a bubble
func _men_battle(out: String) -> void:
	seed(5)
	camp = Campaign.create()
	camp.data.ch = 2
	var r0: Dictionary = camp.data.roster[0]
	r0.short = int(int(r0.hp) * 0.4)
	r0.wr = [[0, "Broke three enemy companies."]]
	var bt := Chapters.make("halycus").build(camp, 1.0, 9)
	bt.take_events()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	bt.auto = true
	bt.start()
	bt.take_events()
	await _frames(10)
	for u in bt.side_units("A"):
		if u.rec != r0: continue
		view.rig.look_at_point(view.nodes[u.id].position)
		view.rig._goal_dist = 26.0
		view.rig.dist = 26.0
		view._select(u)
		await _frames(12)
		bt.shout(u, "thin")
		view.play(bt.take_events())
		await _frames(14)
		break
	await _shot(out + "/men-battle.png")

func _map_shots(out: String, only: Array) -> void:
	if "flow" in only:
		# the whole way from a victory to the next battle, as a player clicks through it
		camp = Campaign.create()
		camp.data.ch = 4
		_open_camp()
		await _frames(20)
		var m: RoadMap = ui.get_child(0)
		m.pick(1)
		m._march()
		await get_tree().create_timer(2.0).timeout
		await _shot(out + "/flow-sea.png")
		await m.arrived
		await get_tree().create_timer(2.5).timeout
		await _shot(out + "/flow-talk.png")
		print("FLOW ui children ", ui.get_children(), " road ", Roads.picked(camp, "landing"))
		_start(camp)
		await get_tree().create_timer(9.0).timeout
		await _shot(out + "/flow-battle.png")
		print("FLOW late ", view.b.scenario.state.get("late"))
		return
	for ch in range(1, Campaign.CHAPTERS.size()):
		var id: String = Campaign.CHAPTERS[ch].id
		if only.size() and not id in only: continue
		camp = Campaign.create()
		camp.data.ch = ch
		ui = _root_ui()
		var t0 := Time.get_ticks_msec()
		var map := RoadMap.new(camp)
		ui.add_child(map)
		await _frames(4)
		print("MAP %s made in %d ms" % [id, Time.get_ticks_msec() - t0])
		await _shot(out + "/map-%s.png" % id)
		map.pick(Roads.of(id).size() - 1)
		map.walking = true
		map._go_t = 0.55
		await _frames(2)
		await _shot(out + "/map-%s-march.png" % id)
		ui.queue_free()
		ui = null
		await _frames(2)

## a playtest through the real battle screen: the bot plays chapter `key` (campaign chapter index `ch`)
## with a camp grown the way a player would grow it, and a picture is taken at the start of each turn
## the bot plays a chapter on screen; "fast" skips most of the animation and shoots every third turn
func _play_shots(out: String, key: String, ch: int, fast := false) -> void:
	camp = Campaign.create()
	camp.data.talents = 300 * ch + 200
	for k in ["companion", "elymian", "prodromoi", "lithobolos"].slice(0, ch + 1): camp.data.unlocked.append(k)
	camp.data.flags = {"bostarSpared": 1, "elyAlly": 1 if key != "eryxB" else 0, "agaHired": 1}
	for i in ch:
		camp.data.ch = i
		camp.bot_camp()
		for r in camp.data.roster: r.lvl = mini(5, int(r.lvl) + 1)
	camp.data.ch = ch
	camp.bot_camp()
	var sc := Chapters.make(key)
	var bt := sc.build(camp, 1.0, 11)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.hud.auto = true
	view.spd = 40.0 if fast else 4.0
	await _frames(30)
	await _shot(out + "/%s-t0.png" % key)
	bt.start()
	await view.play(bt.take_events())
	var bot := Bot.new(bt)
	while not bt.over and bt.turn <= 14:
		if not fast or bt.turn % 3 == 0:
			view._refresh()
			await _frames(10)
			await _shot(out + "/%s-t%d.png" % [key, bt.turn])
		bot.turn()
		await view.play(bt.take_events())
		if bt.over: break
		await view._end_turn()
	await _frames(10)
	await _shot(out + "/%s-end.png" % key)
	print("PLAY %s: %s on turn %d, lost %d, slain %d" % [key, "won" if bt.won else "lost", bt.turn, bt.lost, bt.slain])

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

## every story battle (or the ones named) as it opens, then at fighting distance behind Menon
func _tour(out: String, only: Array) -> void:
	var order := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}
	for key: String in order:
		if not only.is_empty() and not only.has(key): continue
		camp = Campaign.create()
		camp.data.talents = 300 * int(order[key]) + 200
		camp.data.flags = {"bostarSpared": 1, "elyAlly": 1 if key != "eryxB" else 0, "agaHired": 1}
		for i in int(order[key]):
			camp.data.ch = i
			camp.bot_camp()
		camp.data.ch = order[key]
		var bt := Chapters.make(key).build(camp, 1.0, 11)
		bt.take_events()
		_clear()
		view = BattleView.new()
		add_child(view)
		view.setup(bt, camp)
		view.hud.auto = true
		view.view_lines(true)
		await _frames(5)
		await _shot(out + "/%s-open.png" % key)
		# straight there: gliding costs dozens of slow software-rendered frames
		var hero: Unit = bt.hero_of("A")
		view.rig.look_at_point(view.nodes[hero.id].position, 26.0)
		view.rig.target = view.rig._goal_target
		view.rig.dist = 26.0
		await _frames(4)
		await _shot(out + "/%s-near.png" % key)

## the fleet: on the beach, putting to sea, burning at Cape Hermaeum, and landing marines at Carthage
func _ship_shots(out: String) -> void:
	for row: Array in [["beach", 0, "sail"], ["landing", 4, "burn"], ["byrsa", 6, ""]]:
		camp = Campaign.create()
		camp.data.flags = {"bostarSpared": 1, "elyAlly": 1, "agaHired": 1, "fleetKept": 1, "numidAlly": 1}
		camp.data.ch = row[1]
		var bt := Chapters.make(row[0]).build(camp, 1.0, 11)
		bt.take_events()
		_clear()
		view = BattleView.new()
		add_child(view)
		view.setup(bt, camp)
		view.hud.auto = true
		if row[2] == "":
			bt.scenario.state.fleet = 1
			view.fleet.arrive(bt.scenario.ships(), 0.6)
			view.rig.look_at_point(Vector3(56, 1, 40), 46.0)
			view.rig._goal_yaw = 0.5
			view.rig.snap()
			await _frames(12)
			await _shot(out + "/%s.png" % row[0])
			continue
		view.rig.look_at_point(view.fleet.centre() - Vector3(0, 0, 6), 34.0)
		view.rig._goal_yaw = PI * 0.86
		view.rig.snap()
		await _frames(4)
		await _shot(out + "/%s.png" % row[0])
		if row[2] == "burn": view.fleet.burn(0.5)
		else: view.fleet.depart(6.0)
		await get_tree().create_timer(5.0).timeout
		await _shot(out + "/%s-%s.png" % [row[0], row[2]])

func _opening_shots(out: String, secs: Array, of: Opening = null, called := "opening") -> void:
	var film := _raise_film(of)
	film.lone = true
	for s: String in secs:
		film.seek(float(s))
		await _frames(2)
		await _shot(out + "/%s-%05.1f.png" % [called, float(s)])

func _opening_clip(out: String, a: Array) -> void:
	var film := _raise_film()
	film.lone = true
	var fps := float(a[2]) if a.size() > 2 else 15.0
	for i in int((float(a[1]) - float(a[0])) * fps):
		film.seek(float(a[0]) + i / fps)
		await get_tree().process_frame
		await _shot(out + "/clip-%04d.png" % i)

func _opening_end(out: String, secs: Array) -> void:
	camp = Campaign.create()
	var bt := Chapters.make("beach").build(camp, 1.0, 11)
	bt.take_events()
	await _open(bt, camp)
	view.hud.visible = false
	var film := _raise_film()
	var land := Landfall.on(view)
	land.bare()
	await _frames(3)
	land.aim(film)
	film.beach = true
	land.go()
	for s: String in secs:
		film.seek(float(s))
		land._t = maxf(0.0, float(s) - Opening.TURN)
		await _frames(3)
		await _shot(out + "/opening-%05.1f.png" % float(s))

## the real thing, as a player gets it: pictures when the film's own clock reaches these seconds (past its end, seconds
## since it ended), and a line for every picture that took long to come and every sound that starts. `skip=<second>`
## presses Skip there
func _opening_run(out: String, secs: Array, hour := false) -> void:
	_capturing = false
	if hour:
		camp = Campaign.create()
		King.of(camp).merge({"charges": 2, "alive": false, "fell": "beach", "hour": true}, true)
		camp.data.flags.kingDead = true
		camp.data.ch = 1
		_open_camp()
	else: _new_campaign(1.0)
	var film: Opening = null
	for l in get_children(): for c in l.get_children(): if c is Opening: film = c
	var last := Time.get_ticks_msec()
	var since := 0.0
	var at := 0.0
	var told := false
	var heard := {}
	var skip := INF
	for s: String in secs: if s.begins_with("skip="): skip = float(s.get_slice("=", 1))
	for s: String in secs:
		if s.begins_with("skip="): continue
		while at < float(s) - 0.001:
			await get_tree().process_frame
			var now := Time.get_ticks_msec()
			var ears: Array[String] = film.heard() if is_instance_valid(film) else ([] as Array[String])
			for n in ears: if not heard.has(n): print("%6.2f  hears %s" % [film.t, n])
			if ears.is_empty() and heard.size() and not (is_instance_valid(film) and film.playing): print("        nothing of the film is heard, %.2f s after it ended" % since)
			heard.clear()
			for n in ears: heard[n] = true
			if is_instance_valid(film) and film.playing and film.t >= skip: print("%6.2f  skipped" % film.t); film._pressed_skip()
			if is_instance_valid(film) and film.playing:
				if now - last > 150: print("%6.2f  %4d ms  beach %s" % [film.t, now - last, "ready" if film.beach else "%.2f" % film.done_so_far()])
				at = film.t
				if film.beach and not told: told = true; print("beach ready at %.2f" % at)
			elif is_instance_valid(film) and not film.over(): at = 0.0
			else:
				since += (now - last) * 0.001
				at = (VaseHour.ENDS if hour else Opening.LONG) + since
			last = now
		await _shot(out + "/run-%05.1f.png" % float(s))
		last = Time.get_ticks_msec()

func _look_shot(out: String, a: Array) -> void:
	camp = Campaign.create()
	camp.data.ch = {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}[a[0]]
	var bt := Chapters.make(a[0]).build(camp, 1.0, 11)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.hud.auto = true
	var at := Vector3.ZERO
	if a[1] == "king":
		var u := King.unit(bt)
		at = view.field.cell_pos(bt.map.hex_at(u.q, u.r)) + Vector3(0, 1.5, 0)
		a.insert(1, "king")
	else: at = Vector3(float(a[1]), 2, float(a[2]))
	view.rig.look_at_point(at, float(a[3]))
	view.rig._goal_yaw = deg_to_rad(float(a[4]))
	view.rig.snap()
	await _frames(5)
	await _shot(out + "/look-%s-%s-%s.png" % [a[0], a[1], a[2] if a[1] != "king" else a[4]])

## the last battle: the quarters over the city, one taken, and the storm on the hill
func _carthage_shots(out: String) -> void:
	camp = Campaign.create()
	camp.data.flags = {"bostarSpared": 1, "elyAlly": 1, "agaHired": 1, "fleetKept": 1, "numidAlly": 1}
	camp.data.ch = 6
	var bt := Chapters.make("byrsa").build(camp, 1.0, 11)
	bt.start()
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.busy = false
	var sc: Scenario = bt.scenario
	view.hud.set_top(bt, sc.objective())
	view.rig.look_at_point(view.field.cell_pos(bt.map.at(10, 4)), 48.0)
	view.rig._goal_yaw = -0.5
	view.rig.snap()
	await _frames(5)
	await _shot(out + "/quarters.png")
	var u: Unit = bt.side_units("A")[1]
	var st := bt.map.at(9, 5)
	var there: Unit = bt.unit_at(st)
	if there: bt.place_unit(there, bt.free_near(st))
	bt.place_unit(u, st)
	sc.on_move(u, st)
	bt.take_events()
	# straight to the result: playing it out costs dozens of slow software-rendered frames
	view.nodes[u.id].position = view.field.cell_pos(st)
	for q in sc.state.quarters: view._quarter_dress(q)
	view.hud.set_top(bt, sc.objective())
	view.rig.look_at_point(view.field.cell_pos(st), 30.0)
	view.rig.snap()
	view.hud.show_tip(bt.map.at(11, 1))
	await _frames(4)
	await _shot(out + "/taken.png")

## drawing up the line before the Halycus: the zone, then a company chosen, then two that changed places
func _draw_shots(out: String) -> void:
	camp = Campaign.create()
	camp.data.flags = {"elyAlly": 1, "agaHired": 1}
	for i in 2:
		camp.data.ch = i
		camp.bot_camp()
	camp.data.ch = 2
	var bt := Chapters.make("halycus").build(camp, 1.0, 11)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.begin([])
	await _frames(4)
	await _shot(out + "/draw-zone.png")
	var ours := bt.side_units("A").filter(func(u: Unit) -> bool: return bt._ours(u))
	var a: Unit = ours[1]
	view._draw_tap(a, bt.hex_of(a))
	await _frames(3)
	await _shot(out + "/draw-chosen.png")
	await view._draw_tap(ours[4], bt.hex_of(ours[4]))
	await _frames(3)
	await _shot(out + "/draw-swapped.png")

## companies cut down where they stand, looked at close: the dead should lie lit in the sun like the living
func _fallen(out: String) -> void:
	camp = Campaign.create()
	var bt := Chapters.make("eryxA").build(camp, 1.0, 7)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.spd = 4.0
	await _frames(20)
	var n: UnitNode = null
	for u in bt.side_units("B"):
		if not u.boss and view.nodes.has(u.id):
			n = view.nodes[u.id]
			n.fall_all()
			break
	view.rig.look_at_point(n.position, 18.0)
	var t0 := view.crowd.now()
	while view.crowd.now() - t0 < 3.0: await get_tree().process_frame
	await _shot(out + "/fallen.png")

## a melee exchange in slow motion, shot at fixed moments of game time
## every kind of soldier side by side, close enough to judge the work: `wardrobe [unit unit ...]`
func _wardrobe(out: String, args: Array) -> void:
	_clear()
	var root := Node3D.new()
	add_child(root)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	root.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b9ad94")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.85)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	root.add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(80, 80)
	ground.mesh = pm
	ground.material_override = UnitNode.mat(Color("#8d7752"))
	root.add_child(ground)
	var crowd := Crowd.new()
	root.add_child(crowd)
	UnitNode.field_crowd = crowd
	UnitNode.field_height = Callable()
	var from := args.find("wardrobe") + 1
	var kinds: Array = args.slice(from) if from > 0 and from < args.size() else ["phalanx", "hypaspist", "argyraspid", "hoplite", "elymian", "campanian", "militia", "libyan", "sacred", "iberian", "celt", "hastati", "principes", "triarii", "velites", "peltast", "agrianian", "slinger", "archer"]
	var cam := Camera3D.new()
	cam.fov = 13
	root.add_child(cam)
	cam.make_current()
	var per := 7
	for page in ceili(kinds.size() / float(per)):
		var hs: Array[int] = []
		var row: Array = kinds.slice(page * per, page * per + per)
		for i in row.size():
			var d := DB.unit(str(row[i]))
			var v := {"t": str(row[i]), "cls": d.cls, "fac": d.get("f", "neu"), "mounted": false}
			var kit := UnitNode.kit_for(v)
			var tint: Color = UnitNode.CLOTH.get(v.fac, Color("#8a7a5a"))
			for j in 2:
				var h := crowd.add(kit, tint, 0.23 + 0.37 * j + 0.04 * i, 0)
				crowd.place(h, Transform3D(Basis(Vector3.UP, PI + (-0.5 if j == 0 else 2.4)), Vector3((i - (row.size() - 1) / 2.0) * 1.55 + j * 0.7, 0, -1.4 * j)))
				crowd.play(h, "ready" if j == 0 and kit not in ["archer", "slinger"] else "idle_free" if kit in ["archer", "slinger"] else "idle")
				hs.append(h)
		cam.position = Vector3(0, 1.7, 14.5)
		cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
		await _frames(14)
		await _shot(out + "/wardrobe%d.png" % page)
		for h in hs: crowd.remove(h)
	UnitNode.field_crowd = null

## one kind of company fights another on open ground: `clash pairs <kind> <kind>`
func _pairs(out: String, args: Array) -> void:
	camp = Campaign.create()
	var i := args.find("pairs")
	var bt := Battle.new()
	bt.map = HexMap.parse(PackedStringArray(["...........", "...........", "...........", "...........", "...........", "..........."]))
	bt.mode = "drill"
	bt.auto = true
	var put := func(t: String, side: String, c: int, r: int, o := {}) -> Unit:
		var h := bt.map.at(c, r)
		return bt.mk_unit(t, side, h.q, h.r, o)
	put.call("hero", "A", 1, 5, {"hero": true, "name": "Menon"})
	put.call("hypaspist", "A", 1, 3)
	put.call("libyan", "B", 9, 1)
	var a: Unit = put.call(str(args[i + 1]), "A", 4, 2)
	var d: Unit = put.call(str(args[i + 2]), "B", 5, 2)
	a.facing = HexMap.dir_to(a, d); d.facing = HexMap.dir_to(d, a)
	bt.cp = 3; bt.phase = "player"
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.rig.look_at_point(view.nodes[a.id].position, 26)
	view.rig.snap()
	await _frames(10)
	view.hud.visible = false
	bt.attack(a, d)
	view.play(bt.take_events())
	var t0 := view.crowd.now()
	var k := 0
	for at: float in [0.6, 1.1, 1.6, 3.4]:
		while view.crowd.now() - t0 < at: await get_tree().process_frame
		await _shot(out + "/pair%d.png" % k)
		k += 1

## Rome's second line going in for the first: the order on the card, then the change
func _maniples(out: String) -> void:
	camp = Campaign.create()
	var bt := Battle.new()
	bt.map = HexMap.parse(PackedStringArray(["...........", "...........", "...........", "...........", "...........", "..........."]))
	bt.mode = "drill"
	bt.auto = true
	var put := func(t: String, side: String, c: int, r: int, o := {}) -> Unit:
		var h := bt.map.at(c, r)
		return bt.mk_unit(t, side, h.q, h.r, o)
	put.call("hero", "A", 1, 4, {"hero": true, "name": "Postumius"})
	var tired: Unit = put.call("hastati", "A", 5, 2, {"fac": "rom"})
	var fresh: Unit = put.call("principes", "A", 4, 2, {"fac": "rom"})
	put.call("hastati", "A", 5, 3, {"fac": "rom"})
	put.call("triarii", "A", 4, 3, {"fac": "rom"})
	var d: Unit = put.call("phalanx", "B", 6, 2, {"fac": "mac"})
	put.call("hypaspist", "B", 6, 3, {"fac": "mac"})
	tired.hp = 40.0; tired.fat = 60
	for u in bt.units: u.facing = HexMap.dir_to(u, d) if u.side == "A" and u != d else HexMap.dir_to(u, tired)
	bt.cp = 3; bt.cp_max = 3; bt.phase = "player"
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view._select(fresh)
	view.rig.look_at_point(view.nodes[tired.id].position, 26)
	view.rig.snap()
	await _frames(12)
	await _shot(out + "/step0.png")
	view._step_through(fresh, tired)
	await _frames(12)
	await _shot(out + "/step1.png")
	while view.busy: await get_tree().process_frame
	await _frames(10)
	await _shot(out + "/step2.png")

## two companies at blows, close up. `rear` picks an attack from behind
func _clash(out: String, rear := false, ground := false) -> void:
	camp = Campaign.create()
	var bt: Battle
	var pair := []
	# the armies close off screen, then the first blow is shown
	for sd in range(7, 27):
		camp = Campaign.create()
		bt = Chapters.make("beach").build(camp, 1.0, sd)
		bt.start()
		var bot := Bot.new(bt)
		for i in 8:
			for a in bt.side_units("A"):
				if not bt.can_order(a) or a.rng.y > 1 or a.hero: continue
				for t in bt.side_units("B"):
					if HexMap.dist(a, t) == 1 and (HexMap.dir_diff(HexMap.dir_to(bt.hex_of(t), bt.hex_of(a)), t.facing) >= 2) == rear and (not ground or bt.forecast(a, t).ground == "back"): pair = [a, t]; break
				if pair.size(): break
			if pair.size() or bt.over: break
			bot.turn()
			bt.end_player_turn()
		if pair.size(): break
	bt.take_events()
	if pair.is_empty(): return
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view._refresh()
	view.spd = 1.0
	view.rig.look_at_point(view.nodes[pair[0].id].position, 30)
	view.rig.snap()
	await _frames(20)
	view.hud.visible = false
	var spot: Cell = bt.attack_spot(pair[0], pair[1], false)
	bt.order_attack(pair[0], pair[1], spot, {})
	view.play(bt.take_events())
	var t0 := view.crowd.now()
	var k := 0
	for at: float in ([1.0, 1.7, 2.4] if ground else [0.3, 0.6, 0.85, 1.2, 1.7]):
		while view.crowd.now() - t0 < at: await get_tree().process_frame
		await _shot(out + "/clash%d.png" % k)
		k += 1
	if not ground: return
	view.hud.visible = true
	while not view._saved_view.is_empty() or view.crowd.now() - t0 < 4.6:
		if view.crowd.now() - t0 > 4.0: view._pull_back()
		await get_tree().process_frame
	view._after()
	await _frames(20)
	await _shot(out + "/ground.png")

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("saved ", path)
	# in a browser the check takes its own picture of the page, so hold still for it
	if OS.has_feature("web"): await get_tree().create_timer(3.0).timeout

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

## the browser is drawing on the processor: nothing the game does can make that quick, but one switch can
func _no_chip_note(on: Control) -> void:
	if not is_instance_valid(on) or not (OS.has_feature("web") and Quality.no_chip()): return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.97), UIKit.GOLD, 1, 8, 6))
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	p.offset_left = 12; p.offset_right = -12; p.offset_top = 4
	var l := UIKit.label("Your browser isn't using your graphics chip, so the game will be slow. In Chrome's settings, under System, turn on graphics acceleration and relaunch.", 16, UIKit.CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	on.add_child(p)

# ------------------------------------------------------------------ frame counter (F3)

var _fps: Label

func _make_fps() -> void:
	var l := CanvasLayer.new()
	l.layer = 50
	add_child(l)
	_fps = Label.new()
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 2)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fps.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fps.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 4)
	_fps.visible = Quality.show_fps
	l.add_child(_fps)

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var k := (e as InputEventKey).keycode
	if k == KEY_F3:
		Quality.show_fps = not Quality.show_fps
		_fps.visible = Quality.show_fps
	elif k == KEY_ESCAPE and view and not view.preview and not view.b.over:
		_pause_menu()

# ------------------------------------------------------------------ the Library

## the Library over whatever is on screen; returns when it is closed
func _library(over_pause := false, start := "fork") -> void:
	var c := _root_ui()
	if over_pause: c.process_mode = Node.PROCESS_MODE_ALWAYS
	LibraryScreen.told = GamesTalk.told(camp) if camp else []
	var lib := LibraryScreen.new(start)
	c.add_child(lib)
	await lib.closed
	c.queue_free()

# ------------------------------------------------------------------ the pause menu

var _paused := false

## not once the retreat has been sounded and written down: by then the campaign stands at the next battle
func can_start_over() -> bool: return view.b.mode in ["war", "field"] or int(camp.data.ch) == view.b.chapter

## Escape or the Menu button in a battle: the field freezes, and the player can change settings,
## start the battle over, or save and leave
func _pause_menu() -> void:
	if _paused or not view or view.preview or _film and _film.get_ref(): return      # a film has its own Skip, and the war under it is over
	_paused = true
	get_tree().paused = true
	var c := _root_ui()
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.96), UIKit.GOLD, 2, 14, 24))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size.x = 360
	p.add_child(vb)
	var t := UIKit.title("War paused" if view and view.b.mode == "war" else "Battle paused", 32, UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var sub := UIKit.label("%s, turn %d" % ["War for Sicily" if view.b.mode == "war" else FieldBattle.FIELDS[view.b.scenario.state.cfg.field].n if view.b.mode == "field" else camp.chapter_meta().n, view.b.turn], 16, UIKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var picked := [""]
	var add := func(text: String, id: String) -> Button:
		var bt := UIKit.button(text, func(): picked[0] = id, 19)
		bt.custom_minimum_size.y = 46
		vb.add_child(bt)
		return bt
	(add.call("Back to the battle", "resume") as Button).add_theme_color_override("font_color", UIKit.GOLD)
	vb.add_child(HSeparator.new())
	var gfx: Button = add.call("Graphics: %s" % Quality.NAMES[Quality.get_level()], "gfx")
	if Quality.step > 1: gfx.text += "\nDrawn a little coarser to keep it smooth"
	var mus: Button = add.call("Music: %s" % ("on" if Audio.music_on else "off"), "music")
	var snd: Button = add.call("Sound: %s" % ("on" if Audio.sfx_on else "off"), "sound")
	vb.add_child(HSeparator.new())
	add.call("Field manual", "manual")
	add.call("The Library", "library")
	var over: Button = add.call("Start this war over" if view.b.mode == "war" else "Start this battle over", "restart") if can_start_over() else null
	var sure := false
	add.call("Save and leave to the title", "quit")
	while true:
		picked[0] = ""
		var up := false              # the press that opened this, or closed a page over it, has to end first
		while picked[0] == "":
			await get_tree().process_frame
			if not Input.is_key_pressed(KEY_ESCAPE): up = true
			elif up: picked[0] = "resume"
		Audio.sfx("click")
		match picked[0]:
			"gfx":
				Quality.set_level((Quality.get_level() + 1) % 3, get_viewport())
				gfx.text = "Graphics: %s" % Quality.NAMES[Quality.get_level()]
				continue
			"music":
				Audio.set_music(not Audio.music_on)
				mus.text = "Music: %s" % ("on" if Audio.music_on else "off")
				continue
			"sound":
				Audio.set_sfx(not Audio.sfx_on)
				snd.text = "Sound: %s" % ("on" if Audio.sfx_on else "off")
				continue
			"library":
				c.visible = false
				await _library(true)
				c.visible = true
				continue
			"manual":
				c.visible = false
				await _field_manual()
				c.visible = true
				continue
			"restart":
				# a second press, once there are turns to lose
				if view.b.mode == "war" and view.b.turn > 1 and not sure:
					sure = true
					over.text = "Give up %s and begin again?" % ("1 turn" if view.b.turn == 2 else "%d turns" % (view.b.turn - 1))
					over.add_theme_color_override("font_color", UIKit.RED)
					continue
		break
	c.queue_free()
	get_tree().paused = false
	_paused = false
	if view.b.mode == "war":
		match picked[0]:
			"restart":
				var S: Dictionary = view.b.scenario.state
				DirAccess.remove_absolute(WAR_SAVE)
				if Reign.on(view.b.scenario as War): _again_from_the_start(); return
				_start_war({"pfac": S.pfac, "foe": S.foe, "size": S.size, "diff": view.b.diff, "seed": randi() % 1000000 + 1, "treaty": S.treaty, "captains": S.old_captains})
			"quit": _title()
		return
	if view.b.mode == "field":
		match picked[0]:
			"restart": _start_field(FieldBattle.tidy(view.b.scenario.state.cfg))
			"quit": _title()
		return
	match picked[0]:
		"restart":
			# back to the camp as it stood before the battle; no defeat is counted
			_done_with_it()          # it may have ended while this menu was up
			var back := Campaign.load_from()
			if back: camp = back
			_start(camp)
		"quit":
			# the battle saves itself at the start of each of your turns, so Continue picks it up there
			_title()

var _watched: BattleView
var _long: Array[float] = []
var _long_t := 0.0

func _process(_d: float) -> void:
	if view != _watched:
		_watched = view
		Quality.rest(get_viewport())       # between battles is the only time the picture is made finer
	elif view and is_instance_valid(view) and not view.preview and not _paused and not _capturing and DisplayServer.window_is_focused():
		# a field still being made, or a film over it, says nothing about how fast this machine draws a fight
		if is_instance_valid(_curtain) or _showing(_film): Quality.rest()
		else: Quality.watch(_d, get_viewport())
	if _fps and _fps.visible:
		# the average hides a freeze, so the longest picture of the last five seconds stands beside it
		_long.append(_d)
		_long_t += _d
		while _long_t > 5.0 and _long.size() > 1: _long_t -= _long.pop_front()
		var fps := maxf(1.0, Engine.get_frames_per_second())
		_fps.text = "%d fps  longest %d ms  %s, step %d  %s" % [fps, roundi(1000.0 * float(_long.max())), Quality.NAMES[Quality.get_level()], Quality.step, Quality.gpu_short()]

# ------------------------------------------------------------------ R4: the Field manual and Deeds

## every field prompt on one page, over the paused battle; returns when it is closed
func _field_manual() -> void:
	var c := _root_ui()
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	var done := [false]
	c.add_child(FieldPrompts.manual(view.b if view else null, view.touch if view else false, get_viewport().get_visible_rect().size, func(): done[0] = true))
	while not done[0]: await get_tree().process_frame
	c.queue_free()

## the Deeds page over the title; the title is drawn again when it closes, with the new count
func _deeds() -> void:
	var c := _root_ui()
	var ds := DeedsScreen.new()
	c.add_child(ds)
	await ds.closed
	c.queue_free()

## R18 captures: a War with one of its events waiting for an answer, and the field once it's given
func _choice_shots(out: String) -> void:
	camp = Campaign.create()
	var bt := War.create("mac", "car", "s", 1.0, 99)
	bt.take_events()
	bt.start()
	bt.take_events()
	(bt.scenario as War).state.pending = "merc"
	if not await _war_view(bt): return
	view.resume()
	await _frames(6)
	await _shot(out + "/choice.png")
	(view.hud.modal.find_children("*", "Button", true, false)[0] as Button).pressed.emit()
	while view.busy: await get_tree().process_frame
	await _frames(4)
	await _shot(out + "/choice-made.png")

## R4 captures: a prompt on the field, Hurry, the Field manual, a victory with deeds, the Deeds page
func _teach_shots(out: String) -> void:
	FieldPrompts.path = "user://capture-prompts.json"
	FieldPrompts.forget()
	Deeds.path = "user://capture-deeds.json"
	if FileAccess.file_exists(Deeds.path): DirAccess.remove_absolute(Deeds.path)
	camp = Campaign.create()
	var sc := Chapters.make("beach")
	var bt := sc.build(camp, 1.0, 7)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.hud.menu_pressed.connect(_pause_menu)
	view.spd = 50.0
	bt.start()
	await view.play(bt.take_events())
	view._refresh()
	FieldPrompts.enabled = true
	var u: Unit = null
	for x in bt.side_units("A"):
		if x.t == "hypaspist": u = x; break
	await view._select(u)
	view.rig.look_at_point(view.nodes[u.id].position, 45)
	await _frames(40)
	await _shot(out + "/prompt-marching.png")
	view.prompts.close()
	view.prompts._told = ""       # one lesson a turn at most, and this is the second
	view.prompts._stage = 9       # and the first battle doesn't speak of special orders
	view._teach_select(u)
	await _frames(10)
	await _shot(out + "/prompt-special.png")
	view.prompts.close()
	view._clear_sel()
	# the first enemy turn, with End turn turned into Hurry, then pressed
	view.hud.auto = true
	var bot := Bot.new(bt)
	bot.turn()
	await view.play(bt.take_events())
	view.spd = 1.0
	view._end_turn()
	await _frames(8)
	await _shot(out + "/hurry.png")
	view.toggle_hurry()
	await _frames(4)
	await _shot(out + "/hurrying.png")
	while view._computer or view.busy: await get_tree().process_frame
	view.spd = 50.0
	# the bot plays on until a company can strike
	var pair := _find_fight(bt)
	var guard := 0
	while pair.is_empty() and not bt.over and guard < 6:
		guard += 1
		bot.turn()
		await view.play(bt.take_events())
		await view._end_turn()
		pair = _find_fight(bt)
	view.hud.auto = false
	if pair.size():
		u = pair[0]
		await view._select(u)
		view.prompts.close()
		view.prompts.q.clear()
		view._plan_attack(u, pair[1])
		view.rig.look_at_point(view.nodes[u.id].position, 40)
		await _frames(40)
		await _shot(out + "/prompt-forecast.png")
	view._clear_sel()
	view.prompts.close()
	_pause_menu()
	await _frames(10)
	await _shot(out + "/pause.png")
	var m := _root_ui()
	m.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(FieldPrompts.manual(bt, false, get_viewport().get_visible_rect().size, func(): pass))
	await _frames(10)
	await _shot(out + "/field-manual.png")
	m.queue_free()
	get_tree().paused = false
	_paused = false
	# a won Beach, swift and whole, as the victory screen shows it
	for c in layer.get_children(): c.queue_free()
	ui = null
	view.hud.auto = true
	bt.turn = 6
	bt.over = true
	bt.won = true
	_on_finished(true)
	await _frames(30)
	await _shot(out + "/victory-deeds.png")
	for c in layer.get_children(): c.queue_free()
	ui = null
	_title()
	await _frames(30)
	await _shot(out + "/title.png")
	_deeds()
	await _frames(10)
	await _shot(out + "/deeds.png")
	Deeds.path = "user://deeds.json"
	FieldPrompts.path = "user://field-prompts.json"
