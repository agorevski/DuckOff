extends RefCounted

const MAX_SEGMENTS := 18000
var ghost_enabled := true
var players := 2
var scores: Array[int] = []
var day := ""
var _party_seed := 0
var _path: String
var _save := ConfigFile.new()
var _pace := PackedInt32Array()
var _cuts := PackedVector4Array()
var _times := PackedFloat32Array()
var _old_pace := PackedInt32Array()
var _old_cuts := PackedVector4Array()
var _old_times := PackedFloat32Array()
var _cut_index := 0
var _card: Texture2D
var _status := ""


func _init(path := "user://social.cfg"):
	_path = path
	if _save.load(path) == OK:
		ghost_enabled = _save.get_value("settings", "ghost", true) == true


func begin(ui) -> void:
	day = Time.get_date_string_from_system()
	_status = ""
	_card = null
	_pace = PackedInt32Array()
	_cuts = PackedVector4Array()
	_times = PackedFloat32Array()
	_old_pace = PackedInt32Array()
	_old_cuts = PackedVector4Array()
	_old_times = PackedFloat32Array()
	_cut_index = 0
	if ui.mode == "party":
		ui.game.director.rng.seed = _party_seed
		return
	if ui.mode == "daily":
		ui.game.director.rng.seed = ("showdown:" + day).hash()
		if _save.get_value("daily", "day", "") != day:
			return
	var pace = _save.get_value(ui.mode, "pace", PackedInt32Array())
	var cuts = _save.get_value(ui.mode, "cuts", PackedVector4Array())
	var times = _save.get_value(ui.mode, "times", PackedFloat32Array())
	if pace is PackedInt32Array:
		_old_pace = pace
	if cuts is PackedVector4Array and times is PackedFloat32Array and cuts.size() == times.size():
		_old_cuts = cuts
		_old_times = times


func update(ui, _dt) -> void:
	if ui.mode == "party":
		return
	var now: float = ui.game.elapsed
	# Index by simulation time so pausing and frame-rate changes don't move the ghost.
	while _pace.size() <= mini(floori(now), 36000):
		_pace.append(ui.game.score)
	while _cut_index < _old_times.size() and _old_times[_cut_index] < now - 0.18:
		_cut_index += 1
	if _times.size() >= MAX_SEGMENTS or ui.trail.size() < 2:
		return
	if not _times.is_empty() and now - _times[-1] < 0.033:
		return
	# Keep a recent section of the swipe, including short flicks between frames.
	var a: Vector2 = ui.trail[maxi(0, ui.trail.size() - 4)][0]
	var b: Vector2 = ui.trail[-1][0]
	var cut := Vector4(a.x, a.y, b.x, b.y)
	if _cuts.is_empty() or _cuts[-1] != cut or now - _times[-1] > 0.15:
		_times.append(now)
		_cuts.append(cut)


func finish(ui) -> void:
	if ui.mode == "party":
		scores.append(ui.game.score)
		return
	var saved = _save.get_value(ui.mode, "score", 0)
	var best: int = saved if saved is int else 0
	if ui.mode == "daily" and _save.get_value("daily", "day", "") != day:
		best = 0
	elif ui.mode != "daily" and ui.game.score < ui.start_best:
		return
	if ui.game.score <= best:
		return
	_pace.append(ui.game.score)
	_save.set_value(ui.mode, "day", day)
	_save.set_value(ui.mode, "score", ui.game.score)
	_save.set_value(ui.mode, "pace", _pace)
	_save.set_value(ui.mode, "times", _times)
	_save.set_value(ui.mode, "cuts", _cuts)
	_persist()


func _persist() -> void:
	if _save.save(_path) != OK:
		push_warning("Could not save ghost data")


