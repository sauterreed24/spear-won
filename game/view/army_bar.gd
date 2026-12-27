class_name ArmyBar
extends PanelContainer
## The two armies, at the top of the screen: one thin bar whose halves meet in the middle and drain from their far ends,
## and under his half six small pips for the momentum his general has in hand. A blow to either army shows as a pale
## stretch that shrinks away and a small sign of what did it. The numbers and the reasons are there when you point at it.
## In War the same bar is the will of the two powers to go on with it (Will), and each army in the field has a small bar
## of its own over the fight (FieldBars).

const WIDE := 332.0
const TALL := 24.0
const GAMES := 462.0             ## with a marshal's count under our half of it there has to be room for the names
const PIP := 13.0
const OURS := Color("#8e68d6")

## the enemy's half of a bar: his own colour with some red in it. Macedon's is purple, and so is ours whoever we play, so
## against Macedon it is nearly all red
static func theirs(c: Color) -> Color:
	var near := absf(c.h - OURS.h) < 0.12 and c.s > 0.2
	return c.lerp(Color("#e0553a"), 0.9 if near else 0.35)

## what a cost to an army looks like: the icon, and the words for the card
const WHY := {
	"flank": ["flank", "Blows from the side and behind"], "camp": ["burn", "The camp"], "general": ["crown", "The general's death"], "king": ["crown", "The king's death"],
	"quarter": ["city", "Quarters of the city lost"], "plan": ["eye", "His plan"], "gate": ["wall", "The gate"], "city": ["city", "The city wants terms"], "flags": ["flag", "Linen on the roofs"],
	"spear": ["spear", "The spear"], "blood": ["blood", "Companies lost"], "faint": ["blood", "Next to nothing left"]}

## in War: the sign for what moved a side's will
const WILL := {"lost": "city", "taken": "flag", "capital": "crown", "general": "crown", "broken": "strike", "dead": "blood", "quarters": "city", "weary": "horn", "refused": "envoy",
	"given": "envoy", "truce": "sword", "ruined": "scroll", "named": "eye", "off": "scroll", "nobody": "blood", "nowhere": "city",
	"late": "scroll", "throw_won": "strike", "throw_theirs": "strike", "throw_lost": "strike", "throw_late": "strike"}

const SLIM := 196.0              ## in War the chest is up there too, and the bar makes do with this much beside it

var b: Battle
var war := false                 ## is it will that it shows
var fields: FieldBars            ## in War: whose half a blow being weighed up is hatched on
var _told: Array = []            ## Will.note_down, as far as the screen has shown it
var mom := 0
var _pic: Control
var _val := [100.0, 100.0]       ## what the bar shows
var _was := [100.0, 100.0]       ## where the pale stretch still reaches
var _hold := [0.0, 0.0]
var _mark := [{}, {}]            ## {ic, n, t}: the sign under each half
var _why := [{}, {}]             ## reason -> how much, as it was seen to happen
var _next := ["", ""]            ## the reason for the change about to be shown
var _spent := 0.0                ## pips that have just gone, burning out
var _gone := 0
var _foe := Color("#c0392b")
var rival := ""                  ## the marshal on the wing, whose leaves and ours are counted under our half
var leaves: Array = []           ## [his, ours], as the screen has shown them
var _bump := 0.0                 ## the count has just changed
var _threat := 0.0               ## what the blow being weighed up would take off his army

func _init() -> void:
	name = "ArmyBar"
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.78), Color(UIKit.TERRA, 0.45), 1, 10, 7))
	_pic = Control.new()
	_pic.custom_minimum_size = Vector2(WIDE, TALL)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.draw.connect(_paint)
	add_child(_pic)
	visible = false

## as the rules have it now, with nothing to show about it
func sync(battle: Battle) -> void:
	b = battle
	war = b.mode == "war"
	if war: _sync_will(); return
	visible = Army.on(b)
	if not visible: return
	var g := Plan.general(b)
	if g: _foe = Color(DB.fac(g.fac).css)
	var now := Army.bar(b)
	for s in 2:
		if absf(_val[s] - now[s]) > 0.01 and _hold[s] <= 0.0: _was[s] = float(now[s])
		_val[s] = float(now[s])
	set_mom(b.foe_mom if Foe.on(b) else 0)
	_pic.queue_redraw()

