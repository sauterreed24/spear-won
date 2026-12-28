extends Node
## A player who means it, for proving a build: he plays whole chapters of the story through the game's own screens with a real
## pointer, picks his blows by the forecast, and takes a picture of every page he meets and of each turn's lines, forecasts and count.
## It says so when the drawn line, the forecast, the count on the screen and what then happened don't agree.
## Usage, from game/:
##   OUT=dir FROM=1 LAST=3 HOW=win,lose,win XDG_DATA_HOME=dir/home BODY=$PWD/../tools/godot/whole_story.gd xvfb-run -a -s "-screen 0 1366x768x24" \
##     godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1366x768 -s ../tools/godot/play_by_hand_run.gd
## FROM and LAST are chapters (0 is the Beach). HOW is what to do in each: win, lose (he stands and takes it, then leaves by the page for the
## rear), flee (asks for the retreat while it's still being fought), again (loses, fights again and wins). DEAD=1: the king is dead.
## CAMP: a campaign file to start from in place of a new one
## GIVE=mine, his or theirs: whom to shout. Without a FROM the save there is played on. WAR=mac plays a War instead, for TURNS turns.
var out := OS.get_environment("OUT")
var m: Main
var n := 0                       ## pictures so far
var seen := {}
var done := false
var how: PackedStringArray
var last := ""
var shots := {}                  ## how many of each kind there are from this battle
var lost := 0
var tidy := 0                    ## how often a company had to be picked up without the pointer

