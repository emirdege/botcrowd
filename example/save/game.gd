extends Control
## A very small game for the check of survive.gd: one button, coins and levels, and six ways to keep them.
@export_enum("no_copy", "copy", "none", "settings", "random", "nowhere") var kind := "no_copy"
var coins := 0
var level := 1
var best := 0
var sound := true
var tip := 0
var shown: Label

func _ready() -> void:
	if kind == "random":
		randomize()
		tip = randi()
	var saved := _read("user://save.json")
	if saved.is_empty() and kind == "copy":
		saved = _read("user://save_copy.json")
	coins = int(saved.get("coins", 0))
	level = int(saved.get("level", 1))
	best = int(saved.get("best", 0))
	sound = _read("user://settings.json").get("sound", true) if kind == "settings" else true
	shown = Label.new()
	add_child(shown)
	var play := Button.new()
	play.text = "Play"
	play.position = Vector2(40, 200)
	play.size = Vector2(600, 600)
	play.pressed.connect(_play)
	add_child(play)
	_show()

func _play() -> void:
	if kind != "nowhere":
		coins += 7
		level += 1
	best = maxi(best, coins)
	_show()
	var all := JSON.stringify({"coins": coins, "level": level, "best": best, "end": true})
	if kind == "none":
		return
	if kind == "copy":
		_write("user://save_copy.json", all)
	_write("user://save.json", all)
	if kind == "settings":
		sound = false
		_write("user://settings.json", JSON.stringify({"sound": sound}))

func _show() -> void:
	shown.text = "Level %d, %d coins" % [level, coins]

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary else {}
