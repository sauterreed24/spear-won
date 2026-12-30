class_name FieldBars
extends Control
## In War, what each army has left in it, over the fight itself: a small bar for every field that is open (Fields), ours
## on the left and theirs on the right, like the one at the top of the screen. Pointing at it lights the ground under
## every company that belongs to it and says the numbers, a click goes and looks at the fight, and a blow being weighed up
## is hatched on the half it would take from. The battle view passes it what happens in War, and it passes on to the bar at
## the top what moves the will of the two powers, and to PursuitView what is done about an army that has broken.

const LAYER := "fielded"
const WIDE := 156.0
const TALL := 20.0
const LOW := 25.0                ## with no more left than this an army's half burns brighter
const OVER := 12.0               ## how far over the topmost company it hangs

var v: BattleView
var bars := {}                   ## field id -> Bar
var wagons := {}                 ## field id -> Baggage: what broken armies have left behind
var _ready_kits := {}
var _making := false
var _back := {}                  ## the view as it was before it went to look at the wagons

class Bar:
	extends Control
	var id := 0
	var val := [100.0, 100.0]
	var was := [100.0, 100.0]    ## where the pale stretch still reaches
	var hold := [0.0, 0.0]
	var threat := 0.0
	var ids := [{}, {}]          ## unit ids, ours and theirs
	var shown := 0.0             ## from 0 to 1 as it comes up
	var going := false           ## the fight is over
	var off := 0.0               ## how far it has been moved up, clear of the plates
	var over := false            ## the pointer is on it
	var foe := Color.RED

	func _init(id_: int, foe_: Color) -> void:
		id = id_
		foe = UnitNode.sides.get("B", ArmyBar.theirs(foe_))
		name = "Field%d" % id
		size = Vector2(WIDE, TALL)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		visible = false

	func to(now: Array, at_once := false) -> void:
		for s in 2:
			var n := float(now[s])
			if absf(n - val[s]) < 0.01: continue
			if n < val[s] and not at_once: was[s] = maxf(was[s], val[s]); hold[s] = 0.7
			else: was[s] = n
			val[s] = n
		queue_redraw()

	func step(d: float) -> void:
		var busy := false
		if going: shown -= d * 3.0; busy = true
		elif shown < 1.0: shown = minf(1.0, shown + d * 3.0); busy = true
		for s in 2:
			if hold[s] > 0.0: hold[s] -= d; busy = true
			elif was[s] > val[s]: was[s] = move_toward(was[s], val[s], d * 34.0); busy = true
		modulate.a = clampf(shown, 0.0, 1.0)
		if busy: queue_redraw()

	func _draw() -> void:
		var r := Rect2(0, 0, WIDE, TALL)
		draw_style_box(UIKit.box(Color(UIKit.GLAZE, 0.94), UIKit.GOLD if over or threat > 0.0 else Color(UIKit.GOLD, 0.55), 1, 6, 0), r)
		var mid := WIDE * 0.5
		var y := 5.0
		var h := TALL - 10.0
		var full := mid - 9.0
		for s in 2:
			var way := -1.0 if s == 0 else 1.0
			var from := mid + way * 3.0
			var bit := func(a: float, z: float, col: Color, y_: float, h_: float) -> void:
				if z > a: draw_rect(Rect2(minf(from + way * a, from + way * z), y_, z - a, h_), col)
			bit.call(0.0, full, Color(0, 0, 0, 0.6), y, h)
			var col: Color = UnitNode.sides.get("A", ArmyBar.OURS) if s == 0 else foe
			if val[s] <= LOW: col = col.lightened(0.25)
			var now: float = full * val[s] / 100.0
			bit.call(now, full * was[s] / 100.0, Color("#f6e2b8", 0.85), y, h)
			bit.call(0.0, now, col, y, h)
			bit.call(0.0, now, col.lightened(0.3), y, 2.5)
			if s == 1 and threat > 0.0 and now > 0.0:
				var cut := minf(maxf(full * threat / 100.0, 2.0), now)
				bit.call(now - cut, now, Color("#f6e2b8", 0.95), y - 1.0, h + 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(mid, 1), Vector2(mid + 6, TALL * 0.5), Vector2(mid, TALL - 1), Vector2(mid - 6, TALL * 0.5)]), UIKit.GOLD)

