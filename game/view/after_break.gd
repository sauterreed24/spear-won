class_name AfterBreak
extends RefCounted
## What is said afterwards of an army that broke: the lines in the report of the battle, and the ones over the camp
## before the next that tell what the pursuit did to it.

const GOOD := "#8fcf6a"

static func _boss(b: Battle) -> String:
	for u in b.units: if u.side == "B" and u.boss != "": return u.name
	return ""

## the Caudine Forks: nobody ran. Who sat down there, company by company, and who got out over the top
static func _sat(b: Battle) -> String:
	var x := Ring.names(b)
	var t := "They sat down on turn %d, %d companies of them." % [b.turn, x.sat.size()]
	if x.sat.size(): t += "\n[color=#eabd45]%s[/color]" % _roll(x.sat)
	return t + ("\n[color=#e08a70]Got out over the top[/color]   %s" % _roll(x.out) if x.out.size() else "\nNobody got out.")

static func _roll(list: Array) -> String:
	var n := {}
	for l: Dictionary in list: n[str(l.n)] = int(n.get(str(l.n), 0)) + 1
	return ", ".join(n.keys().map(func(k: String) -> String: return k if n[k] == 1 else "%s x%d" % [k, n[k]]))

## how they broke, and what became of the man who led them. "" for a battle that has no armies to break
static func how(b: Battle) -> String:
	if not Army.on(b) or str(b.army.broke) != "B" or b.scenario == null: return ""
	if Ring.on(b): return _sat(b)
	var st: Dictionary = b.scenario.state
	var who := _boss(b)
	var t := "Their army broke on turn %d." % b.turn
	if str(b.army.how) == "last": t = "Their army fought down to its last company and broke on turn %d." % b.turn
	elif str(st.get("how", "")) == "boss" and who != "": t = "%s fell on turn %d and his army broke with him." % [who, b.turn]
	if who == "": return t
	match str(st.get("general", "")):
		"taken": t += " %s was taken alive." % who
		"away": t += " %s got away." % who
		"fell": t += " %s wouldn't run, and died where he stood." % who
	return t

## what the pursuit brought in: `r` is Pursuit.settle()'s answer
static func brought(r: Dictionary, b: Battle) -> Array:
	var out := []
	var purse := int(b.army.get("purse", 0)) if Army.on(b) else 0
	var extra := int(r.gold) - purse
	match str(r.k):
		"ride":
			var n := int(r.caught)
			var t := "You rode after them and caught nobody." if n == 0 else "You rode after them and caught [b]%s[/b]." % ("one company" if n == 1 else "%d companies" % n)
			var short := Pursuit.short_of(r)
			if short != "": t += " [color=%s]%s[/color]" % [GOOD, short]
			out.append(t)
			var tired: int = b.pursuit.get("struck", []).size()
			if tired: out.append("[color=#e5a184]%s spent. They start the next battle at %d morale.[/color]" % ["The company that rode is" if tired == 1 else "The %d companies that rode are" % tired, Pursuit.BLOWN])
		"camp":
			if extra: out.append("You took their camp and [color=#eabd45]%s[/color] drachmae in it.%s" % [War.dr(extra), " Also in it: %s." % ", ".join(r.sup).to_lower() if r.sup.size() else ""])
			else: out.append("Nobody reached their camp, and they carried it off in the night.")
		"go":
			out.append("You let them go for [color=#eabd45]%s[/color] drachmae in ransom. [color=%s]Every army after this one starts with %d less morale.[/color]" % [War.dr(extra), GOOD, mini(Pursuit.MARKS, int(r.marks) * Pursuit.MARK)])
	if purse: out.append("[color=#eabd45]%s[/color] drachmae more from the camp you took while they were still fighting." % War.dr(purse))
	return out

## for the camp before the next battle: [[words, is it good news], ...]
static func camp_notes(sc: Scenario) -> Array:
	var out := []
	if sc == null or sc.camp == null: return out
	for t: String in Pursuit.news(sc): out.append([t, true])
	var blown: Array = sc.camp.data.roster.filter(func(r: Dictionary) -> bool: return int(r.get("blown", -1)) == int(sc.camp.data.ch))
	if blown.size():
		out.append(["%s after riding them down. %s at %d morale." % ["%s are tired" % _name(blown[0]) if blown.size() == 1 else "%d companies are tired" % blown.size(), "They'll start", Pursuit.BLOWN], false])
	return out

static func _name(r: Dictionary) -> String: return str(r.get("name", DB.unit(r.t).n))
