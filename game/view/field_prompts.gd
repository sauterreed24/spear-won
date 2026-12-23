class_name FieldPrompts
extends PanelContainer
## Field prompts (port of src/82-hints.js). Each rule is explained once, on the field, the first time it
## matters. A prompt never blocks play: it sits in a small panel under the top bar until Got it is pressed
## or the turn ends, and the next one waits its turn. What has been shown is kept in its own small file,
## apart from any save. Nothing shows while the bot plays, in captures or in tests. Every prompt can be
## read again from the battle's pause menu (Field manual).

static var path := "user://field-prompts.json"
static var enabled := true        ## captures switch them off

const STORY := ["draw", "spear", "king", "throwon", "look", "armies", "select", "command", "forecast", "flank", "push", "standing", "momentum", "facing", "ability", "woods", "intent", "ground", "fatigue", "supplies", "weather", "chronicle", "quarters", "boat", "drill", "wagon", "lanes", "climbers", "volley", "bolting", "overwall"]
const WAR := ["money", "towns", "found", "skills", "siege", "supply", "envoys", "spend", "unrest", "ships", "sails", "maniples"]
const TITLES := {
	"draw": "Drawing up", "spear": "The spear", "king": "The king rides", "look": "What he's looking at", "armies": "The two armies", "throwon": "Throwing it on", "select": "Marching", "command": "Command", "forecast": "The forecast", "flank": "Flanks", "push": "Driving them back", "standing": "Standing orders",
	"ability": "Special orders", "momentum": "Momentum", "facing": "Facing", "woods": "Woods", "intent": "Danger", "ground": "Ground", "fatigue": "Fatigue and relief",
	"supplies": "Supplies", "weather": "Weather", "chronicle": "The Chronicle", "quarters": "Quarters of Carthage", "boat": "The boat", "drill": "The silent drill", "wagon": "The wagon", "lanes": "Opening lanes",
	"climbers": "Up the wall", "volley": "The ships", "bolting": "Wounded elephants", "overwall": "Over the wall",
	"money": "Money", "towns": "Towns", "found": "New cities", "skills": "Skills", "siege": "Walls and sieges",
	"maniples": "The maniples", "ships": "Ships", "sails": "Sails off the coast", "supply": "Supply", "envoys": "Envoys", "spend": "Spend the chest", "unrest": "Captured towns",
}

