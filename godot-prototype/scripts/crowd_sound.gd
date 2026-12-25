class_name CrowdSound
extends Node
## What the villagers sound like: a murmur all through the fight, with claps,
## cheers and gasps over it. Made by tools/make_crowd_sound.py.

const LOUD := {"clap": -16.0, "ooh": -13.5, "cheer": -10.0, "roar": -7.5}
const RANK := {"clap": 1, "ooh": 1, "cheer": 2, "roar": 3}
const HUSH := -15.0 ## the murmur when nothing is happening
const STIR := 5.0 ## how much louder it grows after a good exchange

var enabled := true
var drums := -80.0 ## how loud somebody drums along, for the harvest and its last fight
var calls: Array = [] ## what was played since the fight began, for the tests
var clock := 0.0
var _heat := 0.0
var _streams := {}
var _murmur := AudioStreamPlayer.new()
var _drums := AudioStreamPlayer.new()
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {} ## when each kind was last heard
var _waiting: Array = [] ## the crowd answers a moment after the blow


func _ready() -> void:
	for id in ["clap_a", "clap_b", "cheer_a", "cheer_b", "roar", "ooh"]:
		_streams[id] = load("res://sound/crowd_%s.wav" % id)
	var hum: AudioStreamWAV = load("res://sound/crowd_murmur.wav").duplicate()
	hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum.loop_end = int(hum.get_length() * hum.mix_rate)
	_murmur.stream = hum
	_murmur.volume_db = HUSH
	add_child(_murmur)
	var beat: AudioStreamWAV = load("res://sound/drums.wav").duplicate()
	beat.loop_mode = AudioStreamWAV.LOOP_FORWARD
	beat.loop_end = int(beat.get_length() * beat.mix_rate)
	_drums.stream = beat
	_drums.volume_db = -60
	add_child(_drums)
	for i in 3:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)


## A new fight: the last one's cheering dies down.
func clear() -> void:
	_waiting.clear()
	_last.clear()
	calls.clear()
	_heat = 0
	for p in _voices:
		p.stop()


func react(kind: String) -> void:
	# Nobody claps over a cheer, and the same sound does not trip over itself.
	for other in _last:
		var since: float = clock - _last[other]
		var room: float = {"clap": 1.1, "ooh": 2.6, "cheer": 1.5, "roar": 9.0}[other]
		if since < room and RANK[other] >= RANK[kind]:
			return
	_last[kind] = clock
	_waiting.append({"kind": kind, "at": clock + (0.05 if kind == "ooh" else 0.13)})


func advance(delta: float) -> void:
	clock += delta
	_heat = maxf(0, _heat - delta * 0.28)
	if enabled and not _murmur.playing:
		_murmur.play()
	if enabled and drums > -60 and not _drums.playing:
		_drums.volume_db = drums
		_drums.play()
	elif drums <= -60 and _drums.playing:
		_drums.stop()
	_murmur.volume_db = lerpf(_murmur.volume_db, HUSH + STIR * _heat, 1.0 - exp(-delta * 4.0))
	while _waiting and _waiting[0].at <= clock:
		_speak(_waiting.pop_front().kind)


func _speak(kind: String) -> void:
	calls.append([clock, kind])
	_heat = minf(1, _heat + {"clap": 0.3, "ooh": 0.35, "cheer": 0.7, "roar": 1.0}[kind])
	if not enabled:
		return
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = _streams[kind if _streams.has(kind) else kind + ["_a", "_b"].pick_random()]
	p.volume_db = LOUD[kind] + randf_range(-1.5, 0.5)
	p.pitch_scale = 1.0 if kind == "roar" else randf_range(0.95, 1.06)
	p.play()


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		_murmur.stop()
		_drums.stop()
		for p in _voices:
			p.stop()
