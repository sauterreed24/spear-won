class_name Retreat
extends RefCounted
## Sound the retreat (docs/r22-the-funeral-games.md, section 7). The names and the places they are called from are settled.
## What it does is still to be written: until then it is never offered.
## Campaign.data: rear {company, fate, due}, retreats, last_retreat (the chapter, -1 for none).

## can it be sounded now, in the battle or on the defeat screen
static func offered(_b: Battle) -> bool: return false

## who could hold the rear: {companies: [{uid, n, dead, captured, waiting}], wing: {ok, why}, price}
static func page(_b: Battle) -> Dictionary: return {}

## [dead, captured, waiting] in per cent for one company
static func odds(_b: Battle, _u: Unit) -> Array: return [0, 0, 0]

## it is sounded, and `who` holds the rear (a company's uid, or "wing"). In place of Campaign.win_battle
static func sound(_camp: Campaign, _b: Battle, _who: String) -> Dictionary: return {}

## Scenario.build, last but for the spear: what the last retreat left us to fight
static func arrive(_sc: Scenario) -> void: pass

## the campaign has moved on to the next chapter: who has walked in, and who is being offered back
static func evening(_camp: Campaign) -> void: pass
