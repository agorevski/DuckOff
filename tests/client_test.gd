extends SceneTree

const Profile = preload("res://scripts/profile.gd")
const SAVE = "user://client_test.cfg"
var app
var failures := 0


func _initialize():
	call_deferred("run")


func check(ok, message):
	if not ok:
		push_error(message)
		failures += 1


func touch(x, y, down, id := 0):
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = app.to_global(Vector2(x, y))
	event.pressed = down
	app._input(event)


func run():
	DirAccess.remove_absolute(SAVE)
	app = load("res://main.tscn").instantiate()
	app.profile = Profile.new(SAVE)
	app.social = preload("res://scripts/social.gd").new("user://client_test_ghost.cfg")
	root.add_child(app)
	app.set_process(false)
	app._action("play")
	app.game._spawn("duck", Vector2(140, 300), Vector2.ZERO, 0)
	app.game._spawn("golden", Vector2(210, 300), Vector2.ZERO, 0)
	touch(20, 314, true)
	touch(300, 300, true, 1)
	touch(300, 300, false, 1)
	check(app.game.score == 0, "Second finger must be ignored")
	touch(300, 314, false)
	check(app.game.score == 1010, "Touch release includes final segment")
	app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	app._process(0.1)
	check(app.screen == "paused" and app.game.elapsed == 0, "Focus loss pauses")
	app._action("options")
	app._action("music-")
	app._action("sfx+")
	app._action("back")
	app._action("resume")
	app._process(0.05)
	check(app.game.elapsed > 0, "Resume advances")
	for x in [50, 160, 270]:
		app.game._spawn("goose", Vector2(x, 300), Vector2.ZERO, 0)
	touch(0, 300, true)
	touch(350, 300, false)
	app._process(1.0)
	check(app.screen == "over", "Game over transition")
	app._action("restart")
	check(
		app.screen == "play" and app.game.lives == 3 and app.game.score == 0, "Retry starts fresh"
	)
	var data = Profile.new(SAVE).data
	check(
		data.best == 1010 and data.earned == 1010 and data.games == 2,
		"Persist scores once across pause and restart"
	)
	check(data.ducks == 2 and data.geese == 3 and data.combo == 2, "Persist stats")
	check(
		is_equal_approx(data.music, 0.35) and is_equal_approx(data.sfx, 0.95),
		"Persist audio settings"
	)
	app._action("pause")
	app._action("home")
	app._action("blades")
	app._action("next")
	app._action("equip")
	check(Profile.new(SAVE).data.blade == 1, "Persist unlocked blade")
	app._action("back")
	app._action("themes")
	app._action("next")
	app._action("use_theme")
	app._action("next")
	app._action("use_theme")
	check(Profile.new(SAVE).data.theme == 1, "Equip earned pond but reject locked pond")
	app._action("back")
	app._action("journal")
	check(app.entries.size() == 3, "Three daily missions")
	app._action("book")
	check(app.entries.any(func(e): return e.kind == "golden" and e.done), "Discover golden duck")
	app._action("next")
	app._action("achievements")
	check(app.page == 0 and not app.entries.is_empty(), "Switch journal tab resets pagination")
	app._back()
	app._action("options")
	app._action("haptics")
	check(
		not app.audio.haptics and not Profile.new(SAVE).data.haptics, "Persist haptics preference"
	)
	app._back()
	app._action("modes")
	app._action("attack")
	app.game.time_left = 0.04
	app._process(0.08)
	check(app.screen == "ending", "Timer ends round without touch")
	app._process(1.0)
	app._action("restart")
	check(app.game.time_left == 60 and app.game.mode == "attack", "Retry retains timed mode")
	app._action("pause")
	app._action("home")
	app._action("zen")
	app._action("pause")
	app._action("finish")
	app._process(1.0)
	check(app.screen == "over", "Zen can end voluntarily")
	app._action("home")
	app._action("revenge")
	app.game._spawn("goose", Vector2(170, 300), Vector2.ZERO, 0)
	touch(90, 300, true)
	touch(220, 300, false)
	check(app.game.score > 0 and app.game.lives == 3, "Revenge rewards slicing geese")
	app._action("pause")
	check(Profile.new(SAVE).best_for("revenge") == app.game.score, "Save revenge separately")
	app._action("home")
	app._action("modes")
	app._action("rogue")
	app.game.step(6.0)
	app._process(0.01)
	check(app.screen == "choice", "Draft pauses the round")
	app._action("pick0")
	check(app.screen == "play" and app.game.extra.levels.size() == 1, "Resume with chosen upgrade")
	app._action("pause")
	app._action("home")
	app._action("party")
	app._action("soc_2")
	for player in 2:
		if player:
			app._action("soc_next")
		check(app.mode == "party" and app.game.time_left == 30, "Fresh player turn")
		app.game.time_left = 0.04
		app._process(0.08)
		app._process(1)
		check(
			app.screen == "social" and app.social.scores.size() == player + 1,
			"Record each turn once"
		)
	app._action("home")
	app._action("journal")
	app._action("daily")
	check(app.screen == "journal", "Daily missions remain separate from Daily Showdown")
	app._back()
	app._action("daily")
	check(app.game.mode == "daily" and app.game.time_left == 60, "Daily Showdown starts from modes")
	DirAccess.remove_absolute("user://client_test_ghost.cfg")
	DirAccess.remove_absolute(SAVE)
	app.queue_free()
	await create_timer(0.3).timeout
	if not failures:
		print("Client integration passed")
	quit(int(failures > 0))
