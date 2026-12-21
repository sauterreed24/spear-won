extends Scenario
## Test battlefields for the architecture and the chapter moods: the real chapter maps for Lilybaeum,
## Eryx and the Halycus, and a stand-in for the walls of Carthage. Used by tools/arch_shot.gd only.

const MAPS := {
	"lily": {"ch": 3, "geo": "lily", "rows": [
		"SSSSSSWhh...ff..,...",
		"SSSTTTW.....f..r....",
		"SSTTTTW....,...r..,.",
		"SSTFTTW.....r.r.....",
		"SSTTTTG...r...r....,",
		"SSSTTTW.rr.......f..",
		"SSTTTTW..,.ff.......",
		"SSTTTTW....fff..,...",
		"SSSTTTG.....f....C..",
		"SSSsssW.....,.......",
		"SSSSssW......,....f.",
		"SSSSSSS............."]},
	"eryx": {"ch": 1, "geo": "eryx", "rows": [
		"MMMMhhhMMMMhhhMMMMMM",
		"MMhhfhTTATThhfhhMMMM",
		"MMhff.hh.r.hhffhhMMM",
		"MMMhW.T..r..T.WfhMMM",
		"MMMMWWWWWGWWWWWffhMM",
		"hhff....rr....fff.hM",
		"hf..,..r.,.....ff.hh",
		"f..ff.r...,ww.....,h",
		"..fff.r.,..ww..f...h",
		".,...r..ff.....ff...",
		"..,.r..fff..,......f",
		"...r....,....,......"]},
	"halycus": {"ch": 2, "geo": "halycus", "rows": [
		".....,.....,......,.",
		"..r.......,....r....",
		"...r..,.......r...,.",
		",...r.......,.r.....",
		".....r.......r....,.",
		"~~~~~~=~~~~~~~=~~~~~",
		"~~~~~~=~~~~~~~=~~~~~",
		"ff.,hh.r..hh.r.,ffhh",
		"fff.hhh.r.hh.rr.fffh",
		"hff..,..r....,r..ffh",
		"hhf..ff..r..ff.r.fhh",
		"hhhff..,.rC..,..ffhh"]},
	"carthage": {"ch": 6, "geo": "byrsa", "rows": [
		"SSSSTTTTTTW..hh..f..",
		"SSSTTTTTTTW...h.ff..",
		"SSTTTATTTTW.......,.",
		"SSTTTTTTTTG....r....",
		"SsTTTTTTTTW...r..f..",
		"SsTTTTTTTTW..r......",
		"SSsTTTTTTTG.r...ff..",
		"SSsTTTTTTW..r.......",
		"SSSsTTTTTW.r....,...",
		"SSSSssssW..r....fC..",
		"SSSSSSSSs...........",
		"SSSSSSSSSS.........."]},
	"beach": {"ch": 0, "geo": "beach", "rows": [
		"hhff...fffhh..ffMMhh",
		"hf..h,.rr..fh,..fMMh",
		"ff.hhF.r.w,..,ff.hMh",
		".f..h..r.ww.f..,..hh",
		"..,...rr..w.ff.....f",
		"ff...r..,..fff..,...",
		"f,..r.....,f...ww...",
		"...r..ff.,....www.,.",
		".,.r..f......,.....f",
		"s..rr...,..,.C.....s",
		"ssssrsssssssssssssss",
		"SSSSSSSSSSSSSSSSSSSS"]},
}

var which := "lily"

func id() -> String: return "arch_" + which

func setup() -> void:
	var m: Dictionary = MAPS[which]
	battle.map = HexMap.parse(PackedStringArray(m.rows), m.geo)
	match which:
		"lily":
			for c in battle.map.cells:
				if c.t in ["town", "wall", "gate", "fort"]: c.own = "car"; c.style = "punic"
			_big(at(3, 3), "citadel", 0.5)
			_gate(at(6, 4), 240); _gate(at(6, 8), 50)
			at(17, 8).own = "mac"
			for p in [[14, 4], [13, 5], [12, 4], [14, 6], [11, 5], [15, 7], [16, 8]]: F("phalanx", p[0], p[1])
			F("lithobolos", 12, 6)
			for p in [[7, 4], [5, 4], [4, 6], [5, 2]]: E("libyan", p[0], p[1])
			E("slinger", 8, 3)
		"eryx":
			for c in battle.map.cells:
				if c.t in ["town", "temple", "wall", "gate"]: c.own = "reb"
			_big(at(8, 1), "eryx", 0.4)
			_gate(at(9, 4), 100)
			for p in [[9, 9], [8, 9], [10, 9], [7, 10], [11, 10], [9, 7]]: F("phalanx", p[0], p[1])
			for p in [[6, 3], [12, 3], [9, 2], [8, 3]]: E("elymian", p[0], p[1], {"fac": "reb"})
		"halycus":
			at(10, 11).own = "mac"
			for p in [[10, 10], [9, 9], [11, 9], [8, 10], [12, 10], [7, 8]]: F("phalanx", p[0], p[1])
			for p in [[5, 2], [14, 2], [8, 3]]: E("chariot", p[0], p[1])
			for p in [[6, 4], [10, 4], [13, 4]]: E("libyan", p[0], p[1])
		"carthage":
			for c in battle.map.cells:
				if c.t in ["town", "wall", "gate", "fort", "temple"]: c.own = "car"; c.style = "punic"
			_big(at(5, 4), "citadel", 0.6)
			_gate(at(10, 3), 300); _gate(at(10, 6), 300)
			at(17, 9).own = "mac"
			for p in [[14, 3], [13, 4], [14, 5], [13, 6], [15, 6], [12, 7], [15, 8]]: F("phalanx", p[0], p[1])
			for p in [[9, 3], [9, 5], [8, 6], [9, 7]]: E("sacred", p[0], p[1])
		"beach":
			at(5, 2).own = "car"; at(5, 2).style = "punic"; at(13, 9).own = "mac"
			for p in [[13, 8], [12, 8], [14, 8], [11, 9]]: F("phalanx", p[0], p[1])
			for p in [[8, 4], [6, 2]]: E("libyan", p[0], p[1])

func _big(c: Cell, kind: String, s: float) -> void:
	# main carries Cell.big; older checkouts only have the meta fallback
	if "big" in c:
		c.set("big", kind); c.set("big_s", s)
	c.set_meta("big", kind); c.set_meta("big_s", s)

func _gate(c: Cell, hp: int) -> void:
	c.t = "gate"; c.gate_hp = hp; c.gate_side = "B"
