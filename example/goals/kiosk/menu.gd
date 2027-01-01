extends Control
## Only the calls matter here: they show what open_gift() is called with.

var kiosk := preload("kiosk.gd").new()

func _on_first_gift() -> void: kiosk.open_gift(1)
func _on_second_gift() -> void: kiosk.open_gift(2)
func _on_secret_code() -> void: kiosk.coins += 50
