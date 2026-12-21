extends RefCounted

const EVENTS := {
	"THE DUCKS HAVE UNIONIZED": 5.0,
	"GOOSE ACTIVITY DETECTED": 3.0,
	"IT'S RAINING DUCKS": 4.0,
	"THE QUACKENING": 5.0,
	"THE GREAT MIGRATION": 5.0,
	"SOMEONE LEFT THE GATE OPEN": 4.0,
}
const POWER_TIME := {"magnet": 7.0, "slow": 5.0, "repel": 6.0, "double": 10.0}

var rng := RandomNumberGenerator.new()
var mode := "classic"
var difficulty := 0.0
var event := ""
var _events: Array = []
var _event_left := 0.0
var _until_event := 15.0
var _until_wave := 0.0
var _until_power := 7.0
var _until_boss := 30.0


func advance(dt: float, elapsed: float, score: int, boss: bool, repel: bool) -> Array:
	difficulty = clampf((elapsed - 10.0) / 105.0 + minf(score / 30000.0, 0.25), 0.0, 1.0)
	_until_wave -= dt
	_until_power -= dt
	_until_boss -= dt
	if boss:
		return []

	if event != "":
		_event_left -= dt
		if _event_left <= 0:
			event = ""
			_until_event = rng.randf_range(14.0, 18.0) - difficulty * 6.0
	elif mode != "zen" and _until_boss <= 0 and score >= 1500 and not repel:
		_until_boss = 50.0
		return ["boss"]
	elif not repel:
		_until_event -= dt
		if _until_event <= 0:
			if _events.is_empty():
				_events = EVENTS.keys()
				if mode == "zen":
					_events.erase("GOOSE ACTIVITY DETECTED")
					_events.erase("SOMEONE LEFT THE GATE OPEN")
			event = _events.pop_at(rng.randi_range(0, _events.size() - 1))
			_event_left = EVENTS[event]
			_until_wave = 0.0

	if _until_wave > 0:
		return []
	_until_wave = rng.randf_range(0.95, 1.22) * (1.0 - difficulty * 0.52)
	if event:
		return _event_wave()
	return _ordinary_wave(elapsed)


func _event_wave() -> Array:
	var regular := "goose" if mode == "revenge" else "duck"
	match event:
		"THE DUCKS HAVE UNIONIZED":
			_until_wave = 1.15
			return [regular, regular, regular, regular]
		"GOOSE ACTIVITY DETECTED":
			_until_wave = 1.4
			return ["goose", "duck", "goose"]
		"IT'S RAINING DUCKS":
			return (
				["angry", "goose", "karen", "goose", "angry"]
				if mode == "revenge"
				else ["baby", "duck", "chad", "duck", "baby"]
			)
		"THE QUACKENING":
			_until_wave *= 0.62
			return [_target(), _target()]
		"THE GREAT MIGRATION":
			_until_wave = 1.45
			return [regular, regular, regular]
		_:
			_until_wave = 1.15
			return (
				["goose", "duck", "angry", "duck", "goose"]
				if mode == "revenge"
				else ["duck", "angry", "duck", "goose", "duck"]
			)


func _ordinary_wave(elapsed: float) -> Array:
	var wave := [_target()]
	if wave[0] == "baby" and rng.randf() < 0.35:
		wave.append_array(["baby", "baby"])
	elif rng.randf() < 0.43 + difficulty * 0.32:
		wave.append(_target())
		if rng.randf() < difficulty * 0.42:
			wave.append(_target())
	if _until_power <= 0:
		_until_power = rng.randf_range(10.0, 15.0)
		var choices := POWER_TIME.keys()
		if mode in ["zen", "revenge"]:
			choices.erase("repel")
		wave.append(choices[rng.randi_range(0, choices.size() - 1)])
	elif mode != "zen" and elapsed >= 10 and rng.randf() < 0.32 + 0.42 * difficulty:
		var hazards := ["bomb", "goose"]
		if mode == "revenge":
			hazards = ["duck", "duck", "baby", "chad", "bomb"]
		elif elapsed > 18:
			hazards.append_array(["angry", "karen", "armored", "bomb", "goose"])
		wave.insert(
			rng.randi_range(0, wave.size()), hazards[rng.randi_range(0, hazards.size() - 1)]
		)
	return wave


func _target() -> String:
	var roll := rng.randf()
	if mode == "revenge":
		return _goose(roll)
	if roll < 0.018:
		return "golden"
	if roll < 0.14:
		return "baby"
	if roll < 0.3:
		return "chad"
	return "duck"


func _goose(roll: float) -> String:
	if roll < 0.06:
		return "armored"
	if roll < 0.18:
		return "karen"
	return "angry" if roll < 0.34 else "goose"
