extends "res://scripts/arcade.gd"

const Round = preload("res://scripts/round.gd")
const CHEERS = [
	"QUACK!", "NICE QUACK!", "QUACKTACULAR!", "QUACKING LEGEND!", "DUCKING UNBELIEVABLE!"
]
var audio = preload("res://scripts/audio.gd").new()
var finger := -1
var cursor := Vector2.ZERO
var trail := []
var particles := []
var notes := []
var shake := 0.0
var ending := 0.0
var notice := ""
var notice_time := 0.0
var bounds := Rect2()
var start_best := 0
var start_earned := 0
var ripples := []
var camera_scale := 1.0
var menu_stroke := {}


func _ready():
	for kind in Round.RADII.keys() + POWERS.keys() + THEMES:
		art[kind] = load("res://assets/art/" + kind + ".png")
	add_child(audio)
	audio.haptics = profile.data.haptics
	if profile.data.theme >= THEMES.size() or profile.data.earned < PRICES[profile.data.theme]:
		profile.data.theme = 0
	audio.set_levels(profile.data.music, profile.data.sfx)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout():
	var viewport := get_viewport_rect().size
	var safe := Rect2(Vector2.ZERO, viewport)
	if OS.has_feature("android"):
		var area := Rect2(DisplayServer.get_display_safe_area())
		var ratio := viewport / Vector2(DisplayServer.window_get_size())
		if area.has_area():
			safe = safe.intersection(Rect2(area.position * ratio, area.size * ratio))
	var factor := minf(safe.size.x / 360.0, safe.size.y / 640.0)
	scale = Vector2.ONE * factor
	position = safe.get_center() - Vector2(180, 320) * factor
	bounds = Rect2(-position / factor, viewport / factor)


func _notification(what):
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel()
		if screen == "play":
			_action("pause")
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _back():
	match screen:
		"play":
			_action("pause")
		"paused":
			_action("resume")
		"options", "blades", "modes", "themes", "journal", "sanctuary":
			_action("back")
		"party_setup", "social", "over":
			_action("home")
		"replay":
			_action("results")
		"choice":
			_action("pause")
		"home":
			get_tree().quit()


func _cancel():
	if game:
		game.end_swipe()
	finger = -1
	pressed = ""
	trail.clear()


func _action(id):
	_cancel()
	buttons.clear()
	var previous_screen := screen
	if id in MODES and screen != "journal":
		mode = id
		id = "party_setup" if mode == "party" else "play"
	if id.begins_with("soc_"):
		social.action(self, id)
	elif id.begins_with("san_"):
		sanctuary.action(self, id)
	elif id.begins_with("pick") and screen == "choice":
		game.extra.choose(game, int(id.substr(4)))
		screen = "play"
		_check_round()
	elif id.begins_with("group"):
		group = int(id.right(1))
	match id:
		"party_setup":
			screen = id
		"play", "restart", "start_party":
			start_best = profile.best_for(mode)
			start_earned = profile.data.earned
			profile.start()
			game = Round.new(mode)
			game.hit.connect(_hit)
			game.banner.connect(_banner)
			game.skill.connect(_skill)
			social.begin(self)
			particles.clear()
			notes.clear()
			ripples.clear()
			shake = 0
			pulse = 0
			notice_time = 0
			screen = "play"
		"pause":
			profile.record(game)
			sanctuary.checkpoint(self)
			screen = "paused"
		"resume":
			screen = "choice" if game.choosing else "play"
		"share":
			social.share(self)
		"replay":
			screen = "replay"
		"results":
			screen = "over"
		"home":
			game = null
			screen = "home"
		"finish":
			_finish()
		"options", "blades", "themes", "journal", "modes", "sanctuary":
			preview = profile.data.blade
			backdrop = profile.data.theme
			if id == "journal":
				_open_tab("daily")
			back_to = screen
			screen = id
		"daily", "achievements", "book":
			_open_tab(id)
		"haptics":
			profile.data.haptics = not profile.data.haptics
			audio.haptics = profile.data.haptics
			profile.save()
		"back":
			screen = back_to
		"prev", "next":
			var direction := 1 if id == "next" else -1
			match screen:
				"journal":
					page = wrapi(page + direction, 0, maxi(1, ceili(entries.size() / 3.0)))
				"themes":
					backdrop = wrapi(backdrop + direction, 0, THEMES.size())
				"blades":
					preview = wrapi(preview + direction, 0, Profile.BLADES.size())
		"use_theme":
			if profile.data.earned >= PRICES[backdrop]:
				profile.data.theme = backdrop
				profile.save()
		"equip":
			if profile.data.earned >= Profile.COST[preview]:
				profile.data.blade = preview
				profile.save()
		"music+", "music-", "sfx+", "sfx-":
			var key: String = id.left(-1)
			profile.data[key] = clampf(
				profile.data[key] + (0.1 if id.ends_with("+") else -0.1), 0, 1
			)
			audio.set_levels(profile.data.music, profile.data.sfx)
			profile.save()
	if previous_screen != screen or screen == "themes":
		cinema.transition(self)
	audio.play("ui")
	audio.buzz("ui")
	queue_redraw()


