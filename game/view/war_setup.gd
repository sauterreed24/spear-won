class_name WarSetup
extends Control
## The War for Sicily setup, on one page: the four powers you could lead, the three you could fight, the size of the island
## and the difficulty. A card shows a leader, three of his soldiers and two lines. The rest comes up when the pointer is on it.

signal begin(cfg: Dictionary)
signal back

const DIFFS := [["Recruit", 0.8, "The enemy hits softer and earns less."], ["Veteran", 1.0, "The war as intended."], ["Companion", 1.25, "The enemy hits harder and raises veterans."]]
const SIZES := [["s", "Small", 8], ["m", "Medium", 11], ["l", "Large", 15]]
const HOW := "Every town, army and general you take wears down his will to fight. Bring it low and he asks for terms."
## one thing each power is good at and one it isn't
const LINES := {
	"mac": ["No city. Lands where it likes with six companies.", "Pikes and the Companions."],
	"car": ["The fullest chest and the fastest ships.", "Hired men, who leave when the pay does."],
	"rom": ["Cheap foot that comes back after a rout.", "Hardly any horse."],
	"syr": ["Cheap walls and the best engines.", "Its towns would like to be rid of it."],
}
const PANEL := Vector2(1500, 820)      ## the page at its largest
const LEAST := Vector2(1180, 590)      ## and the smallest window it fits: a browser on a 1366 by 768 laptop has about 640 lines
const EDGE := 14                       ## between the page and the window
const GAP := 16
const PAD := 12                        ## inside a card
const REST := 220.0                    ## the height of everything on the page but the two rows of cards
const MINE_TALL := Vector2(210, 330)   ## the least and the most a card of yours is given, and one of his
const HIS_TALL := Vector2(140, 200)
const LINES_TALL := 44.0
const HOVER_WAIT := 0.3                ## before the rest of what there is to know about a power comes up

var pfac := "mac"
var foe := "car"
var isle := "m"
var diff := 1.0
var officer := "Menon"        ## who leads Macedon when you do
var cards := {}               ## "mine mac", "his car" and so on -> the button
var _panel: PanelContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _more: PanelContainer
var _more_l: RichTextLabel
var _over: Control
var _wait := 0.0

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.94), Color(UIKit.TERRA, 0.7), 1, 14, 18))
	add_child(_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)
	_more = PanelContainer.new()
	_more.add_theme_stylebox_override("panel", UIKit.box(Color("#130d0a", 0.98), Color(UIKit.GOLD, 0.7), 1, 10, 14))
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.visible = false
	_more_l = UIKit.rich(16)
	_more_l.custom_minimum_size.x = 440
	_more.add_child(_more_l)
	add_child(_more)
	get_viewport().size_changed.connect(_layout)
	_layout()

## a phone, or a window too small for the page: one card under another, and it scrolls
func _small() -> bool:
	var vs := get_viewport_rect().size
	return vs.x < LEAST.x or vs.y < LEAST.y

func _layout() -> void:
	var vs := get_viewport_rect().size
	var sz := (vs - Vector2(EDGE, EDGE) * 2).min(PANEL if not _small() else Vector2(760, vs.y))
	_panel.size = sz
	_panel.position = ((vs - sz) * 0.5).floor()
	refresh()

func _process(d: float) -> void:
	if _over == null: return
	if not is_instance_valid(_over): _hush(); return
	_wait += d
	if _wait < HOVER_WAIT and not _more.visible: return
	_more.visible = true
	_more.size = Vector2.ZERO
	# under your own cards and over his, so the one you're asking about can still be seen
	var vs := get_viewport_rect().size
	var r := _over.get_global_rect()
	var h := _more.get_combined_minimum_size()
	var y := r.end.y + 8 if r.end.y + 8 + h.y <= vs.y - 6 else r.position.y - h.y - 8
	_more.position = Vector2(clampf(r.position.x, 6, vs.x - h.x - 6), maxf(6, y)) - global_position

func _hush() -> void:
	_over = null
	_wait = 0.0
	_more.visible = false

## words to come up over a control when the pointer has been on it a moment
func _tell(c: Control, words: String) -> void:
	c.mouse_entered.connect(func() -> void: _hush(); _over = c; _more_l.text = words)
	c.mouse_exited.connect(func() -> void: if _over == c: _hush())

func play_as(k: String) -> void:
	if k == foe: foe = pfac            # you change places with him
	pfac = k
	refresh()

func fight(k: String) -> void:
	foe = k
	refresh()