## as wide as there is room for, up to its own width. With less than SLIM it goes on a line of its own (Hud)
func fit(room: float) -> void:
	var edge := size.x - _pic.size.x
	var w := clampf(room - edge, SLIM, WIDE) if room - edge >= SLIM else WIDE
	if absf(w - _pic.custom_minimum_size.x) < 1.0: return
	_pic.custom_minimum_size.x = floorf(w)
	reset_size()
	_pic.queue_redraw()

func _sync_will() -> void:
	var S: Dictionary = b.scenario.state
	visible = S.landing.is_empty()
	_foe = Color(DB.fac(S.foe).css)
	for s in 2:
		var now := float(S.will["A" if s == 0 else "B"])
		if absf(_val[s] - now) > 0.01 and _hold[s] <= 0.0: _was[s] = now
		_val[s] = now
	_told = S.will_log.duplicate(true)
	_pic.queue_redraw()

## in War: somebody's will has moved: {A, B, was, side, why}
func willed(e: Dictionary) -> void:
	var s := 0 if e.side == "A" else 1
	_next[s] = str(e.why)
	Will.note_down(_told, b.turn, e.side, e.why, int(e[e.side]) - int(e.was[e.side]))
	moved(e)

## the numbers have moved: {A, B, was}
func moved(e: Dictionary) -> void:
	for s in 2:
		var to := float(e.A if s == 0 else e.B)
		var by := to - float(_val[s])
		if absf(by) < 0.5: _next[s] = ""; continue
		if to < _val[s]: _was[s] = maxf(_was[s], _val[s]); _hold[s] = 0.7
		else: _was[s] = to
		_val[s] = to
		var k: String = _next[s] if _next[s] != "" else "blood" if by < 0 else "spear"
		_next[s] = ""
		var old: Dictionary = _mark[s]
		var sum := by + (float(old.n) if old.size() and old.k == k and float(old.t) > 0.3 else 0.0)
		_mark[s] = {"k": k, "n": sum, "t": 2.4}
	_pic.queue_redraw()

## something has cost an army heart: the reason goes with the next change
func because(side: String, why: String, n: float) -> void:
	var s := 0 if side == "A" else 1
	_next[s] = why if WHY.has(why) else "blood"
	_why[s][why] = float(_why[s].get(why, 0.0)) + n

## a blow is being weighed up: the stretch of his half it would take is hatched. 0 puts that away
func threaten(n: float) -> void:
	if fields: n = fields.threaten(n)       # the blow lands on one army, and on their will only if it breaks it
	if is_equal_approx(n, _threat): return
	_threat = maxf(n, 0.0)
	_pic.queue_redraw()

## the count of leaves, or none of it: [his, ours]. `new`: one has just come or gone
func count(who: String, now: Array, new := false) -> void:
	if new and now != leaves: _bump = 1.4
	if who == rival and now == leaves: return
	if who != rival:
		rival = who
		_pic.custom_minimum_size.x = GAMES if who != "" and get_viewport_rect().size.x > 760.0 else WIDE
		reset_size()
	leaves = now.duplicate()
	_pic.queue_redraw()

## what stands under our half, as [[words, is he ahead], ...]
func _tally() -> Array:
	if rival == "" or leaves.size() < 2: return []
	return [["%s %d" % [Rivals.NAMES[rival], leaves[0]], leaves[0] >= leaves[1]], ["%s %d" % ["Menon", leaves[1]], leaves[1] > leaves[0]]]

const TALLY_PX := 15
func _tally_wide() -> float:
	var x := 18.0
	for p: Array in _tally(): x += UIKit.bold_font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TALLY_PX).x + 10.0
	return x

