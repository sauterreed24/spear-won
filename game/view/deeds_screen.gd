class_name DeedsScreen
extends Control
## The Deeds page from the title: every deed, done or not, in columns (the story, single battles with
## reading the enemy general under them, and the War for Sicily), and the fastest war won with each power.

signal closed

func _ready() -> void:
	theme = UIKit.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vs := get_viewport_rect().size
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.97), UIKit.GOLD, 2, 14, 22))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	head.add_child(tv)
	tv.add_child(UIKit.title("Deeds", 34))
	tv.add_child(UIKit.label("%d of %d done. They carry over from one game to the next." % [Deeds.count(), Deeds.LIST.size()], 17, UIKit.MUTED))
	var x := UIKit.button("Close", func(): closed.emit(), 17)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(x)
	var wide := vs.x >= 900
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(minf(1080.0, vs.x - 60), minf(560.0, vs.y - 190))
	vb.add_child(sc)
	var cols: Container = HBoxContainer.new() if wide else VBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 22)
	sc.add_child(cols)
	var got: Dictionary = Deeds.data().got
	var col: VBoxContainer
	for g in [["Story", "The story"], ["Field", "Single battles"], ["Plans", "Reading the general"], ["War", "The War for Sicily"]]:
		if g[0] != "Plans":
			col = VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 4)
			cols.add_child(col)
		col.add_child(UIKit.title(g[1], 21))
		for d in Deeds.LIST:
			if d.g == g[0]: col.add_child(_row(d, got.has(d.id)))
	var best := Deeds.best_line()
	if best != "": vb.add_child(UIKit.label(best, 16, UIKit.CREAM))

func _row(d: Dictionary, done: bool) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UIKit.box(Color("#241a14") if done else Color("#1a1310"), Color(UIKit.GOLD, 0.55) if done else Color("#3a2c20"), 1, 6, 7))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pc.add_child(hb)
	var mark := UIKit.label("◆" if done else "◇", 18, UIKit.GOLD if done else Color(UIKit.MUTED, 0.6))
	mark.custom_minimum_size.x = 18
	hb.add_child(mark)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	hb.add_child(tv)
	tv.add_child(UIKit.label(d.n, 17, UIKit.CREAM if done else Color(UIKit.CREAM, 0.72), UIKit.bold_font))
	var dl := UIKit.label(d.d, 15, UIKit.MUTED if done else Color(UIKit.MUTED, 0.7))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(dl)
	return pc
