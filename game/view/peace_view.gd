class_name PeaceView
extends Control
## Two men and a lamp, drawn like the opening. The peace table is here and so is supper with a captured officer: who sits on
## the left is you, and Sicily lies between them.
##
## Every pebble in the pile is five points of the fight that has gone out of the man who lost. What you ask for takes its
## pebbles with it, so nobody has to add anything up. A town you take changes colour on the map.
##
##   var said := await PeaceView.sit(host, w, "herald")      # {k: "sign" / "refuse" / "accept" / "fight on" / "where" / "next", terms: {}}
## Modes: "herald" (he asks, you sign or send him home), "win" (the war is won, you write the terms), "ask" (you asked, these
## are his terms), "lost" (he has written them), "supper". The rules are called by whoever opened it.

signal answered(k: String)

const FULL := Vector2(1366, 700)       ## the picture is planned at this size, and made larger or smaller to fit
const TABLE := 494.0                   ## the edge of the table
const MAP := Rect2(394, 104, 578, 362)
const STONE := 5                       ## what one pebble is worth. Every price is a round number of them
const MEN := {
	"alexander": {"hair": "king", "dress": "chiton", "band": "#efe2c6", "lined": 1},
	"menon": {"hair": "short", "beard": 1, "dress": "linen"},
	"hamilcar": {"hair": "curls", "beard": 3, "dress": "cloak", "cloak": "#6a2a4c", "band": "#eabd45", "heavy": 1},
	"postumius": {"hair": "short", "beard": 0, "dress": "cloak", "cloak": "#8a3524", "lined": 1},
	"sosistratus": {"hair": "curls", "beard": 2, "dress": "cloak", "cloak": "#1f5666", "band": "#efe2c6", "grey": 1},
	"ptolemy": {"hair": "curls", "beard": 1, "dress": "linen", "cloak": "#6a2a4c"},
}
## the officers who are asked to supper, by their power
const GUESTS := {"car": {"hair": "curls", "beard": 2, "dress": "linen"}, "rom": {"hair": "short", "beard": 0, "dress": "linen"},
	"syr": {"hair": "curls", "beard": 1, "dress": "chiton"}, "mac": {"hair": "long", "beard": 0, "dress": "linen"}}
const SEALS := {"tribute": "coins", "hostages": "c_hero", "oath": "scroll"}
const FREE := Color("#4b3d31")

var w: War
var mode := "herald"
var terms := {"towns": [], "tribute": false, "hostages": false, "oath": false}
var lit: Array = []                    ## at supper: the towns he has told you about
var _k := 1.0                          ## how large a point of the picture is on the screen
var _off := Vector2.ZERO
var _stage: Control
var _map: IslandMap
var _pile: Pebbles
var _seals := {}
var _hint: Label
var _said: Label
var _row: HBoxContainer
var _held: Array = []                  ## his captains, to keep or hand back
var _men: Array = []                   ## [mine, his], each {all, neck, jaw, eye}
var _flame: Node2D
var _glow: TextureRect
var _guard: PressGuard
var _t := 0.0
var _talk := 0.0                       ## seconds of talking left
var _who := 1                          ## and who is doing it, 0 or 1
var _done := false

## the whole thing: up, answered, down again. The one who opened it does what was decided
static func sit(host: Node, war: War, what: String) -> Dictionary:
	var v := PeaceView.new()
	v.w = war
	v.mode = what
	host.add_child(v)
	var k: String = await v.answered
	var out := {"k": k, "terms": v.terms}
	return out

# ------------------------------------------------------------------ who comes to see you

## is there somebody here to be seen before the turn goes on
static func waiting(b: Battle) -> bool:
	if b.mode != "war" or b.over or b.phase != "player": return false
	var war := b.scenario as War
	return Peace.offers(war) or str(war.state.officer) != "" and not Pursuit.on(b)

## his herald, and then the officer your men brought in. The bot has answered for itself
static func callers(v: BattleView) -> void:
	var war := v.b.scenario as War
	if v.hud.auto or v.b.auto or not waiting(v.b): return
	v._autosave()             # closing the game here loses neither of them
	await v._let_finish(5.0)
	if not v.is_inside_tree(): return
	if Peace.offers(war):
		var said := await _over(v, "herald")
		if said.k == "sign": Peace.sign(war, "A", said.terms)
		else: Peace.refuse(war)
		await v.play(v.b.take_events())
	if not v.is_inside_tree() or not waiting(v.b): return
	await _supper(v, war)
	await v.play(v.b.take_events())

## up over the field, with the panels put away
static func _over(v: BattleView, what: String) -> Dictionary:
	v.hud.hover_tip("")
	# what ended the war is read before the table covers it
	var t0 := Time.get_ticks_msec()
	while what in ["win", "lost"] and v.hud.bannering() and Time.get_ticks_msec() - t0 < 2500:
		await v.get_tree().process_frame
		if not is_instance_valid(v) or not v.is_inside_tree(): return {"k": "accept" if what == "lost" else "sign", "terms": {}}
	var t := PeaceView.new()
	t.w = v.b.scenario as War
	t.mode = what
	v.hud.modal = t
	v.hud.get_parent().add_child(t)
	var k: String = await t.answered
	if is_instance_valid(v) and v.hud.modal == t: v.hud.modal = null
	return {"k": k, "terms": t.terms}

## you go to him. True when it was signed
static func beg(v: BattleView) -> void:
	var war := v.b.scenario as War
	if Peace.can_ask(war) != "" or v.busy: return
	v.busy = true
	var said := await _over(v, "ask")
	if said.k == "accept": Peace.ask(war)
	await v.play(v.b.take_events())
	v.busy = false
	v._refresh()

