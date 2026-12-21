class_name Story
## The words between battles: the prologue, the evening before each battle, the choice at Eryx and the
## end of Act I. Ported from src/60-modes.js (prologue, INTERLUDE, chapterChoice, epilogue).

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