func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func fr(k: int) -> void: for i in k: await get_tree().process_frame
func secs(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
## the ground isn't drawn between pictures, or a battle would take an hour without a graphics chip
func shot(t: String) -> void:
	get_viewport().disable_3d = false
	await fr(6)
	await RenderingServer.frame_post_draw
	n += 1
	get_tree().root.get_texture().get_image().save_jpg("%s/%03d-%s.jpg" % [out, n, t.to_lower().replace(" ", "-").validate_filename().replace("|", "-").left(60)], 0.86)
	print("[%d] %s   %ds" % [n, t, Time.get_ticks_msec() / 1000])
	get_viewport().disable_3d = true
func bad(t: String) -> void: print("PROBLEM ", t, "   after: ", last)

func move(p: Vector2) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = p; mv.global_position = p; mv.relative = Vector2(1, 1)
	get_viewport().push_input(mv, true)
func click(p: Vector2) -> void:
	move(p)
	for d: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p
		get_viewport().push_input(e, true)
		await fr(1)
func words(b: Node) -> String:
	if b is Button and b.text != "": return b.text.replace("\n", " | ")
	if b.has_meta("k"): return "k:" + str(b.get_meta("k"))
	var l := b.find_children("*", "Label", true, false)
	return (l[0] as Label).text if l.size() else str(b.name)
func buttons(x: Node, l: Array) -> void:
	if x is CanvasItem and not x.is_visible_in_tree() or x.is_queued_for_deletion(): return
	if x is BaseButton and not x.disabled: l.append(x)
	for c in x.get_children(): buttons(c, l)
func reach(b: Control) -> bool:
	var p := b.get_global_rect().get_center()
	if not get_viewport().get_visible_rect().has_point(p): return false
	move(p)
	var h := get_viewport().gui_get_hovered_control()
	return h == b or h != null and b.is_ancestor_of(h)
func hits() -> Array:
	var l := []
	buttons(m, l)
	return l.filter(reach)
func press(b: Control) -> void:
	last = "press " + words(b)
	print("   ", last)
	await click(b.get_global_rect().get_center())
	await fr(3)
func find(kind: Variant) -> Node:
	for x in m.find_children("*", "", true, false):
		if is_instance_of(x, kind) and not x.is_queued_for_deletion() and (not x is CanvasItem or x.is_visible_in_tree()): return x
	return null

func _ready() -> void: _go()
func _go() -> void:
	how = env("HOW", "win").split(",")
	m = load("res://view/main.tscn").instantiate()
	get_tree().root.add_child(m)
	await fr(10)
	get_viewport().scaling_3d_scale = float(env("SCALE", "0.75"))
	if OS.get_environment("WAR") != "": await _war(); print("DONE"); get_tree().quit(); return
	if OS.get_environment("FROM") != "":
		var ch := int(OS.get_environment("FROM"))
		# CAMP: a campaign a bot has brought this far (story_probe.gd's CAMPS), for an army that has fought its way here
		var c := Campaign.load_from(OS.get_environment("CAMP")) if OS.get_environment("CAMP") != "" else Campaign.create()
		if OS.get_environment("CAMP") != "":
			for k: String in c.data.flags.keys(): if k in ["map_" + str(c.chapter_meta().id), "int_" + str(c.chapter_meta().id)]: c.data.flags.erase(k)
		c.data.ch = ch
		c.data.diff = float(env("DIFF", "1.0"))
		if ch > 1: c.data.flags.eryxPath = env("ROAD", "eryxA")
		if ch > 0 and OS.get_environment("CAMP") == "": c.data.menon_wreaths = [{"ch": 0, "why": "Broke three at the Beach"}]; c.data.wears = "menon"
		if OS.get_environment("WEARS") != "": c.data.wears = OS.get_environment("WEARS")
		if OS.get_environment("DEAD"): King.of(c).alive = false; c.data.flags.kingDead = true
		for x: String in env("BONES", "").split(",", false): c.data.rivals[x.get_slice("=", 0)].bone = int(x.get_slice("=", 1))
		c.save()
		m.camp = c
		if ch == 0: m._start(c)
		else: m._open_camp()
	else:
		for b: Control in hits():
			if words(b).begins_with("Continue"): await press(b); break
	var t0 := Time.get_ticks_msec()
	while not done and Time.get_ticks_msec() - t0 < int(env("SECS", "3000")) * 1000: await _step()
	print("picked up without the pointer: ", tidy)
	print("DONE")
	get_tree().quit()

## a picture of a page the first time he meets it
func page(k: String, wait := 0.7) -> void:
	if seen.has(k): return
	seen[k] = true
	await secs(wait)
	await shot(k)

## what to do with an army that has broken
func _broken(tag: String) -> bool:
	var c := find(PursuitCards) as PursuitCards
	if c == null or c.is_queued_for_deletion(): return false
	await page(tag + "their army is broken", 1.2)
	if not is_instance_valid(c): return true
	var l := c.cards.duplicate()
	if env("CHASE", "ride") == "go": l.reverse()
	for x: Button in l:
		if is_instance_valid(x) and not x.disabled: await secs(0.8); await press(x); await secs(0.6); break
	return true

func _step() -> void:
	await fr(2)
	if await _broken("ch%d " % (int(m.camp.data.ch) if m.camp else 0)): return
	if m._curtain != null and is_instance_valid(m._curtain): await secs(0.2); return
	var v: BattleView = m.view if is_instance_valid(m.view) else null
	var ch := int(m.camp.data.ch) if m.camp else 0
	if ch > int(env("LAST", "7")): await secs(1.0); done = true; return
	var tag := "ch%d " % ch
	# films
	var sh := find(ShoutScene) as ShoutScene
	if sh:
		if sh._cards.is_empty() or not sh._row.visible: return
		if sh.picked != "":
			if sh._now == 1 and sh._st > 1.4: await page(tag + "shout the cry", 0.0)
			if sh._now == 2 and sh._st > 1.0: await page(tag + "shout the answer", 0.0)
			return
		await secs(0.8)
		await page(tag + "shout two names")
		var w := env("GIVE", "theirs")
		var k: String = "menon" if w == "mine" else sh.page.who if w == "his" else sh.page.earned
		print("   the page: ", sh.page.who, " ", sh.page.his, " v ", sh.page.mine, " earned ", sh.page.earned, " ", sh.page.options.map(func(o: Dictionary) -> String: return "%s: %s" % [o.k, o.d]))
		var card: Control = sh._cards[0]
		for c in sh._cards: if c.get_meta("k") == k and not c.disabled: card = c
		await press(card)
		var end := Time.get_ticks_msec()
		while is_instance_valid(sh) and sh.is_inside_tree() and Time.get_ticks_msec() - end < 60000:
			await fr(1)
			if not is_instance_valid(sh): break
			if sh._now == 1 and sh._st > 1.2: await page(tag + "shout the cry", 0.0)
			if is_instance_valid(sh) and sh._now == 2 and sh._st > 1.0: await page(tag + "shout the answer", 0.0)
			if is_instance_valid(sh) and sh._now == 2 and sh._st > 4.0: await page(tag + "shout what they say", 0.0)
		print("   the shout took ", (Time.get_ticks_msec() - end) / 1000.0)
		return
	var film := find(Opening) as Opening
	if film:
		if film is Telling and film._now >= 0 and film._st > 2.6: await page(tag + "film " + film.get_script().get_global_name() + " " + str(film.shots[film._now].get_script().get_global_name()), 0.0)
		return
	var rear := find(RearPage) as RearPage
	if rear:
		await page(tag + "the rear")
		await press(rear._btns[0])
		await shot(tag + "the rear chosen")
		await press(rear._go)
		return
	var hud: Hud = v.hud if v else null
	if hud and hud.dialogue_open(): await _talk(hud, tag); return
	if m.ui:
		for h in m.ui.get_children():
			if h is Hud and (h as Hud).dialogue_open(): await _talk(h, tag); return
	var men := find(MenScreen)
	if men:
		await page(tag + "men " + str(men.get_script().get_global_name()))
		var l := hits().filter(func(x: Control) -> bool: return men.is_ancestor_of(x))
		if l.size(): await press(l[-1])
		else: await click(get_viewport().get_visible_rect().size * 0.5)
		return
	var map := find(RoadMap) as RoadMap
	if map:
		if map.walking: return
		await page(tag + "the road")
		if map._go.is_visible_in_tree() and not map._go.disabled: await press(map._go)
		else:
			for c: Control in map._cards:
				if is_instance_valid(c) and c.mouse_filter != Control.MOUSE_FILTER_IGNORE: await click(c.get_global_rect().get_center()); await secs(0.4)
		return
	var camp := find(CampScreen) as CampScreen
	if camp: await _camp(camp, tag); return
	if hud and is_instance_valid(hud.modal): await _choice(tag); return
	if v and not v.preview:
		if v.b.over: await _choice(tag); return
		if v.busy and not v.drawing and not v.royal.throwing:
			if hits().any(func(x: Control) -> bool: return not v.is_ancestor_of(x)): await _choice(tag)
			return
		await _fight(v, tag)
		return
	await _choice(tag)

func _talk(h: Hud, tag: String) -> void:
	await page("talk " + h.dlg_name.text, 0.3)
	await click(get_viewport().get_visible_rect().size * Vector2(0.5, 0.4))

func _choice(tag: String) -> void:
	var l := hits()
	if l.is_empty(): return
	var names := l.map(words)
	var here: Array = l.filter(func(x: Control) -> bool: return x.get_parent() != null)
	var head := "+".join(names.slice(0, 3)).left(46)
	if names.any(func(t: String) -> bool: return t in ["Fight again", "To camp", "Act I ends", "Sail for Africa", "Act II ends"]) or not "Library" in names: await page(tag + "page " + head, 0.8)
	var way := _how()
	for want: String in (["Sound the retreat"] if way in ["lose", "flee"] else ["Fight again"]) + ["To camp", "Act I ends", "Sail for Africa", "Act II ends", "The men", "Fight again"]:
		for x: Control in here:
			if not is_instance_valid(x) or words(x) != want: continue
			if want == "Fight again": lost += 1
			await press(x)
			return
	for x: Control in here:
		if is_instance_valid(x) and not words(x) in ["Save and leave", "Menu"]: await press(x); return

func _how() -> String:
	var i := (int(m.camp.data.ch) if m.camp else 0) - int(env("FROM", "0"))
	var w: String = how[i] if i >= 0 and i < how.size() else how[-1]
	return "win" if w == "again" and lost > 0 else w

func _camp(c: CampScreen, tag: String) -> void:
	await page(tag + "camp", 1.4)
	var s := find(GamesStrip) as GamesStrip
	if s and not seen.has(tag + "strip"):
		seen[tag + "strip"] = true
		var f: Control = s.faces[1]
		move(f.get_global_rect().get_center())
		await secs(0.6)
		await shot(tag + "camp the standing")
	var l := hits()
	for x: Control in l:
		if is_instance_valid(x) and words(x).begins_with("Fill the ranks"): await press(x); return
	if c._answers and c._answers.get_child_count() and not seen.has(tag + "answered"):
		seen[tag + "answered"] = true
		var a: Control = c._answers.get_child(0)
		if a is BaseButton and not a.disabled and reach(a): await press(a); await secs(0.5); await shot(tag + "camp answered")
		return
	if not seen.has(tag + "drilled"):
		seen[tag + "drilled"] = true
		if await _drill(c, tag): return
	for x: Control in l:
		if is_instance_valid(x) and (words(x).begins_with("To battle") or words(x).begins_with("March") and not words(x).begins_with("March with")):
			shots = {}
			await press(x)
			return
	print("   nothing to march with: ", l.map(words))
	await secs(1.0)

## a drill for everybody who can have one, by the pointer
func _drill(c: CampScreen, tag: String) -> bool:
	var did := false
	for r: Dictionary in m.camp.data.roster.duplicate():
		var called: String = r.get("name", DB.unit(r.t).n)
		if not is_instance_valid(c): return true
		for x: Control in hits():
			if is_instance_valid(x) and c.is_ancestor_of(x) and words(x) == called: await press(x); await secs(0.3); break
		var open: Array = hits().filter(func(x: Control) -> bool: return words(x) == "Choose a drill")
		if open.is_empty(): continue
		await press(open[0])
		await secs(0.4)
		var had := JSON.stringify(r)
		var board := find(DrillBoard) as DrillBoard
		if board == null: bad("the drills didn't open"); continue
		for col: Dictionary in board._cols:
			var i: int = col.opts.find_custom(func(k: String) -> bool: return board.state(col, k) == "open")
			if i < 0: continue
			await click(board.get_global_transform_with_canvas() * (board._pos(col, i) + Vector2(60, 20)))
			await secs(0.3)
			if JSON.stringify(r) == had: bad("a drill was pressed and nothing came of it, " + called)
			else: print("   drilled ", called, " ", r.get("tr", []))
			await page(tag + "a drill chosen", 0.2)
			did = true
			break
		for x: Control in hits(): if is_instance_valid(x) and words(x) == "Close": await press(x); break
		await secs(0.3)
	return did

# ------------------------------------------------------------------ a battle

func tap(v: BattleView, p: Vector3, up: float) -> void:
	v.rig.look_at_point(p, 42.0)
	v.rig.snap()
	await fr(2)
	if is_instance_valid(v): await click(v.rig.cam.unproject_position(p + Vector3(0, up, 0)))
	await fr(3)
func settle(v: BattleView) -> void:
	var t := Time.get_ticks_msec()
	while is_instance_valid(v) and v.busy and not is_instance_valid(v.hud.modal) and not v.hud.dialogue_open() and not v.b.over and find(Opening) == null and find(MenScreen) == null and find(PursuitCards) == null:
		await fr(1)
		if Time.get_ticks_msec() - t > 90000: bad("busy for 90 s"); return
func some(v: BattleView, k: String, most: int) -> void:
	shots[k] = int(shots.get(k, 0)) + 1
	if shots[k] <= most: await shot("ch%d t%d %s" % [v.b.chapter, v.b.turn, k])

func _fight(v: BattleView, tag: String) -> void:
	var b := v.b
	v.spd = float(env("SPD", "20"))
	if v.drawing:
		await some(v, "drawing up", 1)
		await press(v.hud.end_btn)
		return
	if v.royal.throwing:
		await some(v, "the spear", 1)
		var far: int = -1
		for i: int in v.royal.zone: if far < 0 or v.royal.zone[i] > v.royal.zone[far]: far = i
		if far >= 0: await tap(v, v.field.cell_pos(b.map.cells[far]), 0.0)
		var l := []
		buttons(v.hud.forecast, l)
		if l.size(): await press(l[0])
		else: await press(v.hud.end_btn)          # somebody was standing there, and the click was about him
		return
	if b.phase != "player" or not b.turn_started: return
	if not shots.has("begun"):
		shots.begun = true
		print("   his captain: ", b.scenario.state.get("captain", {}))
	await _wing_look(v)
	var way := _how()
	if way == "flee" and v.hud.retreat_btn.is_visible_in_tree():
		await some(v, "the way out", 1)
		await press(v.hud.retreat_btn)
		return
	if way == "win": await _orders(v)
	if not is_instance_valid(v) or b.over or v.busy or is_instance_valid(v.hud.modal) or b.phase != "player": return
	await _end(v)

## his men, his lines and his card, as a player would look at them
func _wing_look(v: BattleView) -> void:
	var b := v.b
	if not Rivals.on(b) or shots.get("looked", 0) == b.turn: return
	shots.looked = b.turn
	_count(v)
	await secs(0.3)
	if b.turn in [1, 2, 3, 5, 8]:
		v._open_view(true)
		await fr(6)
		await some(v, "the field", 5)
	for u in Rivals.men(b):
		if not u.alive() or u.routed or u.hid or not v.nodes.has(u.id): continue
		v.rig.look_at_point(v.nodes[u.id].position, 48.0); v.rig.snap()
		await fr(3)
		move(v.rig.cam.unproject_position(v.nodes[u.id].position + Vector3(0, 1.2, 0)))
		await fr(8)
		print("   t%d %s: %s" % [b.turn, u.name, WingShow.next_move(b, u)])
		await some(v, "his line", 5)
		if b.turn in [2, 4]:
			await tap(v, v.nodes[u.id].position, 1.2)
			await fr(6)
			if v.info_unit != u: print("   (his card didn't open under the pointer)")
			else: await some(v, "his card", 2)
		break

func _count(v: BattleView) -> void:
	if not Rivals.on(v.b): return
	var now := Rivals.counts(v.b)
	if v.hud.army.leaves != now: bad("the count says %s and it is %s" % [v.hud.army.leaves, now])

func _orders(v: BattleView) -> void:
	var b := v.b
	var tried := {}
	var guard := 0
	while guard < 30 and is_instance_valid(v) and not b.over and b.phase == "player" and not v.busy and not is_instance_valid(v.hud.modal) and not v.hud.dialogue_open():
		guard += 1
		if v.hud.forecast.visible and v.aim_k == "":
			var l := []
			buttons(v.hud.forecast, l)
			if l.size(): await press(l[-1]); await settle(v); continue
		var best := {}
		for u in b.side_units("A"):
			if tried.has(u.id) or not b.can_order(u) or b.cp < b.cost(u) and u.paid < 0 or not Rivals.obeys(b, u): continue
			for t in b.side_units("B"):
				if t.hid or t.unseen: continue
				var at := b.attack_spot(u, t, u.moved_now)
				if at == null: continue
				var f := b.forecast_with(u, t, at, {})
				var s: float = f.a.dmg + f.kill_p * 60.0 - (f.c.dmg if f.c else 0.0) * (1.6 if u.hero or u.king else 0.8)
				if u.hero and (u.hp < u.maxhp * 0.7 or b.turn < 3 or b.map.neighbors(at).filter(func(c: Cell) -> bool: return b.unit_at(c) != null and b.unit_at(c).side == "B").size() > 1): continue
				var says: Array = b.stakes(u, t, at, f).says
				if says.any(func(x: String) -> bool: return x.begins_with("Saves")): s += 60
				if best.is_empty() or s > best.s: best = {"u": u, "t": t, "s": s, "at": at, "says": says}
		if best.is_empty() or best.s < 4.0: break
		var a: Unit = best.u
		var d: Unit = best.t
		tried[a.id] = true
		if not v.nodes.has(a.id): continue
		await tap(v, v.nodes[a.id].position, 1.0)
		if v.sel != a: tidy += 1; await v._select(a)
		if not is_instance_valid(v) or v.sel != a: continue
		last = "%s at %s" % [a.name, d.name]
		if not v.nodes.has(d.id): continue
		await tap(v, v.nodes[d.id].position, 1.0)
		if v.plan.get("t") != d and v.sel == a and not v.busy: tidy += 1; v._plan_attack(a, d)
		await fr(4)
		if not is_instance_valid(v) or v.plan.get("t") != d: continue
		var says: Array = best.says
		if says.size(): await some(v, "forecast " + str(says[0]).get_slice(".", 0), 1 if shots.size() > 26 else 2)
		var was := _state(b)
		var l := []
		buttons(v.hud.forecast, l)
		if l.size() < 2: bad("no blow to press"); continue
		await press(l[-2])
		await settle(v)
		if not is_instance_valid(v): return
		var now := _state(b)
		if says.size() or was != now: print("   t%d %s on %s, said %s: %s -> %s%s" % [b.turn, a.name, d.name, says, was, now, "  they ran" if d.routed or not d.alive() else ""])
		_count(v)
		if b.over or is_instance_valid(v.hud.modal) or v.hud.dialogue_open(): return
	await _march(v)

func _state(b: Battle) -> Array:
	if not Rivals.on(b): return []
	var r := Rivals.of(b)
	return [Rivals.counts(b), Rivals.bone(b, r.who), "saved" if r.saved else "", "stolen" if r.stolen else ""]

## everybody else goes towards the nearest of theirs
func _march(v: BattleView) -> void:
	var b := v.b
	for u in b.side_units("A"):
		if not is_instance_valid(v) or b.over or v.busy or is_instance_valid(v.hud.modal) or b.phase != "player": return
		if not b.can_order(u) or b.cp < b.cost(u) or u.king or u.hero or u.moved_now or not Rivals.obeys(b, u): continue
		var foes := b.side_units("B").filter(func(o: Unit) -> bool: return not o.hid and not o.unseen and not o.routed)
		if foes.is_empty() or b.nearest_dist(u, foes) <= 1: continue
		var rg: Dictionary = b.move_range(u)
		var to: Cell = null
		var near := b.nearest_dist(u, foes)
		for i: int in rg:
			var c: Cell = b.map.cells[i]
			if b.unit_at(c): continue
			var far := 99
			for o: Unit in foes: far = mini(far, HexMap.dist(c, o))
			if far < near and far >= 2: near = far; to = c
		if to == null: continue
		await tap(v, v.nodes[u.id].position, 1.0)
		if v.sel != u: tidy += 1; await v._select(u)
		if not is_instance_valid(v) or v.sel != u: continue
		last = "march " + u.name
		await tap(v, v.field.cell_pos(to), 0.0)
		await settle(v)
		if not is_instance_valid(v) or v.sel != u or not v.moved: continue
		for x: Control in hits():
			if is_instance_valid(x) and words(x) == "Done": await press(x); await settle(v); break

func _end(v: BattleView) -> void:
	var b := v.b
	if v.sel: v._clear_sel()
	v.info_unit = null
	await fr(4)
	var turn := b.turn
	var plan: Dictionary = Rivals.plan(b).duplicate(true) if Rivals.on(b) else {}
	var before := _state(b)
	var due := {}
	for id: int in plan:
		var t := b.unit_by_id(plan[id].strike) if plan[id].strike >= 0 else null
		if t: due[id] = [t, t.routed]
	if shots.get("ended", 0) != turn:
		shots.ended = turn
		if b.turn in [1, 3, 4, 6]: await some(v, "before the turn ends", 4)
	last = "end turn %d" % turn
	await press(v.hud.end_btn)
	if v.hud.asking_end: await some(v, "end turn asks", 2); await press(v.hud.end_btn)
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(v) and v.busy and not v.hud.dialogue_open() and not is_instance_valid(v.hud.modal) and not b.over and find(PursuitCards) == null:
		await fr(1)
		if v.hud.has_node("CaptainBack"): await page("ch%d a captain is back" % b.chapter, 1.0)
		if Time.get_ticks_msec() - t0 > 120000: bad("the turn never came back"); break
	for id: int in due:
		var t: Unit = due[id][0]
		var u := b.unit_by_id(id)
		if t.his_t != turn and not due[id][1] and not (due.values().filter(func(x: Array) -> bool: return x[0] == t).size() > 1): bad("%s was drawn striking %s on turn %d and didn't (%s). He was company %d of %d and struck %s" % [u.name, t.name, turn, "ran" if t.routed else "%d left" % ceili(t.hp), plan.keys().find(id) + 1, plan.size(), b.units.filter(func(x: Unit) -> bool: return x.side == "B" and x.his_t == turn).map(func(x: Unit) -> String: return x.name)])
	if plan.size(): print("   end of t%d: %s -> %s; ours %d theirs %d, hearts %d %d" % [turn, before, _state(b), b.side_units("A").size(), b.side_units("B").size(), Army.morale(b, "A"), Army.morale(b, "B")])
	if is_instance_valid(v): _count(v)

# ------------------------------------------------------------------ a War

func _war() -> void:
	m._start_war({"pfac": env("WAR", "mac"), "foe": env("FOE", "car"), "size": env("SIZE", "s"), "seed": int(env("SEED", "11")), "diff": float(env("DIFF", "1.0"))})
	var t0 := Time.get_ticks_msec()
	var met := {}
	while Time.get_ticks_msec() - t0 < int(env("SECS", "2400")) * 1000:
		await fr(2)
		if m._curtain != null and is_instance_valid(m._curtain) or not is_instance_valid(m.view): continue
		var v: BattleView = m.view
		var b := v.b
		if v.preview or b.mode != "war": continue
		v.spd = float(env("SPD", "30"))
		if await _broken("war "): continue
		if v.landing and v.landing.film: continue
		if v.landing and v.landing.choosing: await secs(0.8); await click((v.landing.tags.values()[0].tag as Control).get_global_rect().get_center()); await secs(0.6); continue
		if v.hud.dialogue_open(): await _talk(v.hud, "war "); continue
		if find(WarPage): await page("war the last page", 1.5); return
		if is_instance_valid(v.hud.modal):
			await page("war " + str(v.hud.modal.get_script().get_global_name() if v.hud.modal.get_script() else "") + " " + "+".join(hits().map(words).slice(0, 2)).left(40), 1.2)
			var l := hits()
			if l.size(): await press(l[0])
			continue
		if b.over: continue
		if v.busy or b.phase != "player" or not b.turn_started: continue
		if b.turn > int(env("TURNS", "14")): return
		for u in b.side_units("B"):
			if v.wing.leads(u) and not u.unseen and u.alive() and not u.away and v.nodes.has(u.id):
				var c := WarCaptains.of(b, u)
				var k := "war captain %s met %d" % [c.name, int(c.get("met", 0))]
				if seen.has(k): continue
				seen[k] = true
				await tap(v, v.nodes[u.id].position, 1.2)
				await fr(8)
				await shot("war t%d the captain %s" % [b.turn, c.name])
				v.info_unit = null; v._refresh()
		await _war_hunt(v)
		if not is_instance_valid(v) or b.over or v.busy or is_instance_valid(v.hud.modal) or v.hud.dialogue_open(): continue
		for c: Dictionary in b.scenario.state.captains:
			if not met.has(str(c)): met[str(c)] = 1; print("   t%d captain %s" % [b.turn, c])
		await press(v.hud.end_btn)
		if v.hud.asking_end: await press(v.hud.end_btn)
		var t1 := Time.get_ticks_msec()
		while is_instance_valid(v) and v.busy and not v.hud.dialogue_open() and not is_instance_valid(v.hud.modal) and not b.over and find(PursuitCards) == null and Time.get_ticks_msec() - t1 < 180000:
			await fr(1)
			await _ran(v)
			if v.hud.has_node("CaptainBack"): await page("war a captain is back t%d" % b.turn, 1.0)

## a captain of theirs has just got away, or been taken: his words are over his men
func _ran(v: BattleView) -> void:
	for l in v.find_children("*", "Label3D", true, false):
		if not "gets away" in (l as Label3D).text or seen.has(l): continue
		seen[l] = true
		v.spd = 1.0
		await shot("war t%d %s" % [v.b.turn, l.text])
		v.spd = float(env("SPD", "30"))

## the rules' own player gives the orders in the open war, and the blows on a captain are struck here with the pointer
func _war_hunt(v: BattleView) -> void:
	var b := v.b
	for d in b.side_units("B"):
		if not v.wing.leads(d) or d.unseen or not d.alive(): continue
		for a in b.side_units("A"):
			if not is_instance_valid(v) or v.busy or b.over or not b.can_order(a) or a.hero or b.cp < b.cost(a) or d.routed or not d.alive(): continue
			if b.attack_spot(a, d, a.moved_now) == null: continue
			await tap(v, v.nodes[a.id].position, 1.0)
			if v.sel != a: tidy += 1; await v._select(a)
			await tap(v, v.nodes[d.id].position, 1.0)
			if v.plan.get("t") != d and v.sel == a and not v.busy: v._plan_attack(a, d)
			await fr(4)
			if not is_instance_valid(v) or v.plan.get("t") != d: continue
			await some(v, "war blow on a captain", 6)
			var l := []
			buttons(v.hud.forecast, l)
			if l.size() < 2: continue
			var run := d.routed
			await press(l[-2])
			if d.routed and not run: await secs(0.4); await shot("war t%d his company ran" % b.turn)
			await settle(v)
			if d.routed or not d.alive(): await shot("war t%d after he ran" % b.turn); print("   ", b.scenario.state.captains)
	if not is_instance_valid(v) or v.busy or b.over or is_instance_valid(v.hud.modal): return
	v._clear_sel()
	v.busy = true
	WarBot.new(b).turn()
	var shown := [false]
	(func() -> void: await v.play(b.take_events()); v.busy = false; await v._after(); shown[0] = true).call()
	while not shown[0] and is_instance_valid(v):
		await fr(1)
		await _ran(v)
		await _broken("war ")
