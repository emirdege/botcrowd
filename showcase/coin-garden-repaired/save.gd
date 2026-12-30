extends Node
## Coins, pots and settings. Takes over the file that the first version of the game wrote.

var file := SaveFile.new("user://garden.json", 1, {"coins": 0, "best": 0, "pots": 1, "sound": true})
var data: Dictionary
var changed := false

func _ready() -> void:
	file.read()
	data = file.data
	data.pots = clampi(data.pots, 1, 12)
	Interruptions.save_now.connect(write)
	var clock := Timer.new()   # coins come with every tap, so not every coin is a write
	clock.timeout.connect(func() -> void:
		if changed:
			write())
	add_child(clock)
	clock.start(2.0)

func write() -> void:
	changed = false
	file.write()