## the words of one prompt, for this battle. `b` may be null (the manual outside a battle)
static func text(k: String, b: Battle, touch := false) -> String:
	var H: String = b.hero_name if b else "Menon"
	var click := "Tap" if touch else "Click"
	match k:
		"draw":
			return "Before the first turn you choose who stands where. %s a company, then a blue hex to move it there or another company to change places. Look at their line first. Pikes want open ground in front of them and slingers want a hill behind. Danger shows what they can reach on turn 1. Press Begin battle when the line suits you." % click
		"spear":
			return "%s spear goes in ahead of the line before turn 1. The first of your companies to end its march on that hex gives every company %d morale, and brings you more momentum the farther it was thrown. If one of theirs ends its turn on it, your men lose %d and their general takes the momentum. A red dot marks a hex they could get to next turn. Rest the pointer on a hex to see what it's worth." % ["The king's" if not b or b.mode == "story" else "Your", KingSpear.LIFT, KingSpear.DROP]
		"king":
			return "Alexander rides with the Companions and costs no command. He stays where he is until you tell him otherwise. Once a battle, before he has moved, he can charge up to %d hexes straight through every company in a line, and nobody strikes back. The doctor thinks he has %d charges left in him for the whole campaign. One more after those would kill him." % [King.REACH, King.CHARGES]
		"throwon":
			return "This company is standing at the spear. Once a battle it can pull it out and Throw it on, up to %d hexes nearer the enemy. Whoever reaches it next is paid all over again. Until you do, your companies fight %d%% harder within %d hexes of where it stands, so it's worth asking whether you need it farther on." % [KingSpear.FAR, roundi((KingSpear.HARD - 1.0) * 100), KingSpear.ROUND]
		"look":
			return "Their general has a plan, and he can't stop looking at the one thing it depends on. His men turn that way and his standard leans toward it. %s him to look where he looks. Then you can say what you think he's up to, once for each plan. Take that ground or that company away from him before he springs it and you break the plan, which hurts his whole army." % click
		"armies":
			return "The bar at the top is the heart left in the two armies, ours on the left and theirs on the right. Lost strength drains it, and so do blows from the side and behind, a camp taken or a general killed. When theirs is gone the whole army runs, however many companies are left. The red diamonds are what their general has saved up for his commands. %s." % ("Tap either one to read more" if touch else "Rest the pointer on either one to read more")
		"select":
			return "The blue hexes are where this company can march. %s one and they go%s. You can take a march back with Undo march if it showed you nothing new. Enemies on red hexes are in reach. %s one to see the forecast, then press Strike." % [click, " (tap it once to see the path and again to march)" if touch else "", click]
		"command":
			var rad: int = b.cmd_radius() if b and b.hero_of("A") else 2
			return "Every order costs command, the gold pips in the corner. A company within %d hexes of %s costs 1, and one farther out costs 2. %s's own orders are free, and each card says what its company costs. Command you don't spend becomes momentum, which pays for %s's commands." % [rad, H, H, H]
		"forecast":
			return "It shows the damage you deal and what they strike back with, and the chance that either company is destroyed. The blow lands somewhere in the range shown, so a 64% chance to destroy them still fails about a third of the time. Anything that helps or hurts the blow is listed under the numbers."
		"flank":
			return "Strike a company from the side for 25% more damage, and from behind for 50% more. A pike phalanx suffers worse, 45% and 80%. A company with friends beside it defends better, so keep your own line closed."
		"push":
			return "A hard enough blow drives a company back one hex, and the forecast tells you when it will. Your men can then step into the ground for free or hold their line. If the blow destroys the company, two momentum lets your men charge on through the gap and strike again. Friends standing right behind a company hold it up. So do walls and a braced front. Men with no room behind them lose heart instead. All of it works on your own line too."
		"standing":
			return "Companies you leave without orders still act when you end the turn. They keep near %s and fight what comes close. You can leave most of the line to them and spend your command where the fight is." % H
		"momentum":
			return "The blue diamonds are momentum. You gain one for every company you destroy, one for your first flank or rear attack each turn, and one for each command point you leave unspent. It buys %s's commands, the blue buttons above End turn. Rest the pointer on one to see what it does. Each can be given once a turn, and new ones come from his skills." % H
		"facing":
			return "A company faces the way it last marched or struck, and that is the side it guards. Choose Face to turn one on the spot. It costs nothing, so finish your turn with the line looking at the enemy."
		"ability":
			return "Some companies have special orders. The ones you strike with show under the numbers in the forecast. %s one to see what it changes, then strike. Brace, Shield wall and Stand ready are on the row of orders at the bottom instead. Most need a few turns' rest after use." % click
		"woods":
			return "Archers, slingers and javelinmen can't shoot through a forest hex unless they shoot from high ground. Stone-throwers lob over it. Your foot companies in a forest are hidden until they strike or an enemy stands next to them."
		"intent":
			return "Press Danger in the top corner, or T, to see every hex the enemy can strike next turn. The red arrows show who means to strike whom. Each of your companies then carries a Threat number, about how much damage is coming at it. The numbers change as you move, so you can step out of a blow or offer one as bait. %s's number always shows, and a red warning comes up if he could fall." % H
		"ground":
			return "Every kind of company has ground it likes and ground it hates. A phalanx falls apart in woods, marsh and rivers. Horsemen want open plains. Skirmishers like woods and hills. When the ground helps or hurts a blow, the forecast says so."
		"fatigue":
			return "Fighting tires a company. Its card shows Fresh, Tired or Exhausted, and tired men strike and defend worse. A company out of contact gets its breath back. A fresh company beside a tired one in the line can Relieve it. They swap places and the tired men step back."
		"supplies":
			return "The kits, wine and pitch you bought in camp show on a company's card until it marches. Using one costs command and ends the company's orders. Pitch is the exception. They light it and can strike with fire straight away."
		"weather":
			return "Mist cuts missile damage by 15%, rain by 20% and a storm by 30%. Nothing burns in the wet, and rain makes rivers and fords slower to cross."
		"chronicle":
			return "The scroll in the top corner lists everything that has happened in this battle."
		"quarters":
			return "The stables send out elephants, the arsenal arms the citizens, and while the vow at the temple of Tanit holds, Hasdrubal and the Sacred Band take a fifth less damage. March a company onto the hex under the name to stop it for good. Hasdrubal stays on the Byrsa until he is badly hurt or has lost all three, and then he comes down with everyone he has left."
		"boat":
			return "Your sixth company is still in its boat behind the ships. %s the boat, or let go of the company you've chosen, and its orders come up. Once a turn it can row along the shore, and one of his guard companies leaves its post to meet it. He'll believe that twice. Or it can land where it lies and fight from the next turn on." % click
		"drill":
			return "Horses hate a sudden noise. A company of foot that stands a whole turn without marching or striking can Shout on the next, once a battle. Riders within %d hexes lose %d morale and shy back. The order is on the company's card, and it tells you who would hear it." % [SilentDrill.REACH, SilentDrill.FEAR]
		"wagon":
			return "They let the wagon go when your turn is over, and it runs down the red road until it hits somebody. Step aside, but look who's standing behind you. Or give foot in its way the order Lock shields. It goes over them, does next to nothing, and rolls on. Another comes every second turn until the gate is down."
		"lanes":
			return "Foot can Open lanes in their ranks. A chariot that charges them runs straight through, hurts nobody, and is stuck behind you for its next turn. Its driver can't see it coming. Everyone else hits open ranks harder, so do it where the chariots are coming. The order on a company's card tells you if one means to charge it."
		"climbers":
			return "One company of foot can go up the wall on ropes tonight. %s a company and press Up the wall. A tenth are lost and the rest are in the town on turn %d, where nobody has seen them. Then show the flags, and his whole army loses %d morale, or stay hidden and open a gate from inside a turn later." % [click, Climbers.COMES, Climbers.FLAGS]
		"volley":
			return "The catapults on the ships will shoot for you %d times. Press Aim the ships, over End turn, and pick a hex. The stones come down as your next turn begins on whoever is there, ours or his. He can see where, so pick men who can't get away." % ShipVolley.VOLLEYS
		"bolting":
			return "Hurt an elephant below half its strength and it bolts %d hexes straight away from whoever hurt it, over anyone in the way, ours or his. So mind which side you strike from. Rest the pointer on one you can reach and an arrow shows where it would go." % Bolting.RUN
		"overwall":
			return "Once, from a hex beside the wall, the king can jump down inside. For %d turns he takes half of any blow and every enemy within %d hexes goes for him. If none of ours is beside him by the end of the second turn he is carried off hurt. Choose him and press Over the wall." % [Leap.TURNS, Leap.PULL]
		"money":
			return "Every town pays drachmae each turn and every company draws wages. The bar under the top shows your chest and what is left each turn once the wages are paid. If the chest runs dry, every company loses morale."
		"towns":
			return "%s one of your towns to build and to raise companies there. The council house turns a village into a town and a town into a city. It also lets the agora, barracks and stables go a level higher." % click
		"ships":
			return "A company in or beside one of your coastal towns can take ship. Choose Take ship on its card, then the shore you want. Enemy towns send out boats against ships that pass within two hexes, so a longer way round can be the better one."
		"sails":
			return "The enemy has companies at sea. The red shore is where they're making for, and the words over each ship say when they land. Put a company beside that beach and they'll come ashore shaken, with no orders that turn."
		"found":
			return "Stand %s on open ground at least 3 hexes from any town and choose Found a city on his card. A new city pays and raises companies like any other town, and it carries your supply line forward." % H
		"skills":
			var sp: int = b.sp if b else 3
			return "%s has %d skill point%s to spend. Press General on the treasury bar to choose. Statecraft skills bring in more money." % [H, sp, "" if sp == 1 else "s"]
		"siege":
			return "A town without walls falls the moment you march in. A walled town has to be besieged. Keep a company in it for 1 turn per level of wall, plus 1 for a capital. A stone-thrower within 2 hexes makes it quicker."
		"supply":
			return "A company more than 6 hexes from your nearest town goes hungry. It loses strength and morale every turn until it comes back."
		"envoys":
			return "With %s within 3 hexes of a free town, his card offers Envoys. Gifts win goodwill, and at 100 the town joins you with its militia. The enemy sends gifts too." % H
		"spend":
			var w: War = b.scenario as War if b and b.mode == "war" else null
			var chest := ("You have %s drachmae in the chest. " % War.dr(w.gold("A"))) if w else "Your chest fills every turn. "
			var foe := str(War.FAC[w.state.foe].n) if w else "The enemy"
			return "%s%s one of your towns to raise companies or put up buildings. %s spends everything it gets." % [chest, click, foe]
		"maniples":
			return "Roman lines pass through each other. When hastati are worn down, a fresh company beside them can Step through. It costs no command, and the fresh men can strike from the front that same turn. So keep a second line close behind the first."
		"unrest":
			return "A captured town is restless for a few turns and pays half. If none of your companies is in it or next to it, it may throw you out."
	return ""

