extends RefCounted

const UPGRADES := {
	"bolt": ["CHAIN LIGHTNING", "ZAP ANOTHER NEARBY DUCK PER LEVEL"],
	"gravity": ["DUCK GRAVITY", "DUCKS ATTRACT EACH OTHER"],
	"insurance": ["GOOSE INSURANCE", "REFUND THE NEXT GOOSE LIFE LOSS"],
	"cannon": ["BREAD CANNON", "LAUNCH BONUS DUCKS EVERY 10 CUTS"],
	"rage": ["RAINBOW RAGE", "ADD 10 SECONDS TO EACH FEVER"],
	"blade": ["BOOMERANG BLADE", "REPLAY SWIPES. WATCH FOR GEESE!"],
	"gold": ["GOLDEN TOUCH", "MORE ORDINARY DUCKS TURN GOLD"],
	"freeze": ["BRAIN FREEZE", "PERFECT CUTS SLOW TIME"],
	"split": ["DUCKCEPTION", "MORE DUCKS HATCH A BONUS BABY"],
}
const FIELD := Rect2(0, 0, 360, 640)
const MAX_CAST := 26
const MAX_BLAST := 12

var choosing := false
var done := false
var waves := 0
var offers := []
var levels := {}
var shields := 0
var _chaining := false
var _shots := []
var _path := PackedVector2Array()
var _returns := []


func wave(game, kinds: Array) -> Array:
	if kinds.is_empty():
		return kinds
	waves += 1
	if game.mode == "chaos":
		if kinds[0] in game.BOSSES:
			return kinds
		var density := mini(9, 5 + floori(waves / 8.0))
		# Leave space for the guest bird hook that follows this wave.
		var room := maxi(0, MAX_CAST - 1 - game.objects.size())
		var result := kinds.slice(0, room)
		while result.size() < mini(room, density):
			result.append("chad" if game.director.rng.randf() < 0.25 else "duck")
		return result

	if waves % 5 == 0:
		var pool := UPGRADES.keys()
		for i in 3:
			offers.append(pool.pop_at(game.director.rng.randi_range(0, pool.size() - 1)))
		choosing = true
	if levels.has("gold"):
		for i in kinds.size():
			if kinds[i] == "duck" and _roll(game, levels.gold):
				kinds[i] = "golden"
	return kinds


func _roll(game, rank: int) -> bool:
	return game.director.rng.randf() < rank / (rank + 3.0)


func choose(game, index: int) -> void:
	if not choosing or index < 0 or index >= offers.size():
		return
	var key: String = offers[index]
	levels[key] = levels.get(key, 0) + 1
	if key == "insurance":
		shields += 1
	offers.clear()
	choosing = false
	game.banner.emit("%s LV %d" % [UPGRADES[key][0], levels[key]])


func struck(game, obj: Dictionary, _points: int, destroyed: bool) -> void:
	if not destroyed:
		return
	if shields > 0 and obj.kind in game.GEESE and game.is_hazard(obj.kind):
		shields -= 1
		game.lives += 1
		game.banner.emit("INSURED! +1 LIFE")
	if not game.is_target(obj.kind):
		return
	if levels.has("cannon") and game.ducks % 10 == 0:
		var count := mini(1 + levels.cannon, MAX_CAST - game.objects.size())
		for i in count:
			var x := (i + 0.5) * 360.0 / count
			game._spawn("baby", Vector2(x, 674), Vector2((180 - x) * 0.4, -820), 795)
		game.banner.emit("BREAD CANNON!")
	if levels.has("rage") and game.combo % 20 == 0:
		game.fever_left += 10.0 * levels.rage
	if levels.has("freeze") and obj.get("perfect", false):
		game.powers.slow = maxf(game.powers.get("slow", 0.0), levels.freeze * 0.8)
	if (
		levels.has("split")
		and obj.kind != "baby"
		and game.objects.size() < MAX_CAST
		and _roll(game, levels.split)
	):
		var start := Vector2(clampf(obj.pos.x, 40, 320), 674)
		game._spawn("baby", start, Vector2((180 - start.x) * 0.6, -820), 795)
	if not _chaining and (game.mode == "chaos" or levels.has("bolt")):
		_chain(game, obj.pos)


func _eligible(game, obj: Dictionary) -> bool:
	return game.is_target(obj.kind) and FIELD.has_point(obj.pos) and game.birds.can_hit(game, obj)


