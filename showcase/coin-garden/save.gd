extends Node
## Coins and upgrades of the player.

var data := {"coins": 0, "best": 0, "pots": 1}

func _ready() -> void:
	if FileAccess.file_exists("user://garden.json"):
		data = JSON.parse_string(FileAccess.get_file_as_string("user://garden.json"))

func write() -> void:
	var f := FileAccess.open("user://garden.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		write()
	if what == NOTIFICATION_APPLICATION_RESUMED:
		var hello := Timer.new()
		hello.name = "Daily"
		add_child(hello)
		hello.start(1.0)