static func seen() -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var o = JSON.parse_string(FileAccess.get_file_as_string(path))
	return o.get("seen", {}) if o is Dictionary and o.get("seen") is Dictionary else {}

static func mark_seen(k: String) -> void:
	var s := seen()
	s[k] = 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"seen": s}))

## every prompt can show again, from the next battle on
static func forget() -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

var view: BattleView
var cur := ""
var q: Array[String] = []
var shown: Array[String] = []     ## this battle's prompts, in the order they came up
var _head: Label
var _body: RichTextLabel

func _init(v: BattleView) -> void:
	view = v

func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.93), Color(UIKit.GOLD, 0.7), 1, 10, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	add_child(vb)
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	_head = UIKit.title("", 21)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_head)
	var ok := UIKit.button("Got it", func(): close(); pump(), 16)
	ok.add_theme_color_override("font_color", UIKit.GOLD)
	hb.add_child(ok)
	_body = UIKit.rich(16)
	_body.custom_minimum_size.x = 340
	vb.add_child(_body)
	visible = false

func _process(_d: float) -> void:
	if not visible or not view.hud: return
	var hud := view.hud
	var vs := get_viewport_rect().size
	var pad := 10.0
	var w := minf(400.0, vs.x - pad * 2)
	custom_minimum_size.x = w
	_body.custom_minimum_size.x = w - 28
	size = Vector2(w, 0)
	var y := hud.under()
	if view.war_ui: y += view.war_ui.bar.size.y + pad
	if hud.narrow and hud.forecast.visible: y = hud.forecast.position.y + hud.forecast.size.y + pad
	var x := pad
	if hud.roll and hud.roll.visible and not hud.narrow: x = maxf(x, hud.roll.get_global_rect().end.x + pad)
	if view.war_ui and view.war_ui.side.visible and not hud.narrow: x = maxf(x, pad + view.war_ui.side.size.x + pad)
	position = Vector2(x, y)