static func _supper(v: BattleView, war: War) -> void:
	v.hud.hover_tip("")
	var t := PeaceView.new()
	t.w = war
	t.mode = "supper"
	v.hud.modal = t
	v.hud.get_parent().add_child(t)
	var k: String = await t.answered
	# his name goes from the table's list of guests once he has answered, so what he says is asked for first
	var got := Scheme.ask(war, k)
	if got.is_empty():      # nothing left to ask him about
		war.state.officer = ""
		if is_instance_valid(v) and v.hud.modal == t: v.hud.modal = null
		if is_instance_valid(t): t.queue_free()
		return
	if k == "where": t.told(WarTalk.line(war, "where", {"towns": got.names}).t, got.targets)
	else: t.told(WarTalk.line(war, "next", {"kind": got.kind}).t, [])
	await t.answered
	if is_instance_valid(v) and v.hud.modal == t: v.hud.modal = null

## (with him a prisoner it is his second who comes)
static func his_name(war: War) -> String: return war.leader("B")
static func power(war: War) -> String: return War.FAC[war.state.foe].n

## a press is meant for this page once the page has been up for a moment. After that you can be as quick as you like about it
var _awake := false
func meant() -> bool:
	if not _awake: _awake = _guard.meant()
	return _awake

func mine() -> bool: return mode in ["herald", "win"]

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0
	_guard = PressGuard.new()
	add_child(_guard)
	_guard.begin()
	if mine():
		# what you're already sitting in is ticked for you, the best first, as far as it goes: left off, it would go back to him
		for t: Dictionary in Peace.towns(w, "A"):
			if t.side == "A" and _stones("town", t) <= left(): terms.towns.append(War._i(t.i))
	elif mode == "ask": terms = Peace.his_terms(w)
	elif mode == "lost": terms = w.state.peace.terms.duplicate(true)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	resized.connect(_again)
	await _make()

## the window has another size, so it is all laid out afresh
func _again() -> void:
	if _done or not is_inside_tree() or _stage == null: return
	_stage.queue_free()
	_stage = null
	await _make()

func p(x: float, y: float) -> Vector2: return _off + Vector2(x, y) * _k
func _px(n: float) -> int: return maxi(13, roundi(n * _k))

## it is drawn a piece at a time, so no single picture is long about it
func _make() -> void:
	_k = minf(size.x / FULL.x, size.y / FULL.y)
	if _k <= 0.0: _k = 1.0
	_off = Vector2((size.x - FULL.x * _k) * 0.5, maxf(0.0, (size.y - FULL.y * _k) * 0.4))
	var st := Control.new()
	st.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = st
	add_child(st)
	_men = []; _seals = {}
	var bg := ColorRect.new()
	bg.color = Color("#140d0a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(bg)
	_glow = TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.62, 0.28, 0.42), Color(0.8, 0.35, 0.12, 0.14), Color(0.5, 0.2, 0.05, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128; gt.height = 128
	_glow.texture = gt
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.size = Vector2(1100, 900) * _k
	_glow.position = p(_lamp_x(), TABLE - 128) - _glow.size * 0.5
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.add_child(_glow)
	_words()
	for step: Callable in [_make_map, _make_man.bind(0), _make_man.bind(1), _make_table, _make_terms]:
		await get_tree().process_frame
		if not is_inside_tree() or _stage != st or _done: return
		step.call()
	refresh()

func _lamp_x() -> float: return 470.0

func _ink(parent: Node, f: Callable, at: Vector2, sz: float) -> VaseInk.Art2:
	var k := VaseInk.new(1.0 / (sz * _k))
	f.call(k)
	var a := k.art()
	parent.add_child(a)
	a.position = at
	a.scale = Vector2(sz, sz) * _k
	return a

# ------------------------------------------------------------------ who sits here

func _left_man() -> Dictionary:
	if w.state.pfac == "mac": return MEN.alexander
	return MEN.get(w.state.lead, MEN.menon)

func _right_man() -> Dictionary:
	return GUESTS[w.state.foe] if mode == "supper" or WarTalk.away(w) else MEN.get(War.FAC[w.state.foe].boss, MEN.menon)

## a man in pieces, so he can talk and look about
func _make_man(side: int) -> void:
	var m := _left_man() if side == 0 else _right_man()
	var sz := 1.48
	var all := Node2D.new()
	_stage.add_child(all)
	_stage.move_child(all, 2)
	# on a wide screen they sit further out, at the ends of the table
	var out := minf(_off.x / _k * 0.5, 90.0)
	all.position = p(178.0 - out if side == 0 else 1188.0 + out, TABLE + 4)
	all.scale = Vector2(sz if side == 0 else -sz, sz) * _k
	var piece := func(parent: Node, f: Callable, at: Vector2) -> VaseInk.Art2:
		var k := VaseInk.new(1.0 / (sz * _k))
		f.call(k)
		var a := k.art()
		parent.add_child(a)
		a.position = at
		return a
	piece.call(all, func(k: VaseInk) -> void: VaseMan.bust(k, m), -Vector2(100, 300))
	var neck := Node2D.new()
	all.add_child(neck)
	neck.position = VaseMan.NECK - Vector2(100, 300)
	var jaw := Node2D.new()
	neck.add_child(jaw)
	jaw.position = VaseMan.HINGE - VaseMan.NECK
	piece.call(jaw, func(k: VaseInk) -> void: VaseMan.jaw(k, m), -VaseMan.HINGE)
	piece.call(neck, func(k: VaseInk) -> void: VaseMan.head(k, m, false), -VaseMan.NECK)
	var eye: Node2D = piece.call(neck, func(k: VaseInk) -> void: VaseMan.pupil(k, Vector2.ZERO), -VaseMan.NECK)
	_men.append({"all": all, "neck": neck, "jaw": jaw, "eye": eye, "home": eye.position})

## the board they sit at, with the lamp on it
func _make_table() -> void:
	var wide := size.x / _k
	var x0 := -_off.x / _k
	_ink(_stage, func(k: VaseInk) -> void:
		k.fill(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + wide, 0), Vector2(x0 + wide, 300), Vector2(x0, 300)]), Color("#1d130e"))
		k.fill(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + wide, 0), Vector2(x0 + wide, 5), Vector2(x0, 5)]), VaseInk.T)
		VaseProps.meander(k, x0, x0 + wide, 18.0, 11.0, Color(VaseInk.T, 0.55), 1.8), p(0, TABLE), 1.0)
	var at := p(_lamp_x(), TABLE + 3)
	# a clay lamp on a bronze foot, the spout toward the enemy
	_ink(_stage, func(k: VaseInk) -> void:
		k.solid("M -30 0 C -22 -8 -8 -8 -5 -16 L -4 -78 L 4 -78 L 5 -16 C 8 -8 22 -8 30 0 Z", VaseInk.T2, 4.0)
		k.ring(Vector2(0, -46), 6.0, 3.0, VaseInk.K)
		k.solid("M -40 -92 C -52 -100 -58 -90 -48 -84 L -38 -84 Z", VaseInk.T, 4.0)
		k.solid("M -40 -96 C -36 -76 24 -74 34 -88 L 56 -100 C 58 -106 50 -108 46 -106 L 22 -102 C 4 -108 -34 -106 -40 -96 Z", VaseInk.T, 4.0)
		k.line("M -30 -92 C -10 -86 14 -86 28 -92", 2.0)
		for i in 6: k.dot(Vector2(-24 + i * 9, -98 + absf(i - 2.5)), 1.8, VaseInk.K), at, 1.0)
	_flame = _ink(_stage, func(k: VaseInk) -> void: VaseProps.flame(k), at + Vector2(52, -112) * _k, 0.55)
	if mode == "supper":
		for s: float in [-1.0, 1.0]:
			_ink(_stage, func(k: VaseInk) -> void: VaseProps.cup(k), p(683.0 + 338.0 * s, TABLE + 3), 0.5)
	for c: Control in [_hint, _row]: c.move_to_front()

