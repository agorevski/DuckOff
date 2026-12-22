extends RefCounted

signal hit(kind: String, pos: Vector2, points: int, destroyed: bool)
signal banner(message: String)
signal skill(message: String, pos: Vector2)

const Director := preload("res://scripts/director.gd")
const Specials := preload("res://scripts/specials.gd")
const TIMED = ["attack", "daily", "party"]
const CUSTOM = ["rush", "dare", "puzzle", "echo"]
const DUCK_POINTS := {
	"influencer": 70,
	"crypto": 100,
	"wizard": 150,
	"pinata": 300,
	"ufo": 120,
	"duck": 10,
	"chad": 50,
	"baby": 100,
	"golden": 500,
	"disco": 80,
	"bread": 60,
	"robot": 90
}
const GEESE := ["goose", "angry", "karen", "armored", "boss", "quacken", "ceo", "grandma", "gym"]
const GOOSE_POINTS := {"goose": 10, "angry": 50, "karen": 100, "grandma": 70, "gym": 80}
const BOSSES := {"boss": "THE GOOSEFATHER", "quacken": "THE QUACKEN", "ceo": "CEO GOOSE"}
const HEALTH := {"armored": 3, "boss": 8, "quacken": 10, "ceo": 6}
const RADII := {
	"influencer": 24,
	"crypto": 23,
	"grandma": 29,
	"gym": 30,
	"wizard": 25,
	"pinata": 29,
	"ufo": 28,
	"slipper": 15,
	"duck": 23,
	"chad": 24,
	"baby": 17,
	"golden": 23,
	"disco": 24,
	"bread": 23,
	"robot": 24,
	"bomb": 23,
	"goose": 27,
	"angry": 26,
	"armored": 30,
	"karen": 29,
	"boss": 49,
	"quacken": 49,
	"ceo": 49
}
const SPEED := {"chad": 1.2, "baby": 1.28, "angry": 1.1, "armored": 0.7}
const COMPLAINTS := [
	"I WANT TO SPEAK TO THE MANAGER.",
	"THOSE DUCKS ARE A MENACE.",
	"YOU'RE DOING THAT WRONG.",
]

var mode: String
var extra
var birds = preload("res://scripts/birds.gd").new()
var tricks = preload("res://scripts/tricks.gd").new()
var plugins := []
var automatic := false
var choosing: bool:
	get:
		return extra != null and extra.choosing
var time_left := 0.0
var finished: bool:
	get:
		if extra != null and extra.done:
			return true
		if mode in TIMED:
			return time_left <= 0.0
		return mode != "zen" and lives <= 0
var fever_left := 0.0
var perfects := 0
var near_misses := 0
var score := 0
var lives := 3
var combo := 0
var best_combo := 0
var ducks := 0
var geese := 0
var elapsed := 0.0
var powers := {}
var objects: Array[Dictionary] = []
var director := Director.new()
var specials := Specials.new()

var _swiping := false
var _near: Array[Dictionary] = []
var _stroke := 0
var _next_stroke := 0
var _pattern := 0
var _wave_state := 0
var _blade := Vector2.ZERO
var _blade_age := 2.0
var _boss: Dictionary = {}


func _init(round_mode: String = "classic") -> void:
	mode = round_mode
	director.mode = mode
	if mode in ["rogue", "chaos"]:
		extra = preload("res://scripts/rogue.gd").new()
	elif mode in CUSTOM:
		extra = preload("res://scripts/challenge.gd").new()
	if extra:
		plugins.append(extra)
	if mode in ["classic", "attack", "rogue", "chaos"]:
		plugins.append(birds)
	plugins.append(tricks)
	if mode in TIMED or mode == "zen":
		lives = 0
	if mode in TIMED:
		time_left = 30.0 if mode == "party" else 60.0


func is_hazard(kind: String) -> bool:
	if mode == "revenge":
		return kind in DUCK_POINTS or kind == "bomb"
	return kind in GOOSE_POINTS or kind in ["bomb", "slipper"]


func is_target(kind: String) -> bool:
	return kind in GEESE if mode == "revenge" else kind in DUCK_POINTS


func begin_swipe() -> void:
	_next_stroke += 1
	_stroke = _next_stroke
	_swiping = true
	_near.clear()


func end_swipe() -> void:
	if not _swiping:
		return
	_swiping = false
	# A later segment of this swipe may have sliced the hazard after all.
	for obj in _near:
		if not finished and obj in objects:
			obj.grazed = true
			near_misses += 1
			var bonus := 10 * _multiplier()
			score += bonus
			skill.emit("NEAR MISS +%d" % bonus, obj.pos)
	_near.clear()
	if not automatic:
		for plugin in plugins:
			if plugin.has_method("released"):
				plugin.released(self)


