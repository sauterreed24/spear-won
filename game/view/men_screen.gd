class_name MenScreen
extends Control
## The people behind the companies: the king's wreath after a victory (pick one company of three), a
## company's record, and what became of everyone at the end of the story.

signal picked(i: int)

var _panel: PanelContainer
var _box: VBoxContainer
var _w := 900.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.97), UIKit.GOLD, 2, 14, 20))
	add_child(_panel)

func _narrow() -> bool: return get_viewport_rect().size.x < 760

## a fresh page: a heading and a scrolling body. Returns the body
func _page(heading: String, width: float) -> VBoxContainer:
	for c in _panel.get_children(): _panel.remove_child(c); c.queue_free()
	_cards = []
	var vs := get_viewport_rect().size
	_w = minf(width, vs.x - 24)
	_panel.custom_minimum_size.x = _w
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_panel.add_child(vb)
	var t := UIKit.title(heading, 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(t)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	sc.add_child(_box)
	return _box

## as tall as what's in it, but never taller than the window. Text wraps only once it has its width, and nobody can say
## how many pictures that takes, so this is worked out again in every one while the page is up
func _process(_d: float) -> void:
	if not is_instance_valid(_box) or _box.is_queued_for_deletion(): return
	for c: Array in _cards: if is_instance_valid(c[0]): c[0].custom_minimum_size.y = ceilf(maxf(c[1].get_combined_minimum_size().y, _foot(c[1])))
	var vs := get_viewport_rect().size
	var sc: Control = _box.get_parent()
	# everything but the body: the heading, the button and the frame
	var rest := _panel.get_combined_minimum_size().y - sc.custom_minimum_size.y
	sc.custom_minimum_size.y = maxf(60.0, minf(_box.get_combined_minimum_size().y, vs.y - 24 - rest))
	_panel.size = Vector2(_w, 0)
	_panel.position = ((vs - _panel.get_combined_minimum_size()) * 0.5).max(Vector2(4, 4))

## where the last line on a card ends, whatever the containers make of it
func _foot(m: Control) -> float:
	var end := 0.0
	for l: Control in m.find_children("*", "Label", true, false): end = maxf(end, l.get_global_rect().end.y - m.get_global_rect().position.y)
	return end + 14.0

var _cards: Array = []       ## [[button, what's in it], ...]: a button doesn't grow with what's put inside it

## a new page is shown once its words have settled
func _fit() -> void:
	_panel.modulate.a = 0.0
	for i in 4:
		if not is_inside_tree(): return
		await get_tree().process_frame
	_panel.modulate.a = 1.0

func _button(text: String, i: int) -> void:
	var vb: VBoxContainer = _panel.get_child(-1)
	var b := UIKit.button(text, func(): picked.emit(i), 20)
	b.custom_minimum_size = Vector2(200, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color", UIKit.GOLD)
	vb.add_child(b)

static func text(s: String, px: int, col := UIKit.CREAM) -> Label:
	var l := UIKit.label(s, px, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## a captain's portrait with his wreaths under it
static func medal(face: String, px: int, wreaths := 0) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(UIKit.Portrait.new(face, "", px))
	if wreaths:
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 0)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(hb)
		for i in mini(wreaths, 5):
			var t := TextureRect.new()
			t.texture = Portraits.wreath()
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.custom_minimum_size = Vector2(20, 20)
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(t)
	return vb

# ------------------------------------------------------------------ the king's wreath

const ASK := ["Somebody won this for me today and it wasn't only you, {H}. Who gets the wreath?", "I have one wreath and a lot of tired men. You were closer than I was, {H}. Who earned it?",
	"I like to put it on the man's head myself. Tell me which one, {H}.", "They're all looking at their feet, {H}. Which of them is being modest?"]

## and once the king is dead
const ASK_DEAD := ["He'd have wanted to do this himself, {H}. Who gets the wreath?", "One wreath and a lot of tired men. Perdiccas says it should be one of his, so I'm asking you, {H}."]

## set before wreath() when the king is dead, today or earlier: Ptolemy asks instead
var king_dead := false

## three companies who did something today. Returns which one gets the wreath
func wreath(noms: Array, ch: int, hero: String) -> int:
	var narrow := _narrow()
	var box := _page("The company's wreath", 1060.0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	box.add_child(hb)
	hb.add_child(medal("ptolemy" if king_dead else "alexander", 72))
	var said := text((ASK_DEAD[ch % ASK_DEAD.size()] if king_dead else ASK[ch % ASK.size()]).replace("{H}", hero), 19)
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(said)
	var g := GridContainer.new()
	g.columns = 1 if narrow else noms.size()
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	box.add_child(g)
	for i in noms.size():
		var n: Dictionary = noms[i]
		var r: Dictionary = n.rec
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal", UIKit.box(Color(UIKit.GLAZE2, 0.95), Color(UIKit.TERRA, 0.7), 1, 10, 14))
		b.pressed.connect(func(): Audio.sfx("level"); picked.emit(i))
		g.add_child(b)
		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for s in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 14)
		b.add_child(m)
		var inner: BoxContainer = HBoxContainer.new() if narrow else VBoxContainer.new()
		inner.add_theme_constant_override("separation", 12 if narrow else 6)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_child(inner)
		var por := medal(Company.face(r), 64 if narrow else 128, r.get("wr", []).size())
		if not narrow: por.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(por)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(vb)
		var rows := [text(Company.title(r), 20, UIKit.GOLD), text(str(r.get("name", DB.unit(r.t).n)), 16, UIKit.MUTED), text(n.t, 18), text(Company.gift_text(n.gift), 17, UIKit.GREEN)]
		rows[0].add_theme_font_override("font", UIKit.title_font)
		for l: Label in rows:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not narrow: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vb.add_child(l)
		var cw := (_w - 40.0 - 12.0 * (g.columns - 1)) / g.columns
		b.custom_minimum_size = Vector2(cw, 0)
		_cards.append([b, m])
	_fit()
	return await picked

## the king puts the wreath on him
func given(n: Dictionary) -> void:
	var box := _page("The company's wreath", 560.0)
	var por := medal(Company.face(n.rec), 150, n.rec.get("wr", []).size())
	por.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(por)
	var said: Array = [["\"I only did what the man next to me did,\" says %s. \"But I'll take it.\"", "%s asks if it's real gold. It is."],
		["%s says thank you and then can't think of anything else.", "\"My mother won't believe this,\" says %s."]][int(n.rec.cap.s) % 2]
	for l in [text(said[int(n.rec.cap.s) / 2 % 2] % n.rec.cap.n, 19), text("%s   %s" % [n.rec.get("name", DB.unit(n.rec.t).n), Company.gift_text(n.gift)], 17, UIKit.GREEN)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	_button("Good", 0)
	_fit()
	await picked

# ------------------------------------------------------------------ a company's record

func record(r: Dictionary) -> void:
	var d := DB.unit(r.t)
	var box := _page(str(r.get("name", d.n)), 640.0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	box.add_child(hb)
	hb.add_child(medal(Company.face(r), 110, r.get("wr", []).size()))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var nat: Dictionary = Company.NATURES[r.cap.nat]
	var cn := text("Captain %s" % Company.title(r), 21)
	cn.add_theme_font_override("font", UIKit.title_font)
	vb.add_child(cn)
	vb.add_child(text("%s. %s" % [nat.n, nat.d], 17, UIKit.GREEN))
	vb.add_child(text("Level %d. %d enemy companies broken since the beach." % [int(r.lvl), int(r.get("kills", 0))], 16, UIKit.MUTED))
	for k in r.get("tr", []): vb.add_child(text("%s. %s" % [DB.trait_def(k).n, DB.trait_def(k).d], 16, UIKit.MUTED))
	var last := -1
	for h: Array in r.get("hist", []):
		if int(h[0]) != last:
			last = int(h[0])
			box.add_child(UIKit.title(str(Campaign.CHAPTERS[last].n), 18, UIKit.TERRA))
		box.add_child(text(h[1], 17))
	if last < 0: box.add_child(text("They haven't fought for you yet.", 17, UIKit.MUTED))
	_button("Back", 0)
	_fit()
	await picked

# ------------------------------------------------------------------ after the war

func farewell(camp: Campaign) -> void:
	var box := _page("The men who came with you", 860.0)
	var fates := Company.fates(camp.data.roster)
	if not King.lives(camp): fates = fates.map(func(t: String) -> String: return t.replace("with the king", "with the army").replace("the king's grooms", "the grooms"))
	for i in camp.data.roster.size():
		var r: Dictionary = camp.data.roster[i]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		box.add_child(hb)
		hb.add_child(medal(Company.face(r), 64, r.get("wr", []).size()))
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.add_theme_constant_override("separation", 0)
		hb.add_child(vb)
		vb.add_child(text(str(r.get("name", DB.unit(r.t).n)), 15, UIKit.MUTED))
		vb.add_child(text("%s %s." % [Company.title(r), fates[i]], 18))
	dead(box, camp)
	_button("Back to the title", 0)
	_fit()
	await picked

## the captains who were killed
static func dead(box: VBoxContainer, camp: Campaign) -> void:
	var list: Array = camp.data.get("dead", [])
	if list.is_empty(): return
	box.add_child(UIKit.title("Captains who were killed", 20, UIKit.TERRA))
	var g := HFlowContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 8)
	box.add_child(g)
	for x: Dictionary in list:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var por := medal(Company.face_of(x, x.t), 40)
		por.modulate = Color(0.62, 0.6, 0.6)
		hb.add_child(por)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		hb.add_child(vb)
		vb.add_child(UIKit.label("%s of %s" % [x.n, x.from], 16))
		vb.add_child(UIKit.label("%s, %s" % [x.of.split(",")[0], str(Campaign.CHAPTERS[int(x.ch)].n).trim_prefix("The ")], 14, UIKit.MUTED))
		g.add_child(hb)
