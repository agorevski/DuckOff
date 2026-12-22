extends Node2D

const INK := Color("101432")
const PANEL := Color("20335b")
const SKY := Color("7cfbff")
const MINT := Color("57ffc3")
const GOLD := Color("ffdf49")
const CORAL := Color("ff5776")
const WHITE := Color("fffce9")
const BLAST := [
	Color("70faff"),
	Color("ff70af"),
	Color("ff974b"),
	Color("78ff76"),
	Color("c495ff"),
	Color("59dbc4"),
	Color("ffbf52"),
	Color("ff465b"),
	Color("d9fdff")
]
const THEMES = ["pond", "koi", "beach", "tub", "swamp", "space"]
const SCENES = [
	"SUNSET POND", "KOI GARDEN", "TROPICAL TIDE", "BUBBLE BATH", "HAUNTED MARSH", "ORBITAL POND"
]
const PRICES = [0, 1000, 3500, 8000, 16000, 30000]
const MODES = {
	"rogue": ["ROGUEDUCK", "DRAFT AN UPGRADE EVERY 5 WAVES.", "wizard", GOLD],
	"chaos": ["DUCKPOCALYPSE", "TRIGGER MASSIVE CHAIN REACTIONS.", "pinata", CORAL],
	"rush": ["BOSS RUSH", "DEFEAT BOSSES BEFORE THEY ESCAPE.", "quacken", MINT],
	"dare": ["DUCK OR DARE", "BANK YOUR SCORE OR RISK DOUBLE.", "crypto", SKY],
	"echo": ["ECHO POND", "YOUR LAST SWIPES PLAY AGAIN.", "ufo", GOLD],
	"puzzle": ["THREE SWIPES", "CLEAR THE FLOCK IN THREE CUTS.", "influencer", CORAL],
	"daily": ["DAILY SHOWDOWN", "ONE SEEDED CHALLENGE PER DAY.", "ceo", MINT],
	"party": ["PARTY MODE", "PASS AND PLAY FOR 2 TO 4.", "disco", SKY],
	"classic": ["CLASSIC", "3 LIVES. AVOID GEESE AND BOMBS.", "duck", GOLD],
	"attack": ["QUACK ATTACK", "60S. GOLD +3S. HAZARDS -5S.", "golden", CORAL],
	"zen": ["ZEN POND", "NO DANGER. PLAY AS LONG AS YOU LIKE.", "baby", MINT],
	"revenge": ["GOOSE REVENGE", "SLICE GEESE. PROTECT DUCKS.", "angry", SKY]
}
const POWERS := {"magnet": "MAGNET", "repel": "REPEL", "slow": "SLOW", "double": "2X"}
const Profile = preload("res://scripts/profile.gd")
var mode := "classic"
var group := 0
var epitaph := ""
var menu_hits := {}
var sanctuary = preload("res://scripts/sanctuary.gd").new()
var social = preload("res://scripts/social.gd").new()
var cinema = preload("res://scripts/cinema.gd").new()
var tab := "daily"
var page := 0
var entries := []
var reward := 0
var backdrop := 0
var profile = Profile.new()
var font = preload("res://scripts/lettering.gd").new()
var art := {}
var game
var screen := "home"
var back_to := "home"
var clock := 0.0
var buttons := {}
var pressed := ""
var preview := 0
var record := false
var pulse := 0.0


func label(
	s: String, x: float, y: float, size: float, color := WHITE, limit := 330.0, shadow := true
):
	if s.is_empty():
		return
	var tex = font.raster(s)
	var dims := tex.get_size() * minf(size, limit / tex.get_width())
	var rect := Rect2(Vector2(x, y) - dims / 2, dims)
	if shadow:
		draw_texture_rect(
			tex,
			Rect2(rect.position + Vector2(0, maxf(1, size * 0.7)), dims),
			false,
			Color(INK, color.a)
		)
	draw_texture_rect(tex, rect, false, color)


func pixel(x, y, w, h, color):
	draw_rect(Rect2(x, y, w, h), color)


func box(x, y, w, h, color, cut := 4):
	pixel(x + cut, y, w - 2 * cut, h, color)
	pixel(x, y + cut, w, h - 2 * cut, color)


func sprite(kind, pos: Vector2, width, angle := 0.0, flip := false, tint := Color.WHITE):
	draw_set_transform(pos, angle, Vector2(-1 if flip else 1, 1))
	draw_texture_rect(art[kind], Rect2(-width / 2.0, -width / 2.0, width, width), false, tint)
	draw_set_transform(Vector2.ZERO)


