class_name Telling
extends Opening
## A short painted scene in the manner of the opening, with people talking in it. It goes at the player's pace: a click, Space
## or Enter hurries whatever is being said, and Skip or Escape passes over the rest of it. The shots are in vase_games.gd.
##
##   var film := Telling.new([shot, shot])
##   film.play()
##   await film.tell(0, lines)          # {c, t, n} as everywhere, over shot 0
##   await film.show_for(1, 2.4)
##   film.leave()

var skipping := false             ## the rest of it is passed over
var hero := "Menon"
var talker := ""                  ## who is speaking just now
var low := 0.955                  ## how far down the window the words end
var _mine: Array[VaseShot] = []
var _st := 0.0                    ## seconds into the shot
var _go := false                  ## a click has come
var _who: Label
var _up := 0.0

func _init(list: Array[VaseShot] = []) -> void:
	super()
	_mine = list
	lone = true
	plan = []; words = []; sounds = []; hushes = {}; tunes = []; rests = []

func _ready() -> void:
	super()
	open = 1.0
	_lids.openness = 1.0
	_who = UIKit.label("", 21, UIKit.GOLD)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_who.add_theme_color_override("font_outline_color", Color("#120c09"))
	_who.add_theme_constant_override("outline_size", 8)
	_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.get_parent().add_child(_who)
	_words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for l: Label in [_words, _who]: l.visible = false
	_under.visible = false
	for v in _mine:
		v.film = self
		v.visible = false
		_root.add_child(v)
		shots.append(v)

## the sounds it will need, so that none of them is late
func wants(names: Array) -> void: for n: String in names: sounds.append([-1.0, n, 0.0])

func voice(n: String, db := 0.0, rate := 1.0) -> void: _voice(n, db, rate)

## waits until it is painted
func painted() -> void:
	while is_inside_tree() and not playing and not _ended: await get_tree().process_frame

func _process(d: float) -> void:
	if not playing or _now < 0: return
	d = minf(d, 0.1)
	t += d
	_st += d
	_up += d
	_paint()

func _paint() -> void:
	shots[_now].at(_st)
	_mat.set_shader_parameter("fever", fever)
	_mat.set_shader_parameter("now", t)
	_mat.set_shader_parameter("dull", clampf(dull, 0.0, 1.0))
	_place()

## the name just over the words, and both of them ending at `low`
func _place() -> void:
	if not _words.visible: return
	var tall := _words.get_line_count() * float(_words.get_line_height())
	_words.size.y = tall
	_words.position.y = size.y * low - tall
	_who.size = Vector2(_words.size.x, 26)
	_who.position = Vector2(_words.position.x, _words.position.y - 30.0)
	_words.modulate.a = VaseShot.u(_up, 0.0, 0.25)
	_who.modulate.a = _words.modulate.a
	_under.visible = low > 0.9
	_under.modulate.a = 1.0

func cut(i: int) -> void:
	if i == _now: return
	for v in shots: v.visible = false
	_now = i
	_st = 0.0
	shots[i].make()
	shots[i].visible = true
	_paint()

## the shot stays where it is and goes on moving
func rest(secs: float) -> void:
	_go = false
	var till := t + secs
	while is_inside_tree() and not skipping and not _ended and not _go and t < till: await get_tree().process_frame

func show_for(i: int, secs: float) -> void:
	cut(i)
	await rest(secs)

func talking() -> bool: return _words.visible and _up < _words.text.length() * 0.042

func line(l: Dictionary) -> void:
	var c := str(l.get("c", ""))
	talker = c
	_words.text = str(l.t).replace("{H}", hero)
	_who.text = str(l.get("n", UIKit.char_name(c, hero)))
	_who.add_theme_color_override("font_color", Color(UIKit.CHARS.get(c.get_slice("|", 0), {"crest": "#eabd45"}).crest).lightened(0.25))
	_words.visible = true
	_who.visible = true
	_up = 0.0
	_place()

func quiet() -> void:
	for x: Control in [_words, _who, _under]: x.visible = false
	talker = ""

## long enough to read it once
static func time_for(text: String) -> float: return clampf(1.1 + text.length() * 0.052, 2.0, 7.5)

func tell(i: int, lines: Array) -> void:
	cut(i)
	for l: Dictionary in lines:
		if skipping or _ended or not is_inside_tree(): return
		line(l)
		await rest(time_for(str(l.t)))
	quiet()

# ---- hurrying it along

func _pressed_skip() -> void: skipping = true

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventScreenTouch and e.pressed:
		accept_event()
		if _up > 0.3: _go = true

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo() or not e is InputEventKey: return
	get_viewport().set_input_as_handled()
	match (e as InputEventKey).keycode:
		KEY_ESCAPE: _pressed_skip()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: if _up > 0.2: _go = true

func leave(secs := 0.4) -> void:
	_ended = true
	await super(secs)
