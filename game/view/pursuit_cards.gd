class_name PursuitCards
extends Control
## What to do with a broken army: three cards along the foot of the screen, with the field open above them. Each says
## what it pays on one line and what it costs on the next. Pointing at a card shows on the field who or what it's about.
## No page is laid over the field and the camera still moves, since looking is how you decide.

signal picked(i: int)

const GAIN := Color("#eabd45")
const COST := Color("#e5a184")
const ICON := {"ride": "hoof", "camp": "coins", "baggage": "wagon", "go": "envoy"}

var view: BattleView
var list: Array = []
var cards: Array[Button] = []
var _row: HBoxContainer
var _head: VBoxContainer
var _bare: Array = []
var _guard: PressGuard

## [{k, n, gain, cost, foot, ok}]: the words on the three cards
static func words(b: Battle) -> Array:
	if b.mode == "war": return _war_words(b)
	var out := []
	var goers := Pursuit.near_camp(b).size()
	for x: Dictionary in Pursuit.choices(b):
		var o := {"k": x.k, "n": x.n, "ok": x.ok, "gain": "", "cost": "", "foot": ""}
		match str(x.k):
			"ride":
				# the rules work out what can be caught, and it asks for no more than that
				var o2 := Pursuit.offer(b)
				o.gain = o2.gain
				o.cost = "Whoever catches one starts our next battle at %d morale." % Pursuit.BLOWN
				o.foot = o2.foot
			"camp":
				o.gain = "%s drachmae and %d supplies." % [War.dr(Pursuit.CAMP_GOLD), Pursuit.CAMP_SUP.size()]
				o.cost = "Everyone running gets away."
				o.foot = x.why if not x.ok else "One of your companies can get there" if goers == 1 else "%d of your companies can get there" % goers
			"go":
				o.gain = "%s drachmae in ransom. Every enemy army after this starts with %d less morale, up to %d." % [War.dr(Pursuit.RANSOM), Pursuit.MARK, Pursuit.MARKS]
				o.cost = "They all go home."
				var had := int(Pursuit.wake(b.scenario.camp).let_go) if b.scenario else 0
				o.foot = "You haven't let anyone go yet" if had == 0 else "You've let one army go before" if had == 1 else "You've let %d armies go before" % had
		out.append(o)
	return out

## the same three in War, with its prizes
static func _war_words(b: Battle) -> Array:
	var out := []
	var w := b.scenario as War
	var f := WarPursuit.field(b)
	var can := WarPursuit.matches(b)
	var run := WarPursuit.prey(b).size()
	var goers := WarPursuit.near(b).size()
	var lord := ""
	for u in WarPursuit.prey(b): if Fields._lord(u): lord = u.name
	var near_him: bool = can.any(func(x: Array) -> bool: return Fields._lord(x[1]))
	for x: Dictionary in WarPursuit.choices(b):
		var o := {"k": x.k, "n": x.n, "ok": x.ok, "gain": "", "cost": "", "foot": x.why}
		match str(x.k):
			"ride":
				o.gain = "Whoever you strike is gone for good%s." % (", and %s is taken alive if you strike him" % lord if lord != "" else "")
				o.cost = "Those who strike drop to %d morale." % WarPursuit.BLOWN
				if x.ok: o.foot = "You can reach %d of the %d running%s" % [can.size(), run, ". %s is one of them" % lord if near_him else ""]
			"baggage":
				o.gain = "%s drachmae and one of their officers." % War.dr(WarPursuit.BAGGAGE)
				o.cost = "Everyone running gets home."
				if x.ok: o.foot = "One of your companies can get there" if goers == 1 else "%d of your companies can get there" % goers
			"go":
				o.gain = "%s drachmae in ransom, and %d goodwill in every free town." % [War.dr(WarPursuit.LET_GO), WarPursuit.GOODWILL]
				o.cost = "Everyone running gets home."
				o.foot = "They'll be in order again in %d turns" % (Fields.RALLY_ROME if w.fac_of(f.broke) == "rom" else Fields.RALLY) if w.towns_of(f.broke).size() else "They have no town left to run to"
		out.append(o)
	return out

