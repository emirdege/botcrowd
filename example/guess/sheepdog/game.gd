extends Node2D

const CENTER := Vector2(480.0, 270.0)
const PAD := Vector2(410.0, 245.0)
const ROUND_TIME := 2.8
const COUNT := 4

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
	var radius: float = 58.0 - 4.0 * index
	if broken and index == 4:
		radius *= 0.5
	var starts: Array[Vector2] = []
	var winds: Array[Vector2] = []
	var first: float = randf_range(-PI, PI)
	for i in range(COUNT):
		var a: float = first + float(i) * 2.35 + randf_range(-0.18, 0.18)
		starts.append(Vector2.from_angle(a) * 145.0)
		winds.append(Vector2.from_angle(a + PI * 0.5) * randf_range(27.0, 36.0))
	s = {
		"state": "ready", "reason": "", "time": 0.0,
		"clock": 0.0, "round": 0, "room": radius,
		"starts": starts, "winds": winds, "sheep": starts[0],
		"dog": Vector2.ZERO, "active": false
	}
	touching = false
	finger = Vector2.ZERO
	queue_redraw()

func _input(event: InputEvent) -> void:
	if s.is_empty():
		return
	if event.is_action_pressed(&"ui_accept"):
		if s.state == "ready":
			s.state = "playing"
		elif s.state == "won" or s.state == "lost":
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

static func step(q: Dictionary, control: Vector2, dt: float, active: bool = true) -> void:
	if q.state != "playing":
		return
	q.time += dt
	q.clock += dt
	q.active = active
	q.dog = control.clamp(Vector2(-1, -1), Vector2.ONE) * PAD
	var pos: Vector2 = q.sheep
	var away: Vector2 = pos - Vector2(q.dog)
	var velocity: Vector2 = q.winds[int(q.round)]
	if active and away.length() > 0.01:
		var pressure: float = clampf((150.0 - away.length()) * 2.0, 0.0, 140.0)
		velocity += away.normalized() * pressure
	q.sheep = pos + velocity * dt
	if absf(q.sheep.x) > 400.0 or absf(q.sheep.y) > 235.0:
		q.state = "lost"
		q.reason = "A sheep escaped through the field boundary."
	elif q.clock >= ROUND_TIME:
		if q.sheep.length() > float(q.room):
			q.state = "lost"
			q.reason = "A sheep was outside the pen at the bell."
		else:
			q.round += 1
			if q.round >= COUNT:
				q.state = "won"
				q.reason = "All four sheep penned."
			else:
				q.clock -= ROUND_TIME
				q.sheep = q.starts[int(q.round)]

func _physics_process(delta: float) -> void:
	if not s.is_empty() and s.state == "playing":
		step(s, finger, delta, touching)
		queue_redraw()

func _draw() -> void:
	if s.is_empty():
		return
	draw_rect(Rect2(0, 0, 960, 540), Color("#18392e"))
	draw_rect(Rect2(80, 35, 800, 470), Color("#538854"))
	draw_rect(Rect2(80, 35, 800, 470), Color("#d6c39a"), false, 4.0)
	draw_circle(CENTER, s.room, Color("#285d41"))
	draw_arc(CENTER, s.room, 0.0, TAU, 64, Color("#ffe8aa"), 4.0, true)
	var sheep: Vector2 = CENTER + Vector2(s.sheep)
	draw_circle(sheep, 12.0, Color("#f7f2dd"))
	draw_circle(sheep + Vector2(8, -4), 5.0, Color("#394041"))
	if s.active:
		var dog: Vector2 = CENTER + Vector2(s.dog)
		draw_arc(dog, 150.0, 0.0, TAU, 64, Color(1, 1, 1, 0.18), 1.0)
		draw_line(dog, dog + Vector2(-14, -9), Color("#3a251b"), 4.0)
		draw_circle(dog, 10.0, Color("#583526"))
		draw_circle(dog + Vector2(5, -5), 6.0, Color("#eab978"))
	var current: int = mini(int(s.round), COUNT - 1)
	var breeze: Vector2 = s.winds[current]
	var origin := Vector2(140, 90)
	var tip: Vector2 = origin + breeze * 1.25
	draw_line(origin, tip, Color("#bcecff"), 3.0)
	draw_line(tip, tip - breeze.normalized().rotated(0.5) * 10.0, Color("#bcecff"), 3.0)
	draw_line(tip, tip - breeze.normalized().rotated(-0.5) * 10.0, Color("#bcecff"), 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(82, 25), "SHEEPDOG   %d     Sheep %d / 4     Bell in %.1f s" % [level + 1, current + 1, maxf(0.0, ROUND_TIME - float(s.clock))], HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var message: String = "Drag the dog behind the sheep. Keep it in the pen at the bell."
	if s.state == "ready":
		message = "Enter to start   |   " + message
	elif s.state != "playing":
		message = str(s.reason) + "   Enter to reset"
	draw_string(ThemeDB.fallback_font, Vector2(82, 530), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
