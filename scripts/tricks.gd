extends RefCounted

const WARMUP := 10.0
const LAST_CHANCE := 2.0
const IMPACT := 0.45
const MAX_SAMPLES := 256

var has_replay := false
var _path := PackedVector2Array()
var _hits := []
var _start_perfects := 0
var _start_misses := 0
var _swipe_points := 0
var _unsafe := false
var _best := 0
var _best_path := PackedVector2Array()
var _best_hits := []
var _critical_left := 0.0
var _critical_pos := Vector2.ZERO
var _cuts := 0
var _used := false
var _rescue_left := 0.0
var _lifeline := {}


func speed(_game) -> float:
	if _rescue_left > 0:
		return 0.25
	return 0.33 if _critical_left > 0 else 1.0


func rescue(game) -> bool:
	if _used or game.elapsed < WARMUP or game.lives != 0:
		return false
	if game.mode == "zen" or game.mode in game.TIMED or game.mode in game.CUSTOM:
		return false
	_used = true
	_rescue_left = LAST_CHANCE
	# Lend a life so the round can still accept a recovery swipe.
	game.lives = 1
	var kind := "goose" if game.mode == "revenge" else "duck"
	_lifeline = game._spawn(kind, Vector2(180, 380), Vector2(0, -140), 0)
	return true


func tick(game, dt: float) -> void:
	_critical_left = move_toward(_critical_left, 0, dt)
	if _rescue_left > 0:
		_rescue_left = move_toward(_rescue_left, 0, dt)
		if _rescue_left <= 0.000001:
			_rescue_left = 0
			game.lives = 0


func segment(game, a: Vector2, b: Vector2) -> void:
	if _path.is_empty():
		_start_perfects = game.perfects
		_start_misses = game.near_misses
		_swipe_points = 0
		_unsafe = false
		_path.append(a)
	# Bound memory even if a finger is held down indefinitely.
	if _path.size() == MAX_SAMPLES:
		for i in MAX_SAMPLES / 2:
			_path[i] = _path[i * 2]
		_path.resize(MAX_SAMPLES / 2)
		_path[-1] = a
		for hit in _hits:
			hit.frame = minf(hit.frame * 0.5, _path.size() - 1)
	_path.append(b)


func struck(game, obj, points: int, destroyed: bool) -> void:
	if not destroyed or game.automatic or _path.is_empty():
		return
	if game.is_hazard(obj.kind):
		_unsafe = true
		return
	if points <= 0:
		return
	if _rescue_left > 0 and is_same(_lifeline, obj):
		_rescue_left = 0
		_lifeline = {}
		game.banner.emit("SAVED! ONE LIFE LEFT")
	if _hits.size() < MAX_SAMPLES:
		var leg := _path[-1] - _path[-2]
		var along := leg.dot(obj.pos - _path[-2]) / maxf(leg.length_squared(), 0.000001)
		_hits.append(
			{
				"kind": obj.kind,
				"pos": obj.pos,
				"radius": obj.radius,
				"angle": obj.angle,
				"flip": obj.velocity.x < 0,
				"frame": _path.size() - 2 + clampf(along, 0, 1)
			}
		)
	_swipe_points += points
	if game.elapsed >= WARMUP and game.mode not in game.CUSTOM:
		_cuts += 1
		if _cuts % 8 == 0:
			_critical_left = IMPACT
			_critical_pos = obj.pos
			_award(game, points)
			game.skill.emit("CRITICAL! +%d" % points, obj.pos)


func _award(game, points: int) -> void:
	game.score += points
	_swipe_points += points


func _shape() -> String:
	# Ignore touch jitter when measuring heading changes.
	var last := _path[0]
	var heading := Vector2.ZERO
	var bend := 0.0
	var winding := 0.0
	var length := 0.0
	var zigzag := false
	var reversal := false
	for point in _path:
		var leg := point - last
		if leg.length() < 28:
			continue
		if heading != Vector2.ZERO:
			var turn := heading.angle_to(leg)
			winding += turn
			if absf(turn) > 2.65:
				reversal = true
			elif absf(turn) > 0.85:
				if turn * bend < 0:
					zigzag = true
				bend = turn
		length += leg.length()
		heading = leg
		last = point
	if (
		not reversal
		and length >= 180
		and absf(winding) >= 4.5
		and _path[0].distance_to(_path[-1]) < 50
	):
		return "CIRCULAR"
	if zigzag:
		return "ZIGZAG"
	if reversal and length >= 110:
		return "BACKHAND"
	return ""


