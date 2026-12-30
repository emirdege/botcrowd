class_name Sounds
extends Node
## All sounds are calculated when the game starts: plucked strings, paper, wood. M turns them off.

const RATE := 22050
static var on := true
static var made := {}
var players: Array[AudioStreamPlayer] = []
var tune := AudioStreamPlayer.new()
var next := 0
var last := {}

func _ready() -> void:
	if made.is_empty():
		_make()
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	add_child(tune)
	tune.stream = made.tune
	tune.volume_db = -15
	tune.play()
	AudioServer.set_bus_mute(0, not on)

func play(what: String, loud := 0.0, pitch := 1.0) -> void:
	var p := players[next]
	next = (next + 1) % players.size()
	var bend := randf_range(-0.07, 0.07)   # never the same twice
	if absf(bend - last.get(what, 1.0)) < 0.02:
		bend += 0.03
	last[what] = bend
	p.stream = made[what]
	p.volume_db = loud
	p.pitch_scale = pitch * (1.0 + bend)
	p.play()

func toggle() -> void:
	on = not on
	AudioServer.set_bus_mute(0, not on)

static func _wave(data: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1, 1) * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = data.size()
	return s

## A plucked string (Karplus-Strong), mixed into `out`; it runs over the end into the beginning.
static func _pluck(out: PackedFloat32Array, at: float, hz: float, long: float, loud: float) -> void:
	var n := int(RATE / hz)
	var ring := PackedFloat32Array()
	ring.resize(n)
	for i in n:
		ring[i] = randf_range(-1, 1)
	var from := int(at * RATE)
	var count := int(long * RATE)
	for i in count:
		var k := i % n
		var v := ring[k]
		ring[k] = (v + ring[(k + 1) % n]) * 0.498
		out[(from + i) % out.size()] += v * loud * minf(1.0, (count - i) / 2000.0)

static func _noise(long: float, low: float, high: float, shape: Callable) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(long * RATE))
	var a := 0.0
	var b := 0.0
	for i in out.size():
		var k := float(i) / out.size()
		var v := randf_range(-1, 1)
		a += (v - a) * lerpf(low, high, k)
		b += (a - b) * 0.05
		out[i] = (a - b) * shape.call(k)
	return out

static func _make() -> void:
	made.swing = _wave(_noise(0.16, .25, .7, func(k: float) -> float: return sin(k * PI) * .7))
	made.jump = _wave(_noise(0.13, .15, .5, func(k: float) -> float: return sin(k * PI) * .55))
	made.land = _wave(_noise(0.11, .12, .05, func(k: float) -> float: return pow(1 - k, 3) * 1.6))
	made.step = _wave(_noise(0.05, .3, .1, func(k: float) -> float: return pow(1 - k, 3) * .5))
	made.write = _wave(_noise(1.1, .5, .7, func(k: float) -> float: return .22 * absf(sin(k * 55.0)) * (1 - k)))
	var hit := _noise(0.22, .8, .1, func(k: float) -> float: return pow(1 - k, 6) * 1.2)   # click, knock, tail
	for i in hit.size():
		var t := float(i) / RATE
		hit[i] += sin(TAU * (190.0 * t + 6.0 * (1 - exp(-t * 60)))) * exp(-t * 26) * .8 + sin(TAU * 830 * t) * exp(-t * 60) * .3
	made.hit = _wave(hit)
	var hurt := _noise(0.3, .3, .05, func(k: float) -> float: return pow(1 - k, 4))
	for i in hurt.size():
		var t := float(i) / RATE
		for f: float in [523.0, 1370.0, 2210.0]:   # a dented helmet
			hurt[i] += sin(TAU * f * t) * exp(-t * 14) * .22
	made.hurt = _wave(hurt)
	made.beat = _wave(_tones([[0, 440], [.07, 587.3], [.14, 698.5], [.21, 880]], 1.4))
	made.win = _wave(_tones([[0, 293.7], [0, 440], [.22, 349.2], [.44, 440], [.66, 587.3], [1.0, 523.3], [1.2, 587.3], [1.2, 440], [1.2, 293.7], [1.2, 146.8]], 3.6))
	made.lose = _wave(_tones([[0, 440], [.3, 349.2], [.6, 329.6], [.95, 293.7], [.95, 220], [.95, 146.8]], 3.0))
	# a slow dance in D dorian with a low string under it, 16 bars of three
	var beat := .42
	var song := PackedFloat32Array()
	song.resize(int(beat * 48 * RATE))
	var melody := [293.7, 0, 349.2, 392, 440, 0, 440, 523.3, 440, 392, 349.2, 0, 349.2, 392, 349.2, 329.6, 293.7, 329.6, 261.6, 0, 0, 293.7, 0, 0,
		440, 0, 523.3, 587.3, 523.3, 440, 493.9, 0, 392, 440, 0, 0, 349.2, 392, 440, 392, 329.6, 261.6, 293.7, 0, 0, 293.7, 0, 0]
	for i in 48:
		if melody[i] > 0:
			_pluck(song, i * beat, melody[i], 1.5, .42)
		if i % 3 == 0:
			_pluck(song, i * beat, [146.8, 146.8, 174.6, 146.8, 174.6, 146.8, 130.8, 146.8][(i / 3) % 8], 1.6, .4)
		elif i % 3 == 2:
			_pluck(song, i * beat, 220.0, .8, .13)
	made.tune = _wave(song, true)

static func _tones(list: Array, long: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(long * RATE))
	for t: Array in list:
		_pluck(out, t[0], t[1], long - t[0] - .02, .5)
	return out