func _chain(game, origin: Vector2) -> void:
	var blast: bool = game.mode == "chaos"
	var radius := minf(145, 84 + waves * 1.5) if blast else 180.0
	var budget := MAX_BLAST if blast else mini(MAX_CAST, levels.bolt)
	var centers := [origin]
	var hit := []
	_chaining = true
	# Explosions fan out; lightning only follows the closest target at each hop.
	while not centers.is_empty() and budget > 0:
		var center: Vector2 = centers.pop_front()
		var nearest := {}
		var distance := radius
		if blast:
			_flash(center, center, radius)
		for target in game.objects.duplicate():
			if target in hit or not _eligible(game, target):
				continue
			var gap := center.distance_to(target.pos)
			if gap > distance:
				continue
			if not blast:
				nearest = target
				distance = gap
				continue
			hit.append(target)
			if target.hp == 1:
				centers.append(target.pos)
			game._strike(target)
			budget -= 1
			if budget == 0:
				break
		if not nearest.is_empty():
			_flash(center, nearest.pos)
			hit.append(nearest)
			centers.append(nearest.pos)
			game._strike(nearest)
			budget -= 1
	_chaining = false


func _flash(a: Vector2, b: Vector2, radius := 0.0) -> void:
	if _shots.size() >= MAX_CAST:
		_shots.pop_front()
	_shots.append({"a": a, "b": b, "radius": radius, "life": 0.22})


func segment(_game, a: Vector2, b: Vector2) -> void:
	if not levels.has("blade"):
		return
	if _path.is_empty():
		_path.append(a)
	if _path.size() >= 64:
		_path.remove_at(0)
	_path.append(b)


func released(_game) -> void:
	if _path.is_empty():
		return
	_path.reverse()
	if _returns.size() >= 6:
		_returns.pop_front()
	_returns.append({"path": _path, "delay": 0.22, "count": levels.blade})
	_path = PackedVector2Array()


func tick(game, dt: float) -> void:
	for shot in _shots:
		shot.life -= dt
	while not _shots.is_empty() and _shots[0].life <= 0:
		_shots.pop_front()
	for i in range(_returns.size() - 1, -1, -1):
		var echo: Dictionary = _returns[i]
		echo.delay -= dt
		if echo.delay <= 0:
			game.auto_swipe(echo.path)
			echo.delay = 0.22
			echo.count -= 1
			if echo.count == 0:
				_returns.remove_at(i)
	if levels.has("gravity"):
		var flock := []
		var center := Vector2.ZERO
		for obj in game.objects:
			if game.is_target(obj.kind) and FIELD.has_point(obj.pos):
				flock.append(obj)
				center += obj.pos
		if flock.size() > 1:
			center /= flock.size()
			for duck in flock:
				duck.pos = duck.pos.move_toward(center, dt * 55 * levels.gravity)


func overlay(ui) -> void:
	for shot in _shots:
		var alpha: float = shot.life / 0.22
		if shot.radius > 0:
			ui.draw_circle(shot.a, shot.radius * (1 - alpha), Color(ui.CORAL, alpha), false, 5)
		else:
			ui.draw_line(shot.a, shot.b, Color(ui.SKY, alpha), 6)
			ui.draw_line(shot.a, shot.b, Color(ui.WHITE, alpha), 2)
	for echo in _returns:
		ui.draw_polyline(echo.path, Color(ui.MINT, echo.delay * 2), 4)
	var caption := "WAVE %d" % waves
	if shields:
		caption += "   INSURED X%d" % shields
	ui.label(caption, 180, 608, 1.8, ui.GOLD)


func prompt(ui) -> void:
	ui.pixel(-500, -500, 1360, 1640, Color("091331ec"))
	ui.label("WAVE %d" % waves, 180, 86, 2, ui.MINT)
	ui.label("PICK A POWER", 180, 124, 4, ui.GOLD)
	for i in offers.size():
		var key: String = offers[i]
		var y := 217 + 115 * i
		var color: Color = [ui.MINT, ui.SKY, ui.GOLD][i]
		var id := "pick%d" % i
		ui.button(id, "", 180, y, 314, 88, color)
		if ui.pressed == id:
			y += 4
		var title := "%s  LV %d" % [UPGRADES[key][0], levels.get(key, 0) + 1]
		ui.label(title, 195, y - 15, 2.4, ui.INK, 252, false)
		ui.label(UPGRADES[key][1], 195, y + 14, 1.6, ui.INK, 252, false)
	ui.label("POWERS STACK THIS RUN", 180, 548, 1.8, ui.WHITE)
