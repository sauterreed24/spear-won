class_name Quality
extends RefCounted
## Graphics settings: Low, Medium and High. Picked once from the machine (the web build and Intel
## integrated graphics start on Medium), changeable on the title screen, kept in user://settings.cfg.

const NAMES := ["Low", "Medium", "High"]
const PATH := "user://settings.cfg"
static var level := -1
static var show_fps := false

static func get_level() -> int:
	if level >= 0: return level
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK and cf.has_section_key("graphics", "level"):
		level = clampi(int(cf.get_value("graphics", "level")), 0, 2)
	else:
		level = detect()
	return level

static func detect() -> int:
	if OS.has_feature("web") or OS.has_feature("mobile"): return 1
	if RenderingServer.get_current_rendering_method() != "forward_plus": return 1
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	for weak in ["intel", "uhd", "iris", "llvmpipe", "swiftshader", "mali", "adreno"]:
		if gpu.contains(weak): return 1
	return 2

static func set_level(v: int, vp: Viewport) -> void:
	level = clampi(v, 0, 2)
	var cf := ConfigFile.new()
	cf.load(PATH)
	cf.set_value("graphics", "level", level)
	cf.save(PATH)
	_lightest_ok = 0; _stuck = false
	apply(vp)

## settings that live on the viewport; the battlefield reads level for shadows and detail itself
## `fight`: only what can change under a battle. A new kind of shadow asks the card for every shader again, half a second
## at a time on the very machines that are already struggling, so that waits for the next field to be made (Field._build_light)
static func apply(vp: Viewport, fight := false) -> void:
	var q := get_level()
	if step < 0: step = first_step()
	# the graphics card smooths edges best, but on a small one that alone can take half the frame. From step 1
	# on, smooth.gdshader does it after the picture is drawn, for next to nothing
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q] if step == 0 else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = minf([0.75, 1.0, 1.0][q], STEPS[step])
	if not fight:
		RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true)
		RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	if is_instance_valid(pass_rect):
		pass_rect.visible = step > 0 or q == 0
		(pass_rect.material as ShaderMaterial).set_shader_parameter("sharpen", clampf((1.0 - vp.scaling_3d_scale) * 1.6, 0.0, 0.45))

## the sheet over the field and under the text that smooths its edges
static var pass_rect: ColorRect

static func make_pass() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = -1
	pass_rect = ColorRect.new()
	pass_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	pass_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://view/smooth.gdshader")
	pass_rect.material = m
	pass_rect.visible = false
	l.add_child(pass_rect)
	return l

## the graphics chip's own name. A browser hides it behind "WebKit WebGL" unless asked the long way round
static var _gpu := ""
static func gpu() -> String:
	if _gpu != "": return _gpu
	_gpu = RenderingServer.get_video_adapter_name()
	if OS.has_feature("web"):
		var r: Variant = JavaScriptBridge.eval("""(function(){try{var c=document.createElement('canvas'),g=c.getContext('webgl2');
			var e=g.getExtension('WEBGL_debug_renderer_info');var n=g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER);
			var l=g.getExtension('WEBGL_lose_context');if(l)l.loseContext();return String(n);}catch(x){return '';}})()""", true)
		if r is String and r != "": _gpu = r
	return _gpu

## a short name to show: browsers wrap it in the driver's whole pedigree
static func gpu_short() -> String:
	var n := gpu()
	if n.begins_with("ANGLE ("):
		var bits := n.trim_prefix("ANGLE (").split(",")
		if bits.size() > 1: n = bits[1].strip_edges()
	var at := n.find(" Direct3D")
	if at > 0: n = n.left(at)
	at = n.find(" (0x")
	if at > 0: n = n.left(at)
	return n.left(60)

## true when no graphics chip is drawing at all: the browser has fallen back to doing it on the processor
static func no_chip(n := gpu()) -> bool:
	n = n.to_lower()
	for w in ["swiftshader", "basic render", "llvmpipe", "softpipe", "software"]:
		if n.contains(w): return true
	return false

