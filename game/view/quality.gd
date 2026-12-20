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

## how far from the camera a company switches to its lighter soldiers
static func far_at() -> float:
	return [26.0, 42.0, 70.0][get_level()]
