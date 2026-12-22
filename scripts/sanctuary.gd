extends RefCounted

const Profile = preload("res://scripts/profile.gd")
const RANKS := [
	"HATCHLING", "POND KEEPER", "BILL BARON", "LAKE LORD", "QUACK ROYALTY", "DUCK DEITY"
]
const THRESHOLDS := [0, 2500, 12000, 40000, 90000, 180000]
const DECOR := ["LILIES", "REEDS", "LANTERNS", "FOUNTAIN", "FIREFLIES", "AURORA"]
# Round stat, best single-run target, label, visual effect (in blade order).
const TRIALS := [
	["perfects", 5, "PERFECTS", "STARDUST"],
	["ducks", 20, "DUCKS", "BUBBLES"],
	["near_misses", 3, "NEAR MISSES", "RUST"],
	["score", 5000, "POINTS", "PLASMA"],
	["best_combo", 20, "COMBO", "CONFETTI"],
	["geese", 15, "GEESE IN REVENGE", "RIPPLES"],
	["ducks", 60, "DUCKS", "CRUMBS"],
	["near_misses", 8, "NEAR MISSES", "VORTEX"],
	["perfects", 25, "PERFECTS", "PRISM"],
]
const SECRETS := {
	"MOON BILL":
	["baby", Color("9fbaff"), "3 NEAR MISSES BEFORE DUCKS OR GEESE", "I DODGED THE SUN TOO."],
	"KING CRUMB":
	["bread", Color("ffbea1"), "START WITH 7 DUCKS AND 7 PERFECTS", "I KNIGHT YOU SIR LOAF."],
	"GHOST HONK":
	["goose", Color("9effdfb0"), "REVENGE: 13 GEESE AND NO DUCKS", "BOO. I MEAN HONK."],
}
var tab := "decor"
var trial := 0


func rank(points: int) -> int:
	return THRESHOLDS.bsearch(points, false) - 1


func checkpoint(ui) -> void:
	var game = ui.game
	var data = ui.profile.data
	var blade: int = data.blade
	var goal: Array = TRIALS[blade]
	var progress: int = mini(game[goal[0]], goal[1])
	check_guests(ui)
	if (blade != 5 or game.mode == "revenge") and progress > data.mastery.get(blade, 0):
		data.mastery[blade] = progress
		ui.profile.save()


# Called on skill and hit signals so later cuts in the same swipe can't erase an invitation.
func check_guests(ui) -> void:
	var game = ui.game
	var data = ui.profile.data
	var invitations := {
		"MOON BILL": game.near_misses >= 3 and game.ducks + game.geese == 0,
		"KING CRUMB":
		(
			game.ducks >= 7
			and game.perfects == game.ducks
			and game.geese == 0
			and game.mode != "revenge"
		),
		"GHOST HONK": game.mode == "revenge" and game.geese >= 13 and game.ducks == 0,
	}
	for guest in invitations:
		if invitations[guest] and not data.guests.has(guest):
			data.guests[guest] = false
			ui.profile.save()
			if game is Object and game.has_signal("banner"):
				game.banner.emit("SANCTUARY VISITOR: " + guest)


func _visitor(data) -> String:
	for guest in SECRETS:
		if data.guests.get(guest, true) == false:
			return guest
	return ""


func caption(profile) -> String:
	return "SANCTUARY!" if _visitor(profile.data) != "" else "SANCTUARY"


func action(ui, id: String) -> void:
	var data = ui.profile.data
	match id:
		"san_welcome":
			var guest := _visitor(data)
			if not guest.is_empty():
				data.guests[guest] = true
				ui.profile.save()
		"san_decor", "san_secrets", "san_mastery":
			tab = id.trim_prefix("san_")
			trial = data.blade
		"san_next", "san_prev":
			trial = wrapi(trial + (1 if id == "san_next" else -1), 0, TRIALS.size())
		_:
			var item := id.trim_prefix("san_toggle_")
			if item in DECOR and DECOR.find(item) <= rank(data.earned):
				data.decorations[item] = not data.decorations.get(item, false)
				ui.profile.save()


