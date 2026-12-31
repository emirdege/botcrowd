extends Node2D

const CENTER := Vector2(480.0, 270.0)
const COUNT := 8
const PERIOD := 1.8
const SPEED := 260.0
const ACCEL := 1000.0
const BRAKE := 850.0

var s: Dictionary = {}
var level: int = 0
var fault: bool = false

func _ready() -> void:
	if s.is_empty():
		setup(0, false)

func setup(index: int, broken: bool) -> void:
	level = index
	fault = broken
	var room: float = 68.0 - 4.0 * index
	if broken and index == 3:
		room *= 0.5
	var route: Array[Vector2] = []
	var phase: float = randf_range(-PI, PI)
	var direction: float = 1.0 if randi_range(0, 1) == 1 else -1.0
	for i in range(COUNT):
		phase += direction * randf_range(1.45, 1.85)
		var point: Vector2 = Vector2.from_angle(phase) * 150.0
		route.append(point)
		if i == 2 or i == 5:
			direction = -direction
	s = {
		"state": "ready", "reason": "", "time": 0.0,
		"clock": 0.0, "index": 0, "route": route,
		"pos": Vector2.ZERO, "velocity": Vector2.ZERO,
		"room": room
	}
	queue_redraw()

func _input(event: InputEvent) -> void:
	if s.is_empty():
		return
	if event.is_action_pressed(&"ui_accept"):
		if s.state == "ready":
			s.state = "playing"
		elif s.state == "won" or s.state == "lost":
			setup(level, fault)
		queue_redraw()

static func axis(value: float) -> float:
	if value > 0.3:
		return 1.0
	if value < -0.3:
		return -1.0
	return 0.0

static func step(q: Dictionary, control: Vector2, dt: float) -> void:
	if q.state != "playing":
		return
	var direction := Vector2(axis(control.x), axis(control.y)).normalized()
	var velocity: Vector2 = q.velocity
	var rate: float = BRAKE if direction == Vector2.ZERO else ACCEL
	velocity = velocity.move_toward(direction * SPEED, rate * dt)
	q.velocity = velocity
	q.pos += velocity * dt
	q.time += dt
	q.clock += dt
	var pos: Vector2 = q.pos
	if absf(pos.x) > 350.0 or absf(pos.y) > 225.0:
		q.state = "lost"
		q.reason = "The skater slid off the ice."
		return
	if q.clock >= PERIOD:
		var target: Vector2 = q.route[int(q.index)]
		if pos.distance_to(target) > float(q.room):
			q.state = "lost"
			q.reason = "The parcel sank before collection."
		else:
			q.index += 1
			if q.index >= COUNT:
				q.state = "won"
				q.reason = "Eight parcels rescued."
			else:
				q.clock -= PERIOD

func _physics_process(delta: float) -> void:
	if not s.is_empty() and s.state == "playing":
		var x: float = Input.get_axis(&"ui_left", &"ui_right")
		var y: float = Input.get_axis(&"ui_up", &"ui_down")
		step(s, Vector2(x, y), delta)
		queue_redraw()

func _draw() -> void:
	if s.is_empty():
		return
	draw_rect(Rect2(0, 0, 960, 540), Color("#11283d"))
	draw_rect(Rect2(130, 45, 700, 450), Color("#a9d6e3"))
	draw_rect(Rect2(130, 45, 700, 450), Color("#e4faff"), false, 4.0)
	for i in range(1, 7):
		var x: float = 130.0 + i * 100.0
		draw_line(Vector2(x, 45), Vector2(x, 495), Color("#93c7d8"), 1.0)
	for i in range(1, 5):
		var y: float = 45.0 + i * 90.0
		draw_line(Vector2(130, y), Vector2(830, y), Color("#93c7d8"), 1.0)
	var index: int = mini(int(s.index), COUNT - 1)
	var target: Vector2 = CENTER + Vector2(s.route[index])
	if index + 1 < COUNT:
		var following: Vector2 = CENTER + Vector2(s.route[index + 1])
		draw_arc(following, s.room, 0.0, TAU, 48, Color("#789faf"), 2.0)
		draw_line(target, following, Color("#789faf"), 1.0)
	draw_circle(target, s.room, Color("#5ab4b3"))
	draw_arc(target, s.room, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - float(s.clock) / PERIOD, 0.001, 1.0), 64, Color("#fff1a2"), 5.0)
	draw_rect(Rect2(target - Vector2(12, 10), Vector2(24, 20)), Color("#bd6939"))
	draw_line(target + Vector2(0, -10), target + Vector2(0, 10), Color("#ffe09a"), 3.0)
	var player: Vector2 = CENTER + Vector2(s.pos)
	var v: Vector2 = s.velocity
	draw_line(player, player + v * 0.16, Color("#2b5367"), 3.0)
	draw_circle(player, 12.0, Color("#233955"))
	draw_circle(player + Vector2(0, -4), 7.0, Color("#f7faff"))
	draw_string(ThemeDB.fallback_font, Vector2(130, 31), "ICE COURIER   %d     Parcel %d / 8     %.1f s" % [level + 1, index + 1, maxf(0.0, PERIOD - float(s.clock))], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	var message: String = "Arrow keys to skate. Be inside the gold ring when it disappears."
	if s.state == "ready":
		message = "Enter to start   |   " + message
	elif s.state != "playing":
		message = str(s.reason) + "   Enter to reset"
	draw_string(ThemeDB.fallback_font, Vector2(80, 525), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
