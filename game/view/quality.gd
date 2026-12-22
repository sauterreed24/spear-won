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
	apply(vp)

## settings that live on the viewport; the battlefield reads level for shadows and detail itself
static func apply(vp: Viewport) -> void:
	var q := get_level()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.scaling_3d_scale = [0.75, 1.0, 1.0][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])

## Keeping it smooth on machines nobody has measured. Unless the player has picked a level himself, a battle
## that runs under FLOOR frames a second for a few seconds draws the field a step coarser (never the text),
## and a machine that is still slow at the coarsest step starts its next battle on Low.
const FLOOR := 40.0
const STEPS := [1.0, 0.85, 0.7]
static var step := 0
static var _t := 0.0
static var _n := 0
static var _warm := 0.0

static func picked() -> bool:
	var cf := ConfigFile.new()
	return cf.load(PATH) == OK and cf.has_section_key("graphics", "level")

## call when a battle opens: loading is slow on every machine and says nothing about the fight
static func rest() -> void: _t = 0.0; _n = 0; _warm = 0.0

## call every frame of a battle. True when it has just turned something down
static func watch(delta: float, vp: Viewport) -> bool:
	_warm += delta
	if _warm < 6.0: return false
	_t += delta; _n += 1
	if _t < 4.0: return false
	var fps := _n / _t
	_t = 0.0; _n = 0
	if fps >= FLOOR or picked(): return false
	if step < STEPS.size() - 1:
		step += 1
		vp.scaling_3d_scale = minf(vp.scaling_3d_scale, STEPS[step])
		return true
	if get_level() > 0 and fps < FLOOR * 0.75:
		level = 0
		apply(vp)
		vp.scaling_3d_scale = minf(vp.scaling_3d_scale, STEPS[step])
		return true
	return false

## how far from the camera a company switches to its lighter soldiers
static func far_at() -> float:
	return [36.0, 70.0, 120.0][get_level()]
