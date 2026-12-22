extends RefCounted

const CALLS := [
	preload("res://assets/audio/double_bill.wav"),
	preload("res://assets/audio/quack_attack.wav"),
	preload("res://assets/audio/bread_alert.wav"),
	preload("res://assets/audio/pond_panic.wav"),
	preload("res://assets/audio/duck_orbit.wav"),
]
const THUNDER := preload("res://assets/audio/thunder_roll.wav")
const SUBTITLES := {
	"boss": "HE MADE THE BREAD AN OFFER.",
	"quacken": "RELEASED ON A TECHNICALITY.",
	"ceo": "YOUR BREAK IS OVER.",
}
const EPITAPHS := [
	"THE POND HAS VOTED YOU OUT.",
	"OUTSMARTED BY A POOL TOY.",
	"YOUR BREAD IS NOW PUBLIC PROPERTY.",
	"THE GEESE HAVE FILED A CLAIM.",
	"ONE LAST QUACK FOR THE ROAD.",
	"THE FISH SAW EVERYTHING.",
	"PLEASE RETURN YOUR LIFEGUARD WHISTLE.",
	"YOU HAVE BEEN DEMOTED TO CRUMB.",
]
const PUNCH_TIME := 0.58
const INTRO_TIME := 1.85
const WIPE_TIME := 0.55

var _last_death := -1
var _theme := ""
var _old_theme := ""
var _wipe := 0.0
var _boss := {}
var _intro := 0.0
var _punch := 0.0
var _strength := 0.0
var _pending := -1
var _delay := 0.0
var _voice: AudioStreamPlayer
var _rumble: AudioStreamPlayer
var _bolt := PackedVector2Array()
var _flash := 0.0
var _next_bolt := 0.0
var _rain := 0.0


func death() -> String:
	if _last_death < 0:
		_last_death = randi_range(0, EPITAPHS.size() - 1)
	else:
		_last_death = (_last_death + randi_range(1, EPITAPHS.size() - 1)) % EPITAPHS.size()
	return EPITAPHS[_last_death]


func _current_theme(ui) -> String:
	return ui.THEMES[ui.backdrop if ui.screen == "themes" else ui.profile.data.theme]


func transition(ui) -> void:
	_old_theme = _theme
	_theme = _current_theme(ui)
	_wipe = WIPE_TIME


func hit(ui, kind, _pos, points, destroyed) -> void:
	if not destroyed or points <= 0 or not ui.game.is_target(kind):
		return
	var combo: int = ui.game.combo
	var rank := [2, 3, 5, 8].find(combo)
	if combo >= 10 and combo % 5 == 0:
		rank = 4
	if rank < 0:
		return
	# A single stroke can pass several tiers. Announce only its best result.
	if _pending < 0:
		_delay = 0.14
	_pending = maxi(rank, _pending)
	if combo >= 5:
		_strength = minf(0.125, 0.045 + 0.005 * combo)
		_punch = PUNCH_TIME


func zoom(ui) -> float:
	if ui.screen != "play":
		return 1.0
	var t := PUNCH_TIME - _punch
	return 1.0 + _strength * smoothstep(0, 0.09, t) * smoothstep(0, 0.49, _punch)


