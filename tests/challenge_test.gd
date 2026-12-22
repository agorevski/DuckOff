extends SceneTree

const Round := preload("res://scripts/round.gd")
var failures := 0


func _initialize() -> void:
	_dare()
	_puzzle()
	_echo()
	_rush()
	if not failures:
		print("Challenge modes passed")
	quit(int(failures > 0))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _start(mode: String) -> Round:
	var game := Round.new(mode)
	game.step(0.1)
	return game


func _point(cell: int) -> Vector2:
	return Vector2(52 + cell % 5 * 64, 222 + floori(cell / 5.0) * 76)


func _cut(game: Round, cells: Array) -> void:
	game.begin_swipe()
	var start := _point(cells[0]) - Vector2.RIGHT
	for cell in cells:
		game.swipe(start, _point(cell))
		start = _point(cell)
	game.end_swipe()


func _dare() -> void:
	var game := _start("dare")
	_cut(game, [10, 14])
	game.step(10)
	_check(game.choosing and game.score == 0, "Pot held separately until banked")
	var prize: int = game.extra.pot
	game.extra.choose(game, 0)
	_check(game.finished and game.extra.won and game.score == prize and prize > 0, "Bank once")
	game = _start("dare")
	_cut(game, [10, 14])
	game.step(0.1)
	game.extra.choose(game, 1)
	_check(game.extra.pot == 2 * prize and not game.choosing, "Risk doubles prize")
	_cut(game, [12])
	_check(game.finished and game.score == 0 and not game.extra.won, "Bomb busts pot")
	game = _start("dare")
	game.step(6)
	_check(game.finished and not game.extra.won, "Dare expires")


func _puzzle() -> void:
	var game := _start("puzzle")
	game.step(12)
	for i in 3:
		_cut(game, [0])
	_check(game.finished and not game.extra.won, "Three misses lose")
	game = _start("puzzle")
	_cut(game, [16])
	_check(game.finished and not game.extra.won, "One bomb loses")
	game = _start("puzzle")
	for solution in [
		[[5, 9]],
		[[1, 6, 5, 15, 16, 21], [3, 8, 9, 19, 18, 23]],
		[[0, 24], [4, 20]],
		[[0, 1, 21, 20], [10, 14], [4, 3, 23, 24]],
		[[0, 6, 10, 16, 20], [4, 8, 14, 18, 24]],
		[[0, 20], [2, 22], [4, 24]]
	]:
		for stroke in solution:
			_cut(game, stroke)
		game.step(0.8)
	_check(game.finished and game.extra.won, "Handcrafted boards solvable in three swipes each")


func _echo() -> void:
	var game := _start("echo")
	game.step(0.5)
	_cut(game, [5, 9])
	game.step(4.6)
	_check(game.ducks == 3 and game.extra.stage == 1, "Delay echo until original stroke time")
	game.step(0.6)
	_check(game.ducks == 6, "Echo clears repeated row")
	_cut(game, [16, 18])
	game.step(5.1)
	_check(game.ducks == 10 and game.lives == 2, "Next echo can hit a new bomb")
	game.step(5)
	_check(game.finished and not game.extra.won, "Escaped ducks end Echo Pond")
	game = _start("echo")
	for wave in 6:
		for obj in game.objects.duplicate():
			if game.is_target(obj.kind):
				game.begin_swipe()
				game.swipe(obj.pos, obj.pos + Vector2.RIGHT)
				game.end_swipe()
		game.step(5.1)
	_check(game.extra.won and game.lives == 3, "Precise swipes can avoid every future bomb")


func _rush() -> void:
	var game := _start("rush")
	game.step(16)
	_check(game.finished and not game.extra.won, "Escaped boss ends rush")
	game = _start("rush")
	var last_hp := 0
	for kind in ["ceo", "boss", "quacken"]:
		var boss := game._boss
		_check(boss.kind == kind and boss.hp > last_hp, "Escalating boss HP")
		last_hp = boss.hp
		for i in last_hp:
			game.begin_swipe()
			game.swipe(boss.pos, boss.pos + Vector2.RIGHT)
			game.end_swipe()
		game.step(1.2)
	_check(game.finished and game.extra.won, "All bosses defeated")