## puts the three up and gives back the key of the one picked. A bot takes the first that is open
static func ask(v: BattleView) -> String:
	# who can catch whom, then what the cards say, then the cards: a picture for each
	if DisplayServer.get_name() != "headless":
		PursuitView._matches(v.b)
		await v.get_tree().process_frame
		PursuitView._near(v.b)
		await v.get_tree().process_frame
	var l := words(v.b)
	if DisplayServer.get_name() != "headless": await v.get_tree().process_frame
	if v.b.mode == "war" and not v.hud.auto: PursuitView.look(v)
	if v.hud.auto: return l.filter(func(x: Dictionary) -> bool: return x.ok)[0].k
	var c := PursuitCards.new()
	c.view = v
	c.list = l
	v.hud.add_child(c)
	var i: int = await c.picked
	c.close()
	return l[i].k

## how long there is. When this was all that kept him from signing, that is said too
static func use_it(b: Battle) -> String:
	if b.mode != "war": return "You have one turn to use it"
	return "One free turn, and then they'll sign a peace" if Will.of(b.scenario as War, "B") == 0 else "You have one free turn to use it"

func _ready() -> void:
	name = "PursuitCards"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var h := view.hud
	if h._clear_tw: h._clear_tw.kill()       # they were on their way back from the last blow
	# out of sight, and out of the pointer's way: a panel nobody can see mustn't swallow a click
	var war := view.b.mode == "war"
	var away: Array[Control] = [h.card, h.actp, h.ord, h.roll, h.tip, h.forecast, h.chron, h.warn]
	if war:
		for x: Control in [view.war_ui, view.fields, view.prompts]: if x: away.append(x)
	for x: Control in away:
		_bare.append([x, 1.0])
		x.modulate.a = 0.0
		_hush(x)
	# the chronicle would open behind the cards, where nobody could read it
	_log_was = h.log_btn.disabled
	h.log_btn.disabled = true
	h.hover_tip("")
	h.turn_l.text = _over() if war else "The battle is won"
	h.obj_l.text = ""
	_head = VBoxContainer.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 0)
	add_child(_head)
	for x: Array in _heads():
		var l := UIKit.title(x[0], x[1], x[2]) if x[1] > 20 else UIKit.label(x[0], x[1], x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 8)
		_head.add_child(l)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 14)
	add_child(_row)
	for i in list.size(): _row.add_child(_card(i))
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, PressGuard.UP)
	_guard = PressGuard.new()
	add_child(_guard)
	_guard.begin()

func _over() -> String: return "The pursuit"
func _heads() -> Array: return [["Their army is broken", 32, UIKit.GOLD], [use_it(view.b), 18, UIKit.CREAM]]
func _icon(k: String) -> String: return ICON[k]
func _face(x: Dictionary) -> Control: return Icons.rect(_icon(x.k), 42, UIKit.GOLD if x.ok else UIKit.MUTED)
func _about(k: String) -> void: PursuitView.point_out(view, k)

var _log_was := false
var _quiet: Array = []           ## [panel or button, how it took the pointer before]

func _hush(c: Control) -> void:
	_quiet.append([c, c.mouse_filter])
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in c.get_children(): if x is Control: _hush(x)

