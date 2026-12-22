class_name Main
extends Node
## The game's front door: the title over a live battlefield, then the campaign: battle, victory, camp, march.

const BATTLE_SAVE := "user://battle-in-progress.json"
const WAR_SAVE := "user://war-in-progress.json"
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

func _clear() -> void:
	get_viewport().disable_3d = false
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

## a live battlefield behind the menus: the chapter the campaign is at, or the Beach for a new player
func _backdrop(c: Campaign, key: String, heading := "") -> void:
	var sc := Chapters.make(key)
	var pb := sc.build(c, float(c.data.get("diff", 1.0)), 1)
	pb.take_events()
	await _open(pb, c, heading, true, func() -> void: view.title_view())

## Opens a battlefield behind a curtain: the field is made a step at a time, everything the fight will use is drawn once,
## and only then is it shown. False when it can't be (the art never came)
var _curtain: Curtain
func _open(bt: Battle, c: Campaign, heading := "", is_preview := false, dress := Callable()) -> bool:
	if _capturing:
		# the picture-taking scenes want it all at once
		_clear()
		view = BattleView.new()
		add_child(view)
		view.setup(bt, c, is_preview)
		if dress.is_valid(): dress.call()
		return true
	if not is_instance_valid(_curtain): _curtain = Curtain.raise(self, heading, view == null and ui == null)
	var cur := _curtain
	await get_tree().create_timer(0.2).timeout
	if not is_inside_tree(): return false
	_clear()
	if not await Art.wait(cur): return false
	view = BattleView.new()
	add_child(view)
	var v := view
	var last := [Time.get_ticks_msec()]
	var pace := func(k: float) -> void:
		cur.to(k * 0.75)
		if Time.get_ticks_msec() - last[0] < 30 or not is_inside_tree(): return
		await get_tree().process_frame
		last[0] = Time.get_ticks_msec()
	get_viewport().disable_3d = true          # nobody sees a half-made field, so the card needn't draw it
	await v.setup(bt, c, is_preview, pace)
	get_viewport().disable_3d = false
	if dress.is_valid(): dress.call()
	await v.warm_up(cur)
	Quality.rest()
	_curtain = null
	cur.lift()
	if OS.has_feature("web"): JavaScriptBridge.eval("if (window.SW) SW.fields = (SW.fields || 0) + 1", true)
	return true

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
	ui.add_child(h)
	return h