func auto_swipe(points: PackedVector2Array) -> void:
	if automatic or finished or points.size() < 2:
		return
	# An echo can intersect a live drag. Keep its contact history independent.
	var held := _swiping
	var previous := _stroke
	var grazes := _near
	_near = []
	automatic = true
	begin_swipe()
	for i in range(1, points.size()):
		swipe(points[i - 1], points[i])
	end_swipe()
	_swiping = held
	_stroke = previous
	_near = grazes
	automatic = false


func swipe(a: Vector2, b: Vector2) -> void:
	if not _swiping or finished or a.is_equal_approx(b):
		return
	_blade = b
	_blade_age = 0.0
	if not automatic:
		for plugin in plugins:
			if plugin.has_method("segment"):
				plugin.segment(self, a, b)
	# Resolve in blade order: a power or fatal hit can change later contacts.
	var contacts: Array[Dictionary] = []
	var direction := (b - a).normalized()
	var length := a.distance_to(b)
	for obj in objects:
		if obj.get("auto_stroke" if automatic else "stroke", -1) == _stroke:
			continue
		var offset: Vector2 = obj.pos - a
		var along := offset.dot(direction)
		var distance := absf(offset.cross(direction))
		var half_squared: float = obj.radius * obj.radius - distance * distance
		if half_squared < 0:
			if (
				along >= 0
				and along <= length
				and distance <= obj.radius + 10
				and is_hazard(obj.kind)
				and not obj.has("grazed")
				and obj not in _near
			):
				_near.append(obj)
			continue
		var half_chord := sqrt(half_squared)
		if along + half_chord >= 0 and along - half_chord <= length:
			var centered: bool = along >= 0 and distance <= obj.radius * 0.2
			contacts.append({"obj": obj, "entry": along - half_chord, "centered": centered})
	contacts.sort_custom(func(x, y): return x.entry < y.entry)
	for contact in contacts:
		if finished:
			break
		if contact.obj in objects and birds.can_hit(self, contact.obj):
			_strike(contact.obj, contact.centered)


func _multiplier() -> int:
	return (2 if "double" in powers else 1) * (3 if fever_left > 0 else 1)


func _strike(obj: Dictionary, centered := false) -> void:
	if obj not in objects or finished:
		return
	obj["auto_stroke" if automatic else "stroke"] = _stroke
	obj.hp -= 1
	var kind: String = obj.kind
	var points := 0
	if obj.hp > 0:
		obj.angle = -0.32 if obj.hp % 2 else 0.32
		if kind == "armored":
			obj.velocity.y = minf(obj.velocity.y, 0.0) - 70.0
		elif kind == "ceo" and obj.get("tax_pending", false):
			obj.tax_pending = false
			banner.emit("TAX DODGED!")
	else:
		objects.erase(obj)
		if kind in GEESE:
			geese += 1
		if kind in DUCK_POINTS:
			ducks += 1
		if is_target(kind):
			combo += 1
			best_combo = maxi(best_combo, combo)
			if combo % 20 == 0:
				fever_left = 10.0
				banner.emit("QUACK FEVER! X3")
		if kind in Director.POWER_TIME:
			powers[kind] = Director.POWER_TIME[kind]
			if kind == "repel":
				objects = objects.filter(func(other): return other.kind not in GEESE)
				_boss = {}
		elif kind in HEALTH:
			points = 1000 if kind in BOSSES else 200
			if kind in BOSSES:
				_boss = {}
				banner.emit(BOSSES[kind] + " SLEEPS WITH THE FISH.")
		elif is_hazard(kind):
			combo = 0
			if mode in TIMED:
				time_left = maxf(0.0, time_left - 5.0)
			elif mode != "zen":
				lives -= 1
		else:
			var values := GOOSE_POINTS if mode == "revenge" else DUCK_POINTS
			points = birds.value(obj, values[kind]) * mini(combo, 5)
			if kind == "golden" and mode in TIMED:
				time_left += 3.0
			obj.perfect = centered
			if centered:
				perfects += 1
				points += 5
				skill.emit("PERFECT! +%d" % (5 * _multiplier()), obj.pos)
		points *= _multiplier()
		score += points
		specials.on_hit(self, obj)
	hit.emit(kind, obj.pos, points, obj.hp == 0)
	for plugin in plugins:
		if plugin.has_method("struck"):
			plugin.struck(self, obj, points, obj.hp == 0)
	if lives == 0 and mode not in TIMED and mode != "zen" and is_hazard(kind):
		tricks.rescue(self)


