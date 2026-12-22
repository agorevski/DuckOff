extends RefCounted

const CAST := ["influencer", "grandma", "crypto", "wizard", "gym", "pinata", "ufo"]
const SHIELD_START := 0.32
const SHIELD_END := 0.87
const BEAM_TIME := 0.72

var _waves := 0
var _next := 0


func wave(game, kinds: Array) -> Array:
	if game.mode not in ["classic", "attack", "rogue", "chaos"]:
		return kinds
	if game.elapsed < 10 or game.director.event != "" or "duck" not in kinds:
		return kinds
	_waves += 1
	if _waves < 3:
		return kinds
	var kind: String = CAST[_next]
	if "repel" in game.powers and (kind in game.GEESE or kind == "wizard"):
		return kinds
	_waves = 0
	_next = (_next + 1) % CAST.size()
	var result := kinds.duplicate()
	if kind in game.GEESE:
		for i in result.size():
			if game.is_hazard(result[i]):
				result[i] = kind
				return result
		result.append(kind)
	else:
		result[result.find("duck")] = kind
		if kind == "wizard" and not result.any(func(k): return k in game.GEESE):
			result.append("goose")
		if kind == "ufo" and "duck" not in result:
			result.append("duck")
	return result


func can_hit(_game, obj: Dictionary) -> bool:
	return obj.kind != "gym" or obj.age < SHIELD_START or obj.age >= SHIELD_END


func value(obj: Dictionary, base: int) -> int:
	return obj.get("quote", base) if obj.kind == "crypto" else base


func tick(game, _dt: float) -> void:
	# Age and hold use the same slowed clock as the flight simulation.
	for obj in game.objects.duplicate():
		match obj.kind:
			"influencer":
				if obj.age >= 0.5 and not obj.has("selfie"):
					obj.selfie = true
					obj.hold = 0.75
					game.skill.emit("SELFIE!", obj.pos)
			"crypto":
				if obj.age >= obj.get("next_quote", 0.0):
					obj.quote = game.director.rng.randi_range(1, 1000)
					obj.next_quote = obj.age + 0.24
			"grandma":
				if obj.age >= 0.42 and not obj.has("thrown"):
					obj.thrown = true
					var vx := 240.0 if obj.pos.x < 180 else -240.0
					var shoe: Dictionary = game._spawn(
						"slipper", obj.pos + Vector2(signf(vx) * 42, 0), Vector2(vx, -145), 540
					)
					shoe.spin = signf(vx) * 10
					game.skill.emit("SLIPPER!", obj.pos)
			"ufo":
				_beam(game, obj)


func _beam(game, saucer: Dictionary) -> void:
	if saucer.age < 0.42:
		return
	if not saucer.has("cargo"):
		for target in game.objects:
			if (
				target.kind == "duck"
				and is_equal_approx(target.age, saucer.age)
				and target.hold <= 0
			):
				saucer.cargo = target
				saucer.origin = target.pos
				saucer.hold = BEAM_TIME
				target.hold = BEAM_TIME
				game.skill.emit("BEAM UP!", saucer.pos)
				break
	if not saucer.has("cargo") or saucer.cargo not in game.objects:
		return
	var duck: Dictionary = saucer.cargo
	if saucer.hold <= 0:
		game.objects.erase(duck)
		game.skill.emit("ABDUCTED!", saucer.pos)
	else:
		duck.pos = saucer.origin.lerp(saucer.pos, 1.0 - saucer.hold / BEAM_TIME)


func struck(game, obj: Dictionary, _points: int, destroyed: bool) -> void:
	match obj.kind:
		"wizard":
			for bird in game.objects:
				if bird.kind in game.GEESE and bird.kind not in game.BOSSES:
					bird.kind = "duck"
					bird.radius = game.RADII.duck
					bird.hp = 1
					bird.max_hp = 1
					bird.hold = 0.0
					game.skill.emit("QUACK!", bird.pos)
		"ufo":
			if obj.has("cargo") and obj.cargo in game.objects:
				obj.cargo.hold = 0.0
				game.skill.emit("SAVED!", obj.cargo.pos)
		"pinata":
			if destroyed:
				for side in [-1, 1]:
					var start := Vector2(clampf(obj.pos.x, 75, 285) + side * 24, obj.pos.y)
					game._spawn("baby", start, Vector2(side * 45, -300), 740)
				game.skill.emit("CANDY!", obj.pos)
			else:
				obj.hold = 0.18


func overlay(ui) -> void:
	for obj in ui.game.objects:
		var pos: Vector2 = obj.pos
		var radius: float = obj.radius
		match obj.kind:
			"influencer":
				if obj.hold > 0:
					ui.star(pos.x + radius, pos.y - radius, 7, ui.WHITE)
			"crypto":
				if obj.has("quote"):
					var x := clampf(pos.x, 24, 336)
					ui.box(x - 23, pos.y - radius - 17, 46, 16, ui.INK, 2)
					ui.label(str(obj.quote), x, pos.y - radius - 9, 1.7, ui.GOLD)
			"gym":
				if not can_hit(ui.game, obj):
					ui.draw_circle(pos, radius + 6, ui.SKY, false, 3)
					ui.label("FLEX!", pos.x, pos.y - radius - 15, 1.6, ui.SKY)
			"ufo":
				if obj.has("cargo") and obj.cargo in ui.game.objects:
					ui.draw_line(pos, obj.cargo.pos, Color(ui.MINT, 0.35), 24)
					ui.draw_line(pos, obj.cargo.pos, ui.MINT, 2)
