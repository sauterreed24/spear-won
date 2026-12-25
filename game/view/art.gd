class_name Art
extends RefCounted
## In a browser the art of the battlefields arrives while the player is at the menu (game/web/shell.html), so the
## menu itself opens in seconds. Whatever is about to show a field waits here for it. Everywhere else it is
## simply there.

static var _here := false

## tells the page something about where the game has got to, as SW.<name>. Nothing in the game reads it: tools/godot/webcheck.js does
static func tell(name_of: String, what: Variant) -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("if (window.SW) SW.%s = %s" % [name_of, JSON.stringify(what)], true)

static func here() -> bool:
	if not _here: _here = not OS.has_feature("web") or ResourceLoader.exists("res://assets/env/ground/ground_albedo.webp")
	return _here

## `hold` waits for a moment when nothing on the screen moves: opening the pack is heavy work, and a film may be running
static func wait(c: Curtain, hold := Callable()) -> bool:
	while not here():
		var st: Variant = JavaScriptBridge.eval("SW.art.ready ? 'ready' : SW.art.error ? '!' + SW.art.error : String(SW.art.got / SW.art.total)", true)
		var s := str(st)
		if s == "ready":
			await c.get_tree().process_frame
			if hold.is_valid(): await hold.call()
			JavaScriptBridge.eval("SW.art.put()")
			_here = ProjectSettings.load_resource_pack("/art.pck")
			JavaScriptBridge.eval("SW.art = null")
			if not _here: c.say("The game's pictures could not be opened. Reload the page to try again."); return false
			break
		if s.begins_with("!"):
			c.say("The game's pictures did not arrive. Check your connection, then reload the page.")
			return false
		c.say("Bringing the battlefields over: %d%%. This happens once." % int(float(s) * 100.0))
		c.to(float(s) * 0.5)
		await c.get_tree().create_timer(0.1).timeout
	return true
