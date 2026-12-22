extends RefCounted

const Journal = preload("res://scripts/journal.gd")
const BLADES = [
	"KATANA",
	"POOL NOODLE",
	"RUSTY SPOON",
	"LIGHTSABER",
	"GIANT FOAM FINGER",
	"DEAD FISH",
	"BAGUETTE",
	"PLUNGER",
	"RAINBOW TROUT"
]
const COST = [0, 500, 2000, 5000, 12000, 25000, 40000, 60000, 90000]
const COUNTERS = ["score", "ducks", "geese", "perfects", "near_misses"]
const DEFAULTS = {
	"best": 0,
	"bests": {},
	"ducks": 0,
	"geese": 0,
	"perfects": 0,
	"near_misses": 0,
	"games": 0,
	"combo": 0,
	"earned": 0,
	"blade": 0,
	"music": 0.45,
	"sfx": 0.85,
	"haptics": true,
	"theme": 0,
	"seen": {},
	"decorations": {"LILIES": true},
	"mastery": {},
	"guests": {},
	"achievements": {},
	"day": "",
	"daily": {},
}
var data = DEFAULTS.duplicate(true)
var path: String
var previous := {}


func _init(file := "user://pond.cfg"):
	path = file
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for key in data:
			var value = cfg.get_value("pond", key, data[key])
			if typeof(value) != typeof(data[key]):
				continue
			if (value is int or value is float) and value < 0:
				continue
			data[key] = value
	if not data.bests.has("classic"):
		data.bests.classic = data.best
	_roll_day()
	if data.blade >= COST.size() or data.earned < COST[data.blade]:
		data.blade = 0


func save():
	var cfg := ConfigFile.new()
	for key in data:
		cfg.set_value("pond", key, data[key])
	if cfg.save(path) != OK:
		push_warning("Could not save pond stats")


func start():
	_roll_day()
	previous.clear()
	data.games += 1
	save()


func record(game):
	_roll_day()
	var mode: String = game.mode if "mode" in game else "classic"
	data.bests[mode] = maxi(best_for(mode), game.score)
	data.best = maxi(data.best, game.score)
	data.combo = maxi(data.combo, game.best_combo)
	# A pause can checkpoint the same round several times, even across midnight.
	for key in COUNTERS:
		var total: int = game[key] if key in game else 0
		var delta: int = total - previous.get(key, 0)
		previous[key] = total
		data["earned" if key == "score" else key] += delta
		data.daily[key] = data.daily.get(key, 0) + delta
	Journal.award(data)
	save()


func best_for(mode: String) -> int:
	return data.bests.get(mode, 0)


func discover(kind: String) -> void:
	if kind in Journal.BOOK and not data.seen.has(kind):
		data.seen[kind] = true
		save()


func entries(tab: String) -> Array:
	if tab == "daily":
		_roll_day()
	return Journal.entries(data, tab)


func _roll_day() -> void:
	var today := Time.get_date_string_from_system()
	if data.day != today:
		data.day = today
		data.daily = {}