func _init(view: BattleView) -> void:
	v = view
	name = "FieldBars"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	v.hud.army.fields = self
	sync()

func _exit_tree() -> void:
	if is_instance_valid(v) and is_instance_valid(v.hud) and v.hud.army.fields == self: v.hud.army.fields = null

func _w() -> War: return v.b.scenario as War
## the screen shows what the rules have, and not something they are ahead of
func _still() -> bool: return not v.busy and v._playing == 0

# ------------------------------------------------------------------ the fields as they stand

## as the rules have them now, with nothing to show about it
func sync() -> void:
	v.hud.army.sync(v.b)
	var open := {}
	for f: Dictionary in Fields.open(v.b):
		open[int(f.id)] = true
		var x := _bar(int(f.id))
		x.ids = [f.A.ids.duplicate(), f.B.ids.duplicate()]
		x.to(f.shown)
	for id: int in bars: if not open.has(id): (bars[id] as Bar).going = true
	var lie := {}
	for f: Dictionary in Fields._all(v.b):
		if f.broke == "" or int(f.at) < 0: continue
		lie[int(f.id)] = true
		if not wagons.has(int(f.id)): leave(int(f.id), str(f.broke), int(f.at), false)
	for id: int in wagons.keys(): if not lie.has(id): clear_away(id)
	_make_ready()

func _bar(id: int) -> Bar:
	if bars.has(id): bars[id].going = false; return bars[id]
	var x := Bar.new(id, Color(DB.fac(_w().state.foe).css))
	bars[id] = x
	add_child(x)
	x.mouse_entered.connect(func() -> void: x.over = true; x.queue_redraw(); _light(x))
	x.mouse_exited.connect(func() -> void: _unlight(x))
	x.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			x.accept_event()
			look(x)
			if v.touch: _light(x))
	return x

func _unlight(x: Bar) -> void:
	if not x.over: return
	x.over = false
	x.queue_redraw()
	v.field.clear_marks(LAYER)
	v.hud.hover_tip("")

## which companies are in it, and the numbers
func _light(x: Bar) -> void:
	v.field.clear_marks(LAYER)
	for s in 2:
		for id: int in x.ids[s]:
			var u := v.b.unit_by_id(id)
			if u and u.alive() and v.nodes.has(id): v.field.mark(v.field.cell_at_world(v.nodes[id].position.x, v.nodes[id].position.z), "target" if s else "move", LAYER)
	v.hud.hover_tip(UIKit.tip(words(v.b, x.id, [ceili(x.val[0]), ceili(x.val[1])]), 52))

## the numbers of one field in words. `now`: [ours, theirs] as they are on the screen
static func words(b: Battle, id: int, now: Array) -> String:
	var f := Fields.by_id(b, id)
	if f.is_empty(): return ""
	var out := "[b]%s[/b]" % Battles.of(b.scenario as War, id).get("n", "The armies here")
	for s in 2:
		var side := "A" if s == 0 else "B"
		var n := Fields.standing(b, f, side)
		out += "\n%s [b]%d[/b] of 100, %d of %d companies in order" % ["Ours" if s == 0 else "Theirs", now[s], n, Fields.came(f, side)]
	out += "\nAn army breaks at 0, or down to its last company."
	for s in 2: if now[s] > 0 and now[s] <= Army.FAINT: out += " %s breaks when this turn ends." % ["Ours", "Theirs"][s]
	return out

func look(x: Bar) -> void:
	var pts: Array[Vector3] = []
	for s in 2: for id: int in x.ids[s]: if v.nodes.has(id): pts.append(v.nodes[id].position)
	if pts.is_empty() or v.busy: return
	v.show_all(pts, 34.0, 110.0)

## A blow is being weighed up: what it would take off their army is hatched on the bar of that fight. Gives back what it
## would take off their will, which is something only when it breaks them
func threaten(n: float) -> float:
	var t: Unit = v.plan.get("t")
	var f := Fields.of(v.b, t) if n > 0.0 and t else {}
	for id: int in bars:
		var x: Bar = bars[id]
		var to := n if f.size() and int(f.id) == id else 0.0
		if not is_equal_approx(to, x.threat): x.threat = to; x.queue_redraw()
	return float(-Will.BROKEN) if f.size() and n >= 100.0 else 0.0

# ------------------------------------------------------------------ where they hang