func star(x, y, size, color):
	pixel(x - size, y - 1, size * 2, 2, color)
	pixel(x - 1, y - size, 2, size * 2, color)
	pixel(x - 2, y - 2, 4, 4, color)


func button(id: String, caption: String, x: float, y: float, w: float, h := 44, color := PANEL):
	buttons[id] = Rect2(x - w / 2.0, y - h / 2.0, w, h + 3)
	var down := pressed == id
	var light := color != PANEL
	var top := y - h / 2.0
	var left := x - w / 2.0
	box(left - 3, top - 3, w + 6, h + 11, INK, 7)
	box(left, top + 5, w, h, Color("dc7034") if color == GOLD else color.darkened(0.42), 5)
	if down:
		top += 4
		y += 4
	box(left, top, w, h, color, 5)
	pixel(left + 6, top, w - 12, 3, color.lightened(0.42))
	pixel(left + 3, top + 4, 3, 5, color.lightened(0.55))
	if id == "pause":
		for dx in [-6, 2]:
			pixel(x + dx, y - 7, 5, 14, WHITE)
	elif id in ["prev", "next"]:
		for i in 5:
			pixel(
				x + (1 - absi(i - 2)) * 3 * (1 if id == "next" else -1) - 2,
				y + (i - 2) * 3 - 2,
				5,
				5,
				WHITE
			)
	else:
		var primary := h >= 52
		if primary:
			for i in 5:
				pixel(left + 24 + i * 3, y - 10 + i * 2, 3, 21 - i * 4, INK)
		label(
			caption,
			x + (8 if primary else 0),
			y,
			4.0 if primary else 2.5,
			INK if light else WHITE,
			w - (60 if primary else 18),
			not light
		)


func logo(word, y, hue, shade, tilt, size):
	draw_set_transform(Vector2(180, y), tilt)
	var tex = font.raster(word)
	var dims: Vector2 = tex.get_size() * size
	var start := -dims / 2
	for depth in [10, 0]:
		for dx in [-4, 0, 4]:
			for dy in [-4, 4]:
				draw_texture_rect(tex, Rect2(start + Vector2(dx, dy + depth), dims), false, INK)
	for depth in [9, 5, 0]:
		draw_texture_rect(
			tex, Rect2(start + Vector2(0, depth), dims), false, hue if depth == 0 else shade
		)
	draw_texture_rect_region(
		tex,
		Rect2(start, Vector2(dims.x, size)),
		Rect2(0, 0, tex.get_width(), 1),
		hue.lightened(0.6)
	)
	draw_set_transform(Vector2.ZERO)


func home():
	var bob := sin(clock * 2.6)
	logo("DUCK", 83 + bob * 2, GOLD, Color("ef722e"), -0.065, 11.4)
	logo("OFF!", 169 + bob * 2, WHITE, Color("4ac4df"), -0.065, 10.7)
	for p in [
		Vector2(39, 145),
		Vector2(67, 204),
		Vector2(313, 106),
		Vector2(304, 190),
		Vector2(131, 253),
		Vector2(234, 238)
	]:
		star(p.x, p.y, 5 + sin(clock * 4 + p.x) * 2, GOLD if p.x < 180 else WHITE)
	var targets := mascots()
	for kind in targets:
		var data = targets[kind]
		var age: float = clock - menu_hits.get(kind, -2.0)
		if age < 0.48:
			var tex: Texture2D = art[kind]
			for side in [-1, 1]:
				var w: float = data[1] * 0.5
				draw_set_transform(
					data[0] + Vector2(side * age * 120, age * (680 * age - 210)), side * age * 4
				)
				draw_texture_rect_region(
					tex,
					Rect2(-w if side < 0 else 0, -w, w, w * 2),
					Rect2(
						0 if side < 0 else tex.get_width() / 2.0,
						0,
						tex.get_width() / 2.0,
						tex.get_height()
					),
					Color(WHITE, 1 - age * 2)
				)
			draw_set_transform(Vector2.ZERO)
		else:
			sprite(kind, data[0], data[1] * minf(1, (age - 0.48) * 5), data[2], kind == "goose")
	box(104, 364, 152, 28, INK)
	label(str(profile.data.earned) + " PTS", 180, 378, 2, GOLD, 137)
	button("modes", "PLAY", 180, 436, 266, 56, GOLD)
	button("blades", "BLADES", 110, 503, 126, 39)
	button("themes", "PONDS", 250, 503, 126, 39)
	button("journal", "JOURNAL", 110, 557, 126, 39, MINT)
	button("options", "SETTINGS", 250, 557, 126, 39)
	button("sanctuary", sanctuary.caption(profile), 180, 609, 266, 36, SKY)