func _sound(ui, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_linear = ui.profile.data.sfx * (0.37 if stream == THUNDER else 0.92)
	ui.audio.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _stop(player) -> void:
	if is_instance_valid(player):
		player.stop()
		player.queue_free()


func update(ui, dt: float) -> void:
	if _theme != _current_theme(ui):
		transition(ui)
	_wipe = maxf(0, _wipe - dt)
	_punch = maxf(0, _punch - dt)
	_flash = maxf(0, _flash - dt)
	_next_bolt = maxf(0, _next_bolt - dt)
	var phase := fposmod(ui.clock, 43.0)
	_rain = smoothstep(13, 20, phase) * (1.0 - smoothstep(28, 36, phase))
	if _theme in ["space", "tub"]:
		_rain = 0
		_flash = 0
	if ui.screen != "play" or ui.profile.data.sfx <= 0:
		_pending = -1
		_stop(_voice)
		_stop(_rumble)
		_voice = null
		_rumble = null
	if _rain > 0.7 and _next_bolt <= 0:
		_lightning(ui.bounds)
	elif _flash <= 0.12 and not _bolt.is_empty():
		_bolt.clear()
		if _rain > 0 and ui.screen == "play" and ui.profile.data.sfx > 0:
			_rumble = _sound(ui, THUNDER)
	if ui.screen != "play":
		_punch = 0
		return
	if ui.game.combo < 2:
		_pending = -1
	if _pending >= 0:
		_delay -= dt
		if _delay <= 0:
			_stop(_voice)
			_voice = _sound(ui, CALLS[_pending])
			_pending = -1
	_intro = maxf(0, _intro - dt)
	var current := {}
	for obj in ui.game.objects:
		if obj.kind in ui.game.BOSSES:
			current = obj
			break
	if current.is_empty() and _boss.is_empty():
		return
	if not is_same(current, _boss):
		_boss = current
		_intro = 0 if current.is_empty() else INTRO_TIME


func _lightning(bounds: Rect2) -> void:
	_next_bolt = randf_range(3.2, 5.6)
	_flash = 0.33
	_bolt.clear()
	var point := Vector2(randf_range(60, 300), bounds.position.y)
	_bolt.append(point)
	while point.y < 180:
		point += Vector2(randi_range(-21, 21), randi_range(7, 26))
		_bolt.append(point)


func background(ui) -> void:
	var bounds: Rect2 = ui.bounds
	var night := 0.5 - 0.5 * cos(ui.clock * TAU / 56.0)
	var tint := Color("ffa452", 0.11).lerp(Color("0c1146", 0.55), night)
	ui.draw_rect(bounds, tint)
	if _wipe > 0 and _old_theme != "" and _old_theme != _theme:
		_reveal(ui, bounds)
	if _rain > 0:
		ui.draw_rect(bounds, Color("293854", _rain * 0.32))
		for i in ceili(74 * _rain):
			var y := fposmod(i * 109 - ui.clock * (320 + 51 * (i % 5)), bounds.size.y)
			var x := fposmod(i * 59 + y * 0.21, bounds.size.x)
			var p := Vector2(bounds.position.x + x, bounds.end.y - y)
			ui.draw_line(p, p + Vector2(-3, 14), Color(ui.SKY, _rain * 0.28), 1)
	elif _theme != "tub":
		for i in 18:
			var x := fposmod(i * 131 + ui.clock * 3, bounds.size.x)
			var y := bounds.position.y + i * 17 % 130
			ui.star(
				bounds.position.x + x,
				y,
				2,
				Color(ui.WHITE, night * (0.5 + 0.4 * sin(ui.clock * 3 + i)))
			)
	if _flash > 0:
		ui.draw_rect(bounds, Color(ui.WHITE, _flash * 0.73))
		if not _bolt.is_empty():
			ui.draw_polyline(_bolt, Color(ui.SKY, _flash), 7)
			ui.draw_polyline(_bolt, Color(ui.WHITE, _flash * 2.5), 2)


func _reveal(ui, bounds: Rect2) -> void:
	# Peel the previous scene away in staggered strips, keeping its UVs fixed.
	var tex: Texture2D = ui.art[_old_theme]
	for i in 16:
		var t := smoothstep(0, 0.8, 1.0 - _wipe / WIPE_TIME - i / 80.0)
		if t >= 1:
			continue
		var origin := Vector2(i / 16.0, t)
		var size := Vector2(1.0 / 16, 1.0 - t)
		var dest := Rect2(bounds.position + origin * bounds.size, size * bounds.size)
		var src := Rect2(origin * tex.get_size(), size * tex.get_size())
		ui.draw_texture_rect_region(tex, dest, src)
		ui.pixel(dest.position.x, dest.position.y, dest.size.x, 3, ui.SKY)


func overlay(ui) -> void:
	if ui.screen == "play":
		if ui.finger >= 0 and ui.pressed == "":
			_reactions(ui)
		if _intro > 0 and not _boss.is_empty():
			_title(ui)
	if _wipe > 0 and _old_theme == _theme:
		var t := 1.0 - _wipe / WIPE_TIME
		var x: float = lerpf(ui.bounds.position.x - 75, ui.bounds.end.x + 75, t)
		for i in 9:
			ui.pixel(
				x - i * 9,
				ui.bounds.position.y + i * ui.bounds.size.y / 9,
				38,
				ui.bounds.size.y / 9,
				Color(ui.SKY, 0.15)
			)


func _reactions(ui) -> void:
	var offset := Vector2(sin(ui.clock * 152), cos(ui.clock * 134)) * float(ui.shake) * 14
	for obj in ui.game.objects:
		if not ui.game.is_target(obj.kind):
			continue
		var pos := Vector2(180, 320).lerp(obj.pos, ui.camera_scale) + offset
		var r: float = obj.radius * ui.camera_scale
		if pos.distance_squared_to(ui.cursor) > (r + 78) ** 2:
			continue
		var flip := -1 if obj.velocity.x < 0 else 1
		var anchor := Vector2(0.2 * flip, -0.38 if obj.kind in ui.game.GEESE else -0.27)
		var eye: Vector2 = pos + (anchor * r).rotated(obj.angle)
		var look := eye.direction_to(ui.cursor)
		var size := r * (0.34 + 0.025 * sin(ui.clock * 37))
		ui.draw_circle(eye, size + 1.5, ui.INK)
		ui.draw_circle(eye, size, ui.WHITE)
		ui.draw_circle(eye + look * size * 0.47, size * 0.26, ui.INK)
		var sweat := eye + Vector2(-flip * size * 1.8, -size * (1.4 + sin(ui.clock * 11) * 0.35))
		ui.draw_circle(sweat, size * 0.49, ui.INK)
		ui.draw_circle(sweat, size * 0.36, ui.SKY)
		ui.pixel(sweat.x - 1, sweat.y - size * 0.7, 2, size * 0.5, ui.WHITE)


func _title(ui) -> void:
	var entry := smoothstep(0, 0.23, INTRO_TIME - _intro)
	var exit := 1.0 - smoothstep(0, 0.26, _intro)
	var x := 180 + 370 * (entry + exit - 1)
	var kind: String = _boss.kind
	ui.box(x - 164, 118, 328, 60, ui.CORAL, 8)
	ui.box(x - 161, 121, 322, 54, ui.INK, 7)
	ui.sprite(kind, Vector2(x - 127, 146), 58, -0.14)
	ui.label(ui.game.BOSSES[kind], x + 28, 139, 3.2, ui.GOLD, 240)
	ui.label(SUBTITLES.get(kind, "BOSS INCOMING!"), x + 28, 161, 1.45, ui.WHITE, 236)