var _seen := false       ## the page has been told the game is on the screen
func _title() -> void:
	_clear()
	var saved := Campaign.load_from()
	Audio.music("theme")
	Audio.ambience(0.45, 0.6)
	ui = _root_ui()
	# a painting of the landing, drifting a little: the menu is there at once, and the card rests until there is a battle
	var pic := Curtain.picture()
	ui.add_child(pic)
	pic.resized.connect(func() -> void: pic.pivot_offset = pic.size * Vector2(0.6, 0.55))
	var drift := pic.create_tween().set_loops()
	for to: float in [1.07, 1.0]: drift.tween_property(pic, "scale", Vector2.ONE * to, 24.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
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
	_no_chip_note.call_deferred(ui)
	if OS.has_feature("web") and not _seen:
		_seen = true
		RenderingServer.frame_post_draw.connect(func() -> void: JavaScriptBridge.eval("SW.up && SW.up()", true), CONNECT_ONE_SHOT)
	var vb := VBoxContainer.new()
	# a short window (a 720p laptop, a browser with its bars) packs the menu closer so it all fits
	vb.add_theme_constant_override("separation", 10 if get_viewport().get_visible_rect().size.y >= 820 else 5)
	vb.custom_minimum_size.x = minf(520.0, get_viewport().get_visible_rect().size.x - 90)
	p.add_child(vb)
	var short := get_viewport().get_visible_rect().size.y < 820
	var t := UIKit.title("Spear-Won", 52 if short else 64)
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
	elif saved and int(saved.data.ch) > 0:
		var ch := int(saved.data.ch)
		if ch < Campaign.CHAPTERS.size() and Chapters.ported().has(Campaign.CHAPTERS[ch].id):
			vb.add_child(UIKit.button("Continue the campaign\n%s" % Campaign.CHAPTERS[ch].n, func(): camp = saved; diff = float(saved.data.get("diff", 1.0)); _open_camp(), 20))
		else:
			var done := UIKit.label("Carthage has fallen and %s's story is told for now. Start a new campaign to make different choices." % saved.data.name, 15, UIKit.GOLD)
			done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vb.add_child(done)
	var nc := UIKit.title("New campaign" if saved else "Chapter I. The Beach at Lilybaeum", 20, UIKit.GOLD)
	nc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nc)
	var pair := func(items: Array, px: int, h: float) -> void:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		for it: Array in items:
			var bt := UIKit.button(it[0], it[1], px)
			bt.custom_minimum_size.y = h
			bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bt.size_flags_stretch_ratio = 1.0
			if it.size() > 2: bt.tooltip_text = it[2]
			row.add_child(bt)
	pair.call([["Recruit", func(): _new_campaign(0.8), "Forgiving. The enemy hits softer."], ["Veteran", func(): _new_campaign(1.0), "The game as intended."],
		["Companion", func(): _new_campaign(1.25), "Hard. Extra Numidians and sharper blows."]], 18, 50)
	var dn := UIKit.label("Recruit is forgiving, Veteran is the game as intended and Companion is hard.", 14, UIKit.MUTED)
	dn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(dn)
	vb.add_child(HSeparator.new())
	for m: Array in [["War for Sicily", "Macedon, Carthage, Rome or Syracuse, for the whole island.", WAR_SAVE, "Continue the war", _continue_war, "A new war", func(): _war_setup()],
			["A single battle", "Pick the ground, buy an army and fight.", FIELD_SAVE, "Continue it", _continue_field, "Set one up", func(): _field_setup()]]:
		var wt := UIKit.title(m[0], 20, UIKit.GOLD)
		wt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(wt)
		var wl := UIKit.label(m[1], 14, UIKit.MUTED)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(wl)
		var its := [[m[5], m[6]]]
		if FileAccess.file_exists(m[2]): its.push_front([m[3], m[4]])
		pair.call(its, 17, 42)
	vb.add_child(HSeparator.new())
	var lr := HBoxContainer.new()
	lr.add_theme_constant_override("separation", 8)
	vb.add_child(lr)
	var lib := UIKit.button("The Library", func(): _library(), 15)
	lib.tooltip_text = "The history behind the game"
	lib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lr.add_child(lib)
	var dd := UIKit.button("Deeds · %d of %d done" % [Deeds.count(), Deeds.LIST.size()], func(): _deeds(), 15)
	dd.tooltip_text = "Goals that carry over from one game to the next"
	dd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lr.add_child(dd)
	var gfx := UIKit.button("Graphics: %s" % Quality.NAMES[Quality.get_level()], func(): pass, 15)
	gfx.pressed.connect(func():
		Quality.set_level((Quality.get_level() + 1) % 3, get_viewport())
		gfx.text = "Graphics: %s" % Quality.NAMES[Quality.get_level()]
		_title())
	# Graphics and sound share a row, like the Library and Deeds
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 8)
	vb.add_child(sr)
	gfx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sr.add_child(gfx)
	var snd := UIKit.button("", func(): pass, 15)
	var snd_text := func(): return "Music: %s    Sound: %s" % ["On" if Audio.music_on else "Off", "On" if Audio.sfx_on else "Off"]
	snd.text = snd_text.call()
	snd.pressed.connect(func():
		# cycles: both on, music off, both off
		if Audio.music_on and Audio.sfx_on: Audio.set_music(false)
		elif Audio.sfx_on: Audio.set_sfx(false)
		else: Audio.set_music(true); Audio.set_sfx(true)
		snd.text = snd_text.call())
	snd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sr.add_child(snd)
	var cr := UIKit.button("Credits", func(): _credits(), 14)
	cr.flat = true
	vb.add_child(cr)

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
	for page in Story.prologue(camp.data.name):
		await _modal(page.h, page.p, ["To the beach"])
	_start(camp)