func mascots() -> Dictionary:
	var bob := sin(clock * 2.6)
	return {
		"goose": [Vector2(265, 306 - bob * 6), 106, 0.22],
		"chad": [Vector2(88, 314 + bob * 6), 98, -0.22],
		"duck": [Vector2(174, 288 + sin(clock * 3) * 5), 146, -0.09 + bob * 0.06]
	}


func mode_picker():
	draw_rect(Rect2(-500, -500, 1360, 1640), Color("0b102770"))
	label("CHOOSE MODE", 180, 39, 3.8, GOLD)
	for i in 3:
		button(
			"group" + str(i),
			["ARCADE", "EXTRAS", "ORIGINAL"][i],
			66 + i * 114,
			91,
			103,
			37,
			MINT if group == i else PANEL
		)
	var y := 175
	for id in MODES.keys().slice(group * 4, group * 4 + 4):
		var info = MODES[id]
		var accent: Color = info[3]
		buttons[id] = Rect2(21, y - 45, 318, 92)
		box(21, y - 45, 318, 96, INK, 8)
		box(25, y - 41, 310, 84, PANEL.lightened(0.2) if pressed == id else PANEL, 6)
		pixel(28, y - 32, 3, 65, accent)
		sprite(info[2], Vector2(68, y + sin(clock * 3 + y) * 3), 64)
		label(info[0], 213, y - 21, 2.6, accent, 212)
		label(info[1], 213, y + 3, 1.5, WHITE, 217)
		label("BEST  " + str(profile.best_for(id)), 213, y + 24, 1.65, GOLD, 210)
		y += 104
	button("back", "BACK", 180, 584, 199)


func journal():
	draw_rect(Rect2(-500, -500, 1360, 1640), Color("0c122adb"))
	label(
		{"book": "DUCKOPEDIA", "daily": "DAILY MISSIONS", "achievements": "ACHIEVEMENTS"}[tab],
		180,
		55,
		3.7,
		GOLD,
		315
	)
	var tabs := ["daily", "achievements", "book"]
	for i in 3:
		button(
			tabs[i],
			["DAILY", "BADGES", "BOOK"][i],
			68 + 112 * i,
			112,
			101,
			39,
			MINT if tabs[i] == tab else PANEL
		)
	var count := maxi(1, ceili(entries.size() / 3.0))
	for i in 3:
		var idx := page * 3 + i
		if idx >= entries.size():
			break
		var entry = entries[idx]
		var y := 207 + i * 110
		box(17, y - 48, 326, 100, INK, 7)
		box(20, y - 45, 320, 94, PANEL, 5)
		var tint := MINT if entry.done else SKY
		if entry.kind in art and entry.done:
			sprite(entry.kind, Vector2(55, y), 57)
		else:
			label("?" if tab == "book" else ("%02d" % (idx + 1)), 53, y, 2.6, tint)
		label(entry.title.to_upper(), 205, y - 27, 2.1, tint, 239)
		var words: String = entry.detail.to_upper()
		var split := words.rfind(" ", 32) if words.length() > 32 else -1
		label(words.left(split) if split > 0 else words, 205, y - 6, 1.55, WHITE, 242)
		if split > 0:
			label(words.substr(split + 1), 205, y + 10, 1.55, WHITE, 242)
		label(entry.progress.to_upper(), 205, y + 31, 1.55, GOLD, 236)
	if count > 1:
		button("prev", "", 62, 515, 47, 40)
		button("next", "", 298, 515, 47, 40)
		label("%d / %d" % [page + 1, count], 180, 515, 2.3)
	else:
		label("REWARDS BANKED AUTOMATICALLY", 180, 515, 1.65, GOLD)
	button("back", "BACK", 180, 580, 207)


func themes():
	box(22, 25, 316, 92, INK, 7)
	label("PONDS", 180, 55, 3.7, GOLD)
	label(SCENES[backdrop], 180, 92, 2.4, WHITE, 274)
	button("prev", "", 40, 301, 45)
	button("next", "", 320, 301, 45)
	box(26, 420, 308, 192, INK, 7)
	label("TOTAL  %d PTS" % profile.data.earned, 180, 450, 2, GOLD)
	if profile.data.earned >= PRICES[backdrop]:
		button(
			"use_theme",
			"EQUIPPED" if profile.data.theme == backdrop else "EQUIP",
			180,
			499,
			229,
			43,
			MINT
		)
	else:
		label("UNLOCK AT %d PTS" % PRICES[backdrop], 180, 499, 2, SKY)
	button("back", "BACK", 180, 565, 229)