## a line under the count for a few seconds: why it has just changed. One at a time, and each of them once
const WHY_SEC := 3.6
var _why_now: PanelContainer = null
var _why_line: Array = []
func say_why(words: String, col: Color) -> void:
	_why_line.append([words, col])
	if _why_now == null: _next_why()

func _next_why() -> void:
	if _why_line.is_empty(): return
	var x: Array = _why_line.pop_front()
	var p := PanelContainer.new()
	p.name = "Why"
	p.top_level = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.88), Color(x[1], 0.55), 1, 6, 5))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	p.add_child(hb)
	hb.add_child(Icons.rect("leaf", 18, x[1]))
	hb.add_child(UIKit.label(x[0], 16, UIKit.CREAM))
	add_child(p)
	_why_now = p
	p.position = global_position + Vector2(6, size.y + 3)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(WHY_SEC if _why_line.is_empty() else WHY_SEC * 0.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: p.queue_free(); _why_now = null; _next_why())

## where a leaf flies to, on the screen
func leaf_at() -> Vector2: return _pic.global_position + Vector2(8, 18)

func set_mom(n: int) -> void:
	if n < mom: _gone = mom - n; _spent = 0.9
	mom = n
	_pic.queue_redraw()

func _process(d: float) -> void:
	if not visible: return
	var busy := false
	for s in 2:
		if _hold[s] > 0.0: _hold[s] -= d; busy = true
		elif _was[s] > _val[s]: _was[s] = move_toward(_was[s], _val[s], d * 26.0); busy = true
		if _mark[s].size():
			_mark[s].t -= d
			if _mark[s].t <= 0.0: _mark[s] = {}
			busy = true
	if _spent > 0.0: _spent -= d; busy = true
	if _bump > 0.0: _bump -= d; busy = true
	if busy: _pic.queue_redraw()