## the camp before the next chapter: the road to Eryx, the evening's talk, then the camp screen
func _open_camp() -> void:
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
	if id == "eryx" and not camp.data.flags.has("eryxPath"):
		await talk.say(Story.eryx_lines(camp.data.flags))
		var i := await talk.choose("The road to Eryx", "Eryx, or its gold?", Story.ERYX_OPTIONS)
		camp.data.flags.eryxPath = "eryxB" if i == 1 else "eryxA"
		camp.save()
		if i == 1: _open_camp(); return   # the storm road has its own field
	if not camp.data.flags.has("int_" + id):
		var lines := Story.interlude(id, camp.data.flags)
		if lines.size():
			await talk.say(lines)
		camp.data.flags["int_" + id] = 1
		camp.save()
	var cs := CampScreen.new(camp, "%s. %s" % [meta.n, meta.date])
	ui.add_child(cs)
	cs.march.connect(func(): camp.save(); _start(camp))
	cs.to_title.connect(_title)
	cs.scouting.connect(func(on: bool):
		view.preview_orbit = not on
		view.rig.enabled = on)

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

func _start(c: Campaign) -> void:
	camp = c
	diff = float(c.data.get("diff", diff))
	var meta := c.chapter_meta()
	var sc := Chapters.make(Chapters.key_for(meta.id, c.data.flags))
	var bt := sc.build(c, diff, randi() % 1000000 + 1)
	bt.take_events()
	if not await _open(bt, c, meta.n): return
	view.finished.connect(_on_finished)
	view.hud.menu_pressed.connect(_pause_menu)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	var intro := []
	for l in sc.intro_lines(): intro.append(l)
	intro.append_array(Roads.arrival(c, meta.id))
	view.hud.banner(meta.n, meta.date, "gold")
	if await _still_here(1.6): view.begin(intro)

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
	if not await _open(bt, camp, camp.chapter_meta().n): return
	view.finished.connect(_on_finished)
	view.hud.menu_pressed.connect(_pause_menu)
	Audio.music("orders")
	Audio.ambience(0.55, 0.45)
	view.resume()

