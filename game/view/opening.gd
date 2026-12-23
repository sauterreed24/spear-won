class_name Opening
extends Control
## The ferryman's coin: the film a new campaign opens with (docs/r19-opening.md). You are Alexander on his deathbed,
## and nobody has noticed you're alive. It is painted in red figure by the vase_*.gd files, one shot at a time, and the
## last shot gives way to the real beach. `seek(t)` shows any moment of it.

signal finished(skipped: bool)

const SHOTS := [      ## when each starts, and what draws it
	[0.0, VaseBed.Ceiling], [7.0, VaseBed.File], [18.0, VaseBed.Asked], [24.0, VaseBed.Mirror], [31.0, VaseBed.Fare], [37.0, VaseBed.DeadHour],
	[48.0, VaseBed.Woken], [58.0, VaseSea.Alive], [68.0, VaseSea.Spat], [73.0, VaseSea.AtSea], [79.0, VaseSea.Thrown]]
const LONG := 92.0
const TURN := 79.0 + VaseSea.Thrown.TURN      ## the picture starts to turn onto the real beach
const WAIT := TURN - 0.12                     ## and waits here if the beach isn't ready

const WORDS := [      ## from, to, what
	[0.4, 6.4, "Babylon, June 323 BC. The eleventh night."],
	[7.7, 14.2, "My voice was nearly gone. They came past one by one, and I counted."],
	[18.4, 23.7, "They asked who should have the kingdom. I said, to the strongest."],
	[28.6, 31.2, "Ptolemy couldn't find a breath in me."],
	[31.7, 36.6, "He put the ferryman's coin under my tongue and shut my eyes."],
	[38.0, 47.6, "Somebody wanted Egypt. Perdiccas put my ring on. It didn't fit him."],
	[68.5, 72.8, "I was dead for about an hour, Ptolemy says."],
	[73.7, 78.8, "I punished nobody. They'll have my funeral games in the west, while I watch."],
	[79.3, 82.6, "Sicily, summer 322 BC."],
	[89.3, 92.0, "File leader. Go and fetch my spear."]]

## when each sound starts, and how loud
const SOUNDS := [[0.2, "op_breath", 0.0], [0.6, "heartbeat", -4.0], [2.0, "heartbeat", -4.0], [4.6, "op_breath", -2.0], [3.5, "heartbeat", -4.0], [5.0, "heartbeat", -5.0], [2.2, "op_lamp", -8.0],
	[9.2, "op_breath", -5.0], [13.5, "op_breath", -7.0], [9.0, "heartbeat", -8.0], [11.4, "heartbeat", -8.0], [14.0, "heartbeat", -8.0], [16.6, "heartbeat", -8.0],
	[24.6, "op_breath_last", -2.0, 1.9], [26.2, "op_breath_last", -7.0, 2.1], [27.6, "op_breath_last", -13.0, 2.4], [24.6, "heartbeat", -4.0], [26.4, "heartbeat", -5.0], [28.6, "heartbeat", -6.0], [27.0, "op_lamp", -8.0],
	[33.4, "op_coin_teeth", 0.0], [34.4, "op_coin_palm", -14.0], [37.0, "op_murmur", -11.0], [38.0, "op_cup_drop", -20.0], [38.9, "op_wine", -4.0], [43.4, "op_ring_scrape", 0.0], [46.0, "op_ring_scrape", -8.0],
	[51.0, "heartbeat", 0.0], [51.1, "op_argue", 0.0], [57.8, "op_ring_roll", 0.0], [64.8, "heartbeat", -2.0], [66.2, "heartbeat", 0.0], [66.3, "king_breath", -4.0],
	[68.6, "op_coin_teeth", -6.0], [69.3, "op_coin_palm", 2.0], [70.2, "op_cup_drop", -5.0], [73.6, "op_oars", -3.0], [74.2, "op_gulls", -6.0], [76.6, "op_oars", -4.0],
	[80.45, "king_breath", 0.0], [81.4, "spear_throw", 0.0], [81.7, "spear_hum", 0.0], [84.0, "spear_land", 3.0]]
## and when one that runs on is cut short
const HUSH := {"op_murmur": [47.9, 48.3], "op_lamp": [18.0, 31.0], "op_argue": [55.4, 56.0], "op_feet1": [17.9, 18.3], "op_feet2": [17.9, 18.3], "op_feet3": [17.9, 18.3], "op_oars": [79.0, 80.4], "op_gulls": [79.0, 80.4], "spear_hum": [83.95, 84.0]}
const MUSIC := [[69.6, "theme"], [79.6, ""]]
## stretches where nothing on the screen moves, or nearly nothing: the beach is built in these
const STILL := [[29.3, 30.6], [48.6, 50.7], [61.5, 63.1], [84.9, 86.9]]