func _open_tab(id):
	tab = id
	page = 0
	entries = profile.entries(tab)


func _input(event):
	if event.is_action_pressed("ui_cancel"):
		_back()
		return
	var index := 0
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		index = event.index
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
	elif not event is InputEventMouseMotion:
		return
	var point: Vector2 = to_local(event.position)
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.canceled:
			if index == finger:
				_cancel()
		elif event.pressed and finger == -1:
			finger = index
			cursor = point
			for id in buttons:
				if buttons[id].has_point(point):
					pressed = id
					return
			if screen == "play":
				game.begin_swipe()
				trail = [[point, 0.0]]
			elif screen == "home":
				menu_stroke.clear()
				trail = [[point, 0.0]]
		elif not event.pressed and index == finger:
			if buttons.has(pressed) and buttons[pressed].has_point(point):
				_action(pressed)
			elif screen == "play" and pressed == "":
				_drag(point)
				game.end_swipe()
				_check_round()
			elif screen == "home" and pressed == "":
				_menu_swipe(point)
			finger = -1
			pressed = ""
	elif index == finger and pressed == "" and screen == "play":
		_drag(point)
	elif index == finger and pressed == "" and screen == "home":
		_menu_swipe(point)


func _menu_swipe(point):
	if cursor.distance_squared_to(point) < 1:
		return
	var targets := mascots()
	for kind in targets:
		var info = targets[kind]
		var nearest := Geometry2D.get_closest_point_to_segment(info[0], cursor, point)
		if not menu_stroke.has(kind) and nearest.distance_to(info[0]) < info[1] * 0.37:
			menu_hits[kind] = clock
			menu_stroke[kind] = true
			audio.play("honk" if kind == "goose" else "quack")
			audio.play("slice")
			audio.buzz("slice")
	cursor = point
	trail.append([point, 0.0])


func _drag(point):
	if point.distance_squared_to(cursor) < 1:
		return
	var center := Vector2(180, 320)
	game.swipe(center + (cursor - center) / camera_scale, center + (point - center) / camera_scale)
	if trail.is_empty():
		trail.append([cursor, 0.0])
	trail.append([point, 0.0])
	cursor = point
	_check_round()


func _check_round():
	if screen != "play":
		return
	if game.finished:
		_finish()
	elif game.choosing:
		_cancel()
		screen = "choice"
		buttons.clear()


func _finish():
	_cancel()
	record = game.score > start_best
	profile.record(game)
	sanctuary.checkpoint(self)
	social.finish(self)
	if mode in game.CUSTOM:
		epitaph = notice
	elif mode in game.TIMED or mode == "zen":
		epitaph = "%d DUCKS   %d GEESE" % [game.ducks, game.geese]
	else:
		epitaph = cinema.death()
	reward = profile.data.earned - start_earned - game.score
	screen = "ending"
	ending = 0.72
	buttons.clear()


