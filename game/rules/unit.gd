class_name Unit
extends RefCounted
## A company (or an officer and his guard) on the battlefield. Field names follow src/50-rules.js mkUnit.

var id: int
var t: String            ## unit type key in DB units
var d: Dictionary        ## the type's data
var side: String         ## A = player, B = enemy, N = neutral
var fac: String
var name: String
var title: String = ""
var cls: String
var m: String            ## model key
var a: int               ## attack animation
var N: int               ## figures shown
var boss: String = ""
var hero := false
var king := false         ## Alexander himself, with the Companions round him
var ally := false
var rec = null           ## campaign record (Dictionary) for the player's companies, else null
var lvl := 1
var xp := 0
var q: int
var r: int
var acted := false
var mor := 100.0
var mor_max := 100.0
var facing := 2
var order := "follow"
var cd := {}             ## ability cooldowns
var kills := 0
var guard := 0
var home := Vector2i.ZERO
var ai := ""             ## fixed behaviour, when set
var maxhp := 100
var atk := 20
var def := 10
var hp := 100.0
var mv := 8
var rng := Vector2i(1, 1)
var mounted := false
var routed := false
var gone := false
var paid := -1           ## command points paid this turn, -1 when not yet
var moved_now := false
var charged := false
var braced := false
var buff_atk := 0.0
var mv_buff := 0
var ambush := false
var start_in_rad := false
var def_buff := 0.0
var def_buff_t := 0
var fat := 0.0
var doct: Array = []       ## doctrines when there is no campaign record
var pitch := false
var revealed := false
var rush_now := false
var wedge_now := false
var trample_now := false
var shocked := false
var last_dmg := 0
var ph := 0              ## boss phase
var bt := 0              ## boss turns taken
var stamped := false
var goal_q := -9999      ## march target (scripted), when set
var goal_r := -9999
var feats := {}          ## what a company of ours did today (Company.feats_of)
var st_boss := ""        ## the general it brought down
var cap_fell := false    ## its captain was killed when it broke
var wall := false        ## shield wall: up until its next turn
var ready := 0           ## shots it is holding for whoever comes into range
var pinned := false      ## moves half as far on its next turn
var duped := false       ## following false orders: does nothing on its next turn
var taunt := 0           ## the officer it has to go for on its next turn, by id
var again := 0           ## the turn it last got a second go from its own doctrine
var charging := 0        ## the turn it charged on through a gap: it may strike again but not march
var second := false      ## has earned another go
var struck := false      ## has struck since its orders began
var pin_now := false
var shove_now := false
var hid := false         ## waiting where nobody can see it (Plan): out of the fight until it comes out
var firm := false        ## can't be routed until its side's next turn
var loose := false       ## can't be struck from the side or behind until then
var unseen := false      ## one of ours his men haven't noticed (Climbers): it stands there and they do nothing about it
var bolt := 0            ## has this elephant run mad yet (Bolting)
var wild := 0            ## the turn it lost to that
var sides := 0            ## the sides it has been struck from hand to hand this turn, a bit for each of the six
var struck_by := 0       ## a general: the last of the other side to hurt him, by id (0 nobody, or nobody in particular)
var took := ""           ## the general who was taken after it was the last to strike him
var close := false       ## ranks closed: takes less until then
var away := false        ## has struck and may still fall back
# the Funeral Games (Rivals) and the captains who come back (Captains)
var wing := ""           ## the marshal whose orders it goes by, "" for everybody else
var cap := ""            ## the captain who leads it, by id
var leaves := 0          ## enemy companies it has made run or destroyed, as the king counts them
var counted := false     ## somebody has had the leaf for this one (or, on a marshal's wing, he has lost one for it)
var his_t := 0           ## the turn a marshal's men last struck it
var hit_t := 0           ## the turn anybody last did
var struck_t := 0        ## the turn it last struck a blow of its own
var hurt := {}           ## a captain's company: what it has suffered from, by kind
var hit_by := 0          ## and the company that broke it, by id
var trick: Array = []    ## and what he has learned
var heart := 1.0         ## how much more of a beating than most it stands before it runs

func alive() -> bool: return hp > 0 and not gone and not hid

## spirits rise by n as far as they go, and never fall for being above it (the king's spear can lift them over)
func lift(n: float) -> void: mor = maxf(mor, minf(mor_max, mor + n))

func traits() -> Array:
	if rec is Dictionary and rec.has("tr"): return rec.tr
	return doct

## what the company's captain is like, if it has one (Company.NATURES)
func nature() -> String:
	if rec is Dictionary and rec.get("cap") is Dictionary: return rec.cap.nat
	return ""

func has_tr(k: String) -> bool: return k in traits()

## the special orders this company knows: its own, and the ones its doctrines taught it
func abs() -> Array[String]:
	var out: Array[String] = []
	var own: String = d.get("ab", "")
	if own != "": out.append(own)
	for k in traits():
		var x: String = DB.trait_def(k).get("ab", "")
		if x != "" and not x in out: out.append(x)
	return out

func to_dict() -> Dictionary:
	var o := {}
	for p in get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
		var k: String = p.name
		if k == "d": continue
		var v = get(k)
		if v is Vector2i: v = [v.x, v.y]
		o[k] = v
	return o

static func from_dict(o: Dictionary) -> Unit:
	var u := Unit.new()
	for k in o:
		var v = o[k]
		var cur = u.get(k)
		if cur is Vector2i: v = Vector2i(int(v[0]), int(v[1]))
		elif cur is int: v = int(v)
		elif cur is float: v = float(v)
		u.set(k, v)
	u.d = DB.unit(u.t)
	return u
