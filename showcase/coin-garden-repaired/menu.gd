extends GameScreen

var sun_at := Vector2.ZERO
var title: Label
var sound: Button

func build() -> void:
	space(70)
	title = label("Coin\nGarden", 132, Art.CREAM, true)
	title.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED   # a name stays a name
	title.add_theme_constant_override("line_spacing", -44)
	label("Best day: %d coins" % Save.data.best, 34, Art.CREAM)
	space()
	button("Play", go.bind("res://garden.tscn"), Art.RED, Art.CREAM, 140)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	column.add_child(row)
	var shop := button("Shop", go.bind("res://shop.tscn"), Art.YELLOW, Art.DARK, 118, row)
	shop.size_flags_horizontal = SIZE_EXPAND_FILL
	sound = button("Sound on" if Save.data.sound else "Sound off", _switch, Art.CREAM, Art.DARK, 118, row)
	sound.size_flags_horizontal = SIZE_EXPAND_FILL
	Interruptions.leave_asked.connect(ask, CONNECT_ONE_SHOT)

func _switch() -> void:
	Save.data.sound = not Save.data.sound
	sound.text = "Sound on" if Save.data.sound else "Sound off"
	Save.write()

func ask() -> void:
	var veil: Control
	var stay := func() -> void:
		veil.queue_free()
		Interruptions.leave_asked.connect(ask, CONNECT_ONE_SHOT)
	veil = over(func(c: VBoxContainer) -> void:
		label("Leave the garden?", 52, Art.DARK, true, c)
		label("Your coins are saved.", 34, Art.DARK, false, c)
		button("Stay", stay, Art.RED, Art.CREAM, 118, c)
		button("Leave", func() -> void: Interruptions.leave(), Art.YELLOW, Art.DARK, 100, c))
	Interruptions.back_steps.append(stay)

func paint() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Art.SKY)
	var heart := title.get_global_rect().get_center() + Vector2(0, 26)
	Art.sun(self, heart, 480)
	Art.hill(self, size, size.y - 470, 70, 0.2, Art.GRASS)
	for i in 9:
		var x := size.x * (i + 0.5) / 9.0
		var up := 26.0 * sin(i * 2.4) + 70 * sin(x / 720.0 * PI + 0.2)
		var open := clampf(time * 2.0 - i * 0.12, 0, 1)
		Art.flower(self, Vector2(x, size.y - 500 - up), 58 + 10 * sin(i * 1.7), i, ease(open, 0.3), 0.12 * sin(time * 1.3 + i))
	Art.hill(self, size, size.y - 400, 40, 1.9, Art.LEAF)