func _skill(message: String, pos: Vector2):
	sanctuary.check_guests(self)
	_note(message, Vector2(clampf(pos.x, 100, 260), clampf(pos.y + 42, 185, 595)), SKY, 1.9)
	if "MISS" in message:
		audio.play("honk")


func _banner(message):
	notice = message
	notice_time = 1.9
	audio.play("honk" if message in Round.COMPLAINTS else "event")


func _note(message, point, color, size):
	for n in notes:
		if n.text in CHEERS and message in CHEERS:
			n.life = 0
		elif absf(n.pos.x - point.x) < 75 and absf(n.pos.y - point.y) < 27:
			n.pos.y -= 29
	notes.append({"text": message, "pos": point, "color": color, "size": size, "life": 0.82})


func _hit(kind, pos, points, destroyed):
	sanctuary.check_guests(self)
	cinema.hit(self, kind, pos, points, destroyed)
	profile.discover(kind)
	var danger: bool = game.is_hazard(kind)
	var power: bool = kind in POWERS
	var color := GOLD
	var center := Vector2(clampf(pos.x, 62, 298), clampf(pos.y, 130, 593))
	if danger:
		audio.buzz("boom")
		color = CORAL
		shake = 0.28
		audio.play("boom" if kind == "bomb" else "honk")
		_note("-5 SEC" if mode in game.TIMED else "-1 LIFE", center, CORAL, 2.7)
	elif power:
		audio.buzz("power")
		color = MINT
		audio.play("power")
		_note(POWERS[kind] + "!", center, MINT, 2.5)
	elif not destroyed:
		audio.buzz("hit")
		color = SKY
		audio.play("hit")
		_note("CLANG!", center, SKY, 2)
	else:
		pulse = 0.18
		audio.play("slice")
		audio.play("golden" if points >= 500 else ("honk" if mode == "revenge" else "quack"))
		if mode in game.TIMED and kind == "golden":
			_note("+3 SEC", Vector2(236, 84), MINT, 2)
		_note("+" + str(points), center - Vector2(0, 34), GOLD, 3 if points >= 100 else 2.4)
		if game.combo in [2, 3, 5, 8] or (game.combo >= 10 and game.combo % 5 == 0):
			audio.play("combo")
			audio.buzz("combo")
			var rank := 4 if game.combo >= 10 else [2, 3, 5, 8].find(game.combo)
			_note(CHEERS[rank], Vector2(180, 178), MINT, 3.2)
		else:
			audio.buzz("slice")
	if destroyed and not power and kind != "bomb":
		for side in [-1, 1]:
			particles.append(
				{
					"pos": pos,
					"v": Vector2(145 * side, -153),
					"life": 0.51,
					"spin": side * 5,
					"kind": kind,
					"side": side
				}
			)
	var count := (
		34 if kind in ["golden", "bomb", "boss", "ceo", "quacken"] else 8 + mini(game.combo, 10)
	)
	for i in count:
		var velocity := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60, 260)
		particles.append(
			{
				"pos": pos,
				"v": velocity - Vector2(0, 58),
				"life": randf_range(0.23, 0.58),
				"spin": randf_range(-12, 12),
				"color": color if i % 3 else WHITE,
				"side": 0
			}
		)