func _paint() -> void:
	var w := _pic.size.x
	var mid := w * 0.5
	var y := 1.0
	var h := 8.0
	_pic.draw_rect(Rect2(0, y, w, h), Color(0, 0, 0, 0.6))
	for s in 2:
		var full := mid - 3.0
		var col: Color = UnitNode.sides.get("A", OURS) if s == 0 else UnitNode.sides.get("B", theirs(_foe))
		var now: float = full * _val[s] / 100.0
		var was: float = full * _was[s] / 100.0
		if s == 0:
			_pic.draw_rect(Rect2(mid - 2 - was, y, was, h), Color("#f6e2b8", 0.85))
			_pic.draw_rect(Rect2(mid - 2 - now, y, now, h), col)
			_pic.draw_rect(Rect2(mid - 2 - now, y, now, 2.5), col.lightened(0.3))
		else:
			_pic.draw_rect(Rect2(mid + 2, y, was, h), Color("#f6e2b8", 0.85))
			_pic.draw_rect(Rect2(mid + 2, y, now, h), col)
			_pic.draw_rect(Rect2(mid + 2, y, now, 2.5), col.lightened(0.3))
			var cut := minf(full * _threat / 100.0, now)
			if cut > 0.0:
				cut = minf(maxf(cut, 2.0), now)      # one point is a pixel and a half, and should still be seen
				_pic.draw_rect(Rect2(mid + 2 + now - cut, y, cut, h), Color("#f6e2b8", 0.9))
				_pic.draw_rect(Rect2(mid + 2 + now - cut, y - 1.0, cut, h + 2.0), Color("#1a120d", 0.8), false, 1.0)
	# where they meet
	_pic.draw_colored_polygon(PackedVector2Array([Vector2(mid, y - 2), Vector2(mid + 5, y + h * 0.5), Vector2(mid, y + h + 2), Vector2(mid - 5, y + h * 0.5)]), UIKit.GOLD)
	var row := 18.0
	if b and Foe.on(b):
		for i in Foe.MAX:
			var c := Vector2(w - 5 - (Foe.MAX - 1 - i) * PIP, row)
			var pts := func(r: float) -> PackedVector2Array: return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, 0), c + Vector2(0, r), c + Vector2(-r * 0.85, 0)])
			_pic.draw_colored_polygon(pts.call(5.0), Color("#e0654a") if i < mom else Color("#5a443a"))
			if i >= mom and i < mom + _gone and _spent > 0.0: _pic.draw_colored_polygon(pts.call(5.0 + (0.9 - _spent) * 9.0), Color(1.0, 0.8, 0.5, _spent))
	if rival != "" and (w > 400.0 or _mark[0].is_empty()):
		var x := 18.0
		var hot := clampf(_bump, 0.0, 1.0)
		_pic.draw_texture_rect(Icons.tex("leaf", 40), Rect2(Vector2(0, row - 8) - Vector2.ONE * hot * 2.5, Vector2(16, 16) + Vector2.ONE * hot * 5.0), false, Color("#a9c26a").lerp(Color("#f4ffb8"), hot))
		for p: Array in _tally():
			_pic.draw_string(UIKit.bold_font, Vector2(x, row + 5), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TALLY_PX, (UIKit.GOLD if p[1] else Color("#c9b9a0")).lerp(Color.WHITE, hot))
			x += UIKit.bold_font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TALLY_PX).x + 10.0
	if war:
		# what it is a bar of. The signs come and go on either side of the word
		var f := UIKit.bold_font
		var n := "Will"
		_pic.draw_string(f, Vector2(mid - f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, row + 5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.MUTED)
	var clear := 20.0 if war else 0.0
	for s in 2:
		var m: Dictionary = _mark[s]
		if m.is_empty(): continue
		var a := clampf(float(m.t) / 0.5, 0.0, 1.0)
		var good := (float(m.n) > 0) == (s == 0)
		var col := Color(UIKit.GREEN if good else Color("#ff9a72"), a)
		var t := "%+d" % roundi(m.n)
		var f := UIKit.heavy_font
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var x := mid - 12 - clear - tw if s == 0 else mid + 28 + clear
		_pic.draw_string(f, Vector2(x, row + 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
		_pic.draw_texture_rect(Icons.tex(str(WILL.get(m.k, "blood")) if war else WHY[m.k][0], 36), Rect2(x - 18, row - 7, 15, 15), false, Color(UIKit.CREAM, a))

# ------------------------------------------------------------------ what it says when you point at it

func _get_tooltip(at: Vector2) -> String: return UIKit.tip(_about(at))

func _about(at: Vector2) -> String:
	if b == null: return ""
	if war: return will_words(ceili(_val[0]), ceili(_val[1]), War.FAC[b.scenario.state.foe].n, _told, WarPanel.will_now(b.scenario as War))
	var p := at - _pic.position
	if rival != "" and p.y > 10.0 and p.x < _tally_wide() + 6.0: return leaf_words(b)
	return (his_hand(b) if p.y > 10.0 and p.x > _pic.size.x - Foe.MAX * PIP - 10.0 and Foe.on(b) else words())

## who has broken whom, and which of it counts
static func leaf_words(b: Battle) -> String:
	if not Rivals.on(b): return ""
	var r := Rivals.of(b)
	var who: String = Rivals.NAMES[r.who]
	var n := Rivals.counts(b)
	var out := "Whoever broke more of them has earned the day. %s has %d and you have %d. If it's level it's his." % [who, n[0], n[1]]
	if r.who == "ptolemy": out += "\nPtolemy keeps the count himself. He started at %d." % int(r.start)
	if r.promise: out += "\nYou promised to shout Ptolemy, whoever earned it."
	out += "\n" + _leaves_of("\n%s" % who, r.log.filter(func(x: Dictionary) -> bool: return x.w == "his"))
	# one company of yours is weighed against his two: your best
	var best: Unit = null
	for u in b.units: if Rivals.yours(u) and u.leaves > 0 and (best == null or u.leaves > best.leaves): best = u
	var mine: Array = r.log.filter(func(x: Dictionary) -> bool: return x.w == "mine")
	out += _leaves_of("\nYou, by your best company%s" % (", %s" % b.called(best) if best else ""), mine.filter(func(x: Dictionary) -> bool: return int(x.id) == 0 or best and int(x.id) == best.id))
	var rest := 0
	for x: Dictionary in mine: if int(x.id) != 0 and best and int(x.id) != best.id: rest += int(x.n)
	if rest > 0: out += "\nYour other companies have %d, and only the best one counts" % rest
	return out.strip_edges()

static func _leaves_of(head: String, l: Array) -> String:
	if l.is_empty(): return ""
	var out := head
	for x: Dictionary in l: out += "\n%s: %+d" % [str(x.of).left(1).to_upper() + str(x.of).substr(1), int(x.n)]
	return out + "\n"

## a finger can't hover: a tap puts the same words on the screen
signal tapped(text: String)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var t := _about(e.position)
		if t != "": tapped.emit(t)

func words() -> String:
	var out := "Our army has %d left in it of 100, and theirs has %d. %s\n" % [ceili(_val[0]), ceili(_val[1]), Army.words_breaks(b)]
	for s in 2:
		var side := "A" if s == 0 else "B"
		var parts := reasons(b, side, _why[s])
		if parts.is_empty(): continue
		out += "\n%s\n" % ("What it has cost us" if s == 0 else "What it has cost them")
		for x: Array in parts: out += "%s: %d\n" % x
	return out.strip_edges()

const LATELY := 5                ## how many of the last reasons are said

## the will of the two powers, and what has moved it lately, the newest first
static func will_words(ours: int, theirs: int, foe: String, told: Array, now := "") -> String:
	var out := (now + "\n\n" if now != "" else "") + "The will to go on with the war. Ours is %d of 100, and %s's is %d. Whoever comes to 0 signs what the other writes." % [ours, foe, theirs]
	var l := told.slice(maxi(0, told.size() - LATELY))
	l.reverse()
	var last := {"A": "\n\nOurs, lately", "B": "\n\n%s's, lately" % foe}
	for side: String in ["A", "B"]:
		var mine := l.filter(func(x: Array) -> bool: return x[1] == side)
		if mine.is_empty(): continue
		out += last[side]
		for x: Array in mine: out += "\n%s, turn %d: %+d" % [Will.words(x[2]), int(x[0]), int(x[3])]
	return out

## [[words, how much], ...] for one side: companies, the spear, what was seen to happen, and the rest
static func reasons(b: Battle, side: String, seen: Dictionary) -> Array:
	var out := []
	var ledger := float(b.army[side].ledger)
	var spear := float(Army.SPEAR) if b.spear.get("own", "") == Army.other(side) and KingSpear.thrown(b) else 0.0
	var blood := 100.0 - ledger - spear - Army._raw(b, side)
	if blood >= 0.5: out.append(["Companies lost", ceili(blood)])
	if spear > 0.0: out.append(["They hold the spear" if side == "A" else "We hold the spear", int(spear)])
	var told := 0.0
	for k: String in seen:
		if absf(float(seen[k])) < 0.5: continue
		told += float(seen[k])
		out.append(["The plans we broke" if k == "plan" and side == "B" else "The plans he sprang" if k == "plan" else WHY.get(k, WHY.blood)[1], roundi(seen[k])])
	if ledger - told >= 0.5: out.append(["Earlier blows", ceili(ledger - told)])
	return out

## what he can buy with his momentum
static func his_hand(b: Battle) -> String:
	var g := Plan.general(b)
	if g == null: return "Their general is dead. Nobody is giving them commands."
	var out := "%s has %d momentum, and he pays for his commands with it, one a turn. He gets %d at the end of each turn and can hold %d. Our spear in the ground makes that one fewer, and so does the first blow from the side each turn.\n" % [g.name, b.foe_mom, Foe.INCOME, Foe.MAX]
	for x: Dictionary in Foe.card(b): out += "\n%s, %d. %s" % [x.n, x.cost, x.d]
	if b.turn <= int(b.foe.mute): out += "\n\nHis plan is broken. He gives no command next turn."
	return out
