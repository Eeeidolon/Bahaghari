class_name CombatSound
extends Node
## The live game's synthesised combat sounds (combat-audio.js), baked once.

const RATE := 44100
const KINDS := {"hit": [0.13, 0.43, 106.0], "heavy": [0.17, 0.51, 86.0], "finish": [0.22, 0.56, 72.0], "block": [0.15, 0.42, 0.0], "dodge": [0.18, 0.31, 0.0]}
var enabled := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for kind in KINDS:
		_streams[kind] = _bake(kind)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -5
		add_child(p)
		_players.append(p)


func play(kind: String) -> void:
	if not enabled:
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[kind]
			p.play()
			return


func _bake(kind: String) -> AudioStreamWAV:
	var duration: float = KINDS[kind][0]
	var count := int(ceil(duration * RATE))
	var low_step := 1 - exp(-TAU * 240 / RATE)
	var mid_step := 1 - exp(-TAU * 2200 / RATE)
	var state := 739
	var low := 0.0
	var mid := 0.0
	var peak := 0.0
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / RATE
		state = (state * 1664525 + 1013904223) & 0xFFFFFFFF
		var noise := state / 2147483648.0 - 1
		low += (noise - low) * low_step
		mid += (noise - mid) * mid_step
		var air := mid - low
		var v: float
		if kind == "dodge":
			v = (air + 0.34 * low) * pow(sin(PI * t / duration), 2)
		elif kind == "block":
			v = (0.62 * sin(TAU * 520 * t) + 0.29 * sin(TAU * 913 * t) + 0.12 * sin(TAU * 1460 * t)) * exp(-38 * t) + 0.53 * air * exp(-68 * t)
		else:
			var cycles: float = KINDS[kind][2] * t + 39 * (1 - exp(-25 * t)) / 25
			v = (sin(TAU * cycles) + 0.19 * sin(TAU * cycles * 1.9) + 0.54 * low) * exp(-4.2 * t / duration) + 0.66 * air * exp(-55 * t)
		v *= minf(1, minf(t / 0.004, (duration - t) / 0.028))
		samples[i] = v
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(samples[i] / peak * KINDS[kind][1] * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