# what this film is made of. The king's death scene (vase_hour.gd) puts its own here
var plan := SHOTS
var words := WORDS
var sounds := SOUNDS
var hushes := HUSH
var tunes := MUSIC
var rests := STILL

var t := 0.0
var playing := false
var lone := false             ## watched from the title: there is no beach to end on
var beach := false            ## the beach is built, drawn once and waiting behind the paint
var how_far := Callable()     ## how much of it is done, for the bar while we wait
var sharp := 1.0              ## screen points to one of the picture's

# what the shots ask for
var fever := 0.0
var open := 1.0
var level := 0.5
var dull := 0.0
var goal := Vector2(800, 640)     ## where the real spear meets the sand on the screen, and how long and how upright it stands
var goal_len := 420.0
var goal_lean := 0.0

var shots: Array[VaseShot] = []
var _vp: SubViewport
var _root: Node2D
var _pic: TextureRect
var _mat: ShaderMaterial
var _lids: Lids
var _over: CanvasLayer
var _words: Label
var _under: TextureRect
var _skip: Button
var _bar: ColorRect
var _wait: Label
var _voices := {}
var _sounds := {}
var _now := -1
var _todo: Array[Callable] = []
var _ended := false
var on_turn := Callable()     ## told when the picture starts to turn onto the beach

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp = SubViewport.new()
	_vp.disable_3d = true
	_vp.gui_disable_input = true
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var bg := ColorRect.new()
	bg.color = VaseInk.K
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp.add_child(bg)
	_root = Node2D.new()
	_vp.add_child(_root)
	_pic = TextureRect.new()
	_pic.texture = _vp.get_texture()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://view/vase_film.gdshader")
	_pic.material = _mat
	add_child(_pic)
	_lids = Lids.new()
	add_child(_lids)
	_lids.openness = 0.0
	open = 0.0
	_over = CanvasLayer.new()
	_over.layer = 91
	add_child(_over)
	var full := Control.new()
	full.theme = UIKit.theme
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(full)
	# the glaze runs thicker under the words, so they read on anything
	_under = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(VaseInk.K, 0.0), Color(VaseInk.K, 0.78), Color(VaseInk.K, 0.92)])
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.width = 4; gt.height = 128; gt.fill_to = Vector2(0, 1)
	_under.texture = gt
	_under.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(_under)
	_words = UIKit.label("", 27, UIKit.CREAM)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.add_theme_color_override("font_outline_color", Color("#120c09"))
	_words.add_theme_constant_override("outline_size", 10)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(_words)
	_skip = UIKit.button("Skip", _pressed_skip, 17)
	for st in ["normal", "hover", "pressed"]: _skip.add_theme_stylebox_override(st, UIKit.box(Color(UIKit.GLAZE, 0.0 if st == "normal" else 0.6), Color.TRANSPARENT, 0, 6, 8))
	_skip.add_theme_color_override("font_color", Color("#bfae92"))
	_skip.add_theme_color_override("font_outline_color", Color("#120c09"))
	_skip.add_theme_constant_override("outline_size", 6)
	_skip.modulate.a = 0.0
	full.add_child(_skip)
	_wait = UIKit.label("Bringing up the beach", 17, UIKit.CREAM)
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait.visible = false
	full.add_child(_wait)
	_bar = ColorRect.new()
	_bar.color = UIKit.GOLD
	_bar.visible = false
	full.add_child(_bar)
	resized.connect(_fit)
	_fit()
	for s: Array in plan:
		var v: VaseShot = s[1].new()
		v.film = self
		v.visible = false
		_root.add_child(v)
		shots.append(v)