func _process(dt):
	clock += dt
	cinema.update(self, dt)
	for p in trail:
		p[1] += dt
	while not trail.is_empty() and trail.front()[1] > 0.14:
		trail.pop_front()
	if screen == "play":
		audio.react(game.combo, game.fever_left > 0 or game.specials.disco_left > 0, mode == "zen")
	else:
		audio.react(0, false, false)
	if screen in ["play", "ending"]:
		if screen == "play":
			game.step(dt if mode in game.TIMED else minf(dt, 0.1))
			social.update(self, dt)
			for obj in game.objects:
				if not obj.has("seen") and Rect2(0, 0, 360, 640).has_point(obj.pos):
					obj.seen = true
					profile.discover(obj.kind)
					if obj.pos.y > 550 and obj.velocity.y < 0:
						_splash(obj.pos.x)
				if (
					obj.get("seen", false)
					and obj.pos.y > 635
					and obj.velocity.y > 0
					and not obj.has("sunk")
				):
					obj.sunk = true
					_splash(obj.pos.x)
			_check_round()
		else:
			ending -= dt
			if ending <= 0:
				screen = "social" if mode == "party" else "over"
				audio.play("over")
		notice_time -= dt
		shake = maxf(0, shake - dt)
		pulse = maxf(0, pulse - dt)
		for list in [particles, notes, ripples]:
			for i in range(list.size() - 1, -1, -1):
				var p = list[i]
				p.life -= dt
				if p.life <= 0:
					list.remove_at(i)
				elif p.has("v"):
					p.v.y += 780 * dt
					p.pos += p.v * dt
				elif p.has("text"):
					p.pos.y -= 59 * dt
	queue_redraw()


func _splash(x):
	var pos := Vector2(x, 636)
	ripples.append({"pos": pos, "life": 0.48})
	for i in 7:
		particles.append(
			{
				"pos": pos,
				"v": Vector2(randf_range(-119, 119), randf_range(-263, -96)),
				"life": 0.4,
				"spin": randf_range(-8, 8),
				"color": SKY if i % 2 else WHITE,
				"side": 0
			}
		)


func _draw():
	buttons.clear()
	var theme: int = backdrop if screen == "themes" else profile.data.theme
	draw_texture_rect(art[THEMES[theme]], bounds, false)
	cinema.background(self)
	for i in 16:
		var x := fposmod(i * 77.2 + clock * 4, 360)
		var y := fposmod(83 * i - clock * 10, 640)
		var light := Color(GOLD, 0.4 + 0.34 * sin(clock * 2 + i))
		match THEMES[theme]:
			"space":
				star(x, y, 3 + sin(clock + i), Color(WHITE, light.a))
			"tub":
				draw_circle(Vector2(x, y), 4 + i % 6, Color(SKY, light.a), false, 1)
			"koi":
				pixel(x + sin(y * 0.04) * 10, 640 - y, 4, 3, Color("ff9bbb", light.a))
			"beach":
				pixel(x, 480 + y / 4, 9, 2, Color(WHITE, light.a))
			"swamp":
				draw_circle(Vector2(x, y), 2, Color(MINT, light.a))
			_:
				pixel(x, y, 2, 2, light)
	if screen == "home":
		home()
		_trail()
	elif screen == "sanctuary":
		sanctuary.gallery(self)
	elif screen == "party_setup":
		social.setup(self)
	elif screen == "social":
		social.results(self)
	elif screen == "choice":
		game.extra.prompt(self)
	elif screen == "replay":
		draw_rect(bounds, Color("0c122ace"))
		label("BEST SWIPE", 180, 49, 3.6, GOLD)
		game.tricks.replay(self, Rect2(36, 83, 288, 460))
		button("results", "BACK", 180, 585, 205)
	elif screen == "modes":
		mode_picker()
	elif screen == "themes":
		themes()
	elif screen == "journal":
		journal()
	elif game:
		draw_rect(bounds, Color("09133155"))
		_arena()
		if screen == "play":
			hud()
			for plugin in game.plugins:
				if plugin.has_method("overlay"):
					plugin.overlay(self)
			social.overlay(self)
		if shake > 0:
			draw_rect(bounds, Color(CORAL, shake))
	if screen in ["paused", "over", "blades", "options"]:
		menu()
	cinema.overlay(self)


