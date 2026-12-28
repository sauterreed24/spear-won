class_name CoinTable
extends PanelContainer
## Ptolemy's folding table, at the edge of the camp. Seven silver obols on the lid of his writing case, one for each
## charge the doctor thinks the king has left, a clay cup, and the coin from Babylon on a scrap of purple. After a
## battle in which the king charged, Ptolemy's hand drops one in the cup. Point at it for the number and what he says.
## Campaign.data.king.seen is how many of the king's charges the player has watched him count.

const K := Portraits.K
const T := Portraits.T
const T2 := Portraits.T2
const W := Portraits.W
const WOOD := "#4a2a19"
const SIZE := Vector2(344, 150)
const NUMBERS := ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven"]
const LINES := [
	"None. The coin on the cloth is the one from Babylon, and I'd like to keep it.",
	"One. Don't ask him for it, {H}. He'd say yes.",
	"Two. I asked him to ride at the back. He wanted to know what he'd see from there.",
	"Three. His hands shook at supper, so I talked about Tyre until he'd finished.",
	"Four. He's asked me to keep the coins somewhere else. I've said no.",
	"Five. He was grey for an hour afterwards and blamed the wine. He hadn't had any.",
	"Six. He says he feels twenty years old. He sat down to say it.",
	"The doctor thinks he has seven charges left in him. I've put out seven coins so nobody loses track.",
]
const DEAD_LINE := "There's nothing left to count. I put his coin back where I found it."

var camp: Campaign
var left := 7                       ## how many lie on the lid just now
var alive := true
var busy := false                   ## the hand is at work
var _pic: Picture
var _head: Label
var _line: Label
var _words: VBoxContainer
var _until := 0                     ## the words stay up until then, for a finger that can't hover

static func due(c: Campaign) -> bool:
	var k := King.of(c)
	return bool(k.alive) and k.spent.size() > int(k.get("seen", 0))

static func line(n: int, living: bool, hero: String) -> String:
	var out: String = LINES[clampi(n, 0, 7)] if living else DEAD_LINE
	var story: Script = Story
	if story.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "coin_line"):
		var s := str(story.call("coin_line", n, living))
		if s != "": out = s
	return out.replace("{H}", hero)

func _init(c: Campaign) -> void:
	camp = c
	var k := King.of(c)
	alive = k.alive
	left = clampi(int(k.charges) + (k.spent.size() - int(k.get("seen", 0)) if due(c) else 0), 0, King.CHARGES) if alive else 0

func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.9), Color(UIKit.TERRA, 0.5), 1, 10, 10))
	mouse_filter = Control.MOUSE_FILTER_STOP
	_pic = Picture.new(self)
	add_child(_pic)
	_words = VBoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_constant_override("separation", 0)
	_words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_head = UIKit.label("", 16, UIKit.GOLD, UIKit.bold_font)
	_line = UIKit.label("", 15, UIKit.CREAM)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size.x = 10
	for l: Label in [_head, _line]: l.mouse_filter = Control.MOUSE_FILTER_IGNORE; _words.add_child(l)
	add_child(_words)
	mouse_entered.connect(_say)
	mouse_exited.connect(func(): if Time.get_ticks_msec() >= _until: _rest())
	_rest()
	if due(camp): _count.call_deferred()
	elif not alive or not King.of(camp).has("seen"): King.of(camp).seen = King.of(camp).spent.size()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_say(6.0)

func _process(_d: float) -> void:
	if _until > 0 and Time.get_ticks_msec() >= _until:
		_until = 0
		if not get_global_rect().has_point(get_global_mouse_position()): _rest()

func _rest() -> void:
	_head.text = _count_words()
	_head.add_theme_color_override("font_color", UIKit.MUTED)
	_line.visible = false

func _count_words() -> String:
	return "The king is dead" if not alive else "%s charge%s left in the king" % [NUMBERS[left], "" if left == 1 else "s"]

## the number, and what Ptolemy has to say about it
func _say(secs := 0.0) -> void:
	if busy: return
	if secs > 0: _until = Time.get_ticks_msec() + int(secs * 1000)
	_head.text = _count_words()
	_head.add_theme_color_override("font_color", UIKit.GOLD)
	_line.text = _fall() + line(left, alive, str(camp.data.name))
	_line.visible = true

