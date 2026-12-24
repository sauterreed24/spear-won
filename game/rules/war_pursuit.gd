class_name WarPursuit
extends RefCounted
## After an army breaks in War the winner's companies in that field get one free turn. Pursuit does this for the story and
## ends the battle with it. Here the war goes on round it.
## War.state.chase: {} or {field: its id, side, stage: "ask" / "run", k: "" / "ride" / "baggage" / "go", caught, struck:
## [unit ids], got: was the baggage reached}
##
## Only the ground of it is laid: nobody pursues yet.

## is the choice waiting for the player
static func asking(_b: Battle) -> bool: return false
## has he chosen, and are his companies still at it
static func running(_b: Battle) -> bool: return false
## can this company be ordered for nothing because of it. Battle.cost asks. (Not "free": every object has one of those)
static func is_free(_b: Battle, _u: Unit) -> bool: return false
## [{k, n, d, ok, why}], as Pursuit.choices
static func choices(_b: Battle) -> Array: return []
static func choose(_b: Battle, _k: String) -> bool: return false
## End turn while it's running
static func done(_b: Battle) -> void: pass
## his pursuit of ours, a company at a time. Battle awaits it at the end of his turn
static func his(_b: Battle) -> void: pass
