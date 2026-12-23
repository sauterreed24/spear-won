extends GutTest
## Ptolemy's coins in camp, and the sounds of the king.

const NEEDED := ["op_breath", "op_breath_last", "heartbeat", "op_murmur", "op_lamp", "op_coin_teeth", "op_coin_palm",
	"op_ring_scrape", "op_ring_roll", "op_wine", "op_cup_drop", "op_oars", "op_gulls", "king_breath", "king_charge", "king_impact",
	"spear_throw", "spear_hum", "spear_land", "spear_won", "spear_lost", "op_feet1", "op_feet2", "op_feet3", "op_argue", "coin_cup"]

func before_all() -> void: UIKit.init()

func _camp(charges: int, spent: int, seen := -1, alive := true) -> Campaign:
	var c := Campaign.create()
	var k := King.of(c)
	k.charges = charges; k.alive = alive
	for i in spent: k.spent.append("x")
	if seen >= 0: k.seen = seen
	return c

func _table(c: Campaign) -> CoinTable:
	var t := CoinTable.new(c)
	add_child_autofree(t)
	return t

func test_a_new_campaign_has_seven_coins_and_no_hand() -> void:
	var t := _table(_camp(7, 0))
	assert_eq(t.left, 7)
	await wait_process_frames(2)
	assert_false(t.busy)

func test_a_charge_takes_one_coin_and_only_once() -> void:
	var c := _camp(6, 1)
	var t := _table(c)
	assert_eq(t.left, 7, "the coin is still on the lid when you walk in")
	await wait_process_frames(2)
	assert_eq(int(c.data.king.seen), 1, "leaving before he's done doesn't make him do it again")
	await wait_seconds(5.5)
	assert_eq(t.left, 6)
	assert_false(t.busy)
	var again := _table(c)
	await wait_process_frames(2)
	assert_eq(again.left, 6)
	assert_false(again.busy)

func test_the_last_coin_and_the_shut_case() -> void:
	assert_eq(_table(_camp(0, 7, 7)).left, 0)
	var dead := _table(_camp(0, 8, 7, false))
	assert_false(dead.alive)
	await wait_process_frames(2)
	assert_false(dead.busy, "nobody counts for a dead man")
	dead._say()
	assert_eq(dead._head.text, "The king is dead")

func test_every_number_has_its_line() -> void:
	for n in 8:
		var s := CoinTable.line(n, true, "Menon")
		assert_gt(s.length(), 10)
		assert_false(s.contains("{H}"))
	assert_gt(CoinTable.line(0, false, "Menon").length(), 10)

	# the way it finds Story.coin_line sees static functions
	assert_true((Story as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "interlude"))

func test_the_table_covers_nothing_in_camp() -> void:
	for size: Vector2i in [Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1024, 640)]:
		var vp := SubViewport.new()
		vp.size = size
		add_child_autofree(vp)
		var cs := CampScreen.new(_camp(4, 3, 3), "Eryx")
		vp.add_child(cs)
		for t in ["army", "recruit", "stores", "hero"]:
			cs._go_tab(t)
			await wait_process_frames(4)
			assert_eq(cs.coins.visible, t != "hero")
			if not cs.coins.visible: continue
			var r := cs.coins.get_rect()
			assert_true(Rect2(Vector2.ZERO, size).encloses(r), "%s %s on the screen" % [size, t])
			for o: Control in [cs._top, cs._panel, cs._sheet, cs._talk]:
				if o.visible: assert_false(r.intersects(o.get_rect()), "%s %s" % [size, t])

func test_the_sounds_are_there_and_small() -> void:
	var all := 0
	for n: String in NEEDED:
		var p := "res://assets/audio/sfx/%s.ogg" % n
		assert_true(ResourceLoader.exists(p), n)
		all += FileAccess.get_file_as_bytes(p).size()
	assert_lt(all, 500 * 1024)

func test_a_missing_sound_is_harmless() -> void:
	Audio.sfx("no_such_sound")
	Audio.stop("no_such_sound")
	Audio.hush()
	assert_false(Audio.playing("no_such_sound"))

func test_long_sounds_can_be_stopped() -> void:
	var was := Audio.sfx_on
	Audio.sfx_on = true
	Audio.sfx("op_ring_roll")
	Audio.sfx("king_charge")
	assert_true(Audio.playing("op_ring_roll"))
	Audio.stop("op_ring_roll", 0.05)
	assert_false(Audio.playing("op_ring_roll"))
	assert_true(Audio.playing("king_charge"))
	Audio.duck(true)
	await wait_seconds(0.4)
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), -25.0, 0.5)
	Audio.hush(0.05)
	await wait_seconds(1.1)
	assert_false(Audio.playing("king_charge"))
	assert_true(Audio._flat.all(func(p: AudioStreamPlayer) -> bool: return not p.playing))
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), -5.0, 0.5)
	Audio.sfx_on = was
