extends Node2D

const SIZE := Vector2(960, 540)
const PERIOD := 96
const COUNT := 6
const ARRIVAL := 64
const AIR := 54
const CLEAR_FROM := 6
const CLEAR_TO := 48
const RUNNER_X := 180.0
const FLOOR_Y := 400.0
const SPEED := 8.0

var level: int = 0
var fault: bool = false
var phase: String = "wait"
var data: Dictionary = {}

func _ready() -> void:
	scale = get_viewport_rect().size / SIZE

func setup(index: int) -> void:
	level = index
	var width := 10 + 2 * level
	if fault and level == 2:
		width = 28
	var beams: Array[bool] = []
	var first := randf() < 0.5
	for i in COUNT:
		if i % 2 == 0:
			first = randf() < 0.5
		beams.append(first if i % 2 == 0 else not first)
	data = {
		"tick": 0, "age": -1, "duck": false, "up": false,
		"width": width, "beams": beams, "result": ""
	}
	phase = "ready"
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		if phase == "lost" or phase == "won":
			setup(level)
		elif phase == "ready":
			phase = "playing"

static func step(s: Dictionary, axis: float) -> void:
	if s.result != "":
		return
	var up := axis < -0.3
	if s.age >= 0:
		s.age += 1
		if s.age >= AIR:
			s.age = -1
	if up and not s.up and s.age < 0:
		s.age = 0
	s.up = up
	s.duck = axis > 0.3 and s.age < 0
	var index := floori(float(s.tick) / PERIOD)
	var beat := int(s.tick) % PERIOD
	s.tick += 1
	if beat >= ARRIVAL and beat < ARRIVAL + int(s.width):
		if s.beams[index]:
			if s.age < CLEAR_FROM or s.age > CLEAR_TO:
				s.result = "tripped over beam"
		elif not s.duck:
			s.result = "hit overhead beam"
	if s.tick >= PERIOD * COUNT and s.result == "":
		s.result = "won"

func _physics_process(_delta: float) -> void:
	if phase != "playing":
		return
	var axis := Input.get_axis(&"ui_up", &"ui_down")
	step(data, axis)
	if data.result != "":
		phase = "won" if data.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#162337"))
	if data.is_empty():
		return
	draw_string(ThemeDB.fallback_font, Vector2(55, 45), "HURDLES     Up to jump     Down to duck", HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
	draw_rect(Rect2(0, FLOOR_Y, 960, 140), Color("#254658"))
	draw_line(Vector2(0, FLOOR_Y), Vector2(960, FLOOR_Y), Color("#82c5cf"), 4.0)
	for i in COUNT:
		var x := RUNNER_X + (i * PERIOD + ARRIVAL - int(data.tick)) * SPEED
		var width := float(data.width) * SPEED
		if x > 960.0 or x + width < 0.0:
			continue
		if data.beams[i]:
			draw_rect(Rect2(x, FLOOR_Y - 38.0, width, 38.0), Color("#ff9a5d"))
		else:
			draw_rect(Rect2(x, FLOOR_Y - 115.0, width, 70.0), Color("#e86e83"))
		var y := FLOOR_Y - 18.0 if data.beams[i] else FLOOR_Y - 78.0
		draw_line(Vector2(x, y), Vector2(x + width, y), Color("#ffe3b7"), 3.0)
	var height := 34.0 if data.duck else 78.0
	var lift := 0.0
	if data.age >= 0:
		var t := float(data.age) / AIR
		lift = 400.0 * t * (1.0 - t)
	var foot := FLOOR_Y - lift
	draw_rect(Rect2(RUNNER_X - 9.0, foot - height + 18.0, 18, height - 18.0), Color("#80e4c3"))
	draw_circle(Vector2(RUNNER_X, foot - height + 9.0), 10.0, Color("#f8dca6"))
	draw_line(Vector2(RUNNER_X, foot - 7.0), Vector2(RUNNER_X + 12.0, foot), Color("#80e4c3"), 4.0)
	draw_rect(Rect2(55, 475, 850.0 * float(data.tick) / (COUNT * PERIOD), 6), Color("#80e4c3"))
	if phase != "playing":
		draw_string(ThemeDB.fallback_font, Vector2(310, 520), "%s   |   Enter to continue" % phase, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
