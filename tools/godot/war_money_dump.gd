extends SceneTree
## Dumps the towns and companies of T.war_money for tools/godot/war_money_check.js, which runs the web
## build's own money functions on them. Usage, from game/:
##   godot --headless --path . -s ../tools/godot/war_money_dump.gd -- /tmp/money.json < /dev/null
##   node ../tools/godot/war_money_check.js .. /tmp/money.json
func _initialize() -> void:
	var out := []
	for cfg in [["car", "rom", 1.0], ["mac", "syr", 1.25], ["rom", "mac", 0.8], ["syr", "car", 1.0]]:
		var b := T.war_money(cfg[0], cfg[1], cfg[2])
		var w := b.scenario as War
		var towns := []
		for t in w.state.towns:
			towns.append({"i": t.i, "side": t.side, "cap": t.cap, "unrest": t.unrest, "siege": not t.siege.is_empty(), "bld": w.bld(t)})
		var units := []
		for u in b.units:
			if u.alive(): units.append({"t": u.t, "fac": u.fac, "side": u.side, "hero": u.hero, "boss": u.boss != ""})
		out.append({"pfac": cfg[0], "foe": cfg[1], "diff": cfg[2], "skills": b.skills, "towns": towns, "units": units,
			"godot": {"incA": w.income("A"), "incB": w.income("B"), "paidB": w.income_paid("B"), "upA": w.upkeep("A"), "upB": w.upkeep("B"), "netA": w.net_income("A"), "netB": w.net_income("B")}})
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit()
