extends Node2D

const SIZE := Vector2(960, 540)
const PERIOD := 108
const COUNT := 6
const OPEN := 15
const CLOSE := 93
const TAP_X := 480.0
const BASE_Y := 400.0

var level: int = 0
var fault: bool = false
var phase: String = "wait"
var data: Dictionary = {}

func _ready() -> void:
	scale = get_viewport_rect().size / SIZE

func setup(index: int) -> void:
	level = index
	var tolerance := 14 - level
	if fault and level == 2:
		tolerance = 6
	var orders: Array[int] = []
	for i in COUNT:
		orders.append(randi_range(32, 52))
	data = {
		"tick": 0, "index": 0, "fill": 0, "pour": false,
		"tolerance": tolerance, "orders": orders, "result": ""
	}
	phase = "ready"
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		if phase == "lost" or phase == "won":
			setup(level)
		elif phase == "ready":
			phase = "playing"

static func step(s: Dictionary, pouring: bool) -> void:
	if s.result != "":
		return
	var beat := int(s.tick) % PERIOD
	var order: int = s.orders[s.index]
	var tolerance: int = s.tolerance
	s.pour = pouring and beat >= OPEN and beat < CLOSE
	if s.pour:
		s.fill += 1
	s.tick += 1
	if s.fill > order + tolerance:
		s.result = "overflow"
		return
	if beat == CLOSE - 1 and s.fill < order - tolerance:
		s.result = "short measure"
		return
	if int(s.tick) % PERIOD == 0:
		if s.index + 1 == COUNT:
			s.result = "won"
		else:
			s.index += 1
			s.fill = 0
			s.pour = false

func _physics_process(_delta: float) -> void:
	if phase != "playing":
		return
	step(data, Input.is_action_pressed(&"ui_accept"))
	if data.result != "":
		phase = "won" if data.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#153b40"))
	if data.is_empty():
		return
	draw_string(ThemeDB.fallback_font, Vector2(55, 40), "LEMONADE   %d / %d     Hold Space to fill each cup into the green band" % [data.index + 1, COUNT], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_rect(Rect2(0, 405, 960, 45), Color("#24545a"))
	for i in 13:
		var roller_x := float(i * 80) - fposmod(float(data.tick) * 4.0, 80.0)
		draw_circle(Vector2(roller_x, 428), 15.0, Color("#387078"))
	draw_rect(Rect2(400, 65, 160, 52), Color("#94b9b0"))
	draw_rect(Rect2(465, 115, 30, 40), Color("#d6ebd3"))
	var beat := int(data.tick) % PERIOD
	var x := TAP_X
	if beat < OPEN:
		x += float(OPEN - beat) * 24.0
	elif beat >= CLOSE:
		x -= float(beat - CLOSE) * 24.0
	var order: int = data.orders[data.index]
	var tolerance: int = data.tolerance
	var low := BASE_Y - float(order - tolerance) * 3.0
	var high := BASE_Y - float(order + tolerance) * 3.0
	var surface := BASE_Y - float(data.fill) * 3.0
	draw_rect(Rect2(x - 86.0, 172, 172, 228), Color("#326269"))
	draw_rect(Rect2(x - 83.0, surface, 166, BASE_Y - surface), Color("#efd957"))
	draw_rect(Rect2(x - 98.0, high, 196, low - high), Color(0.3, 1.0, 0.6, 0.26))
	draw_line(Vector2(x - 98.0, high), Vector2(x + 98.0, high), Color("#81ffc1"), 3.0)
	draw_line(Vector2(x - 98.0, low), Vector2(x + 98.0, low), Color("#81ffc1"), 3.0)
	draw_line(Vector2(x - 86.0, 172), Vector2(x - 86.0, BASE_Y), Color("#d9eff0"), 4.0)
	draw_line(Vector2(x + 86.0, 172), Vector2(x + 86.0, BASE_Y), Color("#d9eff0"), 4.0)
	draw_line(Vector2(x - 86.0, BASE_Y), Vector2(x + 86.0, BASE_Y), Color("#d9eff0"), 4.0)
	if data.pour and phase == "playing":
		draw_line(Vector2(TAP_X, 155), Vector2(TAP_X, surface), Color("#fff18c"), 10.0)
	var left := clampf(float(CLOSE - beat) / (CLOSE - OPEN), 0.0, 1.0)
	draw_rect(Rect2(310, 469, 340.0 * left, 8), Color("#9ae7c4"))
	if phase != "playing":
		draw_string(ThemeDB.fallback_font, Vector2(310, 520), "%s   |   Enter to continue" % phase, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
