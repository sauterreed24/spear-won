class_name Story
## The words between battles: the prologue, the evening before each battle, the choice at Eryx, the
## end of Act I and the end of Act II. Ported from src/60-modes.js (prologue, INTERLUDE, chapterChoice,
## epilogue) and src/74-act2.js (INTERLUDE, epilogue2).

static func prologue(hero_name: String) -> Array:
	return [
		{"h": "Summer, 322 BC", "p": [
			"In the world we know, Alexander of Macedon died in Babylon in June of 323 BC, after a fever of eleven days. [b]In this game the fever breaks on the eleventh night, and Alexander lives.[/b]",
			"His Last Plans called for a thousand warships and a war against Carthage. Now the fleet has crossed from Epirus, and the army is landing below Lilybaeum, Carthage's chief fortress in Sicily.",
			"Among the hypaspists who wade ashore is a file leader named [b]%s[/b]. Nobody important knows his name yet." % hero_name]}]

## lines spoken in camp the evening before chapter `id`
static func interlude(id: String, f: Dictionary) -> Array:
	match id:
		"halycus":
			var out := [
				{"c": "ptolemy", "t": "You did well on the mountain, {H}. The king knows your name now. Be careful with that."},
				{"c": "menon", "t": "Careful how, sir?"},
				{"c": "ptolemy", "t": "Kings remember the men who let them down. Philotas found that out. They stoned him in Drangiana."},
				{"c": "alexander", "t": "Ptolemy, stop frightening my officers. {H}, the scouts say the Halycus is the old border, and Carthage keeps its chariots on the far bank. What would you do?"},
				{"c": "menon", "t": "Make them come to us, Basileus. Chariots need flat ground and room to get going. They won't get either in a river."},
				{"c": "alexander", "t": "Good. It's more or less what I did at Gaugamela. We cross at dusk."}]
			if f.get("looted"): out.append({"c": "scout", "t": "The Elymian villages along the road are empty. They're up in the hills with their javelins."})
			return out
		"lily":
			var out := [
				{"c": "scout", "t": "Diades wants more oxen. He says the big engine won't get up the causeway with the teams he has."},
				{"c": "alexander", "t": "Give him the oxen from my own baggage. At Tyre I had to build a road into the sea to reach the walls. These are on dry land. This will be easy."},
				{"c": "ptolemy", "t": "Easy. He said the same at Aornos."}]
			if f.get("agaHired"):
				out.append({"c": "ptolemy", "t": "Your potter hasn't said a word all evening, {H}. I don't like it."})
				out.append({"c": "agathocles", "t": "I'm thinking, Ptolemy. You should try it some time."})
			else:
				out.append({"c": "ptolemy", "t": "Somewhere out there Agathocles is telling Hamilcar everything he knows about us. It's what I would do."})
			out.append({"c": "alexander", "t": "Tomorrow night we go for Lilybaeum. Get some sleep, {H}. That's an order."})
			return out
		"landing":
			return [
				{"c": "alexander", "t": "At Siwa the priest of Ammon greeted me as son of the god. That was Africa too, {H}. I'd like to think he's watching."},
				{"c": "ptolemy", "t": "I hope he's the only one. We haven't seen a sail since Cossyra."} if int(f.get("road_landing", 0)) == 1
					else {"c": "ptolemy", "t": "Maybe. Three Carthaginian ships have been following us since dawn, so someone is."},
				{"c": "menon", "t": "Then let's be ashore before anyone looks."} if int(f.get("road_landing", 0)) == 1
					else {"c": "menon", "t": "Let them watch. We'll be ashore by tomorrow."},
				{"c": "ptolemy", "t": "They know what happened at Lilybaeum. Don't expect anyone here to open a gate for us."} if f.get("sacked")
					else {"c": "ptolemy", "t": "They know you spared Lilybaeum. Some of the Libyan towns may decide Carthage isn't worth dying for."}]
		"tunis":
			return [
				{"c": "alexander", "t": "Hanno is brave, they say, and Bomilcar is clever. They hate each other more than they hate me."},
				{"c": "menon", "t": "So we hit Hanno hard and give Bomilcar time to think."},
				{"c": "alexander", "t": "You're starting to sound like me, {H}. Ptolemy, should I worry?"},
				{"c": "ptolemy", "t": "Not yet. He still asks before he does anything."}]
		"byrsa":
			return [
				{"c": "ptolemy", "t": "When this is over I'm going to write it all down, {H}. The king won't let anyone else near it."},
				{"c": "menon", "t": "Will I be in it?"},
				{"c": "ptolemy", "t": "Depends how tomorrow goes."}]
	return []