func refresh() -> void:
	_hush()
	if foe == pfac: foe = "car" if pfac != "car" else "mac"
	cards = {}
	for c in _body.get_children(): c.queue_free()
	var small := _small()
	var inner := _panel.size.x - 36 - (12 if small else 0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	_body.add_child(head)
	head.add_child(UIKit.title("War for Sicily", 36 if not small else 26))
	# what was signed the last time these two fought counts when this war starts, so it stands where the aim does
	var sworn := WarPanel.sworn(Peace.treaty(pfac, foe), pfac)
	var other := waiting(pfac, foe) if sworn.is_empty() else ""
	var how := UIKit.label(other if other != "" else HOW if sworn.is_empty() else "Sworn at the last peace. " + " ".join(sworn), 17, UIKit.MUTED if sworn.is_empty() else UIKit.GOLD)
	how.name = "How"
	how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size.x = 100
	if not small: head.add_child(how)
	else: head.add_child(_gap())
	var bk := UIKit.button("Back", func() -> void: back.emit(), 17)
	bk.custom_minimum_size = Vector2(90, 44)
	bk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(bk)
	if small: _body.add_child(how)
	# the two rows share what height there is
	var room := _panel.size.y - 36 - REST
	var tall := clampf(room * 0.61, MINE_TALL.x, MINE_TALL.y) if not small else 310.0
	_body.add_child(UIKit.title("You lead", 20, UIKit.CREAM))
	var per := 4 if not small else 2 if inner > 560 else 1
	var mine := _grid(per)
	for k: String in War.POWERS: mine.add_child(_card(k, true, Vector2(floorf((inner - GAP * (per - 1)) / per), tall)))
	_body.add_child(UIKit.title("You fight", 20, UIKit.CREAM))
	per = 3 if not small else 1
	tall = clampf(room - tall, HIS_TALL.x, HIS_TALL.y) if not small else 170.0
	var his := _grid(per)
	for k: String in War.POWERS: if k != pfac: his.add_child(_card(k, false, Vector2(floorf((inner - GAP * (per - 1)) / per), tall)))
	if not small:
		var sp := _gap()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_body.add_child(sp)
	_strip(small)

## a peace you signed with somebody else keeps until you fight him again, and does nothing in this war
static func waiting(me: String, him: String) -> String:
	for k: String in War.POWERS:
		if k in [me, him] or Peace.treaty(me, k).is_empty(): continue
		return "What was sworn between you and %s doesn't count against %s. It keeps until you fight %s again." % [War.FAC[k].n, War.FAC[him].n, War.FAC[k].n]
	return ""

func _gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _grid(n: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = n
	for x: String in ["h_separation", "v_separation"]: g.add_theme_constant_override(x, GAP)
	_body.add_child(g)
	return g

## the size of the island, how hard he fights, and the way in
func _strip(small: bool) -> void:
	var row: Container = HFlowContainer.new() if small else HBoxContainer.new()
	for x: String in ["separation"] if not small else ["h_separation", "v_separation"]: row.add_theme_constant_override(x, 8)
	_body.add_child(row)
	row.add_child(_word("The island"))
	for s: Array in SIZES:
		var b := _seg(row, s[1], s[0] == isle, func() -> void: isle = s[0])
		_tell(b, "%d towns%s" % [s[2], {"s": ". The shortest war.", "m": ".", "l": ". The longest war, and the most room to go round him."}[s[0]]])
	if not small: row.add_child(_word("    Difficulty"))
	else: row.add_child(_word("Difficulty"))
	for d: Array in DIFFS:
		var b := _seg(row, d[0], is_equal_approx(float(d[1]), diff), func() -> void: diff = d[1])
		_tell(b, d[2])
	if not small: row.add_child(_gap())
	var go := UIKit.main_button("Begin the war", func() -> void: Audio.sfx("order"); begin.emit({"pfac": pfac, "foe": foe, "size": isle, "diff": diff}), 24)
	go.custom_minimum_size = Vector2(250, 60)
	row.add_child(go)

func _word(t: String) -> Label:
	var l := UIKit.title(t, 18, UIKit.CREAM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _seg(row: Container, text: String, on: bool, cb: Callable) -> Button:
	var b := UIKit.button(text, func() -> void: cb.call(); refresh(), 17)
	b.custom_minimum_size = Vector2(112, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if on:
		b.add_theme_color_override("font_color", UIKit.GOLD)
		b.add_theme_stylebox_override("normal", UIKit.box(Color("#3a2c12"), UIKit.GOLD, 2, 8, 10))
	row.add_child(b)
	return b

## who leads this power: [the portrait, the name]
func _leader(k: String, mine: bool) -> Array:
	if mine and k == "mac": return ["menon", officer]
	return [War.FAC[k].boss, DB.boss(War.FAC[k].boss).n]

func _card(k: String, mine: bool, sz: Vector2) -> Button:
	var F: Dictionary = War.FAC[k]
	var on := k == (pfac if mine else foe)
	var mark := UIKit.GOLD if mine else UIKit.RED
	var cloth := UnitNode.CLOTH[k] as Color
	var b := UIKit.button("", func() -> void: if mine: play_as(k) else: fight(k))
	cards[("mine " if mine else "his ") + k] = b
	var bg := Color("#3a2c12") if on and mine else Color("#3f1b1a") if on else Color(UIKit.GLAZE2, 0.95)
	b.add_theme_stylebox_override("normal", UIKit.box(bg, mark if on else Color(cloth.lightened(0.25), 0.55), 3 if on else 1, 10, 0))
	b.add_theme_stylebox_override("hover", UIKit.box(bg.lightened(0.05), mark, 3 if on else 2, 10, 0))
	b.add_theme_stylebox_override("pressed", UIKit.box(bg.darkened(0.15), mark, 3, 10, 0))
	b.clip_contents = true
	b.custom_minimum_size = sz
	_tell(b, _rest(k))
	var pad := MarginContainer.new()
	for m: String in ["left", "right", "top", "bottom"]: pad.add_theme_constant_override("margin_" + m, PAD)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(pad)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pad.add_child(vb)
	var inner := sz - Vector2(PAD, PAD) * 2
	# who leads it, and from where
	var face := clampf(inner.y * 0.3, 58.0, 86.0) if mine else clampf(inner.y - LINES_TALL - 8, 58.0, 84.0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var who := _leader(k, mine)
	var pic := UIKit.Portrait.new(who[0], who[1], int(face))
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(pic)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", -2)
	hb.add_child(names)
	names.add_child(UIKit.title(F.n, 26 if mine else 24, Color(DB.fac(k).css).lightened(0.3)))
	names.add_child(UIKit.label(who[1] if not mine else "%s, %s" % [who[1], "from the sea" if not War.SEAT.has(k) else "at %s" % War.SEAT[k]], 16, UIKit.MUTED))
	# three of his men: under the leader on your cards, beside him on his
	var men := _men(k, cloth, on)
	if mine:
		men.custom_minimum_size = Vector2(inner.x, inner.y - face - LINES_TALL - 16)
		vb.add_child(men)
	else:
		names.custom_minimum_size.x = 112
		men.custom_minimum_size.y = inner.y - LINES_TALL - 8
		men.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(men)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 1)
	vb.add_child(words)
	var f := UIKit.body_font
	for i in 2:
		# each on one line, in letters a little smaller where the card is narrow
		var px := 17
		while px > 13 and f.get_string_size(LINES[k][i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > inner.x: px -= 1
		words.add_child(UIKit.label(LINES[k][i], px, UIKit.CREAM if i == 0 else UIKit.MUTED))
	if on:
		var tag := UIKit.label("You" if mine else "Your enemy", 16, Color("#1b1411") if mine else Color.WHITE, UIKit.heavy_font)
		tag.add_theme_stylebox_override("normal", UIKit.box(mark if mine else Color("#a82a35"), Color.TRANSPARENT, 0, 6, 5))
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(tag)
		tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if mine else Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, PAD - 2)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ignore(pad)
	return b

## three soldiers of the power (assets/powers, painted by tools/power_pictures.gd) on a wash of its colour
func _men(k: String, cloth: Color, on: bool) -> Control:
	var g := Gradient.new()
	g.set_color(0, Color(cloth, 0.08))
	g.set_color(1, Color(cloth, 0.75 if on else 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 8; gt.height = 64
	var back_t := TextureRect.new()
	back_t.texture = gt
	back_t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var r := TextureRect.new()
	r.texture = load("res://assets/powers/%s.webp" % k)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# they stand on the bottom edge of it, however tall it is
	back_t.resized.connect(func() -> void: r.offset_top = maxf(0.0, back_t.size.y - back_t.size.x * r.texture.get_height() / r.texture.get_width()))
	if not on: r.modulate = Color(0.78, 0.76, 0.74)
	back_t.add_child(r)
	return back_t

## the pointer goes through everything on a card to the card
static func _ignore(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(): if c is Control: _ignore(c)

## everything else about a power: what it does well in green and badly in red, and where it comes from
func _rest(k: String) -> String:
	var F: Dictionary = War.FAC[k]
	var out := ["[color=#eabd45]%s[/color]" % F.motto]
	for x: String in F.plus: out.append("[color=#8fcf6a]+[/color] " + x)
	for x: String in F.minus: out.append("[color=#e0475a]-[/color] " + x)
	if War.SEAT.has(k): out[0] += ". The seat is at %s." % War.SEAT[k]
	out.append("[color=#bfae92]%s[/color]" % F.hist)
	return "\n".join(out)
