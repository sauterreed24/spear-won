class_name Will
extends RefCounted
## How much of the war each power still has the stomach for. Both start at START and nothing takes them above it. At 0 you
## sign.
## War.state.will: {A, B}. War.state.wind, the second wind each side gets once: {A: {used, turn: when the sails come in,
## port: cell index}, B: ...}
##
## Only the ground of it is laid: nothing changes the will yet, and War.check() still ends a war the old ways.

const START := 100
const LOST := -5           ## a town of yours has fallen
const TAKEN := 3           ## you have taken one
const CAPITAL := -30       ## your capital has fallen. It counts instead of LOST
const GENERAL := -10       ## your general has been carried off or taken

static func fresh() -> Dictionary: return {"A": START, "B": START}
static func fresh_wind() -> Dictionary: return {"A": {"used": false, "turn": -1, "port": -1}, "B": {"used": false, "turn": -1, "port": -1}}

## `side`'s will goes up or down by n. `why` is what the bar says about it
static func add(_w: War, _side: String, _n: int, _why: String) -> void: pass

## the start of a side's turn: weariness, three quarters of the towns, the second wind
static func turn(_w: War, _side: String) -> void: pass

## "win", "lose" or "" while the war goes on. War.check() asks this first
static func verdict(_w: War) -> String: return ""
