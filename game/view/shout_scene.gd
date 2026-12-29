class_name ShoutScene
extends Telling
## After a won battle the king leans over the table and says who earned it, and you shout a name: his, or the other one. The two
## names are two cards with what each brings written on it. Then Menon turns to the army, and the army answers.
##
##   var film := ShoutScene.new(camp, b, page, told)      # page from Rivals.settle, told: what he says (GamesTalk.judgement)
##   film.play()
##   var k: String = await film.ask()                     # a name in page.options
##   await film.shout(k, lines)                           # what follows (GamesTalk.shouted)

signal chosen(k: String)

var camp: Campaign
var page := {}
var told: Array = []
var ch := 1
var picked := ""
var _cards: Array[Card] = []
var _row: HBoxContainer
var _guard: PressGuard
var _hot := -1
var table := 0                    ## which of the shots the names come up over
var _by_key := false             ## and it was the keyboard that lit it

func _init(c: Campaign = null, b: Battle = null, p := {}, said := []) -> void:
	camp = c; page = p; told = said
	if c: hero = str(c.data.name)
	ch = b.chapter if b else 1
	var list: Array[VaseShot] = [_first()]
	super(list)
	wants(["op_lamp", "op_cup_drop", "drill_shout", "shield1", "shield2", "shields_down", "drill_turn", "horn"])

## where it's told
func _first() -> VaseShot: return VaseGames.Table.new(page.get("reader", "alexander"), page.get("who", ""), ch)

func _ready() -> void:
	super()
	low = 0.75
	_guard = PressGuard.new()
	add_child(_guard)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 18)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.visible = false
	_words.get_parent().add_child(_row)

func name_of(k: String) -> String: return hero if k == "menon" else GamesTalk.name_of(k)

## he says it, and the names come up under his words, which stay there. The answer is one of page.options
func ask() -> String:
	await painted()
	voice("op_lamp", -14.0)
	cut(table)
	await rest(1.0)
	for i in told.size():
		if i == told.size() - 1 or skipping: break
		line(told[i])
		await rest(time_for(str(told[i].t)))
	if not is_inside_tree(): return ""
	if told.size(): line(told[-1])
	await rest(1.5)
	skipping = false
	_skip.visible = false
	_cards_up()
	var k: String = await chosen
	return k

func _cards_up() -> void:
	for i in page.options.size():
		var c := Card.new(self, i)
		_row.add_child(c)
		_cards.append(c)
	_row.visible = true
	_row.modulate.a = 0.0
	create_tween().tween_property(_row, "modulate:a", 1.0, 0.25)
	_guard.begin()
	_lay()

func _fit() -> void:
	super()
	if _row: _lay()

func _lay() -> void:
	var s := size
	var narrow := s.x < 900
	low = (0.62 if narrow else 0.75) if picked == "" else 0.955
	var w := minf(1180.0, s.x - 32.0)
	# in a low window the words move up until the cards fit under them
	if picked == "" and not narrow and _cards.size():
		var tall := 132.0
		for c in _cards: tall = maxf(tall, c._in.get_combined_minimum_size().y)
		low = clampf((s.y - tall - 32.0) / s.y, 0.5, 0.75)
	_row.position = Vector2((s.x - w) * 0.5, s.y * low + 16.0)
	_row.size = Vector2(w, minf(s.y - s.y * low - 32.0, 400.0 if narrow else 158.0))
	for c in _cards: c.custom_minimum_size.x = minf(580.0, (w - 18.0 * (_cards.size() - 1)) / _cards.size())

func hot(i: int) -> void:
	if _hot == i: return
	_hot = i
	for c in _cards: c.dress()

func press(i: int, sure := false) -> void:
	if picked != "" or i < 0 or i >= _cards.size(): return
	if not page.options[i].ok: Audio.sfx("thud"); return
	if not sure and not _guard.meant(): return
	picked = page.options[i].k
	chosen.emit(picked)

func _unhandled_key_input(e: InputEvent) -> void:
	if _cards.is_empty() or picked != "": super(e); return
	if not e.is_pressed() or e.is_echo() or not e is InputEventKey: return
	get_viewport().set_input_as_handled()
	match (e as InputEventKey).keycode:
		KEY_1, KEY_KP_1: press(0, true)
		KEY_2, KEY_KP_2: press(1, true)
		KEY_3, KEY_KP_3: press(2, true)
		KEY_LEFT, KEY_A: hot(maxi(_hot - 1, 0)); _by_key = true
		KEY_RIGHT, KEY_D: hot(mini(_hot + 1, _cards.size() - 1)); _by_key = true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if _by_key or _cards.size() == 1: press(maxi(_hot, 0), _by_key)

## Menon goes out and shouts it. `lines` are his own cry and then whoever has something to say about it
func shout(k: String, lines: Array) -> void:
	picked = k
	quiet()
	_row.visible = false
	_skip.visible = true
	_skip.modulate.a = 0.55
	low = 0.955
	var n := name_of(k)
	var cry := VaseGames.Cry.new(n, ch)
	var ans := VaseGames.Answer.new(k, n, ch)
	for v: VaseShot in [cry, ans]:
		v.film = self; v.visible = false
		_root.add_child(v)
		shots.append(v)
		for s in v.steps():
			s.call()
			await get_tree().process_frame
			if not is_inside_tree() or skipping: return
		v.ready_ = true
	voice("op_cup_drop", -16.0)
	cut(1)
	await rest(VaseGames.Cry.HIT - 0.04)
	if skipping or not is_inside_tree(): return
	voice("drill_turn", -8.0, 0.9)
	voice("drill_shout", 0.0, 1.16)
	if lines.size(): line(lines[0])
	await rest(2.5)
	if skipping or not is_inside_tree(): return
	quiet()
	cut(2)
	_answer_sounds()
	await rest(2.7)
	for l: Dictionary in lines.slice(1):
		if skipping or not is_inside_tree(): return
		line(l)
		await rest(time_for(str(l.t)))
	quiet()