func _make_map() -> void:
	_map = IslandMap.new()
	_map.view = self
	_map.position = p(MAP.position.x, MAP.position.y)
	_map.size = MAP.size * _k
	_stage.add_child(_map)
	_map.survey()

# ------------------------------------------------------------------ the words

func _heading() -> String:
	match mode:
		"herald": return "%s asks for peace" % his_name(w)
		"win": return "%s has had enough" % power(w)
		"ask": return "You ask %s for peace" % power(w)
		"lost": return "%s writes the terms" % power(w)
	return "%s comes to supper" % w.state.officer

## what is said, a line for each of them: [0 for you or 1 for him, the words]
func _lines() -> Array:
	if mode == "supper": return [[0, WarTalk.line(w, "officer").t]]
	var out := []
	for l: Dictionary in Peace.ask_lines(w) if mode == "ask" else Peace.herald_lines(w): out.append([1 if l.c in [War.FAC[w.state.foe].boss, "deputy"] else 0, l.t])
	if mode == "ask": out.append([1, WarTalk.line(w, "his_terms").t])
	return out

func _words() -> void:
	var h := UIKit.title(_heading(), _px(32))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.position = p(283, 14)
	h.size = Vector2(800, 40) * _k
	_stage.add_child(h)
	_said = UIKit.label("", _px(19), UIKit.CREAM)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.position = p(183, 56)
	_said.size = Vector2(1000, 50) * _k
	_stage.add_child(_said)
	_hint = UIKit.label("", _px(17), UIKit.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = p(183, 624)
	_hint.size = Vector2(1000, 24) * _k
	_stage.add_child(_hint)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", roundi(16 * _k))
	_row.position = p(183, 648)
	_row.size = Vector2(1000, 46) * _k
	_stage.add_child(_row)
	if mode != "lost" and mode != "supper" or _t == 0.0: _speak()

func _speak() -> void:
	if mode == "lost":
		_said.text = " ".join(Peace.words(w))
		return
	for l: Array in _lines():
		if not is_instance_valid(_said): return
		say(l[0], l[1])
		await get_tree().create_timer(3.4).timeout
		if not is_inside_tree() or _done: return

func say(who: int, text: String) -> void:
	_who = who
	_talk = clampf(text.length() * 0.045, 0.8, 3.0)
	_said.text = "“%s”" % text
	_said.add_theme_color_override("font_color", UIKit.CREAM if who == 1 else Color("#f3d79a"))

func hint(text := "") -> void:
	if not is_instance_valid(_hint): return
	if text == "":
		match mode:
			"herald", "win": text = "Take towns off the map and terms off the table. Everything costs pebbles, and this is all he'll give."
			"ask": text = "This is what he wants. Accept it and the war is lost."
			"lost": text = "He'll hold you to it when you meet again."
	_hint.text = text

# ------------------------------------------------------------------ what's on the table

func _stones(term: String, t := {}) -> int: return Peace.price(w, "A" if mine() else "B", term, t) / STONE
func purse() -> int: return Peace.budget(w, "A" if mine() else "B") / STONE
func left() -> int: return purse() - Peace.cost(w, "A" if mine() else "B", terms) / STONE

func _make_terms() -> void:
	if mode == "supper":
		_questions()
		return
	var n := 0
	for k: String in SEALS:
		var s := Seal.new()
		s.view = self
		s.term = k
		s.position = p(299 + n * 260, TABLE + 34)
		s.size = Vector2(248, 66) * _k
		_stage.add_child(s)
		_seals[k] = s
		n += 1
	# his captains your men have taken, under his own nose at his end of the table
	_held = []
	if mine():
		var got := WarCaptains.prisoners(w).slice(0, 4)
		var tall := minf(56.0, 168.0 / maxi(got.size(), 1))
		for i in got.size():
			var c := Captive.new()
			c.view = self
			c.cap = got[i]
			c.position = p(1092, TABLE + 34 + i * tall)
			c.size = Vector2(minf(250.0, (size.x - _off.x) / _k - 1100.0), tall - 6.0) * _k
			_stage.add_child(c)
			_held.append(c)
	_pile = Pebbles.new()
	_pile.view = self
	_pile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_pile)
	match mode:
		"herald":
			_push("Send him home", "refuse", false, "Everyone hears you turned down a peace. Your will drops %d and he raises %d companies." % [-Will.SENT_AWAY if Will.SENT_AWAY < 0 else Will.SENT_AWAY, Peace.RAISES])
			_push("Sign", "sign", true, "The war is over and you've won it.")
		"win": _push("Sign", "sign", true, "")
		"ask":
			_push("Fight on", "fight on", false, "Nothing is signed.")
			_push("Accept his terms", "accept", true, "The war is over and you've lost it.")
		"lost": _push("Sign", "accept", true, "")
	hint()