func step(dt: float) -> void:
	# Keep ballistic paths and wave timing stable across frame rates.
	while dt > 0 and not finished and not choosing:
		var delta := minf(dt, 1.0 / 60.0)
		if mode in TIMED:
			delta = minf(time_left, delta)
			time_left -= delta
			if time_left < 0.000001:
				time_left = 0.0
		fever_left = move_toward(fever_left, 0.0, delta)
		if fever_left < 0.000001:
			fever_left = 0.0
		elapsed += delta
		_blade_age += delta
		var world_dt := delta * (0.5 if "slow" in powers else 1.0) * tricks.speed(self)
		specials.tick(self, world_dt)
		for plugin in plugins:
			if plugin.has_method("tick"):
				plugin.tick(self, delta)
		if choosing or finished:
			break
		var previous := director.event
		# Keep competitive flocks independent of random actions by surviving birds.
		var seeded := mode in ["daily", "party"]
		if seeded and _wave_state:
			director.rng.state = _wave_state
		var wave := (
			[]
			if mode in CUSTOM
			else director.advance(
				delta if seeded else world_dt,
				elapsed,
				0 if seeded else score,
				not _boss.is_empty(),
				not seeded and "repel" in powers
			)
		)
		if director.event != previous and director.event != "":
			banner.emit(director.event)
		if not wave.is_empty():
			_launch(wave)
		if seeded:
			_wave_state = director.rng.state
		for index in range(objects.size() - 1, -1, -1):
			var obj := objects[index]
			if obj.get("fixed", false):
				continue
			_move(obj, world_dt)
			var left_screen: bool = obj.pos.x < -obj.radius and obj.velocity.x < 0
			var right_screen: bool = obj.pos.x > 360 + obj.radius and obj.velocity.x > 0
			var fallen: bool = obj.pos.y > 640 + obj.radius and obj.velocity.y > 0
			if left_screen or right_screen or fallen:
				if is_target(obj.kind):
					combo = 0
				if obj.kind in BOSSES:
					_boss = {}
				objects.remove_at(index)
		for key in powers.keys():
			powers[key] -= delta
			if powers[key] <= 0.000001:
				powers.erase(key)
		dt -= delta


func _launch(wave: Array) -> void:
	if mode not in CUSTOM:
		wave = specials.wave(self, wave)
		for plugin in plugins:
			if plugin.has_method("wave"):
				wave = plugin.wave(self, wave)
	var rng := director.rng
	var migration := director.event == "THE GREAT MIGRATION"
	var formation := migration or director.event == "THE DUCKS HAVE UNIONIZED"
	if formation:
		_pattern = (_pattern + 1) % 3
		banner.emit(["BOUNCE!", "FLYING V!", "SPIRAL!"][_pattern])
	var from_side := migration or (wave.size() == 1 and rng.randf() < 0.22)
	var reverse := rng.randf() < 0.5
	var height := rng.randf_range(355, 535)
	for i in wave.size():
		var kind: String = wave[i]
		if mode == "zen" and (kind in GEESE or kind == "bomb"):
			continue
		if kind in BOSSES:
			_boss = _spawn(kind, Vector2(180, 691), Vector2(0, -360), 0.0)
			_boss.action = 2.0
			banner.emit(BOSSES[kind])
			continue
		var lane := (i + 0.5) * 360.0 / wave.size()
		var pos := Vector2(lane, 674)
		var speed: float = SPEED.get(kind, 1.0) * (1.0 + director.difficulty * 0.35)
		if director.event == "THE QUACKENING":
			speed *= 1.25
		var gravity := 790.0
		var drift := 0.0
		var rise := height
		if not formation:
			gravity = rng.randf_range(720, 910)
			rise = rng.randf_range(345, 545)
			if wave.size() == 1:
				pos.x = rng.randf_range(38, 322)
			drift = (180 - pos.x) * 0.48 + rng.randf_range(-58, 58)
		if from_side:
			pos = Vector2(-34 - 53 * i, 495 + (i % 2) * 37)
			drift = 212.0
			rise = 220.0 if migration else rng.randf_range(150, 325)
		if reverse:
			pos.x = 360.0 - pos.x
			drift *= -1
		# Scale velocity and gravity together to preserve reachable apex heights.
		var velocity := Vector2(drift, -sqrt(2.0 * rise * gravity)) * speed
		var target := _spawn(kind, pos, velocity, gravity * speed * speed)
		if kind in GEESE and "repel" in powers:
			objects.pop_back()
			continue
		if formation:
			match _pattern:
				0:
					target.bounce = true
				1:
					target.pos.y += absf(i - (wave.size() - 1) * 0.5) * 46
				2:
					target.orbit = i * TAU / wave.size()