## the road to Eryx: the priest asks for help, Ptolemy thinks of the gold
static func eryx_lines(f: Dictionary) -> Array:
	var first := "We heard what you did to Bostar, Macedonian. We didn't like it. " if f.get("bostarExecuted") else "They say you let Bostar live. Maybe Macedonians can be trusted after all. "
	return [
		{"c": "akestes", "sub": "Priest of the Lady of Eryx", "t": first + "Ailymas the Numidian is riding through our olive groves, telling every Elymian to swear to Carthage by sunset."},
		{"c": "akestes", "t": "Our grandfathers said we came here from Troy. We've outlived bigger armies than his. Help us and you'll have Eryx on your side."},
		{"c": "ptolemy", "t": "Or we take the mountain ourselves, {H}. Kings and sea captains have been leaving gold in that sanctuary for three hundred years. I'm only saying."}]

const ERYX_OPTIONS := [["Ride to defend Eryx", "Elymian javelins join you. You fight Numidian riders on the slopes."],
	["Storm Eryx", "Besiege the mountain town with one stone-thrower. Eryx pays you tribute, and its treasury is open."]]

## the end of Act I, from the choices made
static func act_one_end(f: Dictionary) -> Array:
	return [
		"Bostar is alive and owes you for it. He may remember that in Africa." if f.get("bostarSpared") else "Carthage has made a hero of Bostar. Its citizens will fight to the last man.",
		"Eryx is your ally. Its javelinmen will cross to Africa with you." if f.get("elyAlly") else "You robbed the goddess of Eryx. Every hill town in western Sicily has rebels in it now." if f.get("looted") else "Eryx doesn't like you, but it pays its tribute on time.",
		"Agathocles rides with you. He wants Sicily for himself and everyone knows it." if f.get("agaHired") else "Agathocles is loose somewhere on the island. Carthage is paying him now.",
		"You spared Lilybaeum. Panormus and Selinus opened their gates without a fight." if f.get("mercy") else "Lilybaeum burned. Every Punic city in Africa is digging a second ditch."]

## the end of Act II, after the Byrsa: what became of Carthage and everyone you dealt with
static func act_two_end(f: Dictionary) -> Array:
	var out := []
	if f.get("carthSpared"): out.append("Carthage still stands. It belongs to Macedon now, and its shipyards build for the king.")
	elif f.get("carthBurned"): out.append("Carthage is ash. Its people were sold in the slave markets of Sicily and Greece. Every city in the west has heard about it.")
	else: out.append("Agathocles rules Carthage and pays his tribute on time. Ptolemy reads a copy of every letter he writes.")
	if f.get("numidAlly"): out.append("Naravas and his riders scout the road west. They'll stay as long as there's plunder.")
	if f.get("burned"): out.append("The army burned its ships at Cape Hermaeum and won anyway. Nobody talks about going home.")
	else: out.append("The fleet holds the harbour. Macedon controls the sea from Sicily to Gades.")
	if f.get("bostarSpared"): out.append("Bostar of the Sea-Gate opened a gate for you and asked for nothing back.")
	out.append("Spring, 320 BC. The army marches west along the African coast toward the Pillars of Heracles. Over in Italy, the Romans have heard about Carthage.")
	return out

# ------------------------------------------------------------------ stand-ins for the king's lines (R19), replaced at merge

static func heard(lines: Array, flags: Dictionary) -> Array:
	if not flags.get("kingDead"): return lines
	var out := []
	for l: Dictionary in lines:
		if l.has("dead"): out.append(l.dead)
		elif str(l.get("c", "")) != "alexander": out.append(l)
	return out

static func eighth_before(_hero: String) -> Array: return [
	{"c": "alexander", "t": "How many is this, {H}?"}, {"c": "menon", "t": "Eight, Basileus. Ptolemy says you only had seven."},
	{"c": "alexander", "t": "Ptolemy had me dead in Babylon. Stay close on my left, and shout when I tell you."}]
static func eighth_after(_hero: String) -> Array: return [
	{"c": "alexander", "t": "Did we go all the way through?"}, {"c": "menon", "t": "All the way, Basileus. They're running."}]
static func eighth_field(_hero: String) -> Array: return [
	{"c": "scout", "t": "What does he say, {H}?"}, {"c": "menon", "t": "He says finish it. Keep your line and go forward."}]
static func cut_down(_hero: String) -> Array: return [
	{"c": "scout", "t": "That's the king's horse. There's nobody on it."},
	{"c": "menon", "t": "The king is down! Close up and look to your front. I'll tell you when you can stop."}]
