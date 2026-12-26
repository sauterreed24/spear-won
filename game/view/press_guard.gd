class_name PressGuard
extends Node
## Keeps a click meant for something else from choosing. A panel that comes up by itself, or at the end of a film the
## player was hurrying along, takes no notice of a press until it is fully up and nothing has been pressed for half a
## second. It hangs under the panel it watches over.

const QUIET := 0.5
const UP := 0.25           ## seconds the panels take to come up

const ENOUGH := 4.0
var _up := -1.0e9          ## when the panel began to come up, in seconds
var _last := -1.0e9        ## the last press
var _before := -1.0e9      ## and the one before it

static func _now() -> float: return Time.get_ticks_msec() / 1000.0

## the panel is coming up now
func begin() -> void:
	_up = _now()
	_last = _up            # whatever brought it up may have been a click
	_before = _up

func _input(ev: InputEvent) -> void:
	if ev.is_pressed() and not ev.is_echo() and (ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] or ev is InputEventScreenTouch or ev is InputEventKey): pressed()

## something was pressed. A finger arrives twice over, as itself and as a mouse, and counts once
func pressed() -> void:
	var t := _now()
	if t - _last < 0.02: return
	_before = _last
	_last = t

## is the press now arriving one that was meant for this panel?
func meant() -> bool:
	var t := _now()
	if t - _up < UP: return false
	if t - _up > ENOUGH: return true      # somebody who has gone on pressing all this time means it
	# held down a while, it's the time before it went down that counts
	return _last - _before >= QUIET if _last > _up else t - _up >= QUIET