func _on_finished(won: bool) -> void:
	# a win keeps the battle's save until the campaign has it: closing the game during the talk or the wreath
	# puts you back on the last turn instead of losing the victory
	if not won: DirAccess.remove_absolute(BATTLE_SAVE)
	var b := view.b
	var sc: Scenario = b.scenario
	var hud := view.hud
	Audio.sting("victory" if won else "defeat")
	if not won:
		# the campaign goes back to how it was before the battle, and the next try is a little easier
		var id: String = camp.chapter_meta().id
		var back := Campaign.load_from()
		if back: camp = back
		camp.data.fails[id] = int(camp.data.fails.get(id, 0)) + 1
		camp.save()
		var nf := int(camp.data.fails[id])
		var paras := [b.end_text + " You can fight this chapter again."]
		if nf <= 2: paras.append("[color=#bfae92]The enemy lost men too. Next time every enemy company is %s lower.[/color]" % ("one level" if nf == 1 else "two levels"))
		paras.append("Enemy companies destroyed: [b]%d[/b]   Your companies lost: [b]%d[/b]" % [b.slain, b.lost])
		var k := await _modal("Defeat", paras, ["Retreat to camp", "Fight again"], UIKit.RED)
		if k == 1: _start(camp)
		elif int(camp.data.ch) == 0: _title()
		else: _open_camp()
		return
	var o := sc.outro()
	await hud.say(o.lines)
	var ops := []
	for x in o.options: ops.append([x.t, x.s])
	var i := 0
	if ops.size(): i = await hud.choose("Victory", o.prompt, ops)
	var res := sc.choose(i)
	if res.has("fleet"): await view.watch_fleet(str(res.fleet))
	await hud.say(res.lines)
	var noms := Company.nominees(b)
	var best := 0
	var men: MenScreen = null
	if noms.size():
		men = MenScreen.new()
		_root_ui().add_child(men)
		best = await men.wreath(noms, int(camp.data.ch), camp.data.name)
	var fought := int(camp.data.ch)
	var sm := camp.win_battle(b, res)
	if men: Company.award(noms[best], fought)
	camp.save()
	DirAccess.remove_absolute(BATTLE_SAVE)
	if men:
		await men.given(noms[best])
		men.get_parent().queue_free()
	var paras := []
	if str(sm.log) != "": paras.append(str(sm.log) + ".")
	paras.append("%s [b]%s[/b]   %s" % [_honour(sm.swift), "Won by turn %d" % sm.par if sm.swift else "Won on turn %d (par %d)" % [sm.turns, sm.par], "[color=#eabd45]+500[/color]" if sm.swift else ""])
	paras.append("%s [b]%s[/b]   %s" % [_honour(sm.whole), "Every company came home" if sm.whole else "Companies were broken", "[color=#eabd45]+500[/color]" if sm.whole else ""])
	paras.append("[color=#eabd45][b]+%s[/b][/color] drachmae.   Enemies broken [b]%d[/b].   Companies lost [b]%d[/b]." % [CampScreen._dr(int(sm.pay)), b.slain, b.lost])
	if sm.unlock.size():
		var names := []
		for k in sm.unlock: names.append(DB.unit(k).n)
		paras.append("You can now recruit %s." % " and ".join(names))
	if sm.ask.size(): paras.append("[color=%s]%s[/color]" % ["#8fcf6a" if sm.ask[2] else "#f08a78", sm.ask[1]])
	if sm.spoils.size(): paras.append("Found in the enemy baggage: %s." % " and ".join(sm.spoils))
	paras.append("\n".join(Deeds.report(Deeds.story(sm, camp), "Story")))
	await _modal("%s · won" % sm.chapter, paras, ["Act I ends" if sm.act_end else "Act II ends" if sm.final else "To camp"])
	if sm.act_end:
		var lines := ["[font_size=22]%s, Companion of the King, level %d.[/font_size]" % [camp.data.name, int(camp.data.hero.lvl)]]
		lines.append_array(Story.act_one_end(camp.data.flags))
		lines.append("[color=#eabd45]Act II begins in Africa. Your choices carry over.[/color]")
		await _modal("Act I · Sicily is spear-won", lines, ["Sail for Africa"])
	if sm.final:
		var lines := ["[font_size=22]%s, Companion of the King, level %d.[/font_size]" % [camp.data.name, int(camp.data.hero.lvl)]]
		lines.append_array(Story.act_two_end(camp.data.flags))
		lines.append("[color=#eabd45]That's the end of %s's story for now.[/color]" % camp.data.name)
		await _modal("Act II · Carthage", lines, ["The men"])
		var bye := MenScreen.new()
		_root_ui().add_child(bye)
		await bye.farewell(camp)
		bye.get_parent().queue_free()
		_title()
		return
	_open_camp()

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
	if cfg.has("pfac"): ws.pfac = cfg.pfac; ws.foe = cfg.foe; ws.diff = float(cfg.diff)
	ui.add_child(ws)
	ws.back.connect(_title)
	ws.begin.connect(func(c: Dictionary):
		c.seed = seed_v
		DirAccess.remove_absolute(WAR_SAVE)
		_start_war(c))
	ws.resized_island.connect(func(s: String):
		var keep := {"pfac": ws.pfac, "foe": ws.foe, "diff": ws.diff, "size": s, "seed": seed_v}
		_war_setup(keep))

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
	var paras := ["%s's army has had enough. The field is yours." % DB.boss(FieldBattle.boss_of(c.foe)).n if won else b.end_text]
	paras.append("Enemy companies broken: [b]%d[/b] of %d   Your companies lost: [b]%d[/b] of %d" % [b.slain, int(b.scenario.state.foes_all), b.lost, c.army.size()])
	paras.append("\n".join(Deeds.report(Deeds.field(b, won), "Field")))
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
	var bt := War.create(cfg.pfac, cfg.foe, cfg.size, diff, int(cfg.get("seed", randi() % 1000000 + 1)), _officer())
	bt.take_events()
	if not await _war_view(bt): return
	var w := bt.scenario as War
	view.hud.banner("War for Sicily", "%s against %s" % [War.FAC[cfg.pfac].n, War.FAC[w.state.foe].n], "gold")
	if not await _still_here(1.6): return
	var lead: String = w.state.lead
	var lines := []
	if lead != "": lines.append({"c": lead, "t": War.LEAD_DESC[cfg.pfac]})
	lines.append({"c": lead if lead != "" else "menon", "t": w.intro_text()})
	view.begin(lines)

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
	if await _war_view(bt): view.resume()

