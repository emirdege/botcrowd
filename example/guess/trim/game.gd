extends Node2D

const DURATION := 600
const PERIOD := 75
const PUSH := 0.19
const DAMP := 0.965
const MAX_SPEED := 5.0

var level := 0
var fault := false
var state := "wait"
var limit := 96.0
var gusts: Array[float] = []
var live: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	limit = 96.0 - 6.0 * level
	if fault and level == 4:
		limit *= 0.5
	gusts.clear()
	var direction := -1.0 if randf() < 0.5 else 1.0
	for i in 8:
		gusts.append(direction * randf_range(0.085, 0.115))
		if randf() < 0.75:
			direction = -direction
	live = {"x": 0.0, "v": 0.0, "ticks": 0, "wind": gusts[0], "tilt": 0, "result": ""}
	state = "ready"
	queue_redraw()

func start() -> void:
	state = "playing"

func step(s: Dictionary, control: Vector2) -> void:
	if s.result != "":
		return
	var tilt := 0
	if control.x < -0.3:
		tilt = -1
	elif control.x > 0.3:
		tilt = 1
	s.tilt = tilt
	s.v = clampf(float(s.v) * DAMP + tilt * PUSH + float(s.wind), -MAX_SPEED, MAX_SPEED)
	s.x += s.v
	s.ticks += 1
	if absf(float(s.x)) > limit:
		s.result = "marble rolled off"
	elif s.ticks >= DURATION:
		s.result = "won"
	else:
		s.wind = gusts[floori(float(s.ticks) / PERIOD)]

func _physics_process(_delta: float) -> void:
	if state != "playing":
		return
	var axis := Input.get_axis(&"ui_left", &"ui_right")
	step(live, Vector2(axis, 0.0))
	if live.result != "":
		state = "won" if live.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	if live.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, get_viewport_rect().size / Vector2(960, 540))
	draw_rect(Rect2(0, 0, 960, 540), Color("#142a34"))
	draw_string(ThemeDB.fallback_font, Vector2(25, 36), "TRIM    %d / 6    Left and right tilt the beam" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_rect(Rect2(25, 52, 910.0 * float(live.ticks) / DURATION, 5), Color("#73e1cf"))
	var pivot := Vector2(480, 325)
	var axis := Vector2.from_angle(float(live.tilt) * 0.13)
	var normal := Vector2(axis.y, -axis.x)
	var reach := limit * 3.5
	draw_colored_polygon(PackedVector2Array([pivot, Vector2(420, 448), Vector2(540, 448)]), Color("#527a83"))
	draw_line(pivot - axis * reach, pivot + axis * reach, Color("#e7bf80"), 12.0)
	for side: float in [-1.0, 1.0]:
		var end := pivot + axis * reach * side
		draw_circle(end, 7.0, Color("#ff765e"))
	var ball := pivot + axis * float(live.x) * 3.5 + normal * 20.0
	draw_circle(ball, 15.0, Color("#80eee2"))
	draw_circle(ball + Vector2(-4, -5), 5.0, Color.WHITE)
	draw_line(ball, ball + Vector2(float(live.v) * 23.0, 0), Color("#f9eb82"), 3.0)
	var origin := Vector2(480, 145)
	var arrow := origin + Vector2(float(live.wind) * 1050.0, 0)
	var back := -signf(float(live.wind)) * 16.0
	draw_line(origin, arrow, Color("#a9caff"), 5.0)
	draw_line(arrow, arrow + Vector2(back, -10), Color("#a9caff"), 4.0)
	draw_line(arrow, arrow + Vector2(back, 10), Color("#a9caff"), 4.0)
	draw_string(ThemeDB.fallback_font, Vector2(457, 115), "Wind", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	if live.result != "":
		draw_string(ThemeDB.fallback_font, Vector2(375, 230), str(live.result), HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
