class_name Chapters
## Makes the scenario for a story chapter by id.

static func make(id: String) -> Scenario:
	match id:
		"beach": return ChapterBeach.new()
	return null

static func ported() -> Array: return ["beach"]
