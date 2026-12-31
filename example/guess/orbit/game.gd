extends Node2D

const CENTER := Vector2(480.0, 270.0)
const INNER := 65.0
const OUTER := 215.0
const RADIAL_SPEED := 155.0
const ANGULAR_SPEED := 1.15
const COUNT := 10
const SEPARATION := 1.42
const HALF_WIDTH := 0.13
const FINISH := COUNT * SEPARATION + 0.45

var s: Dictionary = {}
var level: int = 0
var fault: bool = false

func _ready() -> void:
	if s.is_empty():
		setup(0, false)

func setup(index: int, broken: bool) -> void:
	level = index
	fault = broken
	var room: float = 72.0 - 4.0 * index
	if broken and index == 3:
		room *= 0.5
	var bands: Array[bool] = []
	var outside: bool = randi_range(0, 1) == 1
	for i in range(COUNT):
		if i > 0 and (i % 3 != 0 or randf() < 0.5):
			outside = not outside
		bands.append(outside)
	s = {
		"state": "ready", "reason": "", "time": 0.0,
		"angle": 0.0, "radius": 140.0, "room": room,
		"bands": bands, "next": 0, "phase": randf_range(-PI, PI)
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

static func encounter(index: int) -> float:
	return float(index + 1) * SEPARATION

static func step(q: Dictionary, control: Vector2, dt: float) -> void:
	if q.state != "playing":
		return
	var direction: float = 0.0
	if control.y < -0.3:
		direction = 1.0
	elif control.y > 0.3:
		direction = -1.0
	q.radius += direction * RADIAL_SPEED * dt
	q.angle += ANGULAR_SPEED * dt
	q.time += dt
	if q.radius < INNER or q.radius > OUTER:
		q.state = "lost"
		q.reason = "The probe left its permitted orbit."
		return
	while int(q.next) < COUNT and float(q.angle) > encounter(q.next) + HALF_WIDTH:
		q.next += 1
	if int(q.next) < COUNT:
		var a: float = encounter(q.next)
		if absf(float(q.angle) - a) <= HALF_WIDTH:
			var outside: bool = q.bands[int(q.next)]
			var hit: bool = false
			if outside:
				hit = float(q.radius) < OUTER - float(q.room)
			else:
				hit = float(q.radius) > INNER + float(q.room)
			if hit:
				q.state = "lost"
				q.reason = "The probe struck an asteroid cluster."
				return
	if q.angle >= FINISH:
		q.state = "won"
		q.reason = "The probe cleared the asteroid belt."

func _physics_process(delta: float) -> void:
	if not s.is_empty() and s.state == "playing":
		var radial: float = Input.get_axis(&"ui_up", &"ui_down")
		step(s, Vector2(0.0, radial), delta)
		queue_redraw()

func _point(a: float, r: float) -> Vector2:
	return CENTER + Vector2.from_angle(float(s.phase) + a) * r

func _draw_band(index: int) -> void:
	var a: float = encounter(index)
	var outside: bool = s.bands[index]
	var low: float = INNER if outside else INNER + float(s.room)
	var high: float = OUTER - float(s.room) if outside else OUTER
	var polygon := PackedVector2Array()
	for j in range(9):
		var t: float = a - HALF_WIDTH + 2.0 * HALF_WIDTH * float(j) / 8.0
		polygon.append(_point(t, high))
	for j in range(9):
		var t: float = a + HALF_WIDTH - 2.0 * HALF_WIDTH * float(j) / 8.0
		polygon.append(_point(t, low))
	draw_colored_polygon(polygon, Color("#863e50"))
	var r: float = low + 6.0
	var k: int = 0
	while r < high:
		var offset: float = 0.045 if k % 2 == 0 else -0.045
		draw_circle(_point(a + offset, r), minf(7.0, high - r + 1.0), Color("#da7767"))
		r += 13.0
		k += 1
	var safe_low: float = high if outside else INNER
	var safe_high: float = OUTER if outside else low
	draw_line(_point(a, safe_low), _point(a, safe_high), Color("#5dcfb0"), 3.0)

func _draw() -> void:
	if s.is_empty():
		return
	draw_rect(Rect2(0, 0, 960, 540), Color("#0d1426"))
	draw_circle(CENTER, OUTER, Color("#17263f"))
	draw_circle(CENTER, INNER, Color("#0d1426"))
	draw_arc(CENTER, INNER, 0.0, TAU, 100, Color("#eea467"), 3.0, true)
	draw_arc(CENTER, OUTER, 0.0, TAU, 120, Color("#eea467"), 3.0, true)
	draw_circle(CENTER, 43.0, Color("#385e9b"))
	draw_arc(CENTER, 140.0, 0.0, TAU, 100, Color("#344961"), 1.0)
	for i in range(int(s.next), COUNT):
		if encounter(i) - float(s.angle) < TAU - 0.35:
			_draw_band(i)
	var probe: Vector2 = _point(s.angle, s.radius)
	var direction: Vector2 = Vector2.from_angle(float(s.phase) + float(s.angle) + PI * 0.5)
	draw_line(probe - direction * 18.0, probe, Color("#6bb9fb"), 4.0)
	draw_circle(probe, 7.0, Color("#ffffff"))
	draw_circle(probe, 3.0, Color("#57b9ff"))
	draw_string(ThemeDB.fallback_font, Vector2(22, 32), "ORBIT   %d" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_string(ThemeDB.fallback_font, Vector2(22, 61), "%d / 10 cleared" % int(s.next), HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	var message: String = "UP moves outward. DOWN moves inward. Pass through the green openings."
	if s.state == "ready":
		message = "Enter to start   |   " + message
	elif s.state != "playing":
		message = str(s.reason) + "   Enter to reset"
	draw_string(ThemeDB.fallback_font, Vector2(35, 526), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
