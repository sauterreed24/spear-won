class_name Icons
## The interface's icons: white line art from game-icons.net (CC BY 3.0, see data/icons-CREDITS.md), kept as SVG
## paths in data/icons.json and drawn once at the size asked for.

static var _d: Dictionary = {}
static var _tex: Dictionary = {}

static func has(id: String) -> bool:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	return _d.has(id)

## the picture for what a town gives, and for what a shore gives by its key in Landing.SHORES
static func of_town(name: String) -> String: return "gift_" + name.to_lower().replace(" ", "_")
static func of_shore(key: String) -> String: return "shore_" + key

## the drawing itself, 512 points a side, to go into another
static func source(id: String) -> String: return _d[id] if has(id) else ""

static func tex(id: String, px := 48) -> Texture2D:
	var key := "%s/%d" % [id, px]
	if _tex.has(key): return _tex[key]
	if not has(id): id = "sword"
	var img := Image.new()
	img.load_svg_from_string("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 512 512\" width=\"512\" height=\"512\">%s</svg>" % _d[id], px / 512.0)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t

static func rect(id: String, px: int, col := UIKit.CREAM) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(id, px * 2)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(px, px)
	r.modulate = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## a round medallion with an icon in it: `state` is "have", "open", "shut" or "idle"
static func medallion(ci: CanvasItem, c: Vector2, r: float, id: String, state: String, hot := false, accent := UIKit.GOLD) -> void:
	var fill := {"have": Color("#6b4416"), "open": Color("#33251c"), "shut": Color("#1c1512"), "idle": Color("#2a1f19")}[state] as Color
	var rim := {"have": accent, "open": UIKit.CREAM, "shut": Color("#5b4d40"), "idle": UIKit.TERRA}[state] as Color
	var ink := {"have": Color("#ffe9b0"), "open": UIKit.CREAM, "shut": Color("#7d6d5b"), "idle": UIKit.CREAM}[state] as Color
	if state == "have" or hot: ci.draw_circle(c, r + 7, Color(accent, 0.16 if not hot else 0.3), true, -1, true)
	ci.draw_circle(c + Vector2(0, 3), r + 1, Color(0, 0, 0, 0.45), true, -1, true)
	ci.draw_circle(c, r, fill, true, -1, true)
	ci.draw_arc(c, r, 0, TAU, 56, rim, 3.0 if state == "have" or hot else 1.8, true)
	ci.draw_arc(c, r - 5, 0, TAU, 56, Color(rim, 0.25), 1.0, true)
	var k := r * 1.12
	ci.draw_texture_rect(tex(id, 96), Rect2(c - Vector2(k, k) * 0.5, Vector2(k, k)), false, ink)
