extends Node2D

const SIZE := Vector2(960, 540)
const PERIOD := 100
const COUNT := 6
const LEFT := 220.0
const RIGHT := 740.0
const ACCEL := 1.4
const BRAKE := 1.8
const SPEED := 14.0

var level: int = 0
var fault: bool = false
var phase: String = "wait"
var data: Dictionary = {}

func _ready() -> void:
	scale = get_viewport_rect().size / SIZE

func setup(index: int) -> void:
	level = index
	var warning := 76 - 4 * level
	if fault and level == 4:
		warning = 30
	var vents: Array[int] = []
	var side := -1 if randf() < 0.5 else 1
	for i in COUNT:
		if i > 0 and randf() < 0.82:
			side = -side
		vents.append(side)
	data = {
		"tick": 0, "index": 0, "x": 480.0, "vx": 0.0,
		"warning": warning, "vents": vents, "result": ""
	}
	phase = "ready"
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		if phase == "lost" or phase == "won":
			setup(level)
		elif phase == "ready":
			phase = "playing"

static func visible_side(s: Dictionary) -> int:
	if int(s.tick) % PERIOD < PERIOD - int(s.warning):
		return 0
	return s.vents[s.index]

static func step(s: Dictionary, axis: float) -> void:
	if s.result != "":
		return
	if absf(axis) > 0.3:
		s.vx = clampf(s.vx + signf(axis) * ACCEL, -SPEED, SPEED)
	else:
		s.vx = move_toward(s.vx, 0.0, BRAKE)
	s.x += s.vx
	if s.x < LEFT or s.x > RIGHT:
		s.x = clampf(s.x, LEFT, RIGHT)
		s.vx = 0.0
	s.tick += 1
	if int(s.tick) % PERIOD == 0:
		var side: int = s.vents[s.index]
		if (s.x - 480.0) * side < 90.0:
			s.result = "steam blast"
		elif s.index + 1 == COUNT:
			s.result = "won"
		else:
			s.index += 1

func _physics_process(_delta: float) -> void:
	if phase != "playing":
		return
	var axis := Input.get_axis(&"ui_left", &"ui_right")
	step(data, axis)
	if data.result != "":
		phase = "won" if data.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#19232f"))
	if data.is_empty():
		return
	draw_string(ThemeDB.fallback_font, Vector2(65, 42), "FOUNDRY   %d / %d     Left and right accelerate the trolley" % [data.index + 1, COUNT], HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
	draw_rect(Rect2(200, 130, 560, 260), Color("#293c4b"))
	var side := visible_side(data)
	if phase == "lost" or phase == "won":
		side = data.vents[data.index]
	if side != 0:
		var safe_x := 570.0 if side > 0 else 220.0
		var hot_x := 220.0 if side > 0 else 390.0
		draw_rect(Rect2(safe_x, 135, 170, 250), Color("#285f56"))
		draw_rect(Rect2(hot_x, 135, 350, 250), Color("#983e32"))
		for i in 7:
			var x := hot_x + 25.0 + 50.0 * i
			draw_line(Vector2(x, 380), Vector2(x, 180), Color("#f69a58"), 5.0)
		var left := float(PERIOD - int(data.tick) % PERIOD) / float(data.warning)
		draw_rect(Rect2(220, 103, 520.0 * left, 9), Color("#ffb269"))
		draw_string(ThemeDB.fallback_font, Vector2(335, 460), "Escape the orange vents!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(305, 460), "Watch for the vent warning", HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_line(Vector2(200, 365), Vector2(760, 365), Color("#b4c4cc"), 5.0)
	var x: float = data.x
	draw_rect(Rect2(x - 20.0, 312, 40, 38), Color("#ffdb74"))
	draw_circle(Vector2(x - 12.0, 355), 9.0, Color("#0b131f"))
	draw_circle(Vector2(x + 12.0, 355), 9.0, Color("#0b131f"))
	draw_line(Vector2(x, 299), Vector2(x + data.vx * 3.0, 299), Color.WHITE, 3.0)
	if phase != "playing":
		draw_string(ThemeDB.fallback_font, Vector2(310, 510), "%s   |   Enter to continue" % phase, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
