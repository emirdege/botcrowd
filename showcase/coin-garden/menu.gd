extends Control

func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("2f6b4f")
	back.set_anchors_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	text("Coin Garden", Vector2(150, 220), 72, Color.WHITE)
	text("Best day: %d coins" % Save.data.best, Vector2(230, 330), 32, Color("4a8a6a"))
	button("Play", Rect2(210, 520, 300, 120)).pressed.connect(func() -> void: get_tree().change_scene_to_file("res://garden.tscn"))
	button("Shop", Rect2(210, 670, 300, 120)).pressed.connect(func() -> void: get_tree().change_scene_to_file("res://shop.tscn"))
	text("Music by a friend", Vector2(20, 1240), 24, Color("dfeee5"))

func text(words: String, at: Vector2, size_: int, color: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.position = at
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l

func button(words: String, rect: Rect2) -> Button:
	var b := Button.new()
	b.text = words
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", 40)
	add_child(b)
	return b
