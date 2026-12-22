class_name Cell
extends RefCounted
## One hex of the battlefield. Axial (q, r), stored odd-r offset (col, row) like the web build.

var i: int
var col: int
var row: int
var q: int
var r: int
var t: String = "plain":
	set(v):
		t = v
		_ter = {}
var fire: int = 0
var own: String = ""      ## faction whose flag flies here (forts, camps)
var style: String = ""    ## building style hint for the view (punic, greek)
var name: String = ""
var gate_hp: int = 0      ## > 0 while a gate stands
var gate_side: String = ""
var edge: bool = false
var big: String = ""      ## a landmark the view builds large over this hex ("eryx" temple, "citadel")
var big_s: float = 0.0    ## its scale hint

# what the ground here is worth is asked thousands of times while the enemy thinks, so each hex keeps its own answers
var _ter: Dictionary = {}
var _c := 0
var _high := false
var _water := false

func _look_up() -> void:
	_ter = DB.ter(t)
	_c = int(_ter.c); _high = _ter.has("high"); _water = _ter.has("water")

func ter() -> Dictionary:
	if _ter.is_empty(): _look_up()
	return _ter
func cost() -> int:
	if _ter.is_empty(): _look_up()
	return _c
func high() -> bool:
	if _ter.is_empty(): _look_up()
	return _high
func water() -> bool:
	if _ter.is_empty(): _look_up()
	return _water
func heal() -> int: return int(ter().get("heal", 0))
func has_gate() -> bool: return t == "gate" and gate_hp > 0