## Keeping it smooth on machines nobody has measured. Fifty pictures a second on a sixty-a-second screen means every
## fifth one stays up twice as long, which the eye reads as stutter, so the aim is the full sixty. A battle that falls
## short through two windows running is drawn a step lighter (never the text). It is never changed back in the middle
## of a fight: one that ran clean throughout opens the next battle a step finer. What suited this
## machine is remembered. Only a machine that is still slow at the lightest step starts its next battle on
## Low, and never one whose player has picked a level himself.
const FLOOR := 56.0
const LATE := 1.0 / 45.0        ## a picture that missed its turn
const STEPS := [1.0, 1.0, 0.85, 0.7]      ## how finely the field is drawn; step 0 also has the card smooth edges
const WARM := 3.0
const WINDOW := 2.0
static var step := -1
static var _t := 0.0
static var _n := 0
static var _slow := 0
static var _warm := 0.0
static var _good := 0                      ## windows in a row with nothing slow in them
static var _bad := 0                       ## windows in a row that fell short
static var _lightest_ok := 0               ## the best step this machine hasn't already failed at
static var _from := -1                     ## the step the present run of turning down began at
static var _from_fps := 0.0
static var _stuck := false                 ## drawing lighter didn't help here: something else sets the pace

static func first_step() -> int:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK and str(cf.get_value("graphics", "chip", "")) == gpu():
		return clampi(int(cf.get_value("graphics", "step", 0)), 0, STEPS.size() - 1)
	if no_chip(): return STEPS.size() - 1
	return 1 if OS.has_feature("web") or OS.has_feature("mobile") else 0

static func _keep_step() -> void:
	if DisplayServer.get_name() == "headless": return
	var cf := ConfigFile.new()
	cf.load(PATH)
	cf.set_value("graphics", "chip", gpu())
	cf.set_value("graphics", "step", step)
	cf.save(PATH)

static func picked() -> bool:
	var cf := ConfigFile.new()
	return cf.load(PATH) == OK and cf.has_section_key("graphics", "level")

## call when a battle opens: loading is slow on every machine and says nothing about the fight
static func rest(vp: Viewport = null) -> void:
	if vp and _good >= 10 and step > _lightest_ok:
		step -= 1
		_redraw(vp)
	_t = 0.0; _n = 0; _slow = 0; _warm = 0.0; _good = 0; _bad = 0; _from = -1

## call every frame of a battle. True when it has just changed how the field is drawn
static func watch(delta: float, vp: Viewport) -> bool:
	if step < 0: step = first_step()
	_warm += delta
	if _warm < WARM: return false
	_t += delta; _n += 1
	if delta > LATE: _slow += 1
	if _t < WINDOW: return false
	var fps := _n / _t
	# a long frame or two is a hitch, not a slow machine
	var bad := fps < FLOOR and _slow >= maxi(3, int(_n * 0.06))
	var clean := _slow == 0 and fps > 57.0
	_t = 0.0; _n = 0; _slow = 0
	if bad:
		_good = 0
		if _stuck: return false
		_bad += 1
		if _bad < 2 and fps > 30.0: return false
		_bad = 0
		if _from < 0: _from = step; _from_fps = fps
		_lightest_ok = maxi(_lightest_ok, step + 1)
		if step < STEPS.size() - 1:
			step = STEPS.size() - 1 if fps < 20.0 else step + 1
			_redraw(vp)
			return true
		if fps < _from_fps * 1.08 and _from < step:
			# a browser saving the battery, say, or a slow processor: a coarser picture bought nothing, so give it back
			_stuck = true
			step = _from
			_redraw(vp)
			return true
		if get_level() > 0 and fps < 30.0 and not picked():
			level = 0
			_redraw(vp)
			return true
		return false
	_from = -1
	_bad = 0
	_good = _good + 1 if clean else 0
	return false

static func _redraw(vp: Viewport) -> void:
	apply(vp, true)
	_keep_step()

## how far from the camera a company switches to its lighter soldiers
static func far_at() -> float:
	return [36.0, 70.0, 120.0][get_level()]
