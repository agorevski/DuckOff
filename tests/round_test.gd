extends SceneTree

const Round := preload("res://scripts/round.gd")
const LEFT := Vector2(0, 310)
const RIGHT := Vector2(360, 310)
var failures := 0


func _initialize() -> void:
	_test_scoring()
	_test_hazards()
	_test_powers()
	_test_enemies()
	_test_director()
	_test_modes()
	_test_skill()
	_test_tax_dodge()
	if not failures:
		print("Round simulation passed")
	quit(int(failures > 0))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _target(game: Round, kind: String, x := 180.0) -> Dictionary:
	return game._spawn(kind, Vector2(x, 300), Vector2.ZERO, 0)


func _cut(game: Round) -> void:
	game.begin_swipe()
	game.swipe(LEFT, RIGHT)
	game.end_swipe()


func _test_scoring() -> void:
	var game := Round.new()
	_target(game, "chad", 240)
	_target(game, "duck", 100)
	game.begin_swipe()
	game.swipe(LEFT, LEFT)
	game.swipe(LEFT, Vector2(50, 300))
	_check(game.score == 0, "Short or stationary swipes must not hit distant ducks")
	game.swipe(LEFT, RIGHT)
	game.swipe(RIGHT, LEFT)
	game.end_swipe()
	_check(game.score == 110 and game.ducks == 2, "Resolve contacts once in blade order")
	_target(game, "baby")
	_cut(game)
	_check(game.score == 410 and game.combo == 3, "Carry multiplier over consecutive swipes")
	game._spawn("duck", Vector2(150, 675), Vector2.DOWN, 800)
	game.step(0.05)
	_check(game.lives == 3 and game.combo == 0 and game.best_combo == 3, "Miss resets combo only")
	_target(game, "golden")
	_cut(game)
	_check(game.score == 910, "Golden duck gives 500 points")


func _test_hazards() -> void:
	var game := Round.new()
	_target(game, "duck")
	_cut(game)
	_target(game, "bomb")
	_cut(game)
	_check(game.lives == 2 and game.combo == 0 and game.geese == 0, "Bomb costs a life")
	_target(game, "goose", 60)
	_target(game, "angry", 160)
	_target(game, "golden", 300)
	_cut(game)
	game.step(3.0)
	_cut(game)
	_check(game.geese == 2 and game.lives == 0 and game.score == 10, "Fatal hit ends swipe")
	_check(game.objects.size() == 1 and game.elapsed == 0, "No spawns or simulation after loss")
	game = Round.new()
	_check(game.lives == 3 and game.objects.is_empty() and game.score == 0, "Fresh restart")


func _test_powers() -> void:
	var game := Round.new()
	_target(game, "goose", 300)
	_target(game, "repel", 60)
	_target(game, "double", 120)
	_target(game, "duck", 180)
	_cut(game)
	_check(game.lives == 3 and game.objects.is_empty(), "Repel removes later hazards in swipe")
	_check(game.score == 20, "Double applies immediately")
	_target(game, "slow")
	_target(game, "magnet")
	_cut(game)
	var duck := _target(game, "duck", 40)
	duck.velocity.y = 100
	game.step(0.5)
	_check(is_equal_approx(duck.pos.y, 325) and duck.pos.x > 100, "Slow and magnet stack")
	game.step(4.5)
	_check(not game.powers.has("slow") and game.powers.has("double"), "Timers use real time")
	game.step(5.0)
	_check(game.powers.is_empty(), "Powers expire")


func _test_enemies() -> void:
	var game := Round.new()
	var hits := []
	game.hit.connect(func(kind, _pos, points, destroyed): hits.append([kind, points, destroyed]))
	var armor := _target(game, "armored")
	game.begin_swipe()
	game.swipe(LEFT, RIGHT)
	game.swipe(RIGHT, LEFT)
	game.end_swipe()
	_check(armor.hp == 2 and hits == [["armored", 0, false]], "One hit per swipe")
	_cut(game)
	_cut(game)
	_check(game.geese == 1 and game.score == 200 and game.lives == 3, "Defeat armored goose")
	var messages := []
	game.banner.connect(func(message): messages.append(message))
	var karen := _target(game, "karen")
	game.step(0.8)
	_check(karen.hold > 0 and messages.size() == 1, "Karen stops to complain")
	_cut(game)
	_check(game.lives == 2, "Karen is dangerous")
	game = Round.new()
	game.director.rng.seed = 197
	game.score = 1500
	for i in 40:
		game.step(1.0)
		if not game._boss.is_empty():
			break
	var boss := game._boss
	_check(not boss.is_empty(), "Boss encounter starts")
	if boss.is_empty():
		return
	game.step(2.1)
	_check(game.objects.any(func(obj): return obj.kind == "goose"), "Boss calls guards")
	for i in 8:
		game.begin_swipe()
		game.swipe(boss.pos - Vector2.RIGHT, boss.pos + Vector2.RIGHT)
		game.end_swipe()
	_check(game._boss.is_empty() and game.score == 2500, "Beat boss in eight swipes")


