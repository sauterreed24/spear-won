class_name Chapters
## Makes the scenario for a story chapter by id. Eryx has two roads ("eryxA" defend, "eryxB" storm);
## the campaign keeps the road taken in flags.eryxPath.

static func make(id: String) -> Scenario:
	match id:
		"beach": return ChapterBeach.new()
		"eryxA": return ChapterEryxA.new()
		"eryxB": return ChapterEryxB.new()
		"halycus": return ChapterHalycus.new()
		"lily": return ChapterLily.new()
		"landing": return ChapterLanding.new()
		"tunis": return ChapterTunis.new()
		"byrsa": return ChapterByrsa.new()
		"forks": return ChapterForks.new()
		"luceria": return ChapterLuceria.new()
		"vesuvius": return ChapterVesuvius.new()
		"rome": return ChapterRome.new()
		"war": return War.new()
		"field": return FieldBattle.new()
	return null

## the scenario id to build for campaign chapter `id` given the flags so far
static func key_for(id: String, flags: Dictionary) -> String:
	if id == "eryx": return str(flags.get("eryxPath", "eryxA"))
	return id

static func ported() -> Array: return ["beach", "eryx", "halycus", "lily", "landing", "tunis", "byrsa", "forks", "luceria", "vesuvius", "rome"]
