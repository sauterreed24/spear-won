class_name Gifts
extends RefCounted
## The one thing each town has, for whoever holds it, and the shore Macedon landed on, for the whole war.
## War.state.gifts: {got: {town name: "A" / "B"}, drained: is Kamarina's marsh gone, borrowed: is Segesta's silver not its
## own, counted: has an envoy looked, wine: the turn Morgantina last sent some}
##
## Only the ground of it is laid: no town has a gift yet. The second half of the file is every place in the rules that asks
## about one, each giving the answer it would give without. Fill those in and nothing outside this file has to change.

## the eight the rest of the island is measured against
const GREAT := ["Akragas", "Henna", "Syracuse", "Panormus", "Messana", "Himera", "Segesta", "Lilybaeum"]
# what a town is worth, besides what it pays, in tens of drachmae
const WORTH_GREAT := 60
const WORTH := 30
const WORTH_COAST := 20
const WORTH_CAPITAL := 30

static func fresh() -> Dictionary: return {"got": {}, "drained": false, "borrowed": false, "counted": false, "wine": 0}

## does this side hold the town, and is its gift awake (not besieged, restless or cut off)
static func has(_w: War, _side: String, _town: String) -> bool: return false
## did this side land on that shore (Landing.SHORES)
static func shore(_w: War, _side: String, _key: String) -> bool: return false

## the one price of a town: his schemes, the bot, the court and the peace all use it
static func worth(w: War, side: String, t: Dictionary) -> int:
	return w.town_income(t, side) + (WORTH_GREAT if t.name in GREAT else WORTH) + (WORTH_COAST if w.is_coast(w.cell(t)) else 0) + (WORTH_CAPITAL if t.cap else 0)

## the hover words, and the picture
static func line(_name: String) -> String: return ""
static func icon(_name: String) -> String: return ""

## after any change of side, siege, unrest or roads
static func refresh(_w: War) -> void: pass
## cells where this side's companies have to stop: {cell index: true}. Worked out once a turn, since move_range asks
static func stops(_w: War, _side: String) -> Dictionary: return {}
## the start of a side's turn: wine, Ducetius's Sicels, Halicyae's garrison
static func turn(_w: War, _side: String) -> void: pass

# ------------------------------------------------------------------ where the rules ask

## what a company costs in this town, as a share of its price. t is {} when no town is meant
static func hire_k(_w: War, _side: String, _t: Dictionary, _kind: String) -> float: return 1.0
## kinds that can be raised here whatever has been built
static func hires(_w: War, _side: String, _t: Dictionary) -> Array: return []
## levels more than usual for a company raised here
static func hire_lvl(_w: War, _side: String, _t: Dictionary, _kind: String) -> int: return 0
## what a building costs here, as a share of its price
static func build_k(_w: War, _side: String, _t: Dictionary, _bld: String) -> float: return 1.0
## what an embassy costs this side, and what it brings
static func envoy_k(_w: War, _side: String) -> float: return 1.0
static func goodwill(_w: War, _side: String, _t: Dictionary, n: int) -> int: return n
## what a new city costs, and who may found one besides the general
static func found_k(_w: War, _side: String) -> float: return 1.0
static func founds(_w: War, _u: Unit) -> bool: return false
## what a town pays besides, in tens of drachmae a turn
static func pays(_w: War, _side: String, _t: Dictionary) -> int: return 0
## this company never goes hungry, and this one does however near its towns are
static func feeds(_w: War, _u: Unit) -> bool: return false
static func starves(_w: War, _u: Unit) -> bool: return false
## strength got back each turn on this hex, besides what the ground gives
static func heal(_w: War, _u: Unit, _h: Cell) -> int: return 0
## turns more that a siege takes, whether engines shorten it, and whether this company can lay one
static func siege_more(_w: War, _t: Dictionary) -> int: return 0
static func engines_count(_w: War, _t: Dictionary) -> bool: return true
static func besieges(_w: War, _u: Unit, _t: Dictionary) -> bool: return true
## turns of unrest in a town this side has just taken
static func unrest(_w: War, _side: String, _t: Dictionary, n: int) -> int: return n
## a town has changed hands. `u` is the company that took it, null when it came over by treaty
static func taken(_w: War, _u: Unit, _t: Dictionary, _was: String) -> void: pass
## what a step onto this ground costs. c is what it costs without. Asked once for each kind of ground in a march
static func step(_w: War, _u: Unit, _h: Cell, c: int) -> int: return c
## a blow struck from this hex, as a share of what it would do. Add the reason to `mods`
static func hit(_w: War, _a: Unit, _d: Unit, _from: Cell, _mods: Array) -> float: return 1.0
## can this company strike into that hex from there. The danger display asks the same
static func strikes_into(_w: War, _u: Unit, _from: Cell, _to: Cell) -> bool: return true