func _test_director() -> void:
	var game := Round.new()
	game.director.rng.seed = 47
	var seen := {}
	for i in 1500:
		game.step(0.1)
		if i < 99:
			for obj in game.objects:
				_check(obj.kind not in Round.GEESE and obj.kind != "bomb", "Safe opening")
		if i == 9:
			_check(
				game.objects.any(
					func(obj): return obj.kind in Round.DUCK_POINTS and obj.pos.y < 640
				),
				"Launch visible ducks"
			)
		if game.director.event:
			seen[game.director.event] = true
		_check(game.objects.size() < 30, "Objects retire offscreen")
	_check(seen.size() == 6, "All events launch")
	_check(game.director.difficulty == 1 and game.lives == 3, "Escalating difficulty, safe misses")


func _test_modes() -> void:
	var game := Round.new("attack")
	_target(game, "golden")
	_cut(game)
	_check(game.time_left == 63 and game.lives == 0, "Golden duck extends timed play")
	_target(game, "bomb")
	_cut(game)
	_check(game.time_left == 58 and not game.finished, "Attack hazards cost time, not lives")
	game.step(60)
	_check(game.finished and is_equal_approx(game.elapsed, 58), "Time limit stops simulation")
	game = Round.new("attack")
	game.time_left = 4.0
	_target(game, "goose", 70)
	_target(game, "golden")
	_cut(game)
	_check(game.finished and game.time_left == 0 and not game.score, "No saves after time runs out")

	game = Round.new("zen")
	game.director.rng.seed = 14
	game.score = 5000
	var safe := true
	for i in 600:
		game.step(0.2)
		for obj in game.objects:
			if obj.kind in Round.GEESE or obj.kind == "bomb":
				safe = false
	_check(safe and not game.finished and game.elapsed > 119, "Zen excludes hazards and bosses")

	game = Round.new("revenge")
	game.step(0.1)
	_check(game.objects.all(func(obj): return obj.kind in Round.GEESE), "Start with geese")
	_target(game, "goose")
	_cut(game)
	_check(game.score == 10 and game.lives == 3 and game.combo == 1, "Geese are targets")
	for kind in ["duck", "golden", "bread"]:
		_target(game, kind)
		_cut(game)
	_check(game.finished and game.combo == 0 and game.score == 10, "Protect all ducks")


func _test_skill() -> void:
	var game := Round.new()
	var notes := []
	game.skill.connect(func(message, _pos): notes.append(message))
	_target(game, "duck")
	var bomb := _target(game, "bomb")
	bomb.pos.y += bomb.radius + 5
	game.begin_swipe()
	game.swipe(Vector2(120, 300), Vector2(225, 300))
	game.end_swipe()
	_check(game.perfects == 1 and game.near_misses == 1, "Center cut and close escape")
	_check(game.score == 25 and notes.size() == 2, "Precision and near miss award points")
	game.begin_swipe()
	game.swipe(Vector2(0, 300), Vector2(360, 300))
	game.end_swipe()
	_check(game.near_misses == 1, "One near miss per hazard")
	var goose := _target(game, "goose")
	goose.pos.y -= goose.radius + 4
	game.begin_swipe()
	game.swipe(Vector2(0, 300), Vector2(360, 300))
	game.swipe(Vector2(360, 300), goose.pos)
	game.end_swipe()
	_check(game.near_misses == 1 and game.lives == 2, "Later contact cancels near miss")
	game = Round.new()
	for i in 19:
		_target(game, "duck")
		_cut(game)
	var before := game.score
	_target(game, "duck")
	_cut(game)
	_check(game.fever_left == 10 and game.score == before + 150, "Twentieth cut scores triple")
	game.step(10)
	_check(game.fever_left == 0, "Fever expires after ten seconds")


func _test_tax_dodge() -> void:
	var game := Round.new()
	game.combo = 3
	game._launch(["ceo"])
	game.step(1.3)
	var pos: Vector2 = game._boss.pos
	game.begin_swipe()
	game.swipe(pos, pos + Vector2.RIGHT)
	game.end_swipe()
	game.step(0.9)
	_check(game.combo == 3 and game._boss.hp == 5, "CEO hit cancels the next tax")