func _push(text: String, k: String, main: bool, tell: String) -> void:
	var cb := func() -> void: if meant(): press(k)
	var b := UIKit.main_button(text, cb, _px(21)) if main else UIKit.button(text, cb, _px(19))
	b.custom_minimum_size = Vector2(230 if main else 190, 44) * _k
	b.set_meta("k", k)
	if tell != "":
		b.mouse_entered.connect(func() -> void: hint(tell))
		b.mouse_exited.connect(func() -> void: hint())
	_row.add_child(b)

func name_of(term: String) -> String: return "Your general's oath" if term == "oath" and not mine() else Peace.TERMS[term].n
func town_of(i: int) -> Dictionary: return w.town_at(w.battle.map.cells[i])

## put a town on the list, or take it off
func pick_town(i: int) -> void:
	if not mine() or _done: return
	if i in terms.towns: terms.towns.erase(i)
	elif not Peace.towns(w, "A").any(func(t: Dictionary) -> bool: return War._i(t.i) == i): return
	elif _stones("town", town_of(i)) > left(): _too_dear(); return
	else: terms.towns.append(i)
	tell_town(i)
	Audio.sfx("click")
	refresh()

func pick(term: String) -> void:
	if not mine() or _done: return
	if not terms[term] and _stones(term) > left(): _too_dear(); return
	terms[term] = not terms[term]
	hint(Peace.TERMS[term].d)
	Audio.sfx("coin_cup" if term == "tribute" else "click")
	refresh()

## send one of his captains home with the herald, or keep him after all. What he brings is on the table at once
func hand_back(c: Dictionary) -> void:
	if not mine() or _done: return
	var yes := not bool(c.freed)
	Peace.hand_back(w, c.id, yes)
	if left() < 0:
		Peace.hand_back(w, c.id, true)      # the pebbles he brought are spent
		_too_dear()
		return
	Audio.sfx("coin_cup" if yes else "click")
	var l := WarTalk.captain_line(w, "cap_freed" if yes else "cap_kept", c)
	if l.size():
		_talk = 0.0
		_said.text = "%s: “%s”" % [c.name, l.t]
		_said.add_theme_color_override("font_color", UIKit.CREAM)
	refresh()

func _too_dear() -> void:
	Audio.sfx("thud")
	hint("He won't stand for that as well. Give something back first.")
	if _pile: _pile.shake = 0.35
	if _men.size() > 1:
		var n: Node2D = _men[1].neck
		var tw := create_tween()
		for a: float in [0.06, -0.05, 0.03, 0.0]: tw.tween_property(n, "rotation", a, 0.09)

func refresh() -> void:
	if _map: _map.paint()
	for k: String in _seals: _seals[k].queue_redraw()
	for c: Control in _held: c.queue_redraw()
	if _pile: _pile.settle()

## one of the buttons
func press(k: String) -> void:
	if _done: return
	if mode == "supper":
		for b in _row.get_children(): (b as Button).disabled = true
		answered.emit(k)
		return
	_done = true
	if k in ["sign", "accept"]:
		for b in _row.get_children(): (b as Button).disabled = true
		var s := Wax.new()
		s.position = p(1000, 420)
		s.scale = Vector2(1.7, 1.7) * _k
		s.modulate.a = 0.0
		_stage.add_child(s)
		# you say it's done, the wax goes on, and he has the last word. A click hurries both of them along
		Audio.sfx("war_pen", Vector3.INF, WarSound.HERE)
		if mine():
			say(0, WarTalk.line(w, "sign").t)
			await _beat(1.7)
		var tw := create_tween()
		tw.tween_property(s, "modulate:a", 1.0, 0.08)
		tw.parallel().tween_property(s, "scale", Vector2.ONE * _k, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void: Audio.sfx("war_seal", Vector3.INF, WarSound.HERE))
		tw.tween_interval(0.25 if mine() else 0.8)
		await tw.finished
		if mine():
			say(1, WarTalk.line(w, "signed").t)
			await _beat(1.8)
	elif k == "refuse":
		for b in _row.get_children(): (b as Button).disabled = true
		say(0, WarTalk.line(w, "refuse").t)
		await _beat(2.0)
	await leave()
	answered.emit(k)

var _hurry := false
## long enough to read a line in, or until a click
func _beat(secs: float) -> void:
	_hurry = false
	var t := 0.0
	while t < secs and not _hurry and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree(): return
		t += get_process_delta_time()

func _input(ev: InputEvent) -> void:
	if _done and ev is InputEventMouseButton and ev.pressed: _hurry = true