## where some of them went, on the evening after he was struck down
func _fall() -> String:
	var n := Tale.struck(camp)
	return "" if n == 0 or not alive else "They carried him off %s, and that took %s. " % [Rivals.PLACES[int(camp.data.ch) - 1], Company._num(n)]

## his hand comes down, picks up the last coin of the row, carries it across and lets it go
func _count() -> void:
	busy = true
	var k := King.of(camp)
	var times: int = k.spent.size() - int(k.get("seen", 0))
	k.seen = k.spent.size()
	camp.save()
	await get_tree().create_timer(1.1).timeout
	for i in times:
		if left <= 0: break
		await _pic.take(left - 1)
	busy = false
	_say(9.0)

# ------------------------------------------------------------------ the picture

## drawn like the portraits: red figure on black glaze, made from SVG once
class Picture extends Control:
	const CUP := Vector2(309, 84)
	var t: CoinTable
	var hand := Vector2.INF         ## where his finger and thumb meet, or INF when he isn't there
	var held := false
	var fall := Vector2.INF         ## a coin on its way down into the cup
	var gone := -1                  ## the one he has just lifted off the lid
	static var _tex := {}

	func _init(table: CoinTable) -> void:
		t = table
		custom_minimum_size = SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		clip_contents = true
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	static func tex(key: String, box: Rect2, body: String) -> Texture2D:
		if _tex.has(key): return _tex[key]
		var img := Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s %s %s %s" width="%s" height="%s">%s</svg>' % [
			box.position.x, box.position.y, box.size.x, box.size.y, box.size.x, box.size.y, body], 2.0)
		img.generate_mipmaps()
		_tex[key] = ImageTexture.create_from_image(img)
		return _tex[key]

	static func spot(i: int) -> Vector2: return Vector2(103.0 + i * 24.2, 107.0)

	func take(i: int) -> void:
		var above := spot(i) + Vector2(30, -120)
		var tw := create_tween()
		var to := func(p: Vector2, secs: float) -> void:
			tw.tween_method(func(v: Vector2): hand = v; queue_redraw(), above if not tw.has_meta("at") else tw.get_meta("at"), p, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.set_meta("at", p)
		to.call(spot(i) + Vector2(1, -2), 0.85)
		tw.tween_interval(0.22)
		tw.tween_callback(func(): held = true; gone = i; queue_redraw())
		to.call(spot(i) + Vector2(3, -26), 0.4)
		to.call(CUP + Vector2(0, -34), 0.75)
		tw.tween_interval(0.35)
		tw.tween_callback(func(): held = false)
		tw.tween_method(func(v: float): fall = CUP + Vector2(0, -34 + 34 * v * v); queue_redraw(), 0.0, 1.0, 0.13)
		tw.tween_callback(func(): fall = Vector2.INF; gone = -1; t.left -= 1; t._head.text = t._count_words(); Audio.sfx("coin_cup", Vector3.INF, 2.0); queue_redraw())
		tw.tween_interval(0.3)
		to.call(CUP + Vector2(24, -140), 0.8)
		await tw.finished
		hand = Vector2.INF
		queue_redraw()

	func _put(x: Texture2D, at: Rect2) -> void: draw_texture_rect(x, at, false)

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, SIZE)
		_put(tex("table", all, _table()), all)
		_put(tex("case" if t.alive else "shut", all, _case(t.alive)), all)
		var c := Rect2(-13, -9, 26, 19)
		if t.alive:
			var dark := tex("dark", c, _coin("#7d7058", "#3f3524", true))
			_put(dark, Rect2(Vector2(43, 108) + c.position * 1.12, c.size * 1.12))
		var coin := tex("coin", c, _coin("#f1ead8", "#8f8468", false))
		for i in t.left: if i != gone: _put(coin, Rect2(spot(i) + c.position, c.size))
		var n: int = King.CHARGES - t.left if t.alive else King.CHARGES
		var lip := Rect2(CUP - Vector2(30, 24), Vector2(60, 24))
		_put(tex("mouth", all, _mouth()), all)
		# what is in it: nothing to see until it's half full, then they show over the rim
		for i in n:
			var p: Vector2 = CUP + [Vector2(-7, 4), Vector2(8, 4), Vector2(0, 2), Vector2(-9, -1), Vector2(9, -1), Vector2(-1, -4), Vector2(2, -8)][i]
			_put(coin, Rect2(p + c.position * 0.92, c.size * 0.92))
		if fall != Vector2.INF: _put(coin, Rect2(fall + c.position, c.size))
		_put(tex("cup", all, _cup()), all)
		if hand != Vector2.INF:
			if held: _put(tex("edge", c, _on_edge()), Rect2(hand + Vector2(0, 5) + c.position, c.size))
			var h := Rect2(-26, -150, 176, 160)
			_put(tex("hand", h, _hand()), Rect2(hand + h.position, h.size))

	static func _p(d: String, fill: String, line := K, w := 1.6) -> String:
		return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % [d, fill, line, w]

	static func _coin(face: String, edge: String, worn: bool) -> String:
		var s := '<ellipse cx="0" cy="2.2" rx="11" ry="6.8" fill="%s" stroke="%s" stroke-width="1"/>' % [edge, K]
		s += '<ellipse cx="0" cy="0" rx="11" ry="6.8" fill="%s" stroke="%s" stroke-width="1"/>' % [face, K]
		if worn: return s + _p("M -4 2.5 C -5 -1 -2 -4 2 -3 M 3 0 L 4.5 1.5", "none", edge, 1.0)
		# a head on it, as small as they made them
		return s + _p("M -3.6 3.4 C -5.2 0.5 -4 -3.6 0 -3.8 C 2.6 -3.9 3.2 -2.2 3.2 -1 L 4.4 0.6 L 3 1 C 3.2 2.4 2.2 2.8 0.8 2.8 L 0.8 3.8 Z", edge, edge, 0.4)

	static func _on_edge() -> String:
		return '<ellipse cx="0" cy="0" rx="8.6" ry="8" fill="#f1ead8" stroke="%s" stroke-width="1"/><ellipse cx="0" cy="0" rx="6" ry="5.6" fill="none" stroke="#8f8468" stroke-width="0.9"/>' % K

	static func _table() -> String:
		var s := ""
		for x: float in [66.0, 278.0]:             # the legs that fold
			s += _p("M %s 132 L %s 154 L %s 154 L %s 132 Z" % [x - 30, x + 20, x + 30, x - 18], T2)
			s += _p("M %s 132 L %s 154 L %s 154 L %s 132 Z" % [x + 18, x - 30, x - 20, x + 30], T)
		s += _p("M 22 82 L 322 82 L 342 126 L 2 126 Z", T)
		s += _p("M 2 126 L 342 126 L 342 134 L 2 134 Z", T2)
		s += _p("M 24.5 85 L 319.5 85 M 8 122.5 L 336 122.5", "none", K, 0.9)
		for i in 28: s += '<circle cx="%s" cy="130" r="1.3" fill="%s"/>' % [8 + i * 12.15, K]
		# the scrap of purple
		s += _p("M 16 100 C 24 94 36 97 46 94 C 56 92 64 95 71 98 C 69 104 74 110 77 116 C 66 121 54 117 42 120 C 30 122 18 121 9 117 C 12 111 12 106 16 100 Z", "#5d2f86")
		s += _p("M 19 103 C 26 100 31 102 36 99 M 62 98 C 63 104 67 108 68 114 M 14 115 C 22 117 28 114 33 117 M 52 97 C 56 98 58 97 60 99", "none", "#2c1445", 1.1)
		return s

	static func _case(open: bool) -> String:
		var s := ""
		if open:
			# the box behind, with his rolls and a reed pen in it, and the lid laid flat in front
			s += _p("M 108 74 L 206 71 C 211 73 211 84 206 86 L 108 88 Z", W, K, 1.4)
			s += _p("M 108 74 C 102 75 102 87 108 88 C 114 87 114 75 108 74 M 108 78 C 106 79 106 84 108 84.5", "none", K, 1.2)
			s += _p("M 146 72.8 L 146 87 M 152 72.6 L 152 87", "none", "#7c2a1f", 2.0)
			s += _p("M 236 84 L 247 60 L 250 61 L 240 86 Z", "#c9a15a", K, 1.1)
			s += _p("M 98 82 L 252 82 L 254 95 L 96 95 Z", WOOD, K, 1.8)
			s += _p("M 101 85 L 249 85 M 100 92 L 250 92", "none", T, 0.9)
			s += _p("M 94 96 L 256 96 L 266 119 L 84 119 Z", WOOD, K, 1.8)
			s += _p("M 97 98.5 L 253 98.5 L 261.5 116.5 L 88.5 116.5 Z", "none", T, 0.9)
			return s
		s += _p("M 98 78 L 252 78 L 262 98 L 88 98 Z", WOOD, K, 1.8)
		s += _p("M 88 98 L 262 98 L 262 119 L 88 119 Z", "#371d11", K, 1.8)
		s += _p("M 101 81 L 249 81 L 256 95.5 L 94 95.5 Z M 92 102 L 258 102 M 92 115 L 258 115", "none", T, 0.9)
		for x: float in [128.0, 214.0]: s += _p("M %s 78 L %s 78 L %s 98 L %s 119 L %s 119 L %s 98 Z" % [x, x + 7, x + 7.5, x + 7.5, x - 0.5, x - 0.5], T2, K, 1.1)
		# tied, and sealed
		s += _p("M 128 88 C 150 92 192 92 214 88", "none", W, 1.6)
		s += '<circle cx="171" cy="92" r="6" fill="#7c2a1f" stroke="%s" stroke-width="1.2"/>' % K
		return s

	static func _mouth() -> String:
		return '<ellipse cx="309" cy="84" rx="23" ry="7.5" fill="%s" stroke="%s" stroke-width="1.6"/>' % [K, K]

	static func _cup() -> String:
		var s := _p("M 286 84 C 287 101 295 111 299 114 L 296 120 C 304 122.5 314 122.5 322 120 L 319 114 C 323 111 331 101 332 84 C 328 90.5 318 92 309 92 C 300 92 290 90.5 286 84 Z", "#dd9560")
		s += _p("M 288.5 95 C 296 100 322 100 329.5 95 M 299 114 C 304 116 314 116 319 114", "none", K, 1.1)
		s += _p("M 322 98 C 320 105 317 109 315 111", "none", T2, 2.4)
		return s

	## his right hand, coming down from the right: finger and thumb together, the others folded away
	static func _hand() -> String:
		var s := ""
		# the arm and the sleeve
		s += _p("M 34 -62 L 96 -128 L 128 -100 L 56 -42 Z", T)
		s += _p("M 66 -98 C 80 -100 92 -84 92 -70 L 150 -96 L 150 -150 L 104 -150 Z", "#5d2f86")
		s += _p("M 66 -98 C 80 -100 92 -84 92 -70", "none", "#eabd45", 3.0)
		s += _p("M 82 -103 C 96 -108 120 -124 138 -144 M 92 -88 C 112 -96 132 -106 148 -118 M 96 -76 C 114 -84 134 -90 148 -100", "none", "#2c1445", 1.2)
		# folded fingers, behind
		s += _p("M 20 -34 C 16 -26 19 -17 26 -17 C 33 -17 36 -25 36 -32 Z", T2)
		s += _p("M 30 -36 C 27 -27 30 -20 37 -21 C 44 -22 46 -30 45 -37 Z", T2)
		s += _p("M 40 -40 C 38 -31 42 -26 48 -28 C 54 -31 55 -38 53 -44 Z", T2)
		# back of the hand running down into the first finger
		s += _p("M 58 -40 C 52 -34 40 -30 28 -33 C 20 -34 13 -31 9 -24 C 6 -17 4 -8 1 0 C -1.5 4.5 -7 4 -7.5 -1 C -8.5 -14 -8 -26 -2 -37 C 6 -52 20 -60 36 -64 Z", T)
		# the thumb across in front
		s += _p("M 32 -35 C 26 -28 20 -22 15 -14 C 12 -8 9 -2 6 2.5 C 3 6 -1 4 0 -1 C 1.5 -9 4 -18 10 -26 C 14 -32 20 -37 27 -40", T)
		# nails and creases
		s += _p("M -6.6 -2 C -5.5 -5.5 -3.5 -6 -2.4 -5 M 2 1.6 C 3 -1.6 5 -3 6.6 -2.6", "none", K, 1.0)
		s += _p("M -6.5 -20 C -4.5 -19 -2.5 -19.5 -1.5 -21 M 2 -40 C 5 -39 8 -41 9 -44 M 40 -58 C 44 -54 47 -50 48 -46", "none", K, 1.0)
		return s
