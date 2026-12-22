extends RefCounted

const PUZZLES := [
	[".....", "D.D.D", ".....", ".B.B.", "....."],
	[".D.D.", ".D.D.", ".B.B.", ".D.D.", ".D.D."],
	["D...D", ".D.D.", "B.D.B", ".D.D.", "D...D"],
	["DDBDD", "..B..", "DDDDD", "..B..", "DDBDD"],
	["D.B.D", "BD.DB", "D.B.D", ".D.D.", "D.B.D"],
	["DBDBD", "D.D.D", ".BDB.", "D.D.D", "DBDBD"],
]
const DARES := [
	[".....", ".....", "D.D.D", ".B.B.", "....."],
	[".....", "DD.DD", "..B..", ".D.D.", "....."],
	["..D..", ".DBD.", "D...D", ".DBD.", "..D.."],
	["D.B.D", ".D.D.", "B.D.B", ".D.D.", "D.B.D"],
	["DBDBD", ".D.D.", "D.B.D", ".D.D.", "DBDBD"],
]
const ECHOES := [
	[".....", "D.D.D", ".....", ".....", "....."],
	[".....", "D.D.D", ".....", ".D.D.", "....."],
	["..B..", ".....", "D...D", ".DBD.", "..D.."],
	[".D.D.", "..D..", "D.B.D", ".....", ".BDB."],
	[".D.D.", "DB..D", "..D..", ".DBD.", "....."],
	["D.B.D", "D...D", ".BDB.", ".D.D.", "D.B.D"],
]
const BOSSES := ["ceo", "boss", "quacken"]
const PERIOD := 5.0

var custom := true
var choosing := false
var done := false
var won := false
var stage := -1
var pot := 0
var swipes := 0
var _age := 0.0
var _gap := 0.0
var _cutting := false
var _path := PackedVector2Array()
var _recorded := []
var _echoes := []
var _next_echo := 0


func _position(i: int, j: int) -> Vector2:
	return Vector2(52 + i * 64, 222 + j * 76)


func _board(game, rows: Array) -> void:
	for j in rows.size():
		for i in rows[j].length():
			var cell: String = rows[j][i]
			if cell != ".":
				var kind := "duck" if cell == "D" else "bomb"
				var obj = game._spawn(kind, _position(i, j), Vector2.ZERO, 0.0)
				obj.fixed = true
				obj.radius = game.RADII[kind]


func _start(game) -> void:
	stage += 1
	_age = 0.0
	swipes = 0
	_cutting = false
	game.objects.clear()
	match game.mode:
		"puzzle":
			_board(game, PUZZLES[stage])
		"dare":
			_board(game, DARES[stage])
		"echo":
			_echoes = _recorded
			_recorded = []
			_next_echo = 0
			_board(game, ECHOES[stage])
		"rush":
			game.director.difficulty = stage * 0.5
			game._launch([BOSSES[stage]])
			game._boss.action -= 0.35 * stage
			# Give the CEO a combo to tax.
			if stage == 0:
				game._launch(["duck", "duck"])


func _end(game, success: bool, message: String) -> void:
	won = success
	done = true
	choosing = false
	if success:
		game.score += pot
	pot = 0
	game.banner.emit(message)


func tick(game, dt: float) -> void:
	if done or choosing:
		return
	if stage < 0:
		_start(game)
	if _gap > 0:
		_gap -= dt
		if _gap <= 0:
			_start(game)
		return
	_age += dt
	if game.mode == "rush":
		if game._boss.is_empty():
			_end(game, false, "BOSS ESCAPED!")
		return
	if game.mode == "echo":
		while _next_echo < _echoes.size() and _echoes[_next_echo].at <= _age:
			game.auto_swipe(_echoes[_next_echo].path)
			_next_echo += 1
			if game.finished:
				return
		if _age < PERIOD:
			return
		if _path.size() > 1:
			_record()
	var clear: bool = not game.objects.any(func(obj): return game.is_target(obj.kind))
	match game.mode:
		"echo":
			if not clear:
				_end(game, false, "FLOCK GOT AWAY!")
			elif stage + 1 == ECHOES.size():
				_end(game, true, "ECHO MASTER!")
			else:
				_start(game)
		"dare":
			if clear:
				if stage + 1 == DARES.size():
					_end(game, true, "JACKPOT BANKED!")
				else:
					choosing = true
			elif _age >= _limit():
				_end(game, false, "TIME UP! POT LOST")
		"puzzle":
			if clear and not _cutting:
				if stage + 1 == PUZZLES.size():
					_end(game, true, "ALL PUZZLES SOLVED!")
				else:
					_gap = 0.65
					game.objects.clear()
			elif not clear and swipes >= 3:
				_end(game, false, "OUT OF SWIPES!")


