extends "res://menu.gd"
## Tap the flowers before they fade. Thirty seconds are one day.

var left := 30.0
var today := 0
var info: Label
var streak := 0

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("87c38f")
	back.set_anchors_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	var bee := Sprite2D.new()   # for later
	bee.name = "Bee"
	info = text("", Vector2(20, 40), 40, Color("1d3b2a"))
	button("II", Rect2(610, 8, 100, 100)).pressed.connect(func() -> void: get_tree().change_scene_to_file("res://menu.tscn"))
	for i in Save.data.pots:
		grow()

func grow() -> void:
	var flower := Button.new()
	flower.text = "*"
	flower.add_theme_font_size_override("font_size", 90)
	flower.size = Vector2(140, 140)
	flower.position = Vector2(randf_range(20, 560), randf_range(200, 1080))
	flower.pressed.connect(pick.bind(flower))
	add_child(flower)

func pick(flower: Button) -> void:
	flower.queue_free()
	streak += 1
	today += 1
	Save.data.coins += 1
	if streak % 25 == 0:
		$Bee.position = flower.position
	grow()

func _process(delta: float) -> void:
	left -= delta
	info.text = "%d s   %d coins" % [ceili(left), Save.data.coins]
	if left <= 0.0:
		Save.data.best = maxi(Save.data.best, today)
		get_tree().change_scene_to_file("res://menu.tscn")
