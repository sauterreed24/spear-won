class_name DB
## The rules tables, loaded once from data/rules.json (extracted from the web build by tools/godot/extract_data.js).

static var _d: Dictionary = {}

static func data() -> Dictionary:
	if _d.is_empty():
		var f := FileAccess.open("res://data/rules.json", FileAccess.READ)
		assert(f != null, "data/rules.json missing")
		_d = JSON.parse_string(f.get_as_text())
	return _d

static func ter(k: String) -> Dictionary: return data().terrain[k]
static func unit(k: String) -> Dictionary: return data().units[k]
static func boss(k: String) -> Dictionary: return data().bosses[k]
static func fac(k: String) -> Dictionary: return data().factions.get(k, data().factions.neu)
static func cls_name(k: String) -> String: return data().classes.get(k, k)
static func trait_def(k: String) -> Dictionary: return data().traits[k]
static func skill(k: String) -> Dictionary: return data().skills[k]
static func weather(k: String) -> Dictionary: return data().weather.get(k, data().weather.clear)

## counter multiplier: attacker class against defender class (TRI in the web build)
static func counter(a_cls: String, d_cls: String) -> float:
	var row: Dictionary = data().counters.get(a_cls, {})
	return float(row.get(d_cls, 1.0))

## [attack mult, defence mult, why] for a class on a terrain, or [] when the ground is neutral
static func ground(cls: String, t: String) -> Array:
	var row: Dictionary = data().ground.get(cls, {})
	return row.get(t, [])

static func is_open(t: String) -> bool: return t in data().open_ground
static func is_mud(t: String) -> bool: return t in data().mud_ground

const MOUNTED_MODELS := ["companion", "royalile", "prodromos", "heroM", "numidian", "punicCav", "eques"]
