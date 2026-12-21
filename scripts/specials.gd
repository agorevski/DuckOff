extends RefCounted

const DUCKS := ["disco", "bread", "robot"]
const BOSSES := ["boss", "quacken", "ceo"]

var disco_left := 0.0
var _next_boss := 0
var _next_duck := 0
var _eligible_waves := 0


func wave(game, kinds: Array) -> Array:
	if game.mode == "revenge":
		return kinds
	if kinds == ["boss"]:
		if game.mode == "zen":
			return ["duck"]
		var encounter: String = BOSSES[_next_boss]
		_next_boss = (_next_boss + 1) % BOSSES.size()
		return [encounter]
	if game.elapsed < 10.0 or game.director.event != "" or "duck" not in kinds:
		return kinds
	_eligible_waves += 1
	if _eligible_waves < 4:
		return kinds
	_eligible_waves = 0
	var result := kinds.duplicate()
	result[result.find("duck")] = DUCKS[_next_duck]
	_next_duck = (_next_duck + 1) % DUCKS.size()
	return result


func on_hit(game, obj: Dictionary) -> void:
	if game.mode == "revenge":
		return
	match obj.kind:
		"disco":
			disco_left = 4.0
			game.powers.double = maxf(game.powers.get("double", 0.0), disco_left)
			game.banner.emit("DISCO DUCK! DOUBLE POINTS")
		"bread":
			# Launch from below so the finishing stroke cannot instantly collect both.
			var center := clampf(obj.pos.x, 110.0, 250.0)
			for side in [-1, 1]:
				var start := Vector2(center + side * 32, 674)
				game._spawn("baby", start, Vector2(side * 35, -845), 795.0)
			game.banner.emit("BREAD CRUMBS! BABY DUCKS")
		"robot":
			game.powers.slow = maxf(game.powers.get("slow", 0.0), 3.0)
			game.banner.emit("ROBOT DUCK! SLOW MOTION")


func tick(game, dt: float) -> void:
	if disco_left > 0.0:
		disco_left = minf(maxf(disco_left - dt, 0.0), game.powers.get("double", 0.0))
