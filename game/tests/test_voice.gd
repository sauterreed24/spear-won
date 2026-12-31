extends GutTest
## Every line a player can read follows the house voice (CLAUDE.md "Writing", docs/voice.md), as the web
## build's checks/voice.js did: no em or en dashes, no semicolons in prose, none of the stock AI words,
## no "not just X but Y". One banned word is allowed in one place: what the king said when they asked him who
## should have the kingdom, "to the strongest". It covers the Library, the chapters, the story, the king and
## the spear, and every screen, the opening's captions with them. Dialogue and captions have no colons either.

const BANNED := "\\b(testament|tapestry|delv(e|es|ed|ing)|crucial(ly)?|strong(er|est|ly)?|unleash(es|ed|ing)?|forg(e|es|ed|ing)|echo(es|ed|ing)?|whisper(s|ed|ing)?|journey(s|ed)?|legacy|legacies|quietly|truly)\\b"
const DIRS := ["res://rules", "res://chapters", "res://view"]

var _ban := RegEx.create_from_string("(?i)" + BANNED)
var _strings := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
var _tag := RegEx.create_from_string("\\[/?[a-z]+(=[^\\]]*)?\\]")
var _notjust := RegEx.create_from_string("(?i)\\bnot (just|only|merely)\\b[^.!?]*\\bbut\\b")
var _quote := RegEx.create_from_string("(?i)\\bto the strongest\\b")
var _colon := RegEx.create_from_string("[A-Za-z,]:(\\s|$)")
var _line := RegEx.create_from_string("\"t\": *\\(?\"((?:[^\"\\\\]|\\\\.)*)\"")
var _word := RegEx.create_from_string("[A-Za-z']{2,}")

func _prose(t: String) -> bool:
	if t.length() < 4 or not " " in t: return false
	if t.begins_with("res://") or t.begins_with("user://") or "%d:" in t or "=" in t or "{" in t: return false
	return _word.search_all(t).size() >= 2

func _check(where: String, raw: String, out: Array, spoken := false) -> void:
	var t := _tag.sub(raw, "", true).replace("{H}", "Menon")
	if not _prose(t): return
	var why: Array[String] = []
	if "\u2014" in t or "\u2013" in t or " -- " in t: why.append("dash")
	if ";" in t: why.append("semicolon")
	var m := _ban.search(_quote.sub(t, "", true))
	if m: why.append("banned word \"%s\"" % m.get_string())
	if _notjust.search(t): why.append("not just X but Y")
	if spoken and _colon.search(t): why.append("colon")
	if why.size(): out.append("%s %s: %s" % [where, ", ".join(why), t.substr(0, 140)])

func _files(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	for f in d.get_files():
		if f.ends_with(".gd"): out.append(dir + "/" + f)
	for sub in d.get_directories(): _files(dir + "/" + sub, out)

func _walk_json(where: String, v, out: Array) -> void:
	if v is String: _check(where, v, out)
	elif v is Dictionary:
		for k in v: _walk_json(where + "." + str(k), v[k], out)
	elif v is Array:
		for i in v.size(): _walk_json(where + "[%d]" % i, v[i], out)

func test_player_text_follows_the_house_voice() -> void:
	var out := []
	var files: Array[String] = []
	for d in DIRS: _files(d, files)
	assert_gt(files.size(), 10, "found the game's scripts")
	for f in files:
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#"): continue
			for m in _strings.search_all(line): _check("%s:%d" % [f, i + 1], m.get_string(1), out, f.ends_with("view/opening.gd"))
			for m in _line.search_all(line): if _colon.search(m.get_string(1)): out.append("%s:%d colon in dialogue: %s" % [f, i + 1, m.get_string(1)])
	_walk_json("rules.json", DB.data(), out)
	_walk_json("library.json", LibraryScreen.data(), out)
	for o in out: gut.p(o)
	assert_eq(out.size(), 0, "player-facing text with voice problems (listed above)")

func test_the_one_exception_is_the_quotation() -> void:
	for x in [["They asked, and I said, to the strongest.", 0], ["The strongest man in the army.", 1], ["He was a strong man to the strongest of them.", 1]]:
		var out := []
		_check("here", x[0], out)
		assert_eq(out.size(), x[1], x[0])
	var c := []
	_check("here", "Ptolemy says: he is dead", c, true)
	assert_eq(c.size(), 1)

## the War lines hold places for names, which the reading above skips over, and nobody speaks in colons
func test_what_is_said_in_war() -> void:
	var out := []
	var names := {"town": "Gela", "towns": "Gela and Henna", "him": "Hamilcar", "me": "Menon", "H": "Menon", "means": "take the coast"}
	for x: Array in WarTalk.all() + OldField.all(): _check("war_talk %s %s" % [x[0], x[1]], str(x[2]).format(names), out, true)
	assert_eq(out, [])
