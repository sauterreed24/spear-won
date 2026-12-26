extends Node
## How well the land can be read in War at each hour and under each sky, in numbers. Draws one war's island from three
## places with nobody on it, then counts how much of the land on the screen is as good as black. From game/:
## BODY=<this file, full path> xvfb-run godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility
##   --resolution 960x540 --fixed-fps 10 -s ../tools/godot/play_by_hand_run.gd -- <out> <seed> [quality=1] [tod/wx ...]
## Prints a line for each picture: the share of near-black among the mountains, the towns, the woods and all of the land,
## and how bright the middling pixel of each is (0 to 255). `men` keeps the companies, `marks` puts one of them in a town with its marches laid out, `wide` adds the view from far out.

const BLACK := 26.0      ## of 255: below this a colour can no longer be told
const LOOKS := {"morning": ["clear"], "dawn": ["clear", "mist", "rain", "storm"], "day": ["clear", "mist", "rain", "storm"], "dusk": ["clear", "mist", "rain", "storm"]}

var v: BattleView

func _ready() -> void: _run()

func _run() -> void:
	await get_tree().process_frame
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var q := 1
	for s in a: if s.begins_with("quality="): q = int(s.substr(8))
	Quality.level = q
	Quality.apply(get_tree().root)
	Landing.by_itself = false
	seed(4)
	var b: Battle = War.create("mac", "rom", "m", 1.0, int(a[1]), "Menon", {})
	b.take_events()
	var w := b.scenario as War
	Landing.land(w, Landing.bot_pick(w))
	b.take_events()
	v = BattleView.new()
	get_tree().root.add_child(v)
	v.setup(b, Campaign.create(), true)
	for l in v.find_children("*", "CanvasLayer", true, false): l.visible = false
	for n in v.nodes.values(): n.visible = "men" in a
	if not "men" in a: v.crowd.visible = false
	for i in v._town_marks: for x in v._town_marks[i]: x.visible = false
	for i in 200:
		if v.field.is_painted: break
		await get_tree().process_frame
	# the highest mountain with a town near it, and the greatest town
	var peak: Cell = null
	var best := -1.0
	for c in b.map.cells:
		if c.t != "mount": continue
		var near := 99
		for t in w.state.towns: near = mini(near, HexMap.dist(c, b.map.cells[int(t.i)]))
		var s: float = v.field.cell_pos(c).y - near * 1.5
		if s > best: best = s; peak = c
	var town: Cell = b.map.cells[int(w.state.towns[0].i)]
	for t in w.state.towns: if t.name in ["Syracuse", "Messana"]: town = b.map.cells[int(t.i)]
	if "marks" in a:
		var by: Cell = town
		for t in w.state.towns: if HexMap.dist(b.map.cells[int(t.i)], peak) < HexMap.dist(by, peak): by = b.map.cells[int(t.i)]
		_march(b, town, 1)
		_march(b, by, 2)
	var only := Array(a).filter(func(s: String) -> bool: return "/" in s and not s.begins_with("/"))
	for tod: String in LOOKS:
		for wx: String in LOOKS[tod]:
			if only.size() and not "%s/%s" % [tod, wx] in only: continue
			v.field.set_mood(tod, wx)
			for shot: String in ["isle", "peak", "town"] + (["wide"] if "wide" in a else []):
				match shot:
					"isle": v.rig.frame_all()
					"wide": v.rig.frame_all(); v.rig.snap(); v.rig.look_at_point(v.rig.target, 230.0)
					"peak": v.rig.look_at_point(v.field.cell_pos(peak), 46.0)
					"town": v.rig.look_at_point(v.field.cell_pos(town), 30.0)
				v.rig.snap()
				for i in 3: await get_tree().process_frame
				v.field._flash = 0.0; v.field._bolt_t = 9.0
				await RenderingServer.frame_post_draw
				var im: Image = get_tree().root.get_texture().get_image()
				im.save_jpg("%s/%s-%s-%s.jpg" % [out, tod, wx, shot], 0.9)
				_count(im, "%s %s %s" % [tod, wx, shot])
	print("CAPTURE DONE")
	get_tree().quit()

## a company of ours in the town with its marches laid out, as when it has been chosen
func _march(b: Battle, town: Cell, k: int) -> void:
	var u: Unit = b.side_units("A")[k]
	v.nodes[u.id].position = v.field.cell_pos(town)
	v.field.mark(town, "sel", "sel")
	for c in b.map.cells: if HexMap.dist(c, town) in [1, 2, 3, 4] and not c.t in ["sea", "mount"]: v.field.mark(c, "move", "range")

func _count(im: Image, tag: String) -> void:
	var cam: Camera3D = v.rig.cam
	var lums := {"mount": [], "town": [], "wood": [], "land": []}
	var k := im.get_width() / get_tree().root.get_visible_rect().size.x
	for y in range(4, im.get_height(), 6): for x in range(4, im.get_width(), 6):
		var p := Vector2(x, y) / k
		var g: Vector3 = v.field.ray_ground(cam.project_ray_origin(p), cam.project_ray_normal(p))
		if g == Vector3.INF or g.y < Field.WATER_Y + 0.15: continue
		var c: Cell = v.field.cell_at_world(g.x, g.z)
		if c == null or c.t == "sea": continue
		var px := im.get_pixel(x, y)
		var l := (px.r * 0.3 + px.g * 0.59 + px.b * 0.11) * 255.0
		lums.land.append(l)
		var kind: String = "mount" if c.t == "mount" else "town" if c.t == "city" or c.t == "town" else "wood" if c.t in ["forest", "wood"] else ""
		if kind: lums[kind].append(l)
	var s := "LIGHT %-18s" % tag
	for n: String in lums:
		var a: Array = lums[n]
		if a.size() < 40: s += "  %s -" % n; continue
		a.sort()
		var d := a.filter(func(l: float) -> bool: return l < BLACK).size()
		s += "  %s %4.1f%% black, mid %3.0f" % [n, 100.0 * d / a.size(), a[a.size() / 2]]
	s += "  draws=%d prims=%d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	print(s)