func _arena():
	var offset := Vector2(sin(clock * 152), cos(clock * 134)) * shake * 14
	camera_scale = cinema.zoom(self) if screen == "play" else 1.0
	if game.fever_left > 0 or game.specials.disco_left > 0:
		for i in 6:
			var hue := Color.from_hsv(fposmod(clock * 0.38 + i / 6.0, 1), 0.8, 1, 0.15)
			var x := i * 88 + sin(clock * 2 + i) * 85
			draw_colored_polygon(
				PackedVector2Array(
					[Vector2(i * 70, -120), Vector2(x - 118, 750), Vector2(x + 44, 750)]
				),
				hue
			)
	for ripple in ripples:
		draw_set_transform(ripple.pos, 0, Vector2(1, 0.26))
		draw_circle(
			Vector2.ZERO, 4 + (0.5 - ripple.life) * 106, Color(SKY, ripple.life * 2), false, 4
		)
	draw_set_transform(Vector2.ZERO)
	for obj in game.objects:
		var pos: Vector2 = Vector2(180, 320).lerp(obj.pos, camera_scale) + offset
		var r: float = obj.radius * camera_scale
		if game.is_hazard(obj.kind):
			draw_circle(pos, r + 3, Color(CORAL, 0.45 + 0.25 * sin(clock * 17)), false, 2)
		var flash: bool = obj.kind == "bomb" and sin(clock * 24) > 0.35
		sprite(
			obj.kind,
			pos,
			r * 2.25,
			obj.angle,
			obj.velocity.x < 0,
			Color(1, 0.57, 0.57) if flash else Color.WHITE
		)
		if obj.max_hp > 1:
			box(pos.x - r, pos.y - r - 12, r * 2, 10, INK, 2)
			pixel(pos.x - r + 2, pos.y - r - 10, (r * 2 - 4) * obj.hp / obj.max_hp, 6, MINT)
			label("SLICE X" + str(obj.hp), pos.x, pos.y + r + 8, 1.6, MINT)
	for p in particles:
		draw_set_transform(p.pos, p.spin * (0.52 - p.life))
		var fade := minf(1, p.life * 5)
		if p.side:
			var tex: Texture2D = art[p.kind]
			var half: Vector2 = tex.get_size() * Vector2(0.5, 1)
			var w: float = Round.RADII[p.kind] * 1.08
			draw_texture_rect_region(
				tex,
				Rect2(-w if p.side < 0 else 0, -w, w, 2 * w),
				Rect2(0 if p.side < 0 else half.x, 0, half.x, half.y),
				Color(WHITE, fade)
			)
		else:
			var c := Color(p.color, fade)
			pixel(-2, -4, 4, 6, c)
			pixel(-1, 2, 2, 4, c)
			pixel(2, -3, 2, 3, c)
	draw_set_transform(Vector2.ZERO)
	for n in notes:
		var alpha := clampf(n.life * 5, 0, 1)
		if alpha > 0:
			label(n.text, n.pos.x, n.pos.y, n.size, Color(n.color, alpha), 320)
	if notice_time > 0:
		box(14, 119, 332, 31, INK)
		label(notice, 180, 134, 2, GOLD, 312)
	elif (
		mode not in game.CUSTOM
		and (game.elapsed < 3 or (mode != "zen" and game.elapsed >= 8 and game.elapsed < 11))
	):
		box(28, 118, 304, 32, INK)
		label(
			(
				(
					{
						"classic": "SWIPE THROUGH DUCKS!",
						"attack": "GOLD +3S. RED -5S.",
						"zen": "NO LIVES. NO WORRIES.",
						"revenge": "SLICE GEESE. SAVE DUCKS!"
					}
					. get(mode, MODES[mode][1])
				)
				if game.elapsed < 3
				else "AVOID RED RINGS!"
			),
			180,
			134,
			2,
			WHITE,
			290
		)
	_trail()


func _trail():
	var line := PackedVector2Array()
	for p in trail:
		line.append(p[0])
	blade(line, profile.data.blade)
	if line.size() > 1:
		sanctuary.blade_fx(self, line)