func heart(x, y, active):
	var body := CORAL if active else Color("49547a")
	for side in [-1, 1]:
		box(x + side * 5 - 6, y - 9, 12, 12, body, 2)
	for i in 5:
		pixel(x - 10 + 2 * i, y + 2 * i, 20 - 4 * i, 2, body)
	if active:
		pixel(x - 8, y - 6, 4, 3, WHITE)


func hud():
	box(10, 10, 139, 49, INK)
	label(str(game.score), 79, 34, 3.6 + pulse * 6, GOLD, 125)
	box(177, 12, 119, 42, INK)
	if mode in game.TIMED:
		label(
			"%02d S" % ceili(game.time_left),
			236,
			33,
			3,
			CORAL if game.time_left < 10 else WHITE,
			105
		)
	elif mode == "zen":
		label("ZEN", 236, 33, 3, MINT)
	else:
		for i in 3:
			heart(201 + 35 * i, 33, i < game.lives)
	button("pause", "", 326, 32, 40, 39)
	if game.combo > 1:
		label(str(game.combo) + " COMBO", 78, 77, 2, MINT, 132)
		label("X" + str(mini(game.combo, 5)), 165, 77, 2, GOLD, 38)
	if game.fever_left > 0:
		box(193, 63, 155, 27, INK)
		label("FEVER X3  %d" % ceili(game.fever_left), 270, 76, 1.9, GOLD, 141)
	else:
		box(198, 70, 152, 13, INK, 3)
		pixel(201, 73, 146 * (game.combo % 20) / 20.0, 7, CORAL)
	var j := 0
	for kind in game.powers:
		if game.powers[kind] <= 0:
			continue
		var x := 48 + 88 * (j % 4)
		box(x - 42, 94, 84, 25, INK)
		sprite(kind, Vector2(x - 29, 106), 20)
		label(POWERS[kind] + " " + str(ceili(game.powers[kind])), x + 9, 106, 1.45, SKY, 56)
		j += 1