## it's only something to look at from here on: whatever is read over it has the mouse and the keys
func settle() -> void:
	quiet()
	_row.visible = false
	_skip.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_unhandled_key_input(false)

## they give it back three times over, and beat time to it
func _answer_sounds() -> void:
	for i in 5:
		if skipping or not is_inside_tree() or _ended: return
		if i < 3: voice("drill_shout", 1.0 - i * 2.0, [0.86, 0.93, 0.80][(i + ch) % 3])
		if ch % 3 == 1: voice("shield1" if i % 2 else "shield2", -2.0 - i)
		elif i == 0: voice("horn", -7.0)
		elif ch % 3 == 2 and i == 3: voice("shields_down", -4.0)
		else: voice("shield2", -9.0 - i)
		await get_tree().create_timer(0.62).timeout

# ------------------------------------------------------------------ a name you can shout

class Card extends Button:
	var film: ShoutScene
	var i := 0
	var _in: MarginContainer
	func _init(f: ShoutScene, n: int) -> void:
		film = f; i = n
		focus_mode = Control.FOCUS_NONE
		var o: Dictionary = f.page.options[n]
		disabled = not o.ok
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if o.ok else Control.CURSOR_ARROW
		set_meta("k", o.k)
		_in = MarginContainer.new()
		_in.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for s in ["left", "right", "top", "bottom"]: _in.add_theme_constant_override("margin_" + s, 12)
		add_child(_in)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 16)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_in.add_child(hb)
		var slim := f.size.x < 900
		var por := UIKit.Portrait.new(o.k, "", 64 if slim else 84 if f.page.options.size() > 2 else 116)
		por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if o.k != Pillars.NOBODY and not o.has("bare"): hb.add_child(por)
		else: por.free()
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(vb)
		var t := UIKit.title(str(o.t) if str(o.get("t", "")) != "" else "Shout %s" % f.name_of(o.k), 22 if slim else 25 if f.page.options.size() > 2 else 31, UIKit.GOLD if o.ok else UIKit.MUTED)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(t)
		# what each of them did today, or how often each has been shouted when it's the last one
		var n_ := Rivals.wreaths(f.camp, o.k) + (1 if o.k == f.page.earned else 0) if f.page.final and o.k != Pillars.NOBODY else int(f.page.mine if o.k == "menon" else f.page.his) if o.k in ["menon", f.page.who] else 0
		if n_ > 0: vb.add_child(Leaves.new(n_, f.page.final, slim))
		var d := MenScreen.text(o.d, 16 if slim else 18, (UIKit.CREAM if int(o.get("cost", 0)) == 0 else Color("#f0b078")) if o.ok else Color("#f08a78"))
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(d)
		if not o.ok and is_instance_valid(por): por.modulate = Color(0.6, 0.58, 0.56)
		mouse_entered.connect(func() -> void: film.hot(i))
		pressed.connect(func() -> void: film.press(i))
		dress()
	func _process(_d: float) -> void: 
		var h := maxf(_in.get_combined_minimum_size().y, 132.0)
		if h == custom_minimum_size.y: return
		custom_minimum_size.y = h
		film._lay()
	func dress() -> void:
		var on := film._hot == i and not disabled
		var b := UIKit.box(Color("#4a2f1a") if on else Color(UIKit.GLAZE2, 0.97), UIKit.GOLD if on else Color(UIKit.TERRA, 0.8 if not disabled else 0.3), 2 if on else 1, 12, 14)
		for s in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(s, b)

## what earned it: a gold leaf for each, or a wreath when it's the whole war that is being counted
class Leaves extends Control:
	var n := 0
	var whole := false
	var r := 9.0
	func _init(count: int, wreaths: bool, small: bool) -> void:
		n = count; whole = wreaths
		r = 7.0 if small else 9.0
		custom_minimum_size = Vector2(n * r * 2.5, r * 2.4)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in n:
			var c := Vector2((i + 0.5) * r * 2.5, size.y * 0.5)
			if whole: draw_texture_rect(Portraits.wreath(), Rect2(c - Vector2(r, r) * 1.2, Vector2(r, r) * 2.4), false); continue
			leaf(self, c, r, UIKit.GOLD)
	static func leaf(ci: CanvasItem, c: Vector2, l: float, col: Color) -> void:
		var d := Vector2.from_angle(-0.7)
		var s := d.orthogonal()
		ci.draw_colored_polygon(PackedVector2Array([c - d * l, c - d * l * 0.35 + s * l * 0.42, c + d * l * 0.3 + s * l * 0.40, c + d * l * 1.05, c + d * l * 0.3 - s * l * 0.40, c - d * l * 0.35 - s * l * 0.42]), col)
		ci.draw_line(c - d * l * 1.3, c + d * l * 0.6, Color(UIKit.GLAZE, 0.8), 1.4, true)
