extends Node
## Pictures of the Caudine Forks on the battle screen, for looking at (forks_shots.sh runs it).
## OUT where they go, WANT which of them (open swing lying trees down out end night), LEVEL the graphics setting
var out := OS.get_environment("OUT")
var v: BattleView
var b: Battle
func _ready() -> void: _go()
func shot(n: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n, " ", Time.get_ticks_msec())
func calm() -> void:
	v.rig.snap()
	for i in 3: await get_tree().process_frame
func hush() -> void:
	if v.hud._ban_tw: v.hud._ban_tw.kill()
	v.hud.ban.modulate.a = 0.0
func until(f: Callable) -> void:
	while not f.call(): await get_tree().process_frame

func _go() -> void:
	await get_tree().process_frame
	var w := get_tree().root
	var s := Vector2(w.size)
	var k := maxf(s.y / 900.0, 0.72)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(roundi(s.x / k), roundi(s.y / k))
	Quality.level = int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 1
	FieldPrompts.enabled = OS.get_environment("TEACH") != ""
	FieldPrompts.path = "user://shots-prompts.json"
	FieldPrompts.forget()
	var c := Campaign.create()
	c.data.ch = 7
	b = Chapters.make("forks").build(c, 1.0, 7)
	b.take_events()
	v = BattleView.new()
	w.add_child(v)
	v.setup(b, c)
	print("built ", Time.get_ticks_msec())
	w.scaling_3d_scale = float(OS.get_environment("SCALE")) if OS.has_environment("SCALE") else 0.6      # the words stay sharp
	if OS.get_environment("WANT") == "field":
		v.rig._goal_dist = 98.0
		var at := v.rig.bounds.get_center()
		v.rig._goal_target = Vector3(at.x, 1, at.y)
		v._refresh()
		for yaw: float in ([0.0, PI] if not OS.has_environment("YAW") else [float(OS.get_environment("YAW"))]):
			v.rig._goal_yaw = yaw
			await calm()
			await shot("field-%d" % roundi(rad_to_deg(yaw)))
		get_tree().quit()
		return
	if OS.get_environment("WARM"): await v.warm_up()
	v.spd = 6.0
	v.begin([])
	await until(func() -> bool: return v.drawing)
	await calm()
	hush()
	await shot("draw")
	v._end_turn()
	await until(func() -> bool: return not v.busy and b.turn_started)
	await calm()
	hush()
	await shot("open")
	get_tree().quit()
