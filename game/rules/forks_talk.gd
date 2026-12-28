class_name ForksTalk
## PLACEHOLDER. The writer's own file takes this one's place: the same names, the real words.

static func intro(_f: Dictionary) -> Array: return [{"c": "scout", "t": "Both consuls are down there."}]
static func once(_k: String) -> Array: return []
static func stage_words(n: int) -> String:
	return ["He goes where he sees the fewest shields", "He sends riders up first. They'll see anyone lying beside the path", "He only believes it when he sees your backs"][mini(n, 2)]
static func objective(_laid: int, out: int, most: int) -> String: return "Make both consuls sit down. %d of %d companies are out" % [out, most]
static func lost() -> String: return "Too many of them got out."
static func night(_f: Dictionary, _names: Dictionary) -> Dictionary: return {"lines": [], "prompt": "What do you do with them?"}
static func options() -> Array: return [{"t": "Free them", "s": "With their swords."}, {"t": "Kill them", "s": "Every one."}, {"t": "The yoke", "s": "+8,000 drachmae."}]
static func after(_i: int, _f: Dictionary) -> Array: return []
static func log(i: int) -> String: return ["Let the consuls' men go", "Killed the consuls' men", "Sent the consuls' men under the yoke"][i]
