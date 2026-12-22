extends SceneTree

const Social = preload("res://scripts/social.gd")
const SAVE := "user://social_test.cfg"
const PROFILE := "user://social_test_profile.cfg"
var failures := 0


func _initialize():
	call_deferred("run")


func check(ok, message):
	if not ok:
		failures += 1
		push_error(message)


func run():
	DirAccess.remove_absolute(SAVE)
	DirAccess.remove_absolute(PROFILE)
	var ui = load("res://main.tscn").instantiate()
	ui.profile = ui.Profile.new(PROFILE)
	ui.social = Social.new(SAVE)
	root.add_child(ui)
	ui.set_process(false)
	ui._action("daily")
	check(ui.game.time_left == 60.0, "Daily showdown has a minute")
	var first: int = ui.game.director.rng.randi()
	ui.trail = [[Vector2(10, 10), 0.0], [Vector2(90, 80), 0.0]]
	ui.game.score = 200
	ui.game.time_left = 0.01
	ui._process(0.03)
	ui._process(1.0)
	ui._action("restart")
	check(first == ui.game.director.rng.randi(), "Today's seed survives restart")
	ui.game.score = 10
	ui._finish()
	ui._action("soc_ghost")
	ui.social = Social.new(SAVE)
	ui._action("restart")
	check(not ui.social.ghost_enabled, "Ghost toggle persists")
	check(ui.social._old_cuts.size() == 1, "A lower score cannot replace the best swipe path")
	check(ui.social._old_pace[-1] == 200, "Ghost pace follows the best run")
	var image := Image.new()
	var card: Image = ui.social._scorecard(ui)
	check(image.load_png_from_buffer(card.save_png_to_buffer()) == OK, "PNG scorecard decodes")
	check(image.get_size() == Vector2i(640, 800), "Portable portrait scorecard")
	var changed: Image = ui.social._scorecard(ui)
	ui.game.score = 1234
	check(
		changed.get_data() != ui.social._scorecard(ui).get_data(), "PNG contents reflect the score"
	)
	ui._action("home")
	ui._action("party")
	check(ui.screen == "party_setup", "Party starts at player selection")
	ui._action("soc_3")
	var party_seed: int = ui.game.director.rng.seed
	for points in [10, 50, 50]:
		check(ui.game.director.rng.seed == party_seed, "Each player has the same seed")
		check(ui.game.time_left == 30.0, "Party turns last 30 seconds")
		ui.game.score = points
		ui.game.time_left = 0.01
		ui._process(0.03)
		ui._process(1.0)
		check(ui.screen == "social", "Party stops for a handoff or standings")
		ui._action("soc_next")
	var ranks: Array = ui.social._standings()
	check(ranks[0].begins_with("1.") and ranks[1].begins_with("1."), "Tie for first")
	check(ranks[2].begins_with("3. PLAYER 1"), "Sort without renumbering players")
	check(ui.social._scorecard(ui).get_size() == image.get_size(), "Party card renders too")
	ui._action("soc_again")
	ui._action("soc_2")
	check(ui.social.scores.is_empty(), "New party resets previous scores")
	ui.queue_free()
	DirAccess.remove_absolute(SAVE)
	DirAccess.remove_absolute(PROFILE)
	await create_timer(0.3).timeout
	quit(1 if failures else 0)
