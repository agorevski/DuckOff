extends SceneTree

const Round := preload("res://scripts/round.gd")
const A := Vector2(80, 300)
const B := Vector2(280, 300)
var failures := 0


class ReplayView:
	const INK := Color.BLACK
	const GOLD := Color.GOLD
	var profile := {"data": {"blade": 0}}
	var clock := 0.0
	var sprites := []
	var stars := 0
	var line := PackedVector2Array()

	func draw_rect(_rect, _color):
		pass

	func sprite(kind, _pos, _size, _angle, _flip):
		sprites.append(kind)

	func blade(points, _style):
		line = points

	func star(_x, _y, _size, _color):
		stars += 1

	func label(_text, _x, _y, _size, _color):
		pass


func _initialize() -> void:
	_test_tricks()
	_test_critical()
	_test_recovery()
	if failures == 0:
		print("Swipe tricks passed")
	quit(int(failures > 0))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _swipe(game: Round, points: Array) -> void:
	game.begin_swipe()
	for i in range(1, points.size()):
		game.swipe(points[i - 1], points[i])
	game.end_swipe()


func _test_tricks() -> void:
	var game := Round.new()
	game.elapsed = 11
	_swipe(game, [A, B, A])
	_check(not game.tricks.has_replay and not game.score, "No rewards for empty gestures")
	game._spawn("duck", Vector2(180, 300), Vector2.ZERO, 0)
	game._spawn("bomb", Vector2(220, 328), Vector2.ZERO, 0)
	_swipe(game, [A, B])
	_check(game.score == 125, "Thread the needle adds 100 on release")
	_check(game.tricks.has_replay, "Successful swipe makes a replay")
	game.objects.clear()
	game._spawn("duck", Vector2(180, 300), Vector2.ZERO, 0)
	_swipe(game, [A, B, A])
	_check(game.score == 175, "Backhand rewards the return stroke")
	_check(game.tricks._best == 125, "A lower-scoring swipe preserves the replay")
	game._spawn("duck", Vector2(180, 300), Vector2.ZERO, 0)
	_swipe(game, [A, B, Vector2(80, 460), Vector2(280, 460)])
	_check(game.score == 260, "Alternating turns earn a zigzag")
	game._spawn("golden", Vector2(180, 300), Vector2.ZERO, 0)
	_swipe(game, [A, B, Vector2(280, 500), Vector2(80, 500), A])
	_check(game.tricks._best == 2080, "Circular bonus and replacement replay")
	var view := ReplayView.new()
	var rect := Rect2(36, 83, 288, 460)
	game.tricks.replay(view, rect)
	_check(view.sprites == ["golden"], "Replay remembers the winning target")
	view.clock = 1.4
	game.tricks.replay(view, rect)
	_check(view.stars == 1 and view.line.size() > 2, "Replay draws the blade and replaces the hit")


func _test_critical() -> void:
	var game := Round.new()
	game.elapsed = 11
	for i in 8:
		game._spawn("duck", Vector2(180, 310), Vector2.ZERO, 0)
		_swipe(game, [A, B])
	_check(game.score == 350 and game.tricks.speed(game) < 1, "Critical doubles hit and slows time")
	game.step(0.5)
	_check(game.tricks.speed(game) == 1, "Critical expires in real time")


func _test_recovery() -> void:
	for mode in Round.TIMED + Round.CUSTOM + ["zen"]:
		var excluded := Round.new(mode)
		excluded.elapsed = 11
		excluded.lives = 0
		_check(not excluded.tricks.rescue(excluded), "No rescue in " + mode)
	for save in [true, false]:
		var game := Round.new()
		game.elapsed = 11
		game.lives = 1
		game._spawn("bomb", Vector2(180, 300), Vector2.ZERO, 0)
		_swipe(game, [A, B])
		_check(not game.finished and game.tricks.speed(game) < 1, "Recovery window opens")
		if save:
			_swipe(game, [Vector2(100, 380), Vector2(250, 380)])
		game.step(2.1)
		_check(game.finished != save, "Only slicing the marked target saves a life")
		game.lives = 0
		_check(not game.tricks.rescue(game), "Only one chance per round")
