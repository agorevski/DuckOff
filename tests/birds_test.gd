extends SceneTree

const Round := preload("res://scripts/round.gd")
var failures := 0


func _initialize() -> void:
	_waves()
	_flights()
	_spells()
	_abduction()
	if not failures:
		print("Bonus cast passed")
	quit(int(failures > 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _waves() -> void:
	var game := Round.new()
	game.elapsed = 12
	var seen := []
	for i in 21:
		var kinds: Array = game.birds.wave(game, ["duck"])
		for kind in kinds:
			if kind not in ["duck", "goose"]:
				seen.append(kind)
		if "wizard" in kinds:
			_check("goose" in kinds, "Give the wizard a goose")
		if "ufo" in kinds:
			_check("duck" in kinds, "Give the saucer a passenger")
	_check(seen.size() == 7 and seen.has("grandma"), "Rotate bonus cast")
	game.mode = "zen"
	for i in 6:
		_check(game.birds.wave(game, ["duck"]) == ["duck"], "Respect mode restrictions")


func _flights() -> void:
	var game := Round.new()
	game.director._until_wave = 10
	game.director.rng.seed = 123
	var star := game._spawn("influencer", Vector2(60, 320), Vector2.UP * 80, 0)
	var coin := game._spawn("crypto", Vector2(90, 200), Vector2.ZERO, 0)
	var gym := game._spawn("gym", Vector2(280, 280), Vector2.ZERO, 0)
	game._spawn("grandma", Vector2(100, 420), Vector2.ZERO, 0)
	game.step(0.55)
	var here: Vector2 = star.pos
	var quote: int = game.birds.value(coin, 0)
	_check(quote >= 1 and quote <= 1000, "Quote is a valid base price")
	game.begin_swipe()
	game.swipe(Vector2(240, 280), Vector2(320, 280))
	game.end_swipe()
	_check(gym in game.objects and game.lives == 3, "Flex blocks hits")
	game.step(0.45)
	_check(star.pos == here and game.birds.can_hit(game, gym), "Selfie pause and shield expiry")
	_check(game.birds.value(coin, 0) != quote, "Crypto price changes")
	game._strike(coin)
	_check(game.score == coin.quote, "Score the displayed quote")
	var shoes := game.objects.filter(func(obj): return obj.kind == "slipper")
	_check(shoes.size() == 1 and game.is_hazard("slipper"), "One hazardous slipper")
	game.step(0.5)
	_check(star.pos != here, "Selfie ends")


func _spells() -> void:
	var game := Round.new()
	var goose := game._spawn("armored", Vector2(170, 400), Vector2.ZERO, 0)
	var boss := game._spawn("ceo", Vector2(240, 220), Vector2.ZERO, 0)
	game._strike(game._spawn("wizard", Vector2(120, 280), Vector2.ZERO, 0))
	_check(
		goose.kind == "duck" and goose.hp == 1 and boss.kind == "ceo", "Only convert nonboss geese"
	)
	var toy := game._spawn("pinata", Vector2(185, 290), Vector2.ZERO, 0)
	for i in 2:
		game._strike(toy)
	_check(toy in game.objects and game.ducks == 1, "No early reward")
	game._strike(toy)
	_check(game.ducks == 2 and game.objects.size() == 4, "Final hit releases two babies")


func _abduction() -> void:
	for save in [false, true]:
		var game := Round.new()
		game.director._until_wave = 10
		var duck := game._spawn("duck", Vector2(250, 330), Vector2.ZERO, 0)
		var ufo := game._spawn("ufo", Vector2(80, 220), Vector2.ZERO, 0)
		game.step(0.7)
		_check(duck.pos.x < 250, "Beam pulls the duck")
		if save:
			game._strike(ufo)
		game.step(0.7)
		_check((duck in game.objects) == save, "Slicing the saucer interrupts abduction")