func gallery(ui) -> void:
	var data = ui.profile.data
	var level := rank(data.earned)
	ui.label("DUCK SANCTUARY", 180, 27, 3.5, ui.GOLD)
	ui.box(12, 50, 336, 280, ui.INK, 10)
	ui.label("PRESTIGE %d  %s" % [level + 1, RANKS[level]], 180, 68, 2.2, ui.MINT)
	var next := "MAX RANK"
	if level + 1 < RANKS.size():
		next = "NEXT %d" % THRESHOLDS[level + 1]
	ui.label("%d PTS   %s" % [data.earned, next], 180, 88, 1.65, ui.WHITE)
	_pond(ui, data)
	var guest := _visitor(data)
	ui.box(12, 397, 336, 170, ui.INK, 8)
	if guest != "":
		ui.label("SECRET VISITOR!", 180, 362, 3.1, ui.GOLD)
		_character(ui, guest, Vector2(79, 446 + sin(ui.clock * 4) * 4), 65, false)
		ui.label(guest, 226, 432, 2.5, ui.MINT, 200)
		ui.label(SECRETS[guest][3], 226, 462, 1.8, ui.WHITE, 209)
		ui.button("san_welcome", "WELCOME HOME", 180, 526, 254, 42, ui.GOLD)
	else:
		var tabs := ["decor", "mastery", "secrets"]
		for i in tabs.size():
			var key: String = tabs[i]
			ui.button(
				"san_" + key,
				key.to_upper(),
				70 + i * 110,
				361,
				101,
				39,
				ui.SKY if tab == key else ui.PANEL
			)
		match tab:
			"decor":
				for i in DECOR.size():
					var item: String = DECOR[i]
					var color: Color = ui.MINT if data.decorations.get(item, false) else ui.PANEL
					var x := 101 + (i % 2) * 158
					var y := 427 + floori(i / 2.0) * 52
					if i <= level:
						ui.button("san_toggle_" + item, item, x, y, 147, 40, color)
					else:
						ui.label(item, x, y - 7, 1.75, ui.WHITE)
						ui.label("PRESTIGE %d" % (i + 1), x, y + 10, 1.5, ui.GOLD)
			"mastery":
				var goal: Array = TRIALS[trial]
				var best: int = data.mastery.get(trial, 0)
				ui.label(Profile.BLADES[trial], 180, 420, 2.4, ui.BLAST[trial], 300)
				ui.label("ONE RUN WITH THIS BLADE", 180, 444, 1.7, ui.WHITE)
				ui.label("%d/%d %s" % [best, goal[1], goal[2]], 180, 471, 2, ui.MINT)
				ui.button("san_prev", "PREV", 59, 523, 68, 41)
				ui.button("san_next", "NEXT", 301, 523, 68, 41)
				ui.label(goal[3], 180, 514, 2.1, ui.GOLD, 150)
				ui.label("UNLOCKED!" if best >= goal[1] else "FX LOCKED", 180, 536, 1.65, ui.WHITE)
			"secrets":
				ui.label("INVITE GUESTS IN ONE RUN", 180, 416, 1.8, ui.SKY)
				var y := 441
				for name in SECRETS:
					ui.label(name if data.guests.has(name) else "???", 180, y, 1.9, ui.GOLD)
					ui.label(SECRETS[name][2], 180, y + 17, 1.6, ui.WHITE, 308)
					y += 42
	ui.button("back", "BACK", 180, 601, 204, 42)


