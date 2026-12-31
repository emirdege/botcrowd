extends Node2D

const CENTER := Vector2(480.0, 270.0)
const PAD := 245.0
const FINISH := TAU * 2.0
const LIMIT := 11.5

var s: Dictionary = {}
var level: int = 0
var fault: bool = false
var finger: Vector2 = Vector2.ZERO
var touching: bool = false

func _ready() -> void:
	if s.is_empty():
		setup(0, false)

func setup(index: int, broken: bool) -> void:
	level = index
	fault = broken
	var room: float = 30.0 - 2.0 * index
	if broken and index == 2:
		room *= 0.5
	s = {
		"state": "ready", "reason": "", "time": 0.0,
		"angle": 0.0, "radius": 195.0, "room": room,
		"phase": randf_range(-PI, PI)
	}
	finger = Vector2.ZERO
	touching = false
	queue_redraw()

func _input(event: InputEvent) -> void:
	if s.is_empty():
		return
	if event.is_action_pressed(&"ui_accept"):
		if s.state == "ready":
			s.state = "playing"
		elif s.state == "lost" or s.state == "won":
			setup(level, fault)
	if event is InputEventScreenTouch:
		touching = event.pressed
		finger = (event.position - CENTER) / PAD
	elif event is InputEventScreenDrag:
		touching = true
		finger = (event.position - CENTER) / PAD
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			touching = event.pressed
			finger = (event.position - CENTER) / PAD
	elif event is InputEventMouseMotion:
		if touching:
			finger = (event.position - CENTER) / PAD

static func groove(angle: float) -> float:
	return 195.0 - 10.0 * angle

static func step(q: Dictionary, control: Vector2, dt: float) -> void:
	if q.state != "playing":
		return
	q.time += dt
	if control.length() > 0.12:
		var direction: float = float(q.phase) + float(q.angle)
		var turn: float = wrapf(control.angle() - direction, -PI, PI)
		q.angle += clampf(turn, 0.0, 1.45 * dt)
		q.angle = minf(q.angle, FINISH)
		var wanted: float = minf(control.length(), 1.0) * PAD
		q.radius = move_toward(q.radius, wanted, 245.0 * dt)
	if absf(float(q.radius) - groove(q.angle)) > float(q.room):
		q.state = "lost"
		q.reason = "The cutter scratched the brass outside the groove."
	elif q.angle >= FINISH:
		q.state = "won"
		q.reason = "Both turns engraved."
	elif q.time >= LIMIT:
		q.state = "lost"
		q.reason = "The brass cooled before the engraving was complete."

func _physics_process(delta: float) -> void:
	if not s.is_empty() and s.state == "playing":
		step(s, finger if touching else Vector2.ZERO, delta)
		queue_redraw()

func _point(a: float, r: float) -> Vector2:
	return CENTER + Vector2.from_angle(float(s.phase) + a) * r

func _draw() -> void:
	if s.is_empty():
		return
	draw_rect(Rect2(0, 0, 960, 540), Color("#18222c"))
	draw_circle(CENTER, 232.0, Color("#b57c42"))
	draw_circle(CENTER, 222.0, Color("#d5a465"))
	var path := PackedVector2Array()
	var cut := PackedVector2Array()
	for i in range(321):
		var a: float = FINISH * float(i) / 320.0
		var point: Vector2 = _point(a, groove(a))
		path.append(point)
		if a <= float(s.angle):
			cut.append(point)
	draw_polyline(path, Color("#57402e"), 2.0 * float(s.room), true)
	draw_polyline(path, Color("#a88d69"), 1.5, true)
	if cut.size() > 1:
		draw_polyline(cut, Color("#ffdb70"), 4.0, true)
	draw_circle(_point(FINISH, groove(FINISH)), 8.0, Color("#69efbe"))
	var tool: Vector2 = _point(s.angle, s.radius)
	draw_line(CENTER, tool, Color("#dfe6ed"), 2.0)
	draw_circle(tool, 8.0, Color("#ffffff"))
	draw_circle(tool, 3.0, Color("#f05546"))
	draw_string(ThemeDB.fallback_font, Vector2(20, 30), "BRASS ENGRAVER   %d" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_string(ThemeDB.fallback_font, Vector2(20, 58), "%.1f s" % maxf(0.0, LIMIT - float(s.time)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var message: String = "Drag clockwise along the spiral"
	if s.state == "ready":
		message = "Enter to start   |   " + message
	elif s.state != "playing":
		message = str(s.reason) + "   Enter to reset"
	draw_string(ThemeDB.fallback_font, Vector2(20, 525), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