## 1, 2 and 3 are the terms on the table, the numbers after them his captains, and Enter signs. At supper they are the questions
func _unhandled_key_input(ev: InputEvent) -> void:
	if _done or not ev is InputEventKey or not ev.is_pressed() or ev.is_echo() or not is_instance_valid(_row): return
	var c := (ev as InputEventKey).keycode
	var i := c - KEY_1 if c >= KEY_1 and c <= KEY_9 else c - KEY_KP_1 if c >= KEY_KP_1 and c <= KEY_KP_9 else -1
	var enter := c in [KEY_ENTER, KEY_KP_ENTER]
	if i < 0 and not enter: return
	get_viewport().set_input_as_handled()
	var asks := _row.get_children().filter(func(n: Node) -> bool: return n is Button and not n.is_queued_for_deletion())
	if enter:
		if asks.size() and (mode != "supper" or asks.size() == 1) and meant() and not asks[-1].disabled: asks[-1].pressed.emit()
	elif not mine():
		if i < asks.size() and not asks[i].disabled: asks[i].pressed.emit()
	elif i < SEALS.size(): pick(SEALS.keys()[i])
	elif i - SEALS.size() < _held.size(): hand_back(_held[i - SEALS.size()].cap)

func leave() -> void:
	_done = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	await tw.finished
	queue_free()

func _process(d: float) -> void:
	_t += d
	if _talk > 0.0: _talk -= d
	for i in _men.size():
		var m: Dictionary = _men[i]
		var on := _talk > 0.0 and _who == i
		(m.jaw as Node2D).rotation = lerpf(m.jaw.rotation, (0.05 + 0.07 * absf(sin(_t * 11.0) * sin(_t * 4.3))) if on else 0.0, minf(1.0, d * 18.0))
		(m.all as Node2D).scale.y = absf(m.all.scale.x) * (1.0 + 0.004 * sin(_t * 1.5 + i * 2.0))
		# they look at the map while nobody's talking, and at each other when somebody is
		var to := Vector2(1.6, 0.0) if _talk > 0.0 else Vector2(1.2, 2.2)
		m.eye.position = (m.eye.position as Vector2).lerp(m.home + to, minf(1.0, d * 5.0))
	if _flame:
		var f := sin(_t * 7.0) * 0.5 + sin(_t * 12.7) * 0.3 + sin(_t * 3.1) * 0.2
		_flame.scale = Vector2(0.55 - f * 0.02, 0.55 + f * 0.05) * _k
		_flame.rotation = f * 0.05
		_glow.modulate.a = 0.94 + f * 0.06

# ------------------------------------------------------------------ supper

func _questions() -> void:
	for c in _row.get_children(): c.queue_free()
	var live := Scheme.live(w)
	_row.position = p(183, 596)
	_push("Where is %s going?" % his_name(w), "where", true, "The towns he's after are ringed on your map." if live else "He's planning nothing yet, so there's no telling.")
	_push("What will he try after this?", "next", true, "He tells you what the next scheme will be.")
	for b in _row.get_children(): (b as Button).custom_minimum_size.x = 350 * _k
	(_row.get_child(_row.get_child_count() - 2) as Button).disabled = not live
	_hint.position = p(183, 560)
	hint("He'll answer one of them. After that he's a guest.")

## he has answered. The towns light up on a map between them, and the button takes you back to the war
func told(text: String, at: Array, plain := "") -> void:
	for c in _row.get_children(): _row.remove_child(c); c.queue_free()
	hint(plain if plain != "" else "They're ringed on your map now.")
	say(1, text)
	lit = at
	refresh()
	var done := UIKit.main_button("Eat something", func() -> void: await leave(); answered.emit("done"), _px(21))
	done.custom_minimum_size = Vector2(230, 44) * _k
	_row.add_child(done)

# ------------------------------------------------------------------ the island

