extends Node
## Always loaded (autoload "App"). Lets go of the shared crowd data before the engine shuts its
## servers down: GDScript frees static variables after that, and freeing GPU resources then corrupts
## memory on exit (seen as an abort when the game or the test runner quits).

func _exit_tree() -> void:
	UnitNode.field_crowd = null
	UnitNode.field_height = Callable()
	Crowd.release()
	StandardNode.release()
	TrophyNode.release()
	WingShow.release()
	PlanSigns.release()
	GroundLine.release()
	RingProps.release()
	PlanTablet.release()
	SquareView.release()
	Fx.release()