func _fit() -> void:
	var s := size
	if s.x < 10 or s.y < 10: return
	# drawn at the window's own size, but never more than a big desktop's
	var win := Vector2(get_window().size)
	var px := win * minf(1.0, 1920.0 / maxf(win.x, win.y))
	_vp.size = Vector2i(px)
	# the picture fills the window. On a tall one it keeps a thousand of its sixteen hundred across, with glaze over and under
	var k := maxf(px.x / 1600.0, minf(px.y / 900.0, px.x / 1000.0))
	_root.scale = Vector2(k, k)
	_root.position = px * 0.5 - VaseShot.MID * k
	sharp = k
	_mat.set_shader_parameter("aspect", px.x / px.y)
	var wide := minf(1060.0, s.x - 48.0)
	_words.size = Vector2(wide, 90)
	_words.position = Vector2((s.x - wide) * 0.5, s.y - 90.0 - maxf(26.0, s.y * 0.055))
	_words.add_theme_font_size_override("font_size", 30 if s.x > 760 else 21)
	_under.position = Vector2(0, s.y * 0.76)
	_under.size = Vector2(s.x, s.y * 0.24 + 2)
	_skip.position = Vector2(s.x - 78, s.y - 46)
	_wait.size = Vector2(320, 24)
	_wait.position = Vector2(s.x * 0.5 - 160, s.y - 92)
	_bar.position = Vector2(s.x * 0.5 - 110, s.y - 60)

## from the picture's own measure to the window's, 0 to 1
func on_screen(p: Vector2) -> Vector2: return (_root.position + p * _root.scale) / Vector2(_vp.size)
## and from a point of the window to the picture's
func in_picture(p: Vector2) -> Vector2: return (p / size * Vector2(_vp.size) - _root.position) / _root.scale

## how much of the picture's sixteen hundred the window shows
func across() -> float: return _vp.size.x / _root.scale.x

# ------------------------------------------------------------------ playing it

## paints the shots and has the sounds ready in the first dark, then starts
func play() -> void:
	for v in shots:
		for c in v.steps(): _todo.append(c)
		_todo.append(func() -> void: v.ready_ = true)
	for q: Array in sounds: _todo.append(_fetch.bind(str(q[1])))
	for i in 3: _todo.append(_fetch.bind("op_feet%d" % (i + 1)))
	var a := Time.get_ticks_msec()
	while _todo.size():
		(_todo.pop_front() as Callable).call()
		if Time.get_ticks_msec() - a < 20: continue
		await get_tree().process_frame
		if not is_inside_tree() or _ended: return
		a = Time.get_ticks_msec()
	playing = true
	create_tween().tween_property(_skip, "modulate:a", 0.55, 1.2).set_delay(1.5)

func _process(d: float) -> void:
	if not playing: return
	var was := t
	var next := t + d
	# a hitch while nothing moves costs nothing, unless it would jump over the start of what comes after
	var st := _stretch(t)
	if not st.is_empty(): next = minf(next, float(st[1]) + 0.05)
	elif d > 0.1: next = t + 0.05
	if was <= WAIT and next > WAIT and not beach and not lone: next = WAIT
	_wait.visible = next == WAIT and not beach and not lone
	_bar.visible = _wait.visible
	_bar.size = Vector2(220.0 * clampf(done_so_far(), 0.03, 1.0), 4)
	t = next
	seek(t)
	_sound(was, t)
	if t >= last(): _end(false)

## when it is over. Seen from the title there is no beach, so it ends on the name
func last() -> float: return WAIT + 0.6 if lone else LONG

func done_so_far() -> float: return float(how_far.call()) if how_far.is_valid() else 0.0

func _stretch(at: float) -> Array:
	for s: Array in rests: if at >= float(s[0]) and at < float(s[1]): return s
	return []

## whether something heavy may be done now. A still moment can be held longer than it was drawn for, but not for ever:
## after two and a half seconds of work the film goes on, and the rest waits for the next one
const HOLD := 2500
var _hold_in := -1.0
var _hold_from := 0
func still() -> bool:
	if not playing: return false
	if t >= WAIT - 0.01: return not beach
	var s := _stretch(t)
	if s.is_empty(): return false
	if _hold_in != float(s[0]): _hold_in = float(s[0]); _hold_from = Time.get_ticks_msec()
	return Time.get_ticks_msec() - _hold_from < HOLD

