extends "res://menu.gd"

var coins: Label

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("f3e9d2")
	back.set_anchors_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	text("Shop", Vector2(290, 160), 64, Color("4a3728"))
	coins = text("%d coins" % Save.data.coins, Vector2(300, 260), 36, Color("4a3728"))
	button("x", Rect2(660, 150, 44, 44)).pressed.connect(func() -> void: get_tree().change_scene_to_file("res://menu.tscn"))
	button("Another flower pot", Rect2(60, 420, 420, 110)).pressed.connect(buy)
	button("Give coins back", Rect2(400, 440, 290, 110)).pressed.connect(refund)
	text("A pot costs 20 coins. More pots mean more flowers at once.", Vector2(60, 560), 18, Color("4a3728"))
	var about := text("Pots stay yours for ever, also after a new day begins", Vector2(60, 700), 34, Color("4a3728"))
	about.clip_text = true
	about.size = Vector2(600, 50)

func buy() -> void:
	if Save.data.coins >= 20:
		Save.data.coins -= 20
		Save.data.pots += 1
	coins.text = "%d coins" % Save.data.coins

func refund() -> void:
	if Save.data.pots > 1:
		Save.data.pots -= 1
		Save.data.coins += 20
	coins.text = "%d coins" % Save.data.coins