func _pond(ui, data) -> void:
	var t: float = ui.clock
	var decor: Dictionary = data.decorations
	ui.box(17, 104, 326, 221, Color("183665"), 7)
	for i in 5:
		ui.pixel(18, 135 + i * 37, 324, 37, Color("26b7ba", 0.18 + i * 0.09))
	if decor.get("AURORA", false):
		for i in 80:
			ui.pixel(
				20 + i * 4,
				109,
				4,
				13 + sin(i * 0.2 + t) * 8,
				Color.from_hsv(fposmod(t * 0.1 + i / 80.0, 1), 0.55, 1)
			)
	for i in 32:
		ui.pixel(33 + i * 9 + sin(t + i) * 11, 140 + (i * 57) % 176, 12, 2, Color(ui.SKY, 0.35))
	if decor.get("FOUNTAIN", false):
		for i in 26:
			var u := fposmod(i / 13.0 + t, 1)
			ui.pixel(178 + (1 if i % 2 else -1) * 43 * u, 222 - 182 * u * (1 - u), 4, 5, ui.SKY)
	for side in [-1, 1]:
		for j in 3:
			var x: int = 180 + side * (150 - j * 16)
			if decor.get("LILIES", false):
				ui.box(x - 11, 306 + (j % 2) * 7, 22, 9, Color("5ac665"))
				ui.star(x, 305 + (j % 2) * 7, 5, ui.CORAL)
			if decor.get("REEDS", false):
				ui.pixel(x, 126 + j * 5, 3, 42, Color("7eca55"))
				ui.box(x - 2, 119 + j * 5, 7, 17, Color("bf6e46"), 2)
			if decor.get("LANTERNS", false):
				ui.pixel(x - side * 55, 105, 2, 14, ui.WHITE)
				ui.box(x - side * 55 - 5, 113, 12, 14, ui.CORAL)
				ui.pixel(x - side * 55 - 1, 116, 4, 8, ui.GOLD)
	var residents := []
	for kind in data.seen:
		if kind in ui.art and kind not in ui.POWERS:
			residents.append(kind)
	for guest in SECRETS:
		if data.guests.get(guest, false):
			residents.append(guest)
	if residents.is_empty():
		ui.label("SPOT BIRDS TO FILL THE POND", 180, 210, 1.8, ui.WHITE)
	var columns := 5 if residents.size() <= 20 else 7
	for i in residents.size():
		var phase := t * 0.76 + i * 2.3
		var x := 18 + (0.5 + i % columns) * 324 / columns + sin(phase) * 8
		var y := 150 + floori(float(i) / columns) * 44 + sin(phase * 3) * 3
		ui.box(x - 16, y + 14, 32, 5, Color(ui.SKY, 0.58), 2)
		_character(ui, residents[i], Vector2(x, y), 39 if columns == 5 else 32, cos(phase) < 0)
	if decor.get("FIREFLIES", false):
		for i in 13:
			ui.star(
				37 + i * 23 + sin(t + i) * 8,
				142 + (i * 61) % 151 + cos(t + i) * 9,
				3 + sin(4 * t + i),
				ui.GOLD
			)


func _character(ui, kind: String, pos: Vector2, size: int, flip: bool) -> void:
	var angle := sin(float(ui.clock) * 3 + pos.x) * 0.08
	if kind not in SECRETS:
		ui.sprite(kind, pos, size, angle, flip)
		return
	var spec: Array = SECRETS[kind]
	ui.sprite(spec[0], pos, size, angle, flip, spec[1])
	var x := pos.x
	var y := pos.y - size * 0.4
	match kind:
		"KING CRUMB":
			ui.pixel(x - 9, y, 18, 6, ui.GOLD)
			for i in 3:
				ui.pixel(x - 9 + i * 7, y - 4, 4, 5, ui.GOLD)
			ui.pixel(x - 2, y + 1, 4, 4, ui.CORAL)
		"MOON BILL":
			ui.draw_circle(Vector2(x, y), 7, ui.GOLD)
			ui.draw_circle(Vector2(x + 3, y - 2), 6, ui.INK)
		"GHOST HONK":
			ui.draw_arc(Vector2(x, y + 6), 11, PI, TAU, 12, ui.MINT, 3)
			ui.star(x + 10, y, 4, ui.WHITE)


func blade_fx(ui, points: PackedVector2Array) -> void:
	var data = ui.profile.data
	var blade: int = data.blade
	if points.size() < 2 or data.mastery.get(blade, 0) < TRIALS[blade][1]:
		return
	for i in range(points.size() - 1, -1, -3):
		var phase := float(ui.clock) * 7 + i
		var p := points[i] + Vector2.from_angle(phase) * 11
		match blade:
			0:
				ui.star(p.x, p.y, 5, ui.WHITE)
			1:
				ui.draw_circle(p, 4, ui.SKY, false, 2)
			2:
				ui.pixel(p.x, p.y, 3, 6, Color("ef7744"))
			3:
				ui.draw_line(p, points[i], ui.MINT, 2)
			4:
				ui.pixel(p.x, p.y, 5, 5, ui.BLAST[i % 8])
			5:
				ui.draw_circle(points[i], 13 + sin(phase) * 3, ui.SKY, false, 1)
			6:
				ui.box(p.x, p.y, 6, 6, ui.GOLD, 2)
			7:
				ui.draw_arc(points[i], 14, phase, phase + PI, 9, ui.CORAL, 3)
			8:
				ui.star(p.x, p.y, 8, Color.from_hsv(fposmod(phase * 0.1, 1), 0.8, 1))
