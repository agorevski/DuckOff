extends SceneTree

const Round := preload("res://scripts/round.gd")
var failures := 0


func _initialize() -> void:
	_test_waves()
	_test_effects()
	_test_boss_attacks()
	if not failures:
		print("Special encounters passed")
	quit(int(failures > 0))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_waves() -> void:
	var game := Round.new()
	var cast := game.specials
	game.elapsed = 5.0
	var regular := ["duck", "chad", "goose"]
	for i in 8:
		_check(cast.wave(game, regular) == regular, "Keep tutorial waves intact")
	game.elapsed = 12.0
	game.director.event = "THE GREAT MIGRATION"
	var formation := ["duck", "duck", "duck"]
	for i in 8:
		_check(cast.wave(game, formation) == formation, "Preserve migration formation")
	game.director.event = ""
	var seen := []
	for i in 12:
		var next := cast.wave(game, regular)
		_check(next.slice(1) == ["chad", "goose"], "Preserve other targets")
		if next[0] != "duck":
			seen.append(next[0])
	_check(seen == ["disco", "bread", "robot"], "Offer all abilities in rotation")
	game = Round.new("zen")
	_check(game.specials.wave(game, ["boss"]) == ["duck"], "No Zen bosses")
	game = Round.new("revenge")
	game.elapsed = 20.0
	for i in 8:
		_check(game.specials.wave(game, regular) == regular, "No special waves in Revenge")
	game.specials.on_hit(game, {"kind": "disco"})
	_check(game.specials.disco_left == 0.0, "No disco effect in Revenge")


func _test_effects() -> void:
	var game := Round.new("attack")
	game._strike(game._spawn("disco", Vector2(100, 250), Vector2.ZERO, 0))
	_check(game.powers.get("double", 0) == 4.0, "Disco grants double points")
	_check(game.specials.disco_left > 0.0, "Disco lights activate")
	game.step(4.1)
	_check(game.specials.disco_left == 0.0, "Disco lights expire")
	game = Round.new("zen")
	game.powers.double = 8.0
	game._strike(game._spawn("disco", Vector2(100, 250), Vector2.ZERO, 0))
	_check(game.powers.double == 8.0, "Never shorten an existing power")
	game._strike(game._spawn("robot", Vector2(180, 250), Vector2.ZERO, 0))
	_check(game.powers.get("slow", 0) == 3.0, "Robot slows the world")
	game._strike(game._spawn("bread", Vector2(355, 250), Vector2.ZERO, 0))
	_check(game.objects.size() == 2, "Bread launches two babies")
	for baby in game.objects:
		game._move(baby, 1.0)
		_check(
			baby.kind == "baby" and Rect2(0, 0, 360, 640).has_point(baby.pos), "Reachable babies"
		)


func _test_boss_attacks() -> void:
	var game := Round.new()
	var messages := []
	game.banner.connect(func(message): messages.append(message))
	for kind in ["boss", "quacken", "ceo", "boss"]:
		game._launch(["boss"])
		var boss := game._boss
		_check(boss.kind == kind, "Rotate boss encounters")
		if kind == "quacken":
			game.step(2.1)
			var guards := game.objects.filter(func(obj): return game.is_hazard(obj.kind))
			_check(guards.size() == 2, "Quacken attacks with a pair of guards")
		if kind == "ceo":
			game.combo = 8
			messages.clear()
			game.step(1.2)
			_check(not messages.is_empty() and game.combo == 8, "Warn before taxing combo")
			game.step(1.0)
			_check(game.combo == 7, "CEO taxes combo after warning")
			game.step(1.2)
			game.begin_swipe()
			game.swipe(boss.pos - Vector2.RIGHT, boss.pos + Vector2.RIGHT)
			game.end_swipe()
			game.step(1.0)
			_check(game.combo == 7, "Hitting the CEO during warning cancels the next tax")
		for i in boss.hp:
			game.begin_swipe()
			game.swipe(boss.pos - Vector2.RIGHT, boss.pos + Vector2.RIGHT)
			game.end_swipe()
		_check(game._boss.is_empty(), "Boss releases the next wave after defeat")
		game.objects.clear()
