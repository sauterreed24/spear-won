class_name Cell
extends RefCounted
## One hex of the battlefield. Axial (q, r), stored odd-r offset (col, row) like the web build.

var i: int
var col: int
var row: int
var q: int
var r: int
var t: String = "plain"
var fire: int = 0
var own: String = ""      ## faction whose flag flies here (forts, camps)
var style: String = ""    ## building style hint for the view (punic, greek)
var name: String = ""
var gate_hp: int = 0      ## > 0 while a gate stands
var gate_side: String = ""
var edge: bool = false
var big: String = ""      ## a landmark the view builds large over this hex ("eryx" temple, "citadel")
var big_s: float = 0.0    ## its scale hint

func ter() -> Dictionary: return DB.ter(t)
func cost() -> int: return int(ter().c)
func high() -> bool: return ter().has("high")
func water() -> bool: return ter().has("water")
func heal() -> int: return int(ter().get("heal", 0))
func has_gate() -> bool: return t == "gate" and gate_hp > 0