## show the moment `at`, exactly as it would be
func seek(at: float) -> void:
	var i := 0
	while i < plan.size() - 1 and at >= float(plan[i + 1][0]): i += 1
	if i != _now:
		for v in shots: v.visible = false
		_now = i
		if not shots[i].ready_:
			shots[i].make()
		shots[i].visible = true
		shots[i].position = Vector2.ZERO
		shots[i].scale = Vector2.ONE
	shots[i].at(at - float(plan[i][0]))
	_mat.set_shader_parameter("fever", fever)
	_mat.set_shader_parameter("now", at)
	_mat.set_shader_parameter("dull", dull)
	_lids.level = level
	_lids.openness = clampf(open, 0.0, 1.0)
	if at >= TURN and not lone and on_turn.is_valid(): on_turn.call(); on_turn = Callable()
	# the paint goes, from the spear's point outward
	# (once the painted spear stands where the real one does)
	var w := VaseShot.u(at, TURN + 1.32, TURN + 2.37)
	var wiping := w > 0.0 and not lone
	_mat.set_shader_parameter("from", on_screen(goal))
	_mat.set_shader_parameter("wipe", -1.0 if not wiping else 0.02 + 2.3 * w * w * (1.6 - 0.6 * w))
	_pic.visible = lone or w < 1.0
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if _pic.visible else SubViewport.UPDATE_DISABLED
	var a := 0.0
	for q: Array in words:
		if at >= float(q[0]) and at < float(q[1]):
			_words.text = q[2]
			a = minf(VaseShot.u(at, q[0], float(q[0]) + 0.5), 1.0 - VaseShot.u(at, float(q[1]) - 0.4, q[1]))
	_words.modulate.a = a
	_words.visible = a > 0.0
	_under.modulate.a = a
	_under.visible = a > 0.0

# ------------------------------------------------------------------ sound

## one that isn't there is simply not heard
func _fetch(n: String) -> void:
	var path := "res://assets/audio/sfx/%s.ogg" % n
	if _sounds.has(n) or not ResourceLoader.exists(path): return
	var s: AudioStream = load(path)
	_sounds[n] = s
	if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s): AudioServer.register_stream_as_sample(s)

## one man's feet at a time, each as he comes past the bed
func _feet(from: float, to: float) -> void:
	for i in VaseBed.File.PASS.size():
		var at: float = 7.0 + VaseBed.File.PASS[i] - 1.0
		if at > from and at <= to: _voice("op_feet%d" % (i * 2 % 3 + 1), -5.0 if i < 13 else -1.0)

func _voice(n: String, db: float, rate := 1.0) -> void:
	var s: AudioStream = _sounds.get(n)
	if not s or not Audio.sfx_on: return
	var p := AudioStreamPlayer.new()
	p.bus = "Effects"
	p.stream = s
	p.volume_db = db
	p.pitch_scale = rate
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	if hushes.has(n): _voices[n] = p

func _sound(from: float, to: float) -> void:
	for s: Array in sounds:
		if float(s[0]) > from and float(s[0]) <= to: _voice(s[1], s[2], s[3] if s.size() > 3 else 1.0)
	_feet(from, to)
	for m: Array in tunes:
		if float(m[0]) > from and float(m[0]) <= to: Audio.music(m[1])
	# the men stop talking one at a time as they see him
	if to > 53.2 and to < 56.2 and _voices.has("op_argue") and is_instance_valid(_voices.op_argue): _voices.op_argue.volume_db = 0.0 - (to - 53.2) * 9.0
	for n: String in hushes:
		if to > float(hushes[n][0]) and to < float(hushes[n][1]) + 0.5: _cut(n)

## what of the film can be heard now, by the names of the files
func heard() -> Array[String]:
	var out: Array[String] = []
	for c in get_children():
		if c is AudioStreamPlayer and c.playing and c.stream: out.append(c.stream.resource_path.get_file().get_basename())
	return out

func _cut(n: String) -> void:
	if not _voices.has(n): return
	var p: Variant = _voices[n]
	_voices.erase(n)
	if not is_instance_valid(p): return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -50.0, 0.25)
	tw.tween_callback(p.queue_free)

# ------------------------------------------------------------------ leaving it

func _pressed_skip() -> void: _end(true)

## over, or given up on
func over() -> bool: return _ended
func stop() -> void: _end(true)

func _gui_input(e: InputEvent) -> void:
	# a stray click only shows where the way out is
	if e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed:
		accept_event()
		var tw := create_tween()
		tw.tween_property(_skip, "modulate:a", 1.0, 0.15)
		tw.tween_property(_skip, "modulate:a", 0.55, 1.5).set_delay(2.0)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.keycode in [KEY_ESCAPE, KEY_SPACE]: _end(true)

func _end(skipped: bool) -> void:
	if _ended: return
	_ended = true
	playing = false
	finished.emit(skipped)

## off the screen, softly
func leave(secs := 0.4) -> void:
	set_process_unhandled_key_input(false)
	playing = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in get_children():
		if c is AudioStreamPlayer: create_tween().tween_property(c, "volume_db", -60.0, secs)
	_over.visible = false
	var tw := create_tween().set_parallel()
	tw.tween_property(_pic, "modulate:a", 0.0, secs)
	tw.tween_property(_lids._r, "modulate:a", 0.0, secs)
	await tw.finished
	queue_free()
