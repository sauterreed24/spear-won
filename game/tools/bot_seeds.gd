extends SceneTree
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var diff := float(args[0]); var s0 := int(args[1]); var n := int(args[2])
	for g in n:
		var b := Chapters.make("beach").build(Campaign.create(), diff, s0 + g)
		var r := Bot.new(b).play()
		print(s0 + g, " ", r)
	quit(0)
