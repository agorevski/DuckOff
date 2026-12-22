extends SceneTree

var failures := 0


func _initialize():
	call_deferred("run")


func check(ok, message):
	if not ok:
		push_error(message)
		failures += 1


func run():
	var ui = load("res://main.tscn").instantiate()
	ui.profile = ui.Profile.new("user://cinema_test.cfg")
	root.add_child(ui)
	ui.set_process(false)
	ui.game = ui.Round.new()
	ui.screen = "play"
	var cinema = ui.cinema
	var pool: int = ui.audio.get_child_count()
	for combo in range(1, 9):
		ui.game.combo = combo
		cinema.hit(ui, "duck", Vector2.ZERO, 10, true)
	cinema.update(ui, 0.1)
	check(cinema.zoom(ui) > 1.07, "Big combos punch in")
	cinema.update(ui, 0.06)
	check(ui.audio.get_child_count() == pool + 1, "One swipe plays a single callout")
	check(cinema._voice.stream == cinema.CALLS[3], "Highest tier wins")
	ui.profile.data.sfx = 0
	cinema.update(ui, 0.6)
	await process_frame
	check(ui.audio.get_child_count() == pool, "Mute releases active players")
	check(cinema.zoom(ui) == 1.0, "Camera returns to neutral")

	ui.clock = 23.0
	var boss = ui.game._spawn("boss", Vector2(145, 400), Vector2.ZERO, 0)
	ui.game._spawn("duck", Vector2(200, 300), Vector2.ZERO, 0)
	ui.finger = 0
	ui.cursor = Vector2(170, 302)
	cinema.update(ui, 0.01)
	ui.queue_redraw()
	await process_frame
	check(not cinema._bolt.is_empty(), "Outdoor storm generates lightning")
	check(cinema._intro > 0, "Boss arrival starts card")
	boss.hp -= 1
	cinema.update(ui, 2.0)
	check(cinema._intro == 0, "Boss damage does not retrigger card")
	check(ui.audio.get_child_count() == pool, "Muted storm is silent")
	ui.profile.data.theme = ui.THEMES.find("tub")
	cinema.transition(ui)
	cinema.update(ui, 0.1)
	ui.queue_redraw()
	await process_frame
	check(cinema._rain == 0 and cinema._old_theme == "pond", "Indoor switch clears storm")
	var epitaph: String = cinema.death()
	for i in 20:
		var next: String = cinema.death()
		check(next != epitaph, "Consecutive losses vary")
		epitaph = next
	ui.queue_free()
	# Let the audio thread retire the stopped stream before shutting down.
	await create_timer(0.3).timeout
	quit(1 if failures else 0)
