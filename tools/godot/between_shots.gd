extends Node
## Pictures of what happens between the battles, for looking at. Usage, from game/:
## OUT=dir WANT=shout xvfb-run -a -s "-screen 0 1366x768x24" godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1366x768 -s ../tools/godot/play_by_hand_run.gd
## with BODY set to this file's full path. CH is a chapter (eryxA, eryxB, halycus, lily, landing, tunis, byrsa, forks), DEAD=1 is after the
## king's death and MINE=1 is your day. WANT is one of the functions below without its want_
var out := OS.get_environment("OUT")
var key := OS.get_environment("CH") if OS.get_environment("CH") else "eryxA"
const AT := {"eryxA": 1, "eryxB": 1, "halycus": 2, "lily": 3, "landing": 4, "tunis": 5, "byrsa": 6, "forks": 7, "luceria": 8, "vesuvius": 9, "rome": 10}

func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n, " at ", Time.get_ticks_msec())
func secs(s: float) -> void: await get_tree().create_timer(s).timeout
func _go() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var w := get_window()
	var k := minf(w.size.x / 1600.0, w.size.y / 900.0)
	k = maxf(k, minf(minf(w.size.x / 440.0, w.size.y / 560.0), 1.0))
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(roundi(w.size.x / k), roundi(w.size.y / k))
	UIKit.init()
	for what in OS.get_environment("WANT").split(","): await call("want_" + what)
	get_tree().quit()

func camp_at(set_up := {}) -> Campaign:
	var c := Campaign.create()
	c.data.ch = AT[key]
	c.data.wears = "menon"
	c.data.menon_wreaths = [{"ch": 0, "why": "Broke three on the beach"}]
	c.data.hero.lvl = 4
	if OS.get_environment("DEAD"):
		King.of(c).alive = false
		c.data.flags.kingDead = true
	c.data.merge(set_up, true)
	return c

func battle(c: Campaign) -> Battle:
	var b := Chapters.make(key).build(c, 1.0, 7)
	b.auto = true
	b.start()
	b.take_events()
	return b

func want_shout() -> void:
	var c := camp_at()
	var b := battle(c)
	var r := Rivals.of(b)
	if OS.get_environment("MINE"): r.my_x = 4; r.his_x = 2
	else: r.his_x = 5; r.my_x = 3
	var page := Rivals.settle(c, b)
	var film := ShoutScene.new(c, b, page, Story.heard(GamesTalk.judgement(c, b, page), c.data.flags))
	var over := CanvasLayer.new()
	over.layer = 80
	add_child(over)
	over.add_child(film)
	film.play()
	print("asked for ", Time.get_ticks_msec())
	film.ask()
	await film.painted()
	print("painted ", Time.get_ticks_msec())
	for i in 5: await get_tree().process_frame; print(Time.get_ticks_msec())
	while film._cards.is_empty(): await get_tree().process_frame; if film._st > 4: film._go = true
	await secs(0.6)
	film.hot(0)
	await shot(key + "-1table")
	var k: String = page.options[1 if page.options.size() > 1 and OS.get_environment("MINE") else 0].k
	Rivals.judge(c, b, k)
	var said := Story.heard(GamesTalk.shouted(c, b, page, k), c.data.flags)
	film.shout(k, said)
	while film._now != 1: await get_tree().process_frame
	while film._st < 0.3: await get_tree().process_frame
	await shot(key + "-2breath")
	while film._st < 1.6: await get_tree().process_frame
	await shot(key + "-3cry")
	while film._now != 2: await get_tree().process_frame
	while film._st < 1.1: await get_tree().process_frame
	await shot(key + "-4answer")
	while film._st < 3.6: await get_tree().process_frame
	await shot(key + "-5answer")
	over.queue_free()

# ---- and through the game's own screens. The campaign is written to the save the pictures are made with, never a player's

var m: Main
func main_with(c: Campaign) -> void:
	if m: m.queue_free(); await get_tree().process_frame
	c.save()
	for p in [Main.BATTLE_SAVE]: DirAccess.remove_absolute(p)
	m = load("res://view/main.tscn").instantiate()
	add_child(m)
	for i in 4: await get_tree().process_frame

func until(f: Callable, most := 160.0) -> bool:
	var a := Time.get_ticks_msec()
	while not f.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() - a > most * 1000: print("waited too long"); return false
	return true

func find(kind: Variant) -> Node:
	for n in m.find_children("*", "", true, false): if is_instance_of(n, kind) and not n.is_queued_for_deletion(): return n
	return null

func through_talk() -> void:
	for h: Hud in m.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is Hud): if h.dlg and h.dlg.visible: h._next_line()