func _card(i: int) -> Button:
	var x: Dictionary = list[i]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not x.ok
	b.clip_contents = false
	for st: Array in [["normal", Color(UIKit.GLAZE, 0.94), Color(UIKit.GOLD, 0.65), 2], ["hover", Color("#3a2013", 0.97), UIKit.GOLD, 3], ["pressed", Color("#4a2a18", 0.97), Color.WHITE, 3], ["disabled", Color(UIKit.GLAZE, 0.8), Color(UIKit.MUTED, 0.3), 1]]:
		b.add_theme_stylebox_override(st[0], UIKit.box(st[1], st[2], st[3], 12, 16))
	var m := MarginContainer.new()
	m.name = "In"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: String in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + s, 16)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 7)
	m.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	top.add_child(_face(x))
	var t := UIKit.title(x.n, 25, UIKit.CREAM if x.ok else UIKit.MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var no := UIKit.label(str(i + 1), 15, UIKit.MUTED)
	no.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(no)
	if x.get("say", "") != "":
		var q := UIKit.label(x.say, 17, UIKit.CREAM)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(q)
	for line: Array in [[x.gain, 17, GAIN], [x.cost, 17, COST], [x.foot, 15, UIKit.CREAM]]:
		if line[0] == "" and x.has("say"): continue
		var l := UIKit.label(line[0], line[1], line[2] if x.ok or line[0] == x.foot else Color(UIKit.MUTED, 0.7))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		if line[0] == x.cost:
			var gap := Control.new()
			gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(gap)
	b.mouse_entered.connect(func() -> void: if x.ok: _about(str(x.k)))
	b.mouse_exited.connect(func() -> void: _about(""))
	b.pressed.connect(func() -> void: if _guard.meant() and (_moved or view.touch): pick(i))
	cards.append(b)
	return b

## A mouse that was being clicked to hurry the film along lies where a card comes up, and goes on being clicked. So a
## click counts only once the pointer has been moved since the cards were fully up. A finger is always put somewhere on purpose
const STIR := 4.0                ## points it has to have gone
var _moved := false
var _stirred := 0.0
var _born := Time.get_ticks_msec()

func _input(ev: InputEvent) -> void:
	if _moved or not ev is InputEventMouseMotion or Time.get_ticks_msec() - _born < PressGuard.UP * 1000.0: return
	_stirred += (ev as InputEventMouseMotion).relative.length()
	_moved = _stirred >= STIR

func pick(i: int) -> void:
	if i < 0 or i >= list.size() or not list[i].ok or is_queued_for_deletion(): return
	Audio.sfx("order")
	picked.emit(i)

func close() -> void:
	_about("")
	for x: Array in _bare: if is_instance_valid(x[0]): (x[0] as Control).modulate.a = x[1]
	_bare.clear()
	for x: Array in _quiet: if is_instance_valid(x[0]): (x[0] as Control).mouse_filter = x[1]
	_quiet.clear()
	view.hud.log_btn.disabled = _log_was
	queue_free()

func _process(_d: float) -> void:
	_place()

## side by side; on a phone held upright they stand one over another
func _place() -> void:
	var vs := get_viewport_rect().size
	size = vs
	var slim := vs.x < 760
	var n := cards.size()
	var w := minf(400.0, (vs.x - 40.0 - 14.0 * (n - 1)) / n) if not slim else vs.x - 24.0
	var tall := 0.0
	for b in cards:
		var m := b.get_node("In") as MarginContainer
		m.size.x = w
		m.custom_minimum_size.x = w
		tall = maxf(tall, m.get_combined_minimum_size().y)
	for b in cards:
		b.custom_minimum_size = Vector2(w, tall)
		(b.get_node("In") as Control).size = Vector2(w, tall)
	_row.size = Vector2.ZERO
	var rs := Vector2(w * n + 14.0 * (n - 1), tall)
	if slim:
		for i in n: cards[i].position = Vector2(0, i * (tall + 8.0))
		rs = Vector2(w, tall * n + 8.0 * (n - 1))
	_row.position = Vector2((vs.x - rs.x) * 0.5, vs.y - rs.y - 18.0)
	_head.size = Vector2(vs.x, 0)
	_head.position = Vector2(0, _row.position.y - _head.get_combined_minimum_size().y - 10.0)

func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.is_pressed() and not ev.is_echo()): return
	var i: int = {KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_KP_4: 3, KEY_KP_1: 0, KEY_KP_2: 1, KEY_KP_3: 2}.get((ev as InputEventKey).keycode, -1)
	if i < 0: return
	_guard.pressed()
	get_viewport().set_input_as_handled()
	if _guard.meant(): pick(i)
