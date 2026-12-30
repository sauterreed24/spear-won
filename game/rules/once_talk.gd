class_name OnceTalk
extends RefCounted
## What is said when a power does the thing it can do once in a war (Once), as a short scene: OnceTalk.lines(w, moment) -> [{c, t}].
## Moments: call_<kind> and call_<kind>_his, given, refused, killed, goes, and given_his, refused_his, killed_his.
## In a line "me" is whoever leads you, "him" his commander, "captain" one of your own.

const OURS := {
	"call_king": [
		["alexander", "You sent for me, {H}. I was losing at dice, so I didn't mind."],
		["me", "They've all been told you're dead."],
		["alexander", "Then somebody ought to put that right. Which way are they?"]],
	"call_vow": [
		["me", "Hold the bridle until I've got this over my head. I don't want it slipping."],
		["captain", "The priest says he'll read the words out and you say them after him."],
		["me", "I know the words. My father had me learn them when I was nine."]],
	"call_beasts": [
		["me", "They've been three weeks on a ship. I'd stay well away from the front of them."],
		["captain", "Which way do they go?"],
		["me", "Forward. I paid extra for that."]],
	"call_engines": [
		["me", "My grandfather pushed one of these at Motya. I've had the ropes changed since."],
		["captain", "Where do you want the first one?"],
		["me", "Where I'm pointing. Tell our people to stand somewhere else."]],
	"given": [
		["captain", "He's dead. He went past me and he wasn't even hurrying. Up, all of you, and stay where he put you."]],
	"refused": [
		["me", "Three days with a cloth on my head, looking for somebody to kill me. I'd sooner nobody wrote to Rome about it."]],
	"killed": [
		["ptolemy", "Get him up. Put him on my horse, I'll walk."],
		["me", "He won't be getting up this time, Ptolemy."]],
	"goes": [
		["alexander", "That's three days, and the doctor has counted every one. Finish it for me, {H}."]]}

## what his commander has to say to yours, or about him
const HIS := {
	"hamilcar": {
		"call_king": "He's dead. I've had it from three people that he's dead.",
		"call_vow": "I've bought a good many things in my life. I don't know what you'd offer a man like that.",
		"call_engines": "Those are older than I am. I'd hoped they had rotted.",
		"killed": "Cover his face and take him back to them. Nobody here is to cheer.",
		"call_beasts_his": "The Council sent me these instead of money. I thought you should see what I'm paid in."},
	"postumius": {
		"call_king": "They told me he might come himself. Good. I'd like to see what's holding him up.",
		"call_beasts": "They're big. Romans have been stepped on before.",
		"call_engines": "They're a long way off and it's an old man's war. Keep your heads down and walk.",
		"killed": "Stop there. Let them come and fetch him, and take your helmets off while they do it.",
		"call_vow_his": "I give myself to the dead, and that army over there with me. Somebody take the bridle."},
	"ptolemy": {
		"call_vow": "The king is asking what the cloth is for. I've told him and he's gone very quiet.",
		"call_beasts": "We used to have some of those. They stepped on my best tent.",
		"call_engines": "Oh, those are lovely. We stole the idea years ago.",
		"call_king_his": "The king got tired of hearing about you from me, {H}. He's come to see for himself.",
		"killed_his": "He'd have liked it to take more of you. I'll come and get him now, if you'd ask your men to stand back."},
	"sosistratus": {
		"call_king": "Nobody told the assembly he could still ride. Nobody is to tell them now.",
		"call_vow": "Is he ill? Somebody tell me that man is ill.",
		"call_beasts": "We've a law against bringing goats into the market, and look at that.",
		"killed": "Half the city was named after him last spring. Take him back to them, gently.",
		"call_engines_his": "These belonged to Dionysius. I've had the ropes changed, so do keep still."}}

## and what yours says to that
const ANSWER := {
	"call_king_his": {
		"hamilcar": "I've had it from three people that he's dead. I paid all three.",
		"postumius": "So that's him. He's a man on a horse. Close up and look at your own front.",
		"sosistratus": "Nobody runs yet. All he's done is arrive."},
	"call_vow_his": {
		"menon": "Nobody touch him. Get out of his way and let him feel silly.",
		"any": "Keep off his road. He wants somebody to kill him, so nobody is to do it."},
	"call_beasts_his": {
		"menon": "They only run straight. So don't be where straight is.",
		"any": "They run straight, and they don't care whose feet those are. Stay off the line."},
	"call_engines_his": {
		"menon": "When the fellow with the measuring rope looks at you, move.",
		"any": "Watch where they're measuring to, and be somewhere else."},
	"given_his": {
		"menon": "Well, he's got what he came for. Give them some room for a few days.",
		"any": "Leave them alone for a while. Nobody argues with men who've just seen that."},
	"refused_his": {
		"menon": "He's been up and down out there all day with a cloth on his head. Somebody should give him some soup.",
		"any": "Let him go home. It took some nerve to come out at all."},
	"killed_his": {
		"any": "Put him on a cloak and carry him properly. He was the best of any of us."}}

## [{c, t}], [] when nobody has anything to say
static func lines(w: War, moment: String) -> Array:
	var me := WarTalk.lead(w)
	var him := WarTalk.foe(w)
	var out := []
	for x: Array in OURS.get(moment, []): out.append({"c": me if x[0] == "me" else x[0], "t": x[1]})
	if HIS[him].has(moment) and not w.taken_general("B"): out.append({"c": him, "t": HIS[him][moment]})
	var a: Dictionary = ANSWER.get(moment, {})
	if a.size(): out.append({"c": me, "t": a.get(me, a.get("any", ""))})
	return out.filter(func(l: Dictionary) -> bool: return l.t != "").map(func(l: Dictionary) -> Dictionary: return {"c": l.c, "t": str(l.t).format({"H": w.battle.hero_name})})

static func say(w: War, moment: String) -> void:
	var l := lines(w, moment)
	if l.size(): w.battle.emit("say", {"lines": l})

## every line there is, for the tests
static func all() -> Array:
	var out := []
	for m: String in OURS: for x: Array in OURS[m]: out.append([x[0], m, x[1]])
	for who: String in HIS: for m: String in HIS[who]: out.append([who, m, HIS[who][m]])
	for m: String in ANSWER: for who: String in ANSWER[m]: out.append([who, m, ANSWER[m][who]])
	return out