class IslandMap extends Control:
	## Sicily cut up between its towns: each piece of land has the colour of whoever will hold it once this is signed
	var view: PeaceView
	var towns: Array = []          ## {i, t, at, land: polygons, col, to, on: can it be picked, spot: where the name goes}
	var over := -1
	var coast: PackedVector2Array

	static func at_geo(g: Vector2, sz: Vector2) -> Vector2:
		return Vector2((g.x - 12.36) / (15.71 - 12.36) * sz.x, (38.31 - g.y) / (38.31 - 36.62) * sz.y)

	func survey() -> void:
		var raw := PackedVector2Array()
		for c: Array in War.COAST: raw.append(at_geo(Vector2(c[0], c[1]), size))
		coast = VaseInk.smooth(raw, true, 1.0)
		var w := view.w
		var open: Array = Peace.towns(w, "A" if view.mine() else "B").map(func(t: Dictionary) -> int: return War._i(t.i))
		for t: Dictionary in w.state.towns:
			# a town dealt a little way inland or out to sea still sits on this island
			var at := at_geo(w.geo(w.cell(t)), size)
			for pl: Array in War.PLACES: if pl[0] == t.name: at = at_geo(Vector2(pl[1], pl[2]), size)
			if not Geometry2D.is_point_in_polygon(at, coast): at = at.move_toward(size * 0.5, size.x * 0.02)
			towns.append({"i": War._i(t.i), "t": t, "at": at, "on": not view.mode in ["supper", "end"] and War._i(t.i) in open})
		for x: Dictionary in towns:
			var box := PackedVector2Array([Vector2(-60, -60), Vector2(size.x + 60, -60), size + Vector2(60, 60), Vector2(-60, size.y + 60)])
			for o: Dictionary in towns: if o != x: box = _nearer(box, x.at, o.at)
			x.land = Geometry2D.intersect_polygons(coast, box)
			x.to = _colour(x)
			x.col = x.to
		_names()

	## the part of a shape that is nearer to one place than to another
	static func _nearer(poly: PackedVector2Array, a: Vector2, b: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		var mid := (a + b) * 0.5
		var n := b - a
		for i in poly.size():
			var p0 := poly[i]
			var p1 := poly[(i + 1) % poly.size()]
			var d0 := (p0 - mid).dot(n)
			var d1 := (p1 - mid).dot(n)
			if d0 <= 0.0: out.append(p0)
			if d0 * d1 < 0.0: out.append(p0.lerp(p1, d0 / (d0 - d1)))
		return out

	## each name under its town, or over it or beside it if somebody else is there already
	func _names() -> void:
		var taken: Array[Rect2] = []
		var r := 7.0 * view._k
		for x: Dictionary in towns: taken.append(Rect2(x.at - Vector2(r, r) * 1.3, Vector2(r, r) * 2.6))
		var px := view._px(15)
		for x: Dictionary in towns:
			var sz := UIKit.bold_font.get_string_size(x.t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
			sz.y = px * 1.15
			var best := Rect2()
			var least := 1e9
			var own := Rect2(x.at - Vector2(r, r) * 1.3, Vector2(r, r) * 2.6)
			for o: Vector2 in [Vector2(-sz.x * 0.5, r * 1.2), Vector2(-sz.x * 0.5, -r * 1.2 - sz.y), Vector2(r * 1.5, -sz.y * 0.5), Vector2(-r * 1.5 - sz.x, -sz.y * 0.5)]:
				var q := Rect2(x.at + o, sz)
				var bad := 0.0
				for z: Rect2 in taken: if z != own: bad += q.intersection(z).get_area()
				if q.position.x < -8 or q.end.x > size.x + 8: bad += 500.0
				if bad < least: least = bad; best = q
			x.spot = best
			taken.append(best)

	func _colour(x: Dictionary) -> Color:
		var w := view.w
		if view.mode == "supper": return Color("#a3452c") if x.i in view.lit else PeaceView.FREE
		var side: String = x.t.side
		var win := "A" if view.mine() else "B"
		if x.i in view.terms.towns: side = win
		elif x.on and side == win: side = "B" if win == "A" else "A"
		match side:
			"A": return PeaceView.OURS
			"B": return PeaceView.theirs(w)
		return PeaceView.FREE

	func paint() -> void:
		for x: Dictionary in towns: x.to = _colour(x)
		set_process(true)
		queue_redraw()

	func _process(d: float) -> void:
		var going := false
		for x: Dictionary in towns:
			x.col = (x.col as Color).lerp(x.to, minf(1.0, d * 7.0))
			if absf(x.col.r - x.to.r) + absf(x.col.g - x.to.g) + absf(x.col.b - x.to.b) > 0.01: going = true
			else: x.col = x.to
		queue_redraw()
		if not going: set_process(false)

	func _draw() -> void:
		# a little sea round it
		for i in 5:
			var y := size.y * (0.1 + i * 0.2)
			for x0: float in [-0.03 + 0.02 * (i % 2), 0.93 - 0.02 * (i % 2)]:
				var q := PackedVector2Array()
				for j in 13: q.append(Vector2(size.x * x0 + j * 4.0 * view._k, y + sin(j * 1.05) * 3.0 * view._k))
				draw_polyline(q, Color(VaseInk.T, 0.3), 1.6 * view._k, true)
		for x: Dictionary in towns:
			var hot: bool = x.i == over and x.on
			for land: PackedVector2Array in x.land:
				if land.size() < 3 or Geometry2D.triangulate_polygon(land).is_empty(): continue
				draw_colored_polygon(land, (x.col as Color).lightened(0.12) if hot else x.col)
				draw_polyline(land, Color(VaseInk.K, 0.55), 1.4 * view._k, true)
		var ring := coast.duplicate()
		ring.append(coast[0])
		draw_polyline(ring, VaseInk.K, 7.0 * view._k, true)
		draw_polyline(ring, VaseInk.T, 2.6 * view._k, true)
		var r := 6.0 * view._k
		var px := view._px(15)
		for x: Dictionary in towns:
			var got: bool = x.i in view.terms.towns
			var named: bool = view.mode == "supper" and x.i in view.lit
			var seat: bool = not view.mode in ["supper", "end"] and Peace.is_seat(view.w, "B" if view.mine() else "A", x.t)
			var c: Vector2 = x.at
			if named: draw_arc(c, r * 2.4, 0, TAU, 40, UIKit.GOLD, 2.6 * view._k, true)
			if seat: draw_rect(Rect2(c - Vector2(r, r) * 1.45, Vector2(r, r) * 2.9), VaseInk.K); draw_rect(Rect2(c - Vector2(r, r) * 1.15, Vector2(r, r) * 2.3), UIKit.CREAM)
			else: draw_circle(c, r * 1.35, VaseInk.K, true, -1, true); draw_circle(c, r, UIKit.CREAM if x.on or named or view.mode == "end" else Color("#a8967c"), true, -1, true)
			if got: draw_circle(c, r * 0.55, VaseInk.K, true, -1, true)
			# what it would cost, before you press
			if x.i == over and x.on and not got and view.mine() and view._pile:
				var n := view._stones("town", x.t)
				for j in n:
					var o := view._pile._by_town(x.i, j, n) - position
					draw_circle(o, 6.5 * view._k, Color(VaseInk.K, 0.75), true, -1, true)
					Pebbles.socket(self, o, 5.0 * view._k)
			var col := UIKit.CREAM if x.on or named or view.mode == "end" else Color(UIKit.MUTED, 0.75)
			if x.i == over and x.on: col = UIKit.GOLD
			var at: Vector2 = x.spot.position + Vector2(0, px * 0.95)
			draw_string_outline(UIKit.bold_font, at, x.t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(5 * view._k), Color(VaseInk.K, 0.85))
			draw_string(UIKit.bold_font, at, x.t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

	func _under(q: Vector2) -> int:
		var best := -1
		var bd := 46.0 * view._k
		for x: Dictionary in towns:
			var d := q.distance_to(x.at)
			if (x.spot as Rect2).grow(3).has_point(q): d = 2.0
			if d < bd: bd = d; best = x.i
		return best

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion:
			var i := _under(ev.position)
			if i == over: return
			over = i
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if view.mine() and _open(i) else Control.CURSOR_ARROW
			view.tell_town(i)
			queue_redraw()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and view.meant():
			var i := _under(ev.position)
			if i >= 0: view.pick_town(i)

	func _open(i: int) -> bool: return towns.any(func(x: Dictionary) -> bool: return x.i == i and x.on)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT and over >= 0: over = -1; view.tell_town(-1); queue_redraw()

const OURS := Color("#d9993f")
static func theirs(war: War) -> Color: return (UnitNode.CLOTH[war.state.foe] as Color).darkened(0.12)

func tell_town(i: int) -> void:
	if mode == "supper": return
	if i < 0: hint(); return
	var t := town_of(i)
	var open := Peace.towns(w, "A" if mine() else "B").any(func(x: Dictionary) -> bool: return War._i(x.i) == i)
	if not mine():
		hint("%s goes to %s." % [t.name, power(w)] if i in terms.towns else "%s stays as it is." % t.name)
	elif not open: hint("%s is yours already." % t.name if t.side == "A" else "%s isn't his to give." % t.name)
	else:
		var gift := Gifts.line(t.name)
		var seat := Peace.is_seat(w, "B", t)
		if seat: hint("%s is his seat. %s" % [t.name, Peace.TERMS.seat.d])
		elif not i in terms.towns and t.side == "A": hint("Your men are in %s. Leave it off and it goes back to him." % t.name)
		else: hint("%s. %s" % [t.name, gift if gift != "" else Peace.TERMS.town.d])

# ------------------------------------------------------------------ tribute, hostages, the oath

class Seal extends Control:
	var view: PeaceView
	var term := ""
	var hot := false

	func _ready() -> void:
		mouse_entered.connect(func() -> void: hot = true; view.hint(tell()); queue_redraw())
		mouse_exited.connect(func() -> void: hot = false; view.hint(); queue_redraw())
		if view.mine(): mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func tell() -> String:
		if view.mine(): return Peace.TERMS[term].d
		return {"tribute": "1,500 drachmae go out of your chest when your next war with him starts.", "hostages": "He'll know more about your next war than you'd like.",
			"oath": "%s comes late to your next war with him, and you start it a company short." % view.w.battle.hero_name}[term]

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and view.meant(): view.pick(term)

	func n() -> int: return view._stones(term)
	## where pebble number i of its price lies
	func hole(i: int) -> Vector2: return position + Vector2(size.y * 1.12 + (i + 0.5) * 21.0 * view._k, size.y * 0.7)

	func _draw() -> void:
		var on: bool = view.terms[term]
		var can := on or not view.mine() or n() <= view.left()
		if not view.mine() and not on: can = false
		var a := 1.0 if can else 0.42
		draw_style_box(UIKit.box(Color("#5a3312") if on else Color("#33211a") if hot and can else Color("#261913"), Color(UIKit.GOLD if on else UIKit.TERRA, a if on or hot else a * 0.55), 2 if on or hot else 1, roundi(10 * view._k), 0), Rect2(Vector2.ZERO, size))
		var r := size.y * 0.36
		var c := Vector2(size.y * 0.55, size.y * 0.5)
		draw_circle(c, r, Color("#a82a35") if on else Color("#17100c"), true, -1, true)
		draw_arc(c, r, 0, TAU, 40, Color(UIKit.GOLD if on else UIKit.TERRA, a), 1.6, true)
		draw_texture_rect(Icons.tex(PeaceView.SEALS[term], 96), Rect2(c - Vector2(r, r) * 0.62, Vector2(r, r) * 1.24), false, Color(UIKit.CREAM, a))
		var px := view._px(18)
		draw_string(UIKit.heavy_font, Vector2(size.y * 1.12, size.y * 0.38), view.name_of(term), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UIKit.CREAM, a))
		if view.mine() or on: for i in n(): Pebbles.socket(self, hole(i) - position, 7.5 * view._k, a)

## one of his captains whom your men took: his face, and the two pebbles he's worth
class Captive extends Control:
	var view: PeaceView
	var cap := {}
	var hot := false
	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void: hot = true; view.hint(tell()); queue_redraw())
		mouse_exited.connect(func() -> void: hot = false; view.hint(); queue_redraw())
	func tell() -> String:
		return ("%s goes home, and he'll lead against you in the next war. Click to keep him." if cap.freed else "Hand back %s and you have two more pebbles. He'll lead against you in the next war.") % cap.name
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and view.meant(): view.hand_back(cap)
	func _draw() -> void:
		var on: bool = cap.freed
		draw_style_box(UIKit.box(Color("#5a3312") if on else Color("#33211a") if hot else Color("#261913"), Color(UIKit.GOLD if on else UIKit.TERRA, 1.0 if on or hot else 0.55), 2 if on or hot else 1, roundi(10 * view._k), 0), Rect2(Vector2.ZERO, size))
		var r := size.y * 0.44
		draw_texture_rect(Portraits.texture(cap.face, 96), Rect2(size.y * 0.5 - r + 2, size.y * 0.5 - r, r * 2, r * 2), false)
		var x := size.y + 8.0
		var px := view._px(16)
		var two := size.y > px * 2.4
		draw_string(UIKit.heavy_font, Vector2(x, size.y * 0.5 + (-px * 0.15 if two else px * 0.35)), cap.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 40.0 * view._k, px, UIKit.CREAM)
		if two: draw_string(UIKit.body_font, Vector2(x, size.y * 0.5 + px * 1.0), "goes home" if on else "hand him back", HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 40.0 * view._k, view._px(14), UIKit.GOLD if on else UIKit.MUTED)
		for i in Peace.HANDED / PeaceView.STONE: draw_circle(Vector2(size.x - (14.0 + i * 15.0) * view._k, size.y * 0.5), 5.5 * view._k, Color(UIKit.CREAM, 0.9) if on else Color(UIKit.MUTED, 0.6), on, -1.0 if on else 1.4, true)

# ------------------------------------------------------------------ the pebbles

class Pebbles extends Control:
	## a pebble for every five points he can be made to give. They lie in a row on the table, and roll to what has been asked for
	var view: PeaceView
	var at: Array[Vector2] = []
	var to: Array[Vector2] = []
	var where: Array = []          ## what each is paying for: "" in the pile, a term, or a town's cell index
	var shake := 0.0
	const Y := 113.0

	static func socket(ci: CanvasItem, c: Vector2, r: float, a := 1.0) -> void: ci.draw_arc(c, r, 0, TAU, 24, Color(UIKit.MUTED, 0.7 * a), 1.3, true)

	func settle() -> void:
		var n := view.purse()
		if where.size() != n:
			where = []; at = []; to = []
			for i in n: where.append(""); at.append(_home(i, n)); to.append(at[i])
		var T := view.terms
		var want := {}
		for k: String in PeaceView.SEALS: if T[k]: want[k] = view._stones(k)
		for i: int in T.towns: want[i] = view._stones("town", view.town_of(i))
		# those that paid for something taken off the list are free again, and the last of the pile go where they're needed
		for i in n: if not want.has(where[i]) or typeof(where[i]) == TYPE_STRING and where[i] == "": where[i] = ""
		var have := {}
		for i in n: have[where[i]] = have.get(where[i], 0) + 1
		for k: Variant in want:
			var need: int = want[k] - have.get(k, 0)
			for i in range(n - 1, -1, -1): if need > 0 and typeof(where[i]) == TYPE_STRING and where[i] == "": where[i] = k; need -= 1
		var used := {}
		var free := view.left()
		var home := 0
		for i in n:
			var k: Variant = where[i]
			var j: int = used.get(k, 0)
			used[k] = j + 1
			if typeof(k) == TYPE_STRING and k == "": to[i] = _home(home, free); home += 1
			elif k is String: to[i] = view._seals[k].hole(j)
			else: to[i] = _by_town(int(k), j, want[k])
		set_process(true)

	func _home(i: int, n: int) -> Vector2: return view.p(683.0 + (i - (n - 1) * 0.5) * 25.0, PeaceView.TABLE + Y)
	## beside the town, on the side its name isn't
	func _by_town(i: int, j: int, n: int) -> Vector2:
		for x: Dictionary in view._map.towns:
			if x.i != i: continue
			var up: bool = x.spot.get_center().y > x.at.y - 2
			var per := mini(n, 4)
			var off := Vector2((j % per - (per - 1) * 0.5) * 12.0, (-16.0 - (j / per) * 12.0) if up else (16.0 + (j / per) * 12.0)) * view._k
			return view._map.position + x.at + off
		return Vector2.ZERO

	func _process(d: float) -> void:
		var going := shake > 0.0
		shake = maxf(0.0, shake - d)
		for i in at.size():
			at[i] = at[i].lerp(to[i], minf(1.0, d * (9.0 + (i % 4) * 1.5)))
			if at[i].distance_squared_to(to[i]) > 0.2: going = true
			else: at[i] = to[i]
		queue_redraw()
		if not going: set_process(false)

	func _draw() -> void:
		var k := view._k
		var wob := Vector2(sin(shake * 60.0) * shake * 14.0 * k, 0)
		for i in at.size():
			# what he doesn't ask for is his own business
			if not view.mine() and where[i] is String and where[i] == "": continue
			var small: bool = where[i] is int
			var r := (5.0 if small else 8.0 if where[i] is String and where[i] != "" else 9.5) * k
			var c := at[i] + (wob if where[i] is String and where[i] == "" else Vector2.ZERO)
			draw_circle(c + Vector2(0, 1.5) * k, r + 1.5 * k, Color(0, 0, 0, 0.7), true, -1, true)
			draw_circle(c, r, Color("#e9dcc0") if i % 3 else Color("#d8c6a2"), true, -1, true)
			draw_circle(c - Vector2(r, r) * 0.28, r * 0.35, Color(1, 1, 1, 0.55), true, -1, true)
		if view.mine() and view.left() == 0:
			draw_string(UIKit.body_font, view.p(383, PeaceView.TABLE + Y + 6), "That's all he'll give", HORIZONTAL_ALIGNMENT_CENTER, 600 * k, view._px(17), UIKit.MUTED)

class Wax extends Node2D:
	func _draw() -> void:
		var q := PackedVector2Array()
		for i in 40: q.append(Vector2.from_angle(TAU * i / 40.0) * (44.0 + sin(i * 1.9) * 3.0 + sin(i * 0.7) * 3.0))
		draw_colored_polygon(q, Color("#8e1f2a"))
		draw_circle(Vector2.ZERO, 34, Color("#6f1520"), true, -1, true)
		draw_arc(Vector2.ZERO, 34, 0, TAU, 40, Color("#c0424e"), 2.0, true)
		for i in 16:
			var a := TAU * i / 16.0
			draw_line(Vector2.from_angle(a) * 9, Vector2.from_angle(a) * (27 if i % 2 == 0 else 20), Color("#d9606b"), 3.0, true)
		draw_circle(Vector2.ZERO, 7, Color("#d9606b"), true, -1, true)
