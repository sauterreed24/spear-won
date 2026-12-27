class_name KeyPicks
extends Node
## 1, 2 and 3 press the buttons of a page in the order they stand on it, and Enter or Space the only one when there is one.
## It hangs beside the page it presses for: `of` gives the page, or null while there is none.

var of := Callable()
var guard := PressGuard.new()
var _was: Control = null

func _init(page := Callable()) -> void:
	of = page
	add_child(guard)

func buttons() -> Array:
	var root: Variant = of.call() if of.is_valid() else null
	if not is_instance_valid(root) or not (root as Control).is_visible_in_tree(): return []
	return (root as Control).find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion())

func _process(_d: float) -> void:
	var root: Variant = of.call() if of.is_valid() else null
	var now: Control = root if is_instance_valid(root) else null
	if now != _was:
		_was = now
		if now: guard.begin()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.is_pressed() or e.is_echo(): return
	var l := buttons()
	if l.is_empty(): return
	var c := (e as InputEventKey).keycode
	var i := -1
	if c >= KEY_1 and c <= KEY_9: i = c - KEY_1
	elif c >= KEY_KP_1 and c <= KEY_KP_9: i = c - KEY_KP_1
	elif c in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE] and l.size() == 1 and guard.meant(): i = 0
	if i < 0 or i >= l.size() or l[i].disabled: return
	get_viewport().set_input_as_handled()
	(l[i] as Button).pressed.emit()