func menu():
	pixel(-500, -500, 1360, 1640, Color("0a11289c"))
	box(21, 91, 318, 466, INK, 10)
	box(25, 95, 310, 458, Color("367295"), 8)
	box(28, 98, 304, 452, Color("162343"), 8)
	var title: String = {
		"paused": "PAUSED", "over": "GAME OVER", "blades": "BLADES", "options": "SETTINGS"
	}[screen]
	if screen == "over":
		if mode in game.TIMED:
			title = "TIME UP!"
		elif mode == "zen":
			title = "ZEN REPORT"
		elif mode in game.CUSTOM and game.extra.won:
			title = "VICTORY!"
	label(title, 180, 148, 4.8, GOLD, 267)
	match screen:
		"paused":
			label(MODES[mode][0], 180, 198, 2.4, MINT)
			label("20 COMBO STARTS TRIPLE FEVER", 180, 230, 1.65, GOLD, 276)
			label("CUT THE CENTER FOR PERFECTS", 180, 255, 1.6, SKY, 270)
			button("resume", "RESUME", 180, 312, 242, 52, GOLD)
			if mode == "party":
				button("finish", "END TURN", 180, 380, 242)
			else:
				button("restart", "RESTART", 180, 380, 242)
			button("options", "SETTINGS", 180, 439, 242)
			button(
				"finish" if mode == "zen" else "home",
				"END SESSION" if mode == "zen" else "HOME",
				180,
				498,
				242
			)
		"over":
			label("NEW RECORD!" if record else MODES[mode][0], 180, 193, 2, CORAL)
			label(str(game.score), 180, 236, 5, WHITE, 270)
			label(
				"BEST  %d   COMBO  %d" % [profile.best_for(mode), game.best_combo],
				180,
				282,
				2,
				GOLD,
				266
			)
			label(
				"%d PERFECT   %d NEAR MISS" % [game.perfects, game.near_misses],
				180,
				316,
				1.8,
				SKY,
				268
			)
			label(
				(
					"JOURNAL BONUS +%d" % reward
					if reward > 0
					else "TOTAL %d PTS" % profile.data.earned
				),
				180,
				353,
				1.9,
				MINT,
				270
			)
			label(epitaph, 180, 382, 1.55, WHITE, 276)
			button("restart", "RETRY", 112, 437, 124, 44, GOLD)
			button("home", "HOME", 248, 437, 124)
			if game.tricks.has_replay:
				button("replay", "REPLAY", 112, 501, 124, 42, SKY)
			button("share", "SHARE", 248 if game.tricks.has_replay else 180, 501, 124, 42, MINT)
		"options":
			for i in 2:
				var key = ["music", "sfx"][i]
				var y := 209 + i * 62
				button(key + "-", "-", 76, y, 41)
				button(key + "+", "+", 284, y, 41)
				label(
					key.to_upper() + " " + str(roundi(profile.data[key] * 100)) + "%",
					180,
					y,
					2,
					WHITE,
					148
				)
			button(
				"haptics",
				"HAPTICS  " + ("ON" if profile.data.haptics else "OFF"),
				180,
				334,
				245,
				38
			)
			label(
				"%d GAMES   %d TOP COMBO" % [profile.data.games, profile.data.combo],
				180,
				394,
				1.9,
				GOLD,
				269
			)
			label(
				"%d DUCKS   %d GEESE" % [profile.data.ducks, profile.data.geese],
				180,
				418,
				1.9,
				SKY,
				269
			)
			button("back", "BACK", 180, 493, 238)
		"blades":
			button("prev", "", 73, 254, 44)
			button("next", "", 287, 254, 44)
			var points := PackedVector2Array()
			for i in 24:
				points.append(
					Vector2(115 + i * 5.5, 288 - i * 3.1 + sin(i * 0.21 + clock * 4) * 12)
				)
			blade(points, preview)
			label(Profile.BLADES[preview], 180, 339, 2.5, BLAST[preview], 270)
			label("TOTAL  " + str(profile.data.earned) + " PTS", 180, 380, 2, WHITE, 265)
			if profile.data.earned >= Profile.COST[preview]:
				button(
					"equip",
					"EQUIPPED" if profile.data.blade == preview else "EQUIP",
					180,
					430,
					235,
					44,
					MINT
				)
			else:
				label("UNLOCK AT %d PTS" % Profile.COST[preview], 180, 430, 2, GOLD, 255)
			button("back", "BACK", 180, 495, 235)


func blade(points: PackedVector2Array, style: int):
	if points.size() < 2:
		return
	var hue: Color = BLAST[style]
	var width: float = [6, 14, 7, 9, 12, 8, 12, 7, 10][style]
	draw_polyline(points, Color(hue, 0.26), width + 6)
	draw_polyline(points, hue, width)
	draw_polyline(points, WHITE if style != 2 else Color("743d44"), width * 0.32)
	if style == 8 or (screen == "play" and game.fever_left > 0):
		for i in range(1, points.size()):
			draw_line(
				points[i - 1],
				points[i],
				Color.from_hsv(fposmod(clock * 1.5 + float(i) / points.size(), 1), 0.8, 1),
				width
			)
	var tip := points[-1]
	draw_set_transform(tip, (tip - points[-2]).angle())
	match style:
		0:
			draw_colored_polygon(
				PackedVector2Array([Vector2(-9, -3), Vector2(10, 0), Vector2(-9, 3)]), WHITE
			)
		1:
			draw_circle(Vector2.ZERO, 7, hue)
			draw_circle(Vector2.ZERO, 3, INK)
		2:
			box(-4, -7, 16, 14, Color.SILVER)
			box(1, -4, 9, 8, hue, 2)
		3:
			star(0, 0, 10, WHITE)
		4:
			box(-6, -8, 15, 17, hue, 2)
			box(2, -8, 19, 6, hue, 2)
			pixel(2, -5, 15, 1, WHITE)
		5, 8:
			box(-6, -7, 18, 14, hue, 3)
			pixel(-12, -6, 5, 12, hue)
			pixel(5, -3, 3, 3, INK)
			if style == 8:
				pixel(-6, 1, 15, 3, CORAL)
		6:
			box(-18, -6, 33, 12, hue, 4)
			for i in 3:
				pixel(-12 + i * 9, -5, 4, 6, WHITE)
		7:
			pixel(-16, -3, 19, 6, Color("efaa63"))
			box(0, -10, 12, 20, hue, 3)
			pixel(10, -13, 4, 26, CORAL)
	draw_set_transform(Vector2.ZERO)
