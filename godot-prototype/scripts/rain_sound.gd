class_name RainSound
extends Node
## Rain on roofs and leaves, and thunder a moment after the lightning.
## Made by tools/make_rain_sound.py.

const LOUD := [-27.0, -19.0, -16.0]

var enabled := true
var _rain := AudioStreamPlayer.new()
var _thunder := AudioStreamPlayer.new()
var _rolls := []
var _wait := -1.0


func _ready() -> void:
	var fall: AudioStreamWAV = load("res://sound/rain.wav").duplicate()
	fall.loop_mode = AudioStreamWAV.LOOP_FORWARD
	fall.loop_end = int(fall.get_length() * fall.mix_rate)
	_rain.stream = fall
	_rain.volume_db = -50
	add_child(_rain)
	add_child(_thunder)
	for id in ["a", "b"]:
		_rolls.append(load("res://sound/thunder_%s.wav" % id))


func strike() -> void:
	_wait = randf_range(0.4, 1.3)


## `sky` as in Season, -1 for none; inside a house it is softer.
func advance(delta: float, sky: int, inside: bool) -> void:
	var on := enabled and sky >= 0
	if on and not _rain.playing:
		_rain.play()
	var want: float = LOUD[sky] - (9.0 if inside else 0.0) if on else -50.0
	_rain.volume_db = move_toward(_rain.volume_db, want, delta * 40)
	if not on and _rain.playing and _rain.volume_db <= -49:
		_rain.stop()
	if _wait > 0:
		_wait -= delta
		if _wait <= 0 and on:
			_thunder.stream = _rolls.pick_random()
			_thunder.volume_db = -13.0 - (6.0 if inside else 0.0)
			_thunder.pitch_scale = randf_range(0.85, 1.05)
			_thunder.play()
