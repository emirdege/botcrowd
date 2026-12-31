extends Node2D
## Draws the tea garden. Tap the leaf to pick tea, tap a line to buy.

const Rules := preload("rules.gd")
var rules := Rules.new()

func _ready() -> void:
	var view := get_viewport_rect().size      # drawn for 720 x 1280, made to fit any window
	scale = Vector2.ONE * minf(view.x / 720.0, view.y / 1280.0)
	RenderingServer.set_default_clear_color(Color("23403a"))

func _process(delta: float) -> void:
	rules.pass_time(delta, true)
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = make_input_local(e).position
		if at.distance_to(Vector2(360, 330)) < 130:
			rules.pick()
		var line := int((at.y - 490) / 86)
		if at.y >= 490 and line < rules.buildings.size():
			rules.buy(rules.buildings[line].id)

static func short(n: float) -> String:
	for unit: Array in [[1e12, "T"], [1e9, "B"], [1e6, "M"], [1e3, "K"]]:
		if n >= unit[0]:
			return "%.1f%s" % [n / unit[0], unit[1]]
	return "%d" % n

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var light := Color("f4ecd8")
	draw_string(font, Vector2(40, 100), "%s leaves" % short(rules.coins), HORIZONTAL_ALIGNMENT_LEFT, -1, 52, light)
	draw_string(font, Vector2(40, 150), "%s each second" % short(rules.income() * (2.0 if rules.boost > 0.0 else 1.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, light)
	draw_circle(Vector2(360, 330), 130, Color("8fb339"))
	draw_line(Vector2(290, 400), Vector2(430, 260), Color("3d5a45"), 8)
	for i in rules.buildings.size():
		var b: Dictionary = rules.buildings[i]
		if not rules.visible(b.id):
			break
		var can: bool = rules.coins >= rules.price(b.id)
		draw_rect(Rect2(40, 490 + i * 86, 640, 76), Color("f4ecd8") if can else Color("6c7f78"))
		draw_string(font, Vector2(64, 540 + i * 86), "%s  x%d" % [b.id, rules.owned.get(b.id, 0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("23403a"))
		draw_string(font, Vector2(470, 540 + i * 86), short(rules.price(b.id)), HORIZONTAL_ALIGNMENT_RIGHT, 190, 32, Color("23403a"))
