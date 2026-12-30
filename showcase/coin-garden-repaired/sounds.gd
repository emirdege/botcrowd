extends Node
## Short plucks, made here. No sound files.

var pluck := AudioStreamWAV.new()
var players: Array[AudioStreamPlayer] = []
var next := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var bytes := PackedByteArray()
	bytes.resize(22050)
	for i in 11025:
		var t := i / 22050.0
		var wave := sin(TAU * 440.0 * t) + 0.35 * sin(TAU * 880.0 * t) * exp(-t * 18.0) + 0.2 * sin(TAU * 1760.0 * t) * exp(-t * 40.0)
		bytes.encode_s16(i * 2, int(9000.0 * wave * exp(-t * 11.0) * minf(1.0, t * 400.0)))
	pluck.format = AudioStreamWAV.FORMAT_16_BITS
	pluck.mix_rate = 22050
	pluck.data = bytes
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.stream = pluck
		p.volume_db = -8.0
		add_child(p)
		players.append(p)

## `step` walks up a scale that always sounds friendly.
func play(step: int) -> void:
	if not Save.data.sound:
		return
	var scale := [0, 2, 4, 7, 9]
	players[next].pitch_scale = pow(2.0, (scale[step % 5] + 12 * mini(step / 5, 2)) / 12.0)
	players[next].play()
	next = (next + 1) % players.size()
