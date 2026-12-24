extends GutTest
## The bot plays whole battles: the AI never stalls, and the Beach is winnable on every difficulty.

func _games(diff: float, n: int) -> Array:
	var out := []
	for g in n:
		seed(500 + g)   # the companies' names and captains come from the game's own dice, so the same eight armies are played every time
		var b := Chapters.make("beach").build(Campaign.create(), diff, 500 + g)
		out.append(Bot.new(b).play())
	return out

func test_veteran_beach_is_won() -> void:
	var wins := 0
	for r in _games(1.0, 8):
		assert_false(r.stall, "no stall")
		if r.win: wins += 1
	assert_gte(wins, 7, "bot wins the Beach on Veteran (%d/8)" % wins)

func test_recruit_is_easy_and_companion_is_hard_but_fair() -> void:
	var easy := 0
	var hard := 0
	for r in _games(0.8, 10): if r.win: easy += 1
	for r in _games(1.25, 12): if r.win: hard += 1
	assert_gte(easy, 9, "Recruit nearly always won (%d/10)" % easy)
	# the bot reads no tells and can't win by killing a general in a duel, so it takes Companion about one time in five
	assert_between(hard, 2, 10, "Companion won sometimes (%d/12)" % hard)

func test_enemy_phase_always_finishes() -> void:
	for g in 5:
		var b := T.beach(1.0, 900 + g)
		for t in 12:
			if b.over: break
			b.end_player_turn()   # the player does nothing at all
			# changed on purpose in R20: his army can break on his own turn, and then the player is asked about the pursuit
			assert_true(b.over or b.phase == "player" or Pursuit.asking(b), "back to the player")
			assert_eq(T.invariants(b), [])