func released(game) -> void:
	if _path.is_empty():
		return
	if not _hits.is_empty():
		if game.mode not in game.CUSTOM:
			_swipe_points += (game.near_misses - _start_misses) * 10 * game._multiplier()
		if not _unsafe and game.elapsed >= WARMUP and game.mode not in game.CUSTOM:
			if game.perfects > _start_perfects and game.near_misses > _start_misses:
				_award(game, 100)
				game.banner.emit("THREAD THE NEEDLE! +100")
			var shape := _shape()
			if shape:
				var bonus: int = {"CIRCULAR": 75, "ZIGZAG": 50, "BACKHAND": 25}[shape]
				_award(game, bonus)
				game.skill.emit("%s +%d" % [shape, bonus], _path[-1])
		if _swipe_points > _best:
			has_replay = true
			_best = _swipe_points
			_best_path = _path
			_best_hits = _hits
	_path = PackedVector2Array()
	_hits = []


func overlay(ui) -> void:
	var center := Vector2(180, 320)
	if _critical_left > 0:
		var fade := _critical_left / IMPACT
		var radius := 240 * (1 - fade)
		var origin := center.lerp(_critical_pos, ui.camera_scale)
		ui.draw_circle(origin, radius, Color(ui.GOLD, fade), false, 5)
		for obj in ui.game.objects:
			var offset := center.lerp(obj.pos, ui.camera_scale) - origin
			var ripple := sin((offset.length() - radius) * 0.05) * fade * 12
			for side in [-1, 1]:
				var tint := Color(ui.SKY if side > 0 else ui.CORAL, fade * 0.55)
				var pos: Vector2 = origin + offset + offset.normalized() * ripple * side
				var size: float = obj.radius * 2.25 * ui.camera_scale
				ui.sprite(obj.kind, pos, size, obj.angle, obj.velocity.x < 0, tint)
	if _rescue_left > 0 and not ui.game.finished:
		ui.box(20, 159, 320, 38, ui.INK)
		ui.label("LAST CHANCE! SLICE THE RING", 180, 175, 2, ui.GOLD, 304)
		ui.pixel(25, 189, 310 * _rescue_left / LAST_CHANCE, 4, ui.MINT)
		var target := center.lerp(_lifeline.pos, ui.camera_scale)
		ui.draw_circle(target, 34 + sin(ui.clock * 18) * 4, ui.MINT, false, 4)


func replay(ui, rect: Rect2) -> void:
	if not has_replay:
		return
	ui.draw_rect(rect, ui.INK)
	var scale := minf((rect.size.x - 36) / 360, (rect.size.y - 56) / 640)
	var origin := rect.get_center() - Vector2(180, 320) * scale
	var phase := clampf(fposmod(ui.clock, 2.5) - 0.35, 0, 1.5) / 1.5
	var line := PackedVector2Array()
	var index := phase * (_best_path.size() - 1)
	for i in range(floori(index) + 1):
		line.append(origin + _best_path[i] * scale)
	if index > floorf(index):
		var tip := _best_path[floori(index)].lerp(_best_path[ceili(index)], index - floorf(index))
		line.append(origin + tip * scale)
	for hit in _best_hits:
		var pos: Vector2 = origin + hit.pos * scale
		if index > 0 and index >= hit.frame:
			ui.star(pos.x, pos.y, 9, ui.GOLD)
		else:
			ui.sprite(hit.kind, pos, hit.radius * 2.25 * scale, hit.angle, hit.flip)
	ui.blade(line, ui.profile.data.blade)
	ui.label("+%d PTS" % _best, rect.get_center().x, rect.end.y - 17, 2.3, ui.GOLD)