func _process(d: float) -> void:
	if _still() and _changed(): sync()
	if bars.is_empty(): return
	var cam := v.rig.cam
	var vs := get_viewport_rect().size
	var top := v.hud.under() + 2.0
	# in among the men with the panels put away, there is only the fight to look at
	var away: bool = v.hud._cleared or v.b.over or v.drawing or (v.hud.modal != null and v.hud.modal) or (v.war_ui != null and v.war_ui.hall != null)
	for id: int in bars.keys():
		var x: Bar = bars[id]
		x.step(d)
		if x.going and x.shown <= 0.0: _unlight(x); bars.erase(id); x.queue_free(); continue
		var lo := Vector2(INF, INF)
		var sum := 0.0
		var n := 0
		for s in 2:
			for one: int in x.ids[s]:
				var m: UnitNode = v.nodes.get(one)
				if m == null or m.routed: continue
				var p := m.global_position + Vector3(0, 3.6, 0)
				if cam.is_position_behind(p): continue
				var at := cam.unproject_position(p)
				if at.x < 0.0 or at.x > vs.x or at.y < top or at.y > vs.y - 40.0: continue
				lo.y = minf(lo.y, at.y)
				sum += at.x
				n += 1
		# with a page open at the side the fight behind it can wait
		if n > 0 and v.war_ui and v.war_ui.side.visible and v.war_ui.side.get_global_rect().has_point(Vector2(sum / n, maxf(top, lo.y))): n = 0
		var on := n > 0 and not away
		# somebody is speaking there: what he says is read first
		if on and _spoken_over(Rect2(Vector2(clampf(sum / n, WIDE * 0.5 + 64.0, vs.x - WIDE * 0.5 - 8.0) - WIDE * 0.5, maxf(top, lo.y - 24.0 - OVER - TALL) - x.off), x.size)): on = false
		if on != x.visible:
			x.visible = on
			x.off = 0.0
			if not on: _unlight(x)
		if not on: continue
		var want := Vector2(clampf(sum / n, WIDE * 0.5 + 64.0, vs.x - WIDE * 0.5 - 8.0) - WIDE * 0.5, maxf(top, lo.y - 24.0 - OVER - TALL))
		# up a row at a time until it isn't over anybody's plate
		var up := 0.0
		for i in 5:
			var r := Rect2(want - Vector2(0, up), x.size).grow(3.0)
			var hit := _taken().any(func(p: Rect2) -> bool: return p.intersects(r))
			if not hit or want.y - up - 14.0 < top: break
			up += 14.0
		# no room above it: it goes to one side, or it waits until there is some
		var side := _beside(Rect2(want - Vector2(0, up), x.size), vs.x)
		if side == INF:
			x.visible = false
			_unlight(x)
			continue
		want.x += side
		x.off = lerpf(x.off, up, 1.0 - exp(-d * 10.0))
		x.position = (want - Vector2(0, x.off)).round()

## where something is to be read already: the plates, and the plans at the top on the left
func _taken() -> Array: return v.plates + v.kept + (v.counsel.rects() if v.counsel else [])

func _beside(r: Rect2, wide: float) -> float:
	for by: float in [0.0, -60.0, 60.0, -120.0, 120.0, -180.0, 180.0]:
		var q := Rect2(r.position + Vector2(by, 0), r.size).grow(1.0)
		if q.position.x < 64.0 or q.end.x > wide - 8.0: continue
		if not _taken().any(func(p: Rect2) -> bool: return p.intersects(q)): return by
	return INF

func _spoken_over(r: Rect2) -> bool:
	for c: Control in [v.hud._bub if is_instance_valid(v.hud._bub) else null, v.hud.dlg, v.hud.hint]:
		if c and c.visible and c.get_global_rect().grow(4.0).intersects(r): return true
	return false

func _changed() -> bool:
	var n := 0
	var lie := 0
	for f: Dictionary in _w().state.fields:
		if f.broke != "":
			if int(f.at) >= 0: lie += 1; if not wagons.has(int(f.id)): return true
			continue
		n += 1
		var x: Bar = bars.get(int(f.id))
		if x == null or x.going or x.val[0] != float(f.shown[0]) or x.val[1] != float(f.shown[1]) or x.ids[0].size() != f.A.ids.size() or x.ids[1].size() != f.B.ids.size(): return true
	if lie != wagons.size(): return true
	return bars.values().filter(func(x: Bar) -> bool: return not x.going).size() != n

