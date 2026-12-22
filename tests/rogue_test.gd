extends SceneTree

const Round := preload("res://scripts/round.gd")
var failures := 0


func _initialize() -> void:
	_test_draft()
	_test_upgrades()
	_test_chaos()
	if not failures:
		print("Rogueduck and Duckpocalypse passed")
	quit(int(failures > 0))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_draft() -> void:
	var game := Round.new("rogue")
	game.director.rng.seed = 81
	for i in 2:
		game.step(15.0)
		var rogue = game.extra
		_check(game.choosing and rogue.waves == (i + 1) * 5, "Stop every five waves")
		var unique := {}
		for key in rogue.offers:
			unique[key] = true
		_check(unique.size() == 3, "Three distinct offers")
		var elapsed := game.elapsed
		rogue.choose(game, -1)
		game.step(1.0)
		_check(game.elapsed == elapsed, "Invalid selection leaves the field paused")
		rogue.choose(game, 1)
		_check(not game.choosing, "Valid pick resumes play")


func _add(game, kind: String, x: float) -> Dictionary:
	return game._spawn(kind, Vector2(x, 300), Vector2.ZERO, 0.0)


func _test_upgrades() -> void:
	var game := Round.new("rogue")
	var rogue = game.extra
	for i in 2:
		rogue.offers = ["bolt", "insurance", "blade"]
		rogue.choosing = true
		rogue.choose(game, 0)
	var first := _add(game, "duck", 30)
	_add(game, "goose", 55)
	_add(game, "duck", 120)
	_add(game, "duck", 225)
	_add(game, "duck", 320)
	game._strike(first)
	_check(game.ducks == 3 and game.lives == 3, "Stacked lightning hops twice, skips hazards")
	rogue.offers = ["insurance", "bolt", "blade"]
	rogue.choosing = true
	rogue.choose(game, 0)
	game.lives = 1
	game._strike(game.objects.front())
	_check(not game.finished and rogue.shields == 0, "Insurance refunds a fatal goose hit")

	game = Round.new("rogue")
	game.extra.levels = {"blade": 1}
	game.begin_swipe()
	game.swipe(Vector2(100, 300), Vector2(200, 300))
	game.end_swipe()
	_add(game, "duck", 150)
	game.step(0.25)
	_check(game.ducks == 1, "Returning blade cuts a newly arrived duck")

	game = Round.new("rogue")
	game.extra.levels = {"gravity": 1, "rage": 1, "freeze": 1, "cannon": 1}
	var left := _add(game, "duck", 20)
	var right := _add(game, "duck", 90)
	game.extra.tick(game, 0.1)
	_check(left.pos.x > 20 and right.pos.x < 90, "Ducks attract away from screen center")
	game.combo = 19
	game.ducks = 19
	game._strike(left, true)
	_check(game.fever_left == 20.0, "Rage doubles fever")
	_check(game.powers.has("slow"), "Perfect cuts slow time")
	_check(game.objects.size() == 3, "Every tenth cut launches two extra ducks")


func _test_chaos() -> void:
	var game := Round.new("chaos")
	var chaos = game.extra
	var start: int = chaos.wave(game, ["duck"]).size()
	for i in 40:
		chaos.wave(game, ["duck"])
	_check(start >= 5 and chaos.wave(game, ["duck"]).size() > start, "Waves get denser")
	_check(not game.choosing, "Chaos runs without drafts")
	_check(chaos.wave(game, ["boss"]) == ["boss"], "Bosses keep their own encounter")
	var first := _add(game, "duck", 20)
	_add(game, "duck", 140)
	_add(game, "duck", 260)
	_add(game, "bomb", 80)
	game._strike(first)
	_check(game.ducks == 3 and game.lives == 3, "Blast propagates beyond origin, not to bombs")
	for i in 20:
		game._launch(["duck"])
	_check(game.objects.size() <= chaos.MAX_CAST, "Wave crowd is bounded")
	for obj in game.objects:
		obj.pos = Vector2(180, 300)
	game._strike(game.objects[1])
	_check(game.ducks == 4 + chaos.MAX_BLAST, "A single blast cannot run away")