## the camp before CH with things to answer: SET is some of ask, envoy, back, bones
func want_camp() -> void:
	var c := camp_at()
	c.data.flags.eryxPath = "eryxA"
	var set_ := OS.get_environment("SET")
	c.data.rivals.perdiccas.wreaths = [{"ch": 1, "why": "Broke two at Lilybaeum"}, {"ch": 2, "why": "Broke four at the Halycus"}]
	c.data.rivals.craterus.wreaths = [{"ch": 1, "why": "Broke three at Eryx"}]
	c.data.rivals.craterus.bone = 1
	c.data.wears = "perdiccas"
	c.data.flags["map_" + str(c.chapter_meta().id)] = 1
	if "bones" in set_: c.data.rivals.ptolemy.bone = -1; c.data.rivals.ptolemy.since = 0; c.data.rivals.seleucus.bone = 0
	if "secret" in set_: c.data.rivals.perdiccas.secret = "due"
	c.data.flags["int_" + str(c.chapter_meta().id)] = 1
	for fate: String in ["captured", "waiting", "dead"]:
		if not fate in set_: continue
		var r: Dictionary = c.data.roster.pop_back()
		c.data.rear = {"fate": fate, "due": c.data.ch, "told": c.data.ch, "n": r.get("name", DB.unit(r.t).n), "cap": Company.title(r), "company": r, "led": "perdiccas"}
		c.data.last_retreat = int(c.data.ch) - 1
	if "waiting" in set_: Retreat.evening(c)
	c.data.talents = 420
	Rivals.trim(c)
	await main_with(c)
	m.camp = c
	m._open_camp()
	var tag := "%s-camp-%s" % [key, set_.replace(",", "_")]
	if "waiting" in set_:
		await until(func() -> bool: through_talk(); return find(Telling) != null)
		var f: Telling = find(Telling)
		for t: float in [0.9, 2.6, 4.6]:
			await until(func() -> bool: return f._now == 0 and f._st > t)
			await shot("%s-home%d" % [tag, int(t)])
		f._pressed_skip()
	if "secret" in set_:
		await until(func() -> bool:
			through_talk()
			return m.find_children("*", "Control", true, false).any(func(n: Node) -> bool: return n is Hud and is_instance_valid(n.modal)))
		await secs(0.6)
		await shot(tag + "-choice")
		return
	await until(func() -> bool: through_talk(); return find(CampScreen) != null and m._curtain == null)
	await secs(1.5)
	await shot(tag)
	var strip: GamesStrip = find(GamesStrip)
	strip.show_words("craterus")
	for f in strip.faces: f.queue_redraw()
	await secs(0.3)
	await shot(tag + "-hover")
	if "bones" in set_ or "captured" in set_:
		var cs: CampScreen = find(CampScreen)
		cs._answers.get_child(0).pressed.emit()
		await secs(0.4)
		if "captured" in set_:
			await until(func() -> bool: return find(Telling) != null and find(Telling)._st > 5.0)
			await shot(tag + "-paid")
			(find(Telling) as Telling)._pressed_skip()
			await secs(1.0)
		await shot(tag + "-answered")

func want_road() -> void:
	var c := camp_at()
	c.data.wears = OS.get_environment("WEARS") if OS.get_environment("WEARS") else "perdiccas"
	await main_with(c)
	m.camp = c
	m._clear()
	m._open_map()
	await secs(1.2)
	await shot("%s-road-%s" % [key, c.data.wears])

## a lost battle: the page, who holds the rear, the goodbye
func want_lost() -> void:
	var c := camp_at()
	c.data.wears = "menon"
	if key == "tunis": c.data.rivals.seleucus.bone = 0
	await main_with(c)
	m.camp = c
	var b := battle(c)
	var mine := b.side_units("A").filter(func(u: Unit) -> bool: return Rivals.yours(u) and not u.hero)
	for i in mine.size(): mine[i].hp = mine[i].maxhp * [0.8, 0.3, 0.6, 0.2][i % 4]
	await m._open(b, c, "Pictures")
	m.view.finished.connect(m._on_finished)
	m._pages()
	b.over = true; b.won = false; b.phase = "idle"; b.end_text = "The line broke and nobody could hold it."
	m._on_finished(false)
	await until(func() -> bool: through_talk(); return m.after.has("heard"))
	await secs(0.8)
	await shot(key + "-lost-1page")
	for bt: Button in m.find_children("*", "Button", true, false): if bt.text == Main.RETREAT: bt.pressed.emit(); break
	await secs(0.8)
	var pg: RearPage = find(RearPage)
	pg.pick(0)
	await secs(0.3)
	await shot(key + "-lost-2rear")
	pg._sound()
	await until(func() -> bool: return find(Telling) != null and find(Telling)._now == 0)
	var f: Telling = find(Telling)
	for t: float in [1.6, 5.0, 9.5]:
		await until(func() -> bool: return f._st > t)
		await shot("%s-lost-3bye%d" % [key, int(t)])
	f._pressed_skip()
	await until(func() -> bool: through_talk(); return m.find_children("*", "Button", true, false).any(func(x: Button) -> bool: return x.text in ["To camp", "Act I ends"]))
	await secs(0.4)
	await shot(key + "-lost-4away")

func want_peace() -> void:
	Peace.path = "user://shots-treaties.json"
	var w: War = load("res://tests/test_between_battles.gd").with_prisoners()
	var v := PeaceView.new()
	v.w = w
	v.mode = "herald"
	add_child(v)
	await secs(7.5)
	await shot("war-peace")
	v._guard._up = -100.0
	v.hand_back(v._held[0].cap)
	await secs(1.2)
	await shot("war-peace-back")
	v.queue_free()

## the shout from the two names to the army's answer, for --write-movie: it says between which frames to cut
func want_clip() -> void:
	var c := camp_at()
	var b := battle(c)
	var r := Rivals.of(b)
	r.his_x = 5; r.my_x = 3
	var page := Rivals.settle(c, b)
	var film := ShoutScene.new(c, b, page, Story.heard(GamesTalk.judgement(c, b, page), c.data.flags))
	var over := CanvasLayer.new()
	over.layer = 80
	add_child(over)
	over.add_child(film)
	film.play()
	film.ask()
	await film.painted()
	while film._cards.is_empty(): await get_tree().process_frame
	await secs(0.8)
	print("CLIP from ", Engine.get_process_frames())
	await secs(1.6)
	film.hot(0)
	await secs(1.2)
	var k: String = page.options[0].k
	Rivals.judge(c, b, k)
	await film.shout(k, Story.heard(GamesTalk.shouted(c, b, page, k), c.data.flags))
	print("CLIP to ", Engine.get_process_frames())
	over.queue_free()
