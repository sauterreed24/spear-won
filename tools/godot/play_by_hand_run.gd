extends SceneTree
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	await process_frame
	root.add_child(load(OS.get_environment("BODY")).new())
