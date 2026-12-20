extends Node
## Always loaded (autoload "App"). Lets go of the shared crowd data before the engine shuts its
## servers down: GDScript frees static variables after that, and freeing GPU resources then corrupts
## memory on exit (seen as an abort when the game or the test runner quits).

func _exit_tree() -> void:
	UnitNode.crowd = null
	UnitNode.height_fn = Callable()
	UnitNode.corpses.clear()
	Crowd.release()
