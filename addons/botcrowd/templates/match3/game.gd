extends Node2D
## Draws the match-3 game and takes the player's taps. Tap one stone, then the one beside it.

const Rules := preload("rules.gd")
const CELL := 92.0
const ORIGIN := Vector2(38, 300)
const COLORS := [Color("e4572e"), Color("29a19c"), Color("f3a712"), Color("5b5f97"), Color("a8c686"), Color("d988b9")]
var rules := Rules.new()
var chosen := -1

func _ready() -> void:
	var view := get_viewport_rect().size      # drawn for 720 x 1280, made to fit any window
	scale = Vector2.ONE * minf(view.x / 720.0, view.y / 1280.0)
	RenderingServer.set_default_clear_color(Color("f4ecd8"))
	rules.start(0, randi())

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if rules.result != "":
		rules.start((rules.level + int(rules.result == "won")) % rules.levels.size(), randi())
	else:
		var at := Vector2i(((make_input_local(e).position - ORIGIN) / CELL).floor())
		if Rect2i(0, 0, Rules.W, Rules.H).has_point(at):
			var cell := at.y * Rules.W + at.x
			chosen = -1 if chosen >= 0 and rules.swap(chosen, cell) else cell
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := Color("2b2d42")
	draw_string(font, Vector2(38, 110), "Level %d" % (rules.level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, ink)
	draw_string(font, Vector2(38, 180), "%d of %d points" % [rules.score, rules.levels[rules.level].goal], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, ink)
	draw_string(font, Vector2(38, 235), "%d moves left" % rules.moves_left, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, ink)
	for i in rules.board.size():
		var middle := ORIGIN + Vector2(i % Rules.W + 0.5, i / Rules.W + 0.5) * CELL
		draw_rect(Rect2(middle - Vector2.ONE * (CELL * 0.5 - 2), Vector2.ONE * (CELL - 4)), Color("fffaf0") if i != chosen else Color("2b2d42"))
		var corners := PackedVector2Array()      # another shape for each colour, for people who cannot tell the colours apart
		var kind: int = rules.board[i]
		for k in (3 + kind if kind < 5 else 24):
			corners.append(middle + Vector2.UP.rotated(TAU * k / (3 + kind if kind < 5 else 24)) * CELL * 0.36)
		draw_colored_polygon(corners, COLORS[kind])
	if rules.result != "":
		draw_string(font, Vector2(38, 1110), "Done! Tap for the next level" if rules.result == "won" else "No moves left. Tap to try again", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, ink)
