extends Node

const FX := {
	"quack": preload("res://assets/audio/quack.wav"),
	"honk": preload("res://assets/audio/honk.wav"),
	"slice": preload("res://assets/audio/slice.wav"),
	"boom": preload("res://assets/audio/boom.wav"),
	"golden": preload("res://assets/audio/golden.wav"),
	"combo": preload("res://assets/audio/combo.wav"),
	"power": preload("res://assets/audio/power.wav"),
	"over": preload("res://assets/audio/over.wav"),
	"ui": preload("res://assets/audio/ui.wav"),
	"hit": preload("res://assets/audio/hit.wav"),
	"event": preload("res://assets/audio/event.wav"),
}
const VARIATION := {"quack": 0.23, "honk": 0.13, "slice": 0.18, "hit": 0.08, "boom": 0.07}
const STEMS := [
	preload("res://assets/audio/puddle_strut.ogg"),
	preload("res://assets/audio/strut_combo.ogg"),
	preload("res://assets/audio/strut_fever.ogg"),
	preload("res://assets/audio/strut_zen.ogg"),
]
const PULSES := {
	"ui": Vector2(9, 0.2),
	"slice": Vector2(16, 0.38),
	"combo": Vector2(32, 0.6),
	"power": Vector2(55, 0.72),
	"hit": Vector2(75, 0.88),
	"boom": Vector2(130, 1.0),
}

var haptics := true
var _pulse_end := 0
var _pulse_strength := 0.0
var _layers := AudioStreamSynchronized.new()
var _mix := Vector4(1, 0, 0, 0)
var _target := _mix
var _song := AudioStreamPlayer.new()
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music := 0.65
var _sfx := 0.85
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layers.stream_count = STEMS.size()
	for i in STEMS.size():
		var track: AudioStreamOggVorbis = STEMS[i]
		track.loop = true
		_layers.set_sync_stream(i, track)
	_apply_mix()
	_song.stream = _layers
	add_child(_song)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	set_levels(_music, _sfx)
	_song.play()


func _exit_tree() -> void:
	_song.stop()
	for voice in _voices:
		voice.stop()


func react(combo: int, fever: bool, zen: bool) -> void:
	if zen:
		_target = Vector4(0, 0, 0, 1)
	elif fever:
		_target = Vector4(0.88, 1, 1, 0)
	else:
		_target = Vector4(1, clampf((combo - 1) * 0.25, 0, 1), 0, 0)


func _process(delta: float) -> void:
	if _mix == _target:
		return
	_mix = _mix.lerp(_target, 1.0 - exp(-9.0 * delta))
	if _mix.distance_squared_to(_target) < 0.000001:
		_mix = _target
	_apply_mix()


func _apply_mix() -> void:
	for i in STEMS.size():
		_layers.set_sync_stream_volume(i, linear_to_db(_mix[i]) if _mix[i] > 0 else -80.0)


func buzz(key: String) -> void:
	if not haptics or not OS.has_feature("android") or not PULSES.has(key):
		return
	var pulse: Vector2 = PULSES[key]
	var now := Time.get_ticks_msec()
	# A slice on the same swipe must not interrupt a stronger impact.
	if now < _pulse_end and pulse.y <= _pulse_strength:
		return
	_pulse_end = now + int(pulse.x)
	_pulse_strength = pulse.y
	Input.vibrate_handheld(int(pulse.x), pulse.y)


func set_levels(music: float, sfx: float) -> void:
	_music = clampf(music, 0.0, 1.0)
	_sfx = clampf(sfx, 0.0, 1.0)
	_song.volume_linear = _music * 0.34
	for voice in _voices:
		voice.volume_linear = _sfx * 0.68


func play(key: String) -> void:
	if _sfx == 0.0 or _voices.is_empty() or not FX.has(key):
		return
	# Prefer idle voices; steal the oldest only for very dense swipes.
	for i in _voices.size():
		if not _voices[_next].playing:
			break
		_next = (_next + 1) % _voices.size()
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	var spread: float = VARIATION.get(key, 0.0)
	voice.pitch_scale = 1.0 + _rng.randf_range(-spread, spread)
	voice.stream = FX[key]
	voice.play()
