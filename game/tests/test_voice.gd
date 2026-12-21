extends GutTest
## Every line a player can read follows the house voice (CLAUDE.md "Writing", docs/voice.md), as the web
## build's checks/voice.js did: no em or en dashes, no semicolons in prose, none of the stock AI words,
## no "not just X but Y".

const BANNED := "\\b(testament|tapestry|delv(e|es|ed|ing)|crucial(ly)?|strong(er|est|ly)?|unleash(es|ed|ing)?|forg(e|es|ed|ing)|echo(es|ed|ing)?|whisper(s|ed|ing)?|journey(s|ed)?|legacy|legacies|quietly|truly)\\b"
const DIRS := ["res://rules", "res://chapters", "res://view"]

var _ban := RegEx.create_from_string("(?i)" + BANNED)
var _strings := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
var _tag := RegEx.create_from_string("\\[/?[a-z]+(=[^\\]]*)?\\]")
var _notjust := RegEx.create_from_string("(?i)\\bnot (just|only|merely)\\b[^.!?]*\\bbut\\b")
var _word := RegEx.create_from_string("[A-Za-z']{2,}")

func _prose(t: String) -> bool:
	if t.length() < 4 or not " " in t: return false
	if t.begins_with("res://") or t.begins_with("user://") or "%d:" in t or "=" in t or "{" in t: return false
	return _word.search_all(t).size() >= 2

func _check(where: String, raw: String, out: Array) -> void:
	var t := _tag.sub(raw, "", true)
	if not _prose(t): return
	var why: Array[String] = []
	if "\u2014" in t or "\u2013" in t or " -- " in t: why.append("dash")
	if ";" in t: why.append("semicolon")
	var m := _ban.search(t)
	if m: why.append("banned word \"%s\"" % m.get_string())
	if _notjust.search(t): why.append("not just X but Y")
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
			for m in _strings.search_all(line): _check("%s:%d" % [f, i + 1], m.get_string(1), out)
	_walk_json("rules.json", DB.data(), out)
	_walk_json("library.json", LibraryScreen.data(), out)
	for o in out: gut.p(o)
	assert_eq(out.size(), 0, "player-facing text with voice problems (listed above)")