func overlay(ui) -> void:
	var caption := ""
	if ui.mode == "party":
		caption = "PLAYER %d OF %d" % [scores.size() + 1, players]
	elif ui.mode == "daily":
		caption = day
	if ghost_enabled and not _old_pace.is_empty():
		var now: float = ui.game.elapsed
		var pace := _old_pace[mini(floori(now), _old_pace.size() - 1)]
		caption += "  GHOST %d  %+d" % [pace, ui.game.score - pace]
		for i in range(_cut_index, _old_times.size()):
			if _old_times[i] > now:
				break
			var v := _old_cuts[i]
			var tint := Color(ui.SKY, 0.5 * (1.0 - (now - _old_times[i]) / 0.18))
			ui.draw_line(Vector2(v.x, v.y), Vector2(v.z, v.w), tint, 3)
	if caption != "":
		ui.box(25, 617, 310, 21, Color(ui.INK, 0.78))
		ui.label(caption.strip_edges(), 180, 627, 1.65, ui.SKY, 300)


func _toggle_button(ui, y: int) -> void:
	ui.button("soc_ghost", "SOLO GHOST: " + ("ON" if ghost_enabled else "OFF"), 180, y, 246)


func setup(ui) -> void:
	ui.box(14, 52, 332, 538, ui.INK, 10)
	ui.label("PARTY MODE", 180, 97, 4.7, ui.GOLD)
	for i in 3:
		ui.sprite(["duck", "disco", "golden"][i], Vector2(95 + 85 * i, 178), 74)
	ui.label("HOW MANY PLAYERS?", 180, 250, 2.6, ui.WHITE)
	for i in 3:
		ui.button("soc_%d" % (i + 2), str(i + 2), 84 + i * 96, 311, 76, 48, ui.SKY)
	ui.label("PLAYER 1 STARTS ON TAP", 180, 369, 2, ui.MINT)
	ui.label("30S EACH. PASS THE PHONE!", 180, 399, 1.9, ui.WHITE)
	_toggle_button(ui, 468)
	ui.button("soc_home", "HOME", 180, 535, 246)


func action(ui, id: String) -> void:
	match id:
		"soc_2", "soc_3", "soc_4":
			players = int(id.right(1))
			scores.clear()
			_party_seed = randi()
			ui._action("start_party")
		"soc_next":
			if scores.size() < players:
				ui._action("start_party")
		"soc_again":
			ui.screen = "party_setup"
		"soc_ghost":
			ghost_enabled = not ghost_enabled
			_save.set_value("settings", "ghost", ghost_enabled)
			_persist()
		"soc_back":
			ui.screen = "over"
		"soc_home":
			ui._action("home")
		"soc_share":
			share(ui)


func _standings() -> Array[String]:
	var order := range(scores.size())
	order.sort_custom(func(a, b): return scores[a] > scores[b])
	var lines: Array[String] = []
	var rank := 1
	for i in order.size():
		var player: int = order[i]
		if i > 0 and scores[player] != scores[order[i - 1]]:
			rank = i + 1
		lines.append("%d. PLAYER %d   %d PTS" % [rank, player + 1, scores[player]])
	return lines


func results(ui) -> void:
	ui.box(10, 15, 340, 610, ui.INK, 10)
	if ui.mode == "party" and scores.size() < players:
		ui.label("PLAYER %d" % scores.size(), 180, 93, 3.4, ui.SKY)
		ui.label("%d PTS" % scores.back(), 180, 149, 5, ui.GOLD, 303)
		ui.sprite("disco", Vector2(180, 263), 121)
		ui.label("PASS TO PLAYER %d" % (scores.size() + 1), 180, 367, 2.9, ui.WHITE)
		ui.button("soc_next", "READY!", 180, 448, 260, 55, ui.MINT)
	else:
		if not _card:
			_card = ImageTexture.create_from_image(_scorecard(ui))
		ui.draw_texture_rect(_card, Rect2(20, 25, 320, 400), false)
		ui.label(_status, 180, 442, 1.65, ui.MINT, 310)
		ui.button("soc_share", "SHARE CARD", 180, 483, 262, 43, ui.GOLD)
		if ui.mode == "party":
			ui.button("soc_again", "PLAY AGAIN", 180, 539, 262)
		else:
			_toggle_button(ui, 539)
	if ui.mode == "party":
		ui.button("soc_home", "HOME", 180, 593, 262, 38)
	else:
		ui.button("soc_back", "BACK", 180, 593, 262, 38)