func off() -> bool:
	return not enabled or view.preview or not view.hud or view.hud.auto or view.b.auto

## ask for a prompt: it shows now if nothing else is showing, otherwise it waits its turn
func ask(k: String) -> void:
	if off() or k == cur or k in q or not TITLES.has(k) or seen().has(k): return
	q.append(k)
	pump()

## show the next prompt waiting, if it is the player's turn and the field is still
func pump() -> void:
	if cur != "" or q.is_empty() or off(): return
	if view.busy or view.b.over or (view.b.phase != "player" and not view.drawing and not view.royal.throwing) or view.hud.dialogue_open(): return
	var k: String = q.pop_front()
	mark_seen(k)
	cur = k
	shown.append(k)
	_head.text = TITLES[k]
	_body.text = text(k, view.b, view.touch)
	visible = true
	Audio.sfx("click", Vector3.INF, -8.0)

func close() -> void:
	cur = ""
	visible = false

# ------------------------------------------------------------------ the Field manual

const KEYS := [
	["Drag, or W A S D", "Move the view"],
	["Wheel", "Closer or further. Closing in goes to the ground under the pointer."],
	["Right drag, or Q and E", "Turn the view"],
	["Tab", "The next company still waiting for orders (Shift and Tab for the one before)"],
	["F", "The whole field, and back behind your line"],
	["C", "Go to the chosen company, or to Menon"],
	["X", "Hold: the chosen company stays put"],
	["1 to 9", "Give the order with that number"],
	["Enter", "Strike, when a forecast is showing"],
	["U", "Undo a march"],
	["T", "Show or hide threats"],
	["Space", "Hurry the enemy's turn"],
	["Right click", "Take back a march, or let go of a company"],
	["Esc", "Let go of a company, or pause"],
]

## every prompt on one page, for the pause menu, sized for a screen of `vs`. Back calls `on_close`
static func manual(b: Battle, touch: bool, vs: Vector2, on_close: Callable) -> Control:
	var root := Control.new()
	root.theme = UIKit.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(UIKit.GLAZE, 0.97), UIKit.GOLD, 2, 14, 22))
	center.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := UIKit.title("Field manual", 32)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var again := UIKit.button("Show prompts again", func(): pass, 15)
	again.tooltip_text = "Every prompt comes up again the first time it matters"
	again.pressed.connect(func(): forget(); again.text = "They will show again"; again.disabled = true)
	head.add_child(again)
	head.add_child(UIKit.button("Back", on_close, 17))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(minf(820.0, vs.x - 60), minf(640.0, vs.y - 170))
	vb.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	sc.add_child(body)
	var war_first := b != null and b.mode == "war"
	for sec in ([["War for Sicily", WAR], ["Battle", STORY]] if war_first else [["Battle", STORY], ["War for Sicily", WAR]]):
		body.add_child(UIKit.title(sec[0], 22, UIKit.TERRA))
		for k in sec[1]:
			var r := UIKit.rich(16)
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.text = "[color=#f6ead0][b]%s.[/b][/color] %s" % [TITLES[k], text(k, b, touch)]
			body.add_child(r)
	if not touch:
		body.add_child(UIKit.title("Mouse and keys", 22, UIKit.TERRA))
		var r := UIKit.rich(16)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lines: Array[String] = []
		for k in KEYS: lines.append("[color=#f6ead0][b]%s[/b][/color]  %s" % k)
		r.text = "\n".join(lines)
		body.add_child(r)
	return root
