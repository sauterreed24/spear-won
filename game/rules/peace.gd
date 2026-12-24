class_name Peace
extends RefCounted
## Who asks for peace, what the winner can afford to ask for, and the truce for a town given up.
## War.state.peace: {asked: the marks at which his herald still has to come, herald: is one waiting, refused: how many
## times, truce: turns left of one, gave: has a town been given up this war, terms: what was signed}
##
## Only the ground of it is laid: nobody asks and nobody signs yet.

static func fresh() -> Dictionary: return {"asked": [40, 20], "herald": false, "refused": 0, "truce": 0, "gave": false, "terms": {}}

## what the winner has to spend on terms
static func budget(_w: War, _winner: String) -> int: return 0
## and what one of them costs: "town" (with the town), "tribute", "hostages" or "oath"
static func price(_w: War, _winner: String, _term: String, _town := {}) -> int: return 0
## is a herald waiting for an answer
static func offers(_w: War) -> bool: return false
## terms: {towns: [cell indexes], tribute, hostages, oath: bool}
static func sign(_w: War, _winner: String, _terms: Dictionary) -> void: pass
static func refuse(_w: War) -> void: pass
## can you ask him: "" or why not
static func can_ask(_w: War) -> String: return ""
## you ask. The terms he sets
static func ask(_w: War) -> Dictionary: return {}
## can this town be given up: "" or why not
static func can_give(_w: War, _t: Dictionary) -> String: return ""
static func give_up(_w: War, _t: Dictionary) -> void: pass
static func truce(_w: War) -> bool: return false
## what was signed at the end of the last war between two powers, or {}. War.create takes it
static func treaty(_a: String, _b: String) -> Dictionary: return {}
