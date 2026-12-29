class_name TitleScreen
extends Control
## The first thing a player sees: the landing, the name, and a short list of what to play. The questions that follow
## (how hard, carry on or start over, the settings) are pages in the same place.

signal act(what: String, arg: Variant)

var saved: Campaign = null         ## the campaign on disk, if there is one
var has := {}                      ## which of "battle", "war" and "field" have a game to go back to
var page := "main"

static var _met := false           ## the spear is thrown once, the first time the menu is seen

var _pic: TextureRect
var _shade: TextureRect
var _col: VBoxContainer
var _list: VBoxContainer
var _foot: HFlowContainer
var _name: Label
var _spear: Spear
var _words: Label
var _scroll: ScrollContainer

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pic = Curtain.picture()
	add_child(_pic)
	_pic.resized.connect(func() -> void: _pic.pivot_offset = _pic.size * Vector2(0.7, 0.55))
	var drift := _pic.create_tween().set_loops()
	for to: float in [1.06, 1.0]: drift.tween_property(_pic, "scale", Vector2.ONE * to, 26.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# dark enough to read on at the left, and gone by the time it reaches the army
	_shade = TextureRect.new()
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	add_child(_col)
	_name = UIKit.title("Spear-Won", 76)
	_col.add_child(_name)
	_spear = Spear.new()
	_col.add_child(_spear)
	_words = MenScreen.text("", 17, Color("#dccdb2"))
	_col.add_child(_words)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	_col.add_child(gap)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list)
	_foot = HFlowContainer.new()
	_foot.add_theme_constant_override("h_separation", 22)
	_col.add_child(_foot)
	get_viewport().size_changed.connect(_layout)
	_layout()
	show_page("main")
	if not _met:
		_met = true
		_spear.k = 0.0
		create_tween().tween_property(_spear, "k", 1.0, 0.7).set_delay(0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

func _layout() -> void:
	var vs := get_viewport_rect().size
	var slim := vs.x < 760
	var left := 24.0 if slim else clampf(vs.x * 0.065, 40.0, 130.0)
	var top := clampf(vs.y * 0.075, 16.0, 90.0)
	_name.add_theme_font_size_override("font_size", 52 if slim else 60 if vs.y < 680 else 76 if vs.y < 900 else 88)
	_col.position = Vector2(left, top)
	_col.size = Vector2(minf(470.0, vs.x - left - 24), vs.y - top - 22)
	_spear.reach = left
	var g := Gradient.new()
	var ink := Color("#120c09")
	g.offsets = PackedFloat32Array([0.0, 0.26, 0.55])
	g.colors = PackedColorArray([Color(ink, 0.9), Color(ink, 0.72), Color(ink, 0.0)] if not slim else [Color(ink, 0.86), Color(ink, 0.84), Color(ink, 0.7)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 512; t.height = 4
	_shade.texture = t

func _place(c: Campaign) -> String:
	return str(Campaign.CHAPTERS[int(c.data.ch)].n) if int(c.data.ch) < Campaign.CHAPTERS.size() else ""

func show_page(p: String) -> void:
	page = p
	for c in _list.get_children(): _list.remove_child(c); c.queue_free()
	for c in _foot.get_children(): _foot.remove_child(c); c.queue_free()
	var going := saved != null and _place(saved) != ""
	var done := saved != null and int(saved.data.ch) > 0 and not going
	match p:
		"main":
			_words.text = "323 BC. Alexander has been eleven days in bed with a fever. You are Menon, a file leader of the hypaspists."
			if saved != null and int(saved.data.ch) > 0: _words.text = "322 BC. Alexander turned west. You ride beside him and shout what he says, because he can't."
			if saved != null and int(saved.data.ch) > 9: _words.text = "319 BC. There's nobody left on the road to Rome. %s, and the army still goes where you shout." % ("The king wants to see it" if King.lives(saved) else "The king wanted to see it")
			elif saved != null and int(saved.data.ch) > 8: _words.text = "320 BC. Luceria is behind you and the road to Rome goes round the foot of Vesuvius. The army still goes where you shout."
			elif saved != null and int(saved.data.ch) > 7: _words.text = "320 BC. The army is over the hills in Apulia, and Rome has sent the man it should have sent first. It still goes where you shout."
			elif saved != null and int(saved.data.ch) > 6: _words.text = "321 BC. Carthage is taken and the army has crossed to Italy to see about Rome. It still goes where you shout."
			var named := done and str(saved.data.get("ended", "")) != ""
			if done: _words.text = "%s's story is told. Start a new campaign to make different choices, and shout a different name." % saved.data.name if named else "The army is at the Pillars of Heracles, waiting to hear a name."
			if has.get("battle"): _add("Continue the battle", "The fight you left, on the turn you left it", "battle")
			elif done and not named: _add("The Pillars of Heracles", "Name the heir", "campaign")
			elif going: _add("Continue the campaign", _place(saved), "campaign")
			_page("New campaign", "Eleven battles, from a beach in Sicily to the walls of Rome", "new")
			if has.get("war"): _page("War for Sicily", "Your war is waiting", "war")
			else: _add("War for Sicily", "Macedon, Carthage, Rome or Syracuse, for the whole island", "war_new")
			if has.get("field"): _page("A single battle", "You left one unfinished", "field")
			else: _add("A single battle", "Pick the ground, buy an army and fight", "field_new")
			_small("Watch the opening", func() -> void: act.emit("opening", null))
			_small("Library", func() -> void: act.emit("library", null))
			_small("Deeds, %d of %d" % [Deeds.count(), Deeds.LIST.size()], func() -> void: act.emit("deeds", null))
			_small("Settings", func() -> void: show_page("settings"))
			_small("Credits", func() -> void: act.emit("credits", null))
		"new":
			_words.text = "How hard should it be?" + (" This replaces the campaign you have going." if going or has.get("battle") else "")
			_add("Veteran", "The game as intended", "new", 1.0)
			_add("Recruit", "Forgiving. The enemy hits softer", "new", 0.8)
			_add("Companion", "Hard. Extra Numidians and sharper blows", "new", 1.25)
			_back()
		"war":
			_words.text = "Macedon, Carthage, Rome or Syracuse, for the whole island."
			_add("Continue the war", "Back to your towns", "war_go")
			_add("Start another", "The saved war is replaced when the new one begins", "war_new")
			_back()
		"field":
			_words.text = "Pick the ground, buy an army and fight."
			_add("Continue the battle", "The fight you left", "field_go")
			_add("Set up another", "The saved battle is replaced when the new one begins", "field_new")
			_back()
		"settings":
			_words.text = "Graphics can be changed at any time. Medium suits most laptops."
			_setting("Graphics", Quality.NAMES[Quality.get_level()], func() -> void: act.emit("graphics", (Quality.get_level() + 1) % 3))
			_setting("Music", "On" if Audio.music_on else "Off", func() -> void: Audio.set_music(not Audio.music_on))
			_setting("Sound", "On" if Audio.sfx_on else "Off", func() -> void: Audio.set_sfx(not Audio.sfx_on))
			_back()
	(_list.get_child(0) as Control).grab_focus.call_deferred()

func _line(title: String, sub: String, cb: Callable) -> Choice:
	var c := Choice.new(title, sub, 27 if get_viewport_rect().size.y >= 680 else 23)
	c.pressed.connect(func() -> void: Audio.sfx("click", Vector3.INF, -6.0))
	c.pressed.connect(cb)
	_list.add_child(c)
	return c

func _add(title: String, sub: String, what: String, arg: Variant = null) -> void:
	# whatever opens over the menu mustn't leave Enter pressing it again underneath
	var c := _line(title, sub, func() -> void: pass)
	c.pressed.connect(func() -> void: c.release_focus(); act.emit(what, arg))

func _page(title: String, sub: String, to: String) -> void: _line(title, sub, func() -> void: show_page(to))
func _back() -> void: _line("Back", "", func() -> void: show_page("main"))
func _setting(title: String, now: String, change: Callable) -> void:
	var at := _list.get_child_count()
	_line("%s: %s" % [title, now], "", func() -> void:
		change.call()
		if not is_inside_tree(): return
		show_page("settings")
		(func() -> void: (_list.get_child(at) as Control).grab_focus()).call_deferred())

func _small(text: String, cb: Callable) -> void:
	var b := UIKit.button(text, cb, 17)
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, UIKit.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 4))
	b.add_theme_color_override("font_color", Color("#dccdb2"))
	b.add_theme_color_override("font_hover_color", UIKit.GOLD)
	b.pressed.connect(func() -> void:
		var f := get_viewport().gui_get_focus_owner()
		if f and text != "Settings": f.release_focus())
	_foot.add_child(b)

func _unhandled_key_input(e: InputEvent) -> void:
	# nothing in focus means a page is open over this one, and the key is meant for that
	if e.is_action_pressed("ui_cancel") and page != "main" and get_viewport().gui_get_focus_owner():
		get_viewport().set_input_as_handled()
		show_page("main")

## the long spear under the name, thrown in from the edge of the screen
class Spear extends Control:
	var reach := 100.0
	var k := 1.0:
		set(v): k = v; queue_redraw()
	func _init() -> void:
		custom_minimum_size.y = 20
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var y := size.y * 0.5
		var tip := lerpf(-reach - 60.0, size.x + 26.0, k)
		var neck := tip - 46.0
		draw_line(Vector2(-reach, y + 2), Vector2(neck, y + 2), Color(0, 0, 0, 0.4), 4.0, true)
		draw_line(Vector2(-reach, y), Vector2(neck, y), Color("#a8743f"), 3.5, true)
		draw_line(Vector2(-reach, y - 1), Vector2(neck, y - 1), Color("#d9a566"), 1.0, true)
		draw_line(Vector2(neck - 14, y), Vector2(neck + 4, y), UIKit.GOLD, 5.5, true)
		draw_colored_polygon(PackedVector2Array([Vector2(neck, y - 1.5), Vector2(neck + 14, y - 6), Vector2(tip, y), Vector2(neck + 14, y + 6), Vector2(neck, y + 1.5)]), UIKit.GOLD)
		draw_line(Vector2(neck, y), Vector2(tip - 4, y), Color("#fff0c0"), 1.2, true)

## one line of the menu: what it is, and under it a few words on what you get
class Choice extends Button:
	var head := ""
	var sub := ""
	var px := 27
	func _init(t: String, s: String, p: int) -> void:
		head = t; sub = s; px = p
		tooltip_text = ""
		custom_minimum_size = Vector2(0, px * 1.28 + (23 if s != "" else 6))
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_PASS
		for st in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	func _draw() -> void:
		var on := has_focus()
		var x := 20.0
		var y := px * 1.02
		if on:
			var m := y - px * 0.32
			draw_colored_polygon(PackedVector2Array([Vector2(0, m - 1), Vector2(4, m - 5), Vector2(14, m), Vector2(4, m + 5), Vector2(0, m + 1)]), UIKit.GOLD)
		draw_string(UIKit.title_font, Vector2(x, y), head, HORIZONTAL_ALIGNMENT_LEFT, size.x - x, px, UIKit.GOLD if on else UIKit.CREAM)
		if sub != "": draw_string(UIKit.body_font, Vector2(x, y + 20), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - x, 16, Color("#e8dabd") if on else Color("#bfae92"))
