extends Node2D

const SIZE := Vector2(960, 540)
const CENTER := Vector2(480, 270)
const RANGE := Vector2(400, 200)
const PERIOD := 90
const COUNT := 7
const COOL := 32

var level: int = 0
var fault: bool = false
var phase: String = "wait"
var data: Dictionary = {}
var finger: Vector2 = CENTER

func _ready() -> void:
	scale = get_viewport_rect().size / SIZE

func setup(index: int) -> void:
	level = index
	var radius := 76.0 - 6.0 * level
	if fault and level == 3:
		radius *= 0.5
	var spots: Array[Vector2] = []
	var previous := CENTER
	for i in COUNT:
		var x := randf_range(155.0, 805.0)
		var y := randf_range(125.0, 415.0)
		var spot := Vector2(x, y)
		if spot.distance_to(previous) < 220.0:
			spot.x = 795.0 if previous.x < 480.0 else 165.0
		spots.append(spot)
		previous = spot
	finger = CENTER
	data = {
		"tick": 0, "index": 0, "cool": 0, "spots": spots,
		"radius": radius, "hand": CENTER, "result": ""
	}
	phase = "ready"
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		if phase == "lost" or phase == "won":
			setup(level)
		elif phase == "ready":
			phase = "playing"
	if phase != "playing":
		return
	if event is InputEventScreenTouch and event.pressed:
		finger = event.position / scale
	elif event is InputEventScreenDrag:
		finger = event.position / scale
	elif event is InputEventMouseButton and event.pressed:
		finger = event.position / scale
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		finger = event.position / scale

static func step(s: Dictionary, target: Vector2) -> void:
	if s.result != "":
		return
	s.tick += 1
	s.hand = target.clamp(CENTER - RANGE, CENTER + RANGE)
	var spot: Vector2 = s.spots[s.index]
	if s.cool < COOL:
		if spot.distance_to(s.hand) <= s.radius:
			s.cool += 1
		else:
			s.cool = maxi(0, int(s.cool) - 2)
	if int(s.tick) % PERIOD == 0:
		if s.cool < COOL:
			s.result = "spark spread"
		elif s.index + 1 == COUNT:
			s.result = "won"
		else:
			s.index += 1
			s.cool = 0

func _physics_process(_delta: float) -> void:
	if phase != "playing":
		return
	step(data, finger)
	if data.result != "":
		phase = "won" if data.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#231c32"))
	if data.is_empty():
		return
	draw_rect(Rect2(CENTER - RANGE, RANGE * 2.0), Color("#382e49"))
	for i in range(1, 8):
		var x := 80.0 + i * 100.0
		draw_line(Vector2(x, 70), Vector2(x, 470), Color("#493c59"))
	for i in range(1, 4):
		var y := 70.0 + i * 100.0
		draw_line(Vector2(80, y), Vector2(880, y), Color("#493c59"))
	var spot: Vector2 = data.spots[data.index]
	var r: float = data.radius
	var cooled: bool = data.cool >= COOL
	var color := Color("#67ddce") if cooled else Color("#ff9454")
	draw_circle(spot, r, Color(color, 0.18))
	draw_arc(spot, r, 0.0, TAU, 64, color, 3.0)
	draw_circle(spot, 10.0, color)
	draw_arc(spot, r + 7.0, -PI * 0.5, -PI * 0.5 + TAU * float(data.cool) / COOL, 64, Color("#8cf8ff"), 5.0)
	draw_circle(data.hand, 13.0, Color("#9eeaff"), false, 3.0)
	draw_circle(data.hand, 3.0, Color.WHITE)
	var left := 1.0 - float(int(data.tick) % PERIOD) / PERIOD
	draw_rect(Rect2(80, 485, 800.0 * left, 6), color)
	draw_string(ThemeDB.fallback_font, Vector2(80, 40), "SPARKS   %d / %d     Drag coolant onto each spark until the ring fills" % [data.index + 1, COUNT], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	if phase != "playing":
		draw_string(ThemeDB.fallback_font, Vector2(310, 525), "%s   |   Enter to continue" % phase, HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