func _on_war_finished(won: bool) -> void:
	DirAccess.remove_absolute(WAR_SAVE)
	var b := view.b
	var w := b.scenario as War
	Audio.sting("victory" if won else "defeat")
	var S: Dictionary = w.state
	var why := {"cap": "%s has fallen." % w.cap_town("B" if won else "A").name, "towns": "Three quarters of the island held for three turns.", "army": "The %s army is gone from the field, and their treasury can't raise another." % War.FAC[S.foe if won else S.pfac].n}
	var head := "Sicily is %s's" % War.FAC[S.pfac].n if won else "Sicily is lost"
	var paras := [str(why.get(str(S.why), "")) if won else b.end_text]
	paras.append("The war lasted [b]%d[/b] turns. You held [b]%d[/b] of %d towns at the end and founded [b]%d[/b] new cities." % [b.turn, w.held("A"), S.towns.size(), War._i(S.founded)])
	paras.append("Enemy companies destroyed: [b]%d[/b]   Your companies lost: [b]%d[/b]" % [b.slain, b.lost])
	paras.append("\n".join(Deeds.report(Deeds.war(b, won), "War")))
	var k := await _modal(head, paras, ["Another war", "Back to the title"], UIKit.GOLD if won else UIKit.RED)
	if k == 0: _war_setup({"pfac": S.pfac, "foe": S.foe, "size": S.size, "diff": b.diff})
	else: _title()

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
	if what == "perf":
		await _perf(out)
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
	if what == "look":
		# look <chapter key> <x> <z> <distance> <yaw degrees>: any spot on any story field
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
	Sea.raid(w, "B", foes, 2)
	await view.play(bt.take_events())
	view._clear_sel()
	view._refresh()
	view.rig.look_at_point(view.sea.ship_pos(us[0].id), 48)
	await _frames(25)
	await _shot(out + "/sea-sail.png")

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
	_open_camp()
	await _frames(60)
	await _shot(out + "/camp-army.png")
	var cs: CampScreen = null
	for c in ui.get_children(): if c is CampScreen: cs = c
	for t in ["recruit", "hero", "stores"]:
		cs.tab = t
		cs.refresh()
		await _frames(10)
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
	var order := {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6}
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

func _look_shot(out: String, a: Array) -> void:
	camp = Campaign.create()
	camp.data.ch = {"beach": 0, "eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6}[a[0]]
	var bt := Chapters.make(a[0]).build(camp, 1.0, 11)
	bt.take_events()
	_clear()
	view = BattleView.new()
	add_child(view)
	view.setup(bt, camp)
	view.hud.auto = true
	view.rig.look_at_point(Vector3(float(a[1]), 2, float(a[2])), float(a[3]))
	view.rig._goal_yaw = deg_to_rad(float(a[4]))
	view.rig.snap()
	await _frames(5)
	await _shot(out + "/look-%s-%s-%s.png" % [a[0], a[1], a[2]])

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
	var lib := LibraryScreen.new(start)
	c.add_child(lib)
	await lib.closed
	c.queue_free()

# ------------------------------------------------------------------ the pause menu

var _paused := false

## Escape or the Menu button in a battle: the field freezes, and the player can change settings,
## start the battle over, or save and leave
func _pause_menu() -> void:
	if _paused or not view or view.preview: return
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
	var t := UIKit.title("Battle paused", 32, UIKit.GOLD)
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
	add.call("Start this war over" if view.b.mode == "war" else "Start this battle over", "restart")
	add.call("Save and leave to the title", "quit")
	while true:
		picked[0] = ""
		while picked[0] == "":
			await get_tree().process_frame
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
		break
	c.queue_free()
	get_tree().paused = false
	_paused = false
	if view.b.mode == "war":
		match picked[0]:
			"restart":
				var S: Dictionary = view.b.scenario.state
				DirAccess.remove_absolute(WAR_SAVE)
				_start_war({"pfac": S.pfac, "foe": S.foe, "size": S.size, "diff": view.b.diff, "seed": randi() % 1000000 + 1})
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
			DirAccess.remove_absolute(BATTLE_SAVE)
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
		Quality.watch(_d, get_viewport())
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
	view.prompts.pump()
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