func _limit() -> float:
	return PERIOD - 0.4 * stage


func struck(game, obj, points: int, destroyed: bool) -> void:
	if not destroyed or done:
		return
	if game.is_hazard(obj.kind):
		if game.mode == "dare":
			_end(game, false, "BUST! POT LOST")
		elif game.mode == "puzzle":
			_end(game, false, "BOMB! PUZZLE FAILED")
		elif game.lives <= 0:
			_end(game, false, "OUT OF LIVES!")
	elif game.mode == "dare":
		# Keep unbanked cuts out of the score saved by Pause.
		game.score -= points
		pot += points
	elif game.mode == "rush" and obj.kind in BOSSES:
		if stage + 1 == BOSSES.size():
			_end(game, true, "BOSSES DEFEATED!")
		else:
			_gap = 1.0
			game.objects.clear()


func segment(game, a: Vector2, b: Vector2) -> void:
	if stage < 0 or _gap > 0:
		return
	if game.mode == "puzzle":
		_cutting = true
	elif game.mode == "echo":
		if _path.is_empty():
			_path.append(a)
		_path.append(b)


func _record() -> void:
	_recorded.append({"at": minf(_age, PERIOD), "path": _path})
	_path = PackedVector2Array()


func released(game) -> void:
	if not _path.is_empty():
		_record()
	elif _cutting:
		_cutting = false
		swipes += 1
		tick(game, 0.0)


func choose(game, index: int) -> void:
	if not choosing or index not in [0, 1]:
		return
	choosing = false
	if index == 0:
		_end(game, true, "POINTS BANKED!")
	else:
		pot *= 2
		_start(game)


func prompt(ui) -> void:
	ui.pixel(-500, -500, 1360, 1640, Color("091331ec"))
	ui.label("FLOCK %d CLEAR!" % (stage + 1), 180, 121, 2.6, ui.MINT)
	ui.label("DUCK OR DARE", 180, 168, 4.2, ui.GOLD)
	ui.sprite("crypto", Vector2(180, 245), 90)
	ui.button("pick0", "BANK %d AND FINISH" % pot, 180, 334, 290, 54, ui.MINT)
	ui.button("pick1", "RISK IT FOR %d" % (pot * 2), 180, 409, 290, 54, ui.GOLD)
	ui.label("NEXT: CLEAR ALL DUCKS IN %.1fS" % (_limit() - 0.4), 180, 486, 2, ui.SKY)
	ui.label("ONE BOMB OR TIMEOUT LOSES THE POT", 180, 518, 1.8, ui.CORAL)


func _preview(ui) -> void:
	if stage + 1 < ECHOES.size():
		var rows: Array = ECHOES[stage + 1]
		for j in rows.size():
			for i in rows[j].length():
				if rows[j][i] != ".":
					var hue: Color = ui.CORAL if rows[j][i] == "B" else ui.SKY
					ui.draw_circle(_position(i, j), 31, Color(hue, 0.8), false, 2)
		ui.label("NEXT RINGS: BLUE DUCK / RED BOMB", 180, 568, 1.75, ui.SKY)
	for echo in _echoes:
		var delay: float = echo.at - _age
		if delay >= -0.3:
			var alpha := 0.35 if delay > 0 else 1.0 + delay / 0.3
			ui.draw_polyline(echo.path, Color(ui.SKY, alpha), 3 if delay > 0 else 7)


func overlay(ui) -> void:
	if stage < 0:
		return
	var caption := ""
	var n := stage + 1
	match ui.game.mode:
		"rush":
			caption = "BOSS %d/%d   STOP THE ESCAPE!" % [n, BOSSES.size()]
		"dare":
			ui.label("CLEAR ALL DUCKS. AVOID BOMBS!", 180, 567, 1.9, ui.SKY)
			caption = "DARE %d/%d   POT %d   %.1fS" % [n, DARES.size(), pot, _limit() - _age]
		"puzzle":
			caption = "PUZZLE %d/%d   %d SWIPES   NO BOMBS" % [n, PUZZLES.size(), 3 - swipes]
		"echo":
			_preview(ui)
			caption = "CLEAR FLOCK %d/%d   %.1fS" % [n, ECHOES.size(), PERIOD - _age]
	ui.box(17, 587, 326, 35, ui.INK)
	ui.label("CLEAR!" if _gap > 0 else caption, 180, 604, 2.1, ui.GOLD, 306)