func _spawn(kind: String, pos: Vector2, velocity: Vector2, gravity: float) -> Dictionary:
	var hp: int = 3 if kind == "pinata" else HEALTH.get(kind, 1)
	var obj := {
		"kind": kind,
		"pos": pos,
		"velocity": velocity,
		"gravity": gravity,
		"radius": RADII.get(kind, 20) * director.rng.randf_range(0.94, 1.05),
		"angle": 0.0,
		"spin": director.rng.randf_range(-2.1, 2.1),
		"hp": hp,
		"max_hp": hp,
		"age": 0.0,
		"action": director.rng.randf_range(0.44, 0.74),
		"hold": 0.0
	}
	objects.append(obj)
	return obj


func _move(obj: Dictionary, dt: float) -> void:
	obj.age += dt
	obj.action -= dt
	if obj.kind in BOSSES:
		_move_boss(obj, dt)
		return
	if obj.action <= 0:
		obj.action = INF
		match obj.kind:
			"karen":
				obj.hold = 0.95
				banner.emit(COMPLAINTS[director.rng.randi_range(0, COMPLAINTS.size() - 1)])
			"angry":
				var sign_x := -1.0 if obj.velocity.x > 0 else 1.0
				obj.velocity.x = sign_x * (130 + 105 * director.difficulty)
				obj.velocity.y -= 95
			"goose":
				if _blade_age < 0.8 and director.rng.randf() < 0.2 + director.difficulty * 0.5:
					obj.velocity += obj.pos.direction_to(_blade) * (165 + director.difficulty * 150)
	if obj.hold > 0:
		obj.hold -= dt
		obj.angle = 0.15 * sin(obj.age * 26)
		return
	obj.pos += obj.velocity * dt + Vector2.DOWN * (0.5 * obj.gravity * dt * dt)
	obj.velocity.y += obj.gravity * dt
	if obj.has("orbit"):
		var phase: float = obj.orbit + obj.age * 6
		obj.pos += (Vector2.from_angle(phase) - Vector2.from_angle(phase - dt * 6)) * 37
	if obj.get("bounce", false) and obj.velocity.y > 0 and obj.pos.y >= 530:
		obj.bounce = false
		obj.velocity.y *= -0.67
	if "magnet" in powers and is_target(obj.kind):
		obj.pos.x = move_toward(obj.pos.x, 180.0, dt * 270)
	if obj.kind in GEESE or obj.kind in Director.POWER_TIME:
		obj.angle = 0.19 * sin(obj.age * 5)
	else:
		obj.angle += obj.spin * dt


func _move_boss(obj: Dictionary, dt: float) -> void:
	var enraged: bool = obj.hp * 2 <= obj.max_hp or obj.age > 6.0
	if obj.age > 12.0:
		obj.velocity = Vector2(0, 410)
		obj.pos += obj.velocity * dt
		return
	var target := Vector2(180 + 103 * sin(obj.age * (2.7 if enraged else 1.5)), 234)
	target.y += sin(obj.age * 3.2) * (112 if enraged else 34)
	obj.velocity = (obj.pos.move_toward(target, dt * (480 if enraged else 350)) - obj.pos) / dt
	obj.pos += obj.velocity * dt
	obj.angle = move_toward(obj.angle, 0.0, dt * 1.5)
	if obj.kind == "ceo" and obj.action <= 1.0 and not obj.has("tax_pending") and combo > 0:
		obj.tax_pending = true
		banner.emit("COMBO TAX! SLICE THE CEO!")
	if obj.action <= 0:
		obj.action = 1.35 if enraged else 2.2
		var x := 300.0 if obj.pos.x < 180 else 60.0
		_guard(x)
		if obj.kind == "quacken":
			_guard(360 - x)
		elif obj.kind == "ceo":
			if obj.get("tax_pending", false):
				combo = maxi(0, combo - 1)
				banner.emit("TAXED! -1 COMBO")
			obj.erase("tax_pending")


func _guard(x: float) -> void:
	var guard := _spawn("goose", Vector2(x, 670), Vector2((180 - x) * 0.5, -740), 795)
	guard.radius *= 0.78
