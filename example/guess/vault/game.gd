extends Node2D

const COUNT := 6
const REQUIRED := 0.48

var s: Dictionary = {}
var level: int = 0
var fault: bool = false

func _ready() -> void:
	if s.is_empty():
		setup(0, false)

func setup(index: int, broken: bool) -> void:
	level = index
	fault = broken
	var sleep_time: float = 1.64 - 0.08 * index
	if broken and index == 1:
		sleep_time *= 0.5
	var waits: Array[float] = []
	for i in range(COUNT):
		waits.append(randf_range(0.65, 1.12))
	s = {
		"state": "ready", "reason": "", "time": 0.0,
		"clock": 0.0, "pin": 0, "work": 0.0,
		"sleep_time": sleep_time, "waits": waits,
		"drilling": false, "unlocked": false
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

static func step(q: Dictionary, control: Vector2, dt: float) -> void:
	if q.state != "playing":
		return
	var wait_time: float = q.waits[int(q.pin)]
	var close_time: float = wait_time + float(q.sleep_time)
	var asleep: bool = q.clock >= wait_time and q.clock < close_time
	q.drilling = control.y > 0.5 and not bool(q.unlocked)
	q.time += dt
	if q.drilling:
		if not asleep:
			q.state = "lost"
			q.reason = "The awake guard heard the drill."
			return
		q.work = minf(REQUIRED, float(q.work) + dt)
		if q.work >= REQUIRED:
			q.unlocked = true
			q.drilling = false
	q.clock += dt
	if q.clock >= close_time:
		if not q.unlocked:
			q.state = "lost"
			q.reason = "The guard woke before the pin was drilled."
		else:
			q.pin += 1
			if q.pin >= COUNT:
				q.state = "won"
				q.reason = "The vault is open."
			else:
				q.clock -= close_time
				q.work = 0.0
				q.unlocked = false
				q.drilling = false

func _physics_process(delta: float) -> void:
	if not s.is_empty() and s.state == "playing":
		var drill: float = 1.0 if Input.is_action_pressed(&"ui_down") else 0.0
		step(s, Vector2(0.0, drill), delta)
		queue_redraw()

func _draw() -> void:
	if s.is_empty():
		return
	draw_rect(Rect2(0, 0, 960, 540), Color("#171b29"))
	draw_rect(Rect2(240, 90, 480, 350), Color("#343f54"))
	draw_rect(Rect2(254, 104, 452, 322), Color("#647589"), false, 5.0)
	draw_circle(Vector2(480, 266), 120.0, Color("#1c2639"))
	draw_arc(Vector2(480, 266), 120.0, 0.0, TAU, 80, Color("#9aa9bc"), 6.0)
	for i in range(COUNT):
		var a: float = -PI * 0.5 + TAU * float(i) / float(COUNT)
		var at: Vector2 = Vector2(480, 266) + Vector2.from_angle(a) * 85.0
		var color := Color("#78869c")
		if i < int(s.pin) or (i == int(s.pin) and s.unlocked):
			color = Color("#65e8a0")
		elif i == int(s.pin):
			color = Color("#ffd66b")
		draw_circle(at, 15.0, color)
	var index: int = mini(int(s.pin), COUNT - 1)
	var wait_time: float = s.waits[index]
	var asleep: bool = s.clock >= wait_time and s.state == "playing"
	var lamp: Color = Color("#6ee2a0") if asleep else Color("#ff645b")
	draw_circle(Vector2(775, 175), 34.0, lamp)
	var guard: String = "ASLEEP" if asleep else "AWAKE"
	draw_string(ThemeDB.fallback_font, Vector2(733, 235), guard, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, lamp)
	var span: float = wait_time + float(s.sleep_time)
	draw_rect(Rect2(180, 465, 600, 16), Color("#d85454"))
	draw_rect(Rect2(180.0 + 600.0 * wait_time / span, 465, 600.0 * float(s.sleep_time) / span, 16), Color("#53bd86"))
	var marker: float = 180.0 + 600.0 * clampf(float(s.clock) / span, 0.0, 1.0)
	draw_line(Vector2(marker, 456), Vector2(marker, 490), Color.WHITE, 4.0)
	draw_rect(Rect2(428, 258, 104, 16), Color("#465267"))
	draw_rect(Rect2(428, 258, 104.0 * float(s.work) / REQUIRED, 16), Color("#ffda78"))
	if s.drilling:
		draw_line(Vector2(480, 210), Vector2(480, 249), Color.WHITE, 6.0)
	draw_string(ThemeDB.fallback_font, Vector2(30, 38), "NIGHT VAULT   %d     Pin %d / 6" % [level + 1, index + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	var message: String = "Hold DOWN to drill while the guard sleeps. Release before the next pin."
	if s.state == "ready":
		message = "Enter to start   |   " + message
	elif s.state != "playing":
		message = str(s.reason) + "   Enter to reset"
	draw_string(ThemeDB.fallback_font, Vector2(70, 523), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
