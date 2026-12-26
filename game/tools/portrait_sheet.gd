extends SceneTree
## Renders every portrait to one contact sheet, for judging the drawings.
## godot --headless --path . -s tools/portrait_sheet.gd -- out.png [px] [ids, with commas]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var px := int(a[1]) if a.size() > 1 else 200
	var ids: Array = Array(a[2].split(",")) if a.size() > 2 else Portraits.LOOKS.keys()
	var cols := 5
	var rows := ceili(ids.size() / float(cols))
	var sheet := Image.create_empty(cols * (px + 10) + 10, rows * (px + 10) + 10, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#3a2e26"))
	for i in ids.size():
		var img := Image.new()
		img.load_svg_from_string(Portraits.svg(ids[i]), px / 200.0)
		img.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(10 + (i % cols) * (px + 10), 10 + (i / cols) * (px + 10)))
	sheet.save_png(a[0])
	print(", ".join(ids))
	quit()
