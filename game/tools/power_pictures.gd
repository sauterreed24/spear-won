extends Node
## Paints the three soldiers on each power's card in the war setup, with the game's own men on a clear ground, into
## assets/powers/<power>.webp. Run it again when their kit changes. From game/, with PICS naming a folder to write to:
## PICS=$PWD/assets/powers BODY=$PWD/tools/power_pictures.gd xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility -s ../tools/godot/play_by_hand_run.gd

const SIZE := Vector2i(664, 264)          ## twice what the card shows
const KEEP := Rect2i(76, 0, 568, 264)     ## the men, without the empty ground at either side
## who stands there, from left to right: [kind, where across, how far back, turned by, clip, how far through it]
const MEN := {
	"mac": [["phalanx", -1.12, 0.1, 0.45, "idle", 0.2], ["hypaspist", -0.02, 0.0, 0.85, "idle", 0.5], ["companion", 1.5, 2.6, 0.75, "ride", 0.3]],
	"car": [["libyan", -1.12, 0.0, 0.85, "idle", 0.4], ["iberian", -0.02, 0.0, 0.5, "idle", 0.7], ["numidian", 1.5, 2.6, 0.75, "ride", 0.3]],
	"rom": [["velites", -1.12, 0.0, 0.45, "idle", 0.3], ["hastati", 0.0, 0.1, 0.8, "idle", 0.6], ["triarii", 1.12, 0.0, 0.75, "idle", 0.4]],
	"syr": [["peltast", -1.12, 0.0, 0.45, "idle", 0.3], ["hoplite", -0.02, 0.0, 0.85, "idle", 0.5], ["syrcav", 1.5, 2.6, 0.75, "ride", 0.3]],
}

func _ready() -> void: _go()
func _go() -> void:
	await get_tree().process_frame
	var only := OS.get_environment("ONLY")
	for k: String in MEN:
		if only != "" and only != k: continue
		var im: Image = await _picture(k)
		im.save_webp("%s/%s.webp" % [OS.get_environment("PICS"), k], true, 0.86)
	print("DONE")
	get_tree().quit()

func _picture(power: String) -> Image:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = SIZE * 2
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b9b4b8")
	e.ambient_light_energy = 0.95
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(-0.55, -0.5, -0.9), Vector3.UP)
	sun.light_color = Color("#ffe2bd")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 14
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.5, 7.6), Vector3(0, 1.28, 0))
	cam.make_current()
	Crowd.fill = 0.25
	Crowd.shade = 0.35
	Crowd.sunward = sun.basis.z.normalized()
	var crowd := Crowd.new()
	vp.add_child(crowd)
	UnitNode.field_crowd = crowd
	crowd.frozen = 10.0
	var seats := []
	var i := 0
	for m: Array in MEN[power]:
		var d := DB.unit(m[0])
		var fac := str(d.get("f", power))
		var kit := UnitNode.kit_for({"t": m[0], "cls": d.cls, "fac": power, "mounted": d.cls in ["cav", "lcav"]})
		var tint: Color = UnitNode.CLOTH[power]
		print(m[0], " ", kit, " ", fac)
		var at := Transform3D(Basis(Vector3.UP, PI + float(m[3])), Vector3(m[1], 0, -float(m[2])))
		var h := crowd.add(kit, tint, 0.23 + 0.31 * i, i)
		# a clip is caught part of the way through by starting it that much sooner
		crowd.play(h, m[4], 0.0, Crowd.clip_len(m[4]) * float(m[5]))
		if d.cls in ["cav", "lcav"]:
			var hh := crowd.add("horse_bare" if kit == "numidian" else "horse", tint, 0.3 + 0.2 * i, i)
			crowd.place(hh, at)
			crowd.play(hh, "idle", 0.0, 0.4)
			seats.append([h, hh])
		else: crowd.place(h, at)
		i += 1
	for p: Array in seats:
		crowd.place(p[0], crowd.transform_of(p[1]) * crowd.seat(p[1]) * Transform3D(Basis(), Vector3(0, 0.1, 0) - UnitNode._ride_pelvis()))
	for f in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	UnitNode.field_crowd = null
	vp.queue_free()
	return im.get_region(KEEP)