# ------------------------------------------------------------------ what happens

## an event of War's. True when it is one of these and has been shown
func play(e: Dictionary) -> bool:
	match str(e.e):
		"will": v.hud.army.willed(e)
		"ledger": if not e.has("field"): return false
		"field": await _field(e)
		"chase": await PursuitView.war_event(v, e)
		_: return false
	return true

func _field(e: Dictionary) -> void:
	var id := int(e.id)
	match str(e.what):
		"open":
			var x := _bar(id)
			x.ids = [_as_set(e.A), _as_set(e.B)]
			_make_ready()
			await BattleCard.play(v, e)
		"bar": if bars.has(id): bars[id].to([e.A, e.B])
		"close": _close(id)

static func _as_set(l: Array) -> Dictionary:
	var out := {}
	for id: Variant in l: out[int(id)] = true
	return out

func _close(id: int) -> void:
	if bars.has(id): bars[id].going = true; _unlight(bars[id])

## the fight a company is in, as the screen has it
func of(id: int) -> Bar:
	for x: Bar in bars.values(): if not x.going and (x.ids[0].has(id) or x.ids[1].has(id)): return x
	return null

## one side of it has broken: the bar has nothing more to say
func broke(id: int) -> void: _close(id)

# ------------------------------------------------------------------ what a broken army leaves

func leave(id: int, whose: String, i: int, fresh := true) -> Baggage:
	if wagons.has(id): return wagons[id]
	var w := Baggage.new(v, whose, v.b.map.cells[i])
	wagons[id] = w
	v.add_child(w)
	w.come(fresh)
	return w

func clear_away(id: int) -> void:
	var w: Baggage = wagons.get(id)
	wagons.erase(id)
	if is_instance_valid(w): w.go()

## is this one of the hexes they stand on
func wagon_at(c: Cell) -> Baggage:
	for w: Baggage in wagons.values(): if is_instance_valid(w) and w.at == c: return w
	return null

# ------------------------------------------------------------------ made ready before it's wanted

## The men of an army in a field may throw their shields away. What they look like then is made a kit to a picture while
## the fight goes on, and not when they break. (Companies are raised in War that weren't there when it was warmed)
func _make_ready() -> void:
	if _making or v.preview or DisplayServer.get_name() == "headless": return
	_making = true
	# who they are is written down first: a fight can be over and its bar gone while this waits for its pictures
	var kits: Array[String] = []
	for x: Bar in bars.values():
		for s in 2:
			for id: int in x.ids[s]:
				var n: UnitNode = v.nodes.get(id)
				if n == null: continue
				for m: Dictionary in n.men:
					var k := Crowd.emptied(str(m.kit))
					if k == "" or _ready_kits.has(k): continue
					_ready_kits[k] = true
					kits.append(k)
	for k in kits:
		for l: String in Crowd.LODS + ["@dot"]:
			await v.own_picture()
			if not is_inside_tree(): return
			Crowd.mesh(k + l)
	_making = false

## once behind the curtain: the wagon, and the signs under the bar of will
func warm(stage: Node3D, at: Vector3) -> void:
	for ic: String in ArmyBar.WILL.values(): Icons.tex(ic, 36)
	for ic: String in PursuitCards.ICON.values(): Icons.tex(ic, 42)
	for k: String in ["wagon_body", "wagon_wheel", "wagon_spill"]:
		var mi := MeshInstance3D.new()
		mi.mesh = WagonNode.part(k)
		mi.material_override = v.fleet._hull_mat
		stage.add_child(mi)
		mi.global_position = at

# ------------------------------------------------------------------ those who broke

## turns until a broken company is in order again
static func back_in(b: Battle, u: Unit) -> int: return maxi(1, int(b.scenario.state.broken.get(u.id, b.turn + 1)) - b.turn)

static func rallies(b: Battle, u: Unit) -> String:
	var n := back_in(b, u)
	return "Broke and ran. In order again %s if no enemy is beside them" % ("next turn" if n == 1 else "in %d turns" % n)

## for the pointer over a company
static func about(b: Battle, u: Unit) -> String:
	return "\n[color=#e5a184]%s[/color]" % rallies(b, u) if Fields.is_broken(b, u) else ""

func hex_words(c: Cell) -> String:
	var w := wagon_at(c) if c else null
	return w.words() if w else ""