func _stamp(card: Image, ui, value: String, y: int, size: int, color: Color) -> void:
	var ink: Image = ui.font.raster(value).get_image()
	var scale := mini(size, floori(570.0 / ink.get_width()))
	ink.resize(ink.get_width() * scale, 7 * scale, Image.INTERPOLATE_NEAREST)
	var pos := Vector2i(320, y) - ink.get_size() / 2
	var fill := Image.create(ink.get_width(), ink.get_height(), false, Image.FORMAT_RGBA8)
	fill.fill(color)
	card.blit_rect_mask(fill, ink, Rect2i(Vector2i.ZERO, ink.get_size()), pos)


func _scorecard(ui) -> Image:
	var card: Image = ui.art[ui.THEMES[ui.profile.data.theme]].get_image()
	card.convert(Image.FORMAT_RGBA8)
	card.resize(640, 800, Image.INTERPOLATE_NEAREST)
	card.fill_rect(Rect2i(16, 240, 608, 536), ui.INK)
	card.fill_rect(Rect2i(16, 240, 608, 8), ui.GOLD)
	var duck: Image = ui.art["golden"].get_image()
	duck.convert(Image.FORMAT_RGBA8)
	duck.resize(204, 204, Image.INTERPOLATE_NEAREST)
	card.blend_rect(duck, Rect2i(0, 0, 204, 204), Vector2i(218, 19))
	_stamp(card, ui, "DUCK OFF!", 310, 11, ui.GOLD)
	_stamp(card, ui, ui.MODES[ui.mode][0], 398, 7, ui.SKY)
	if ui.mode == "party":
		var lines := _standings()
		for i in lines.size():
			var color: Color = ui.GOLD if lines[i].begins_with("1.") else ui.WHITE
			_stamp(card, ui, lines[i], 478 + i * 61, 5, color)
	else:
		_stamp(card, ui, "%d PTS" % ui.game.score, 517, 13, ui.GOLD)
		var stats := "COMBO %d   PERFECT %d" % [ui.game.best_combo, ui.game.perfects]
		_stamp(card, ui, stats, 641, 5, ui.WHITE)
	_stamp(card, ui, day, 730, 5, ui.MINT)
	return card


func share(ui) -> void:
	ui.screen = "social"
	var card := _scorecard(ui)
	_card = ImageTexture.create_from_image(card)
	var filename := "DuckOff-%s-%s.png" % [ui.mode, day]
	var path := "user://" + filename
	if not OS.has_feature("android"):
		var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		if DirAccess.dir_exists_absolute(pictures):
			path = pictures.path_join(filename)
	if card.save_png(path) != OK:
		_status = "COULD NOT SAVE CARD"
	elif OS.has_feature("android"):
		_status = "SHARE CARD" if _send(ProjectSettings.globalize_path(path)) else "SHARE FAILED"
	else:
		_status = "SAVED IN GAME DATA" if path.begins_with("user://") else "SAVED IN PICTURES"


func _send(path: String) -> bool:
	# Godot's stock Android FileProvider grants read access to this one image.
	var runtime = Engine.get_singleton("AndroidRuntime")
	var java = Engine.get_singleton("JavaClassWrapper")
	if not runtime or not java:
		return false
	var activity = runtime.getActivity()
	var provider = java.wrap("androidx.core.content.FileProvider")
	var intent = java.wrap("android.content.Intent")
	var file = java.wrap("java.io.File").File(path)
	if not activity or not provider or not intent or not file:
		return false
	var uri = provider.getUriForFile(activity, activity.getPackageName() + ".fileprovider", file)
	if java.get_exception() or not uri:
		return false
	var send = intent.Intent()
	send.setAction(intent.ACTION_SEND)
	send.setType("image/png")
	send.putExtra(intent.EXTRA_STREAM, uri)
	send.addFlags(intent.FLAG_GRANT_READ_URI_PERMISSION)
	activity.startActivity(intent.createChooser(send, "Share scorecard"))
	return not java.get_exception()
