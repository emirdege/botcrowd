extends Node2D

const CENTER := Vector2(480, 270)
const REACH := 230.0
const SPEED := 7.0
const LENGTH := 600

var level := 0
var fault := false
var phase := "wait"
var finger := Vector2.ZERO
var s: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	var radius := 78.0 - 5.0 * level
	if fault and level == 4:
		radius *= 0.5
	var offset := randf_range(0.0, TAU)
	var direction := 1.0 if randf() < 0.5 else -1.0
	s = {
		"tick": 0, "radius": radius, "offset": offset,
		"direction": direction, "pos": CENTER, "result": ""
	}
	s.pos = light(s, 0)
	finger = (Vector2(s.pos) - CENTER) / REACH
	phase = "ready"
	queue_redraw()

static func light(a: Dictionary, tick: int) -> Vector2:
	var t := float(a.offset) + float(a.direction) * tick * 0.018
	return CENTER + Vector2(158.0 * sin(t), 111.0 * sin(2.0 * t))

func _input(event: InputEvent) -> void:
	if phase != "playing":
		return
	if event is InputEventScreenTouch and event.pressed:
		finger = ((event.position - CENTER) / REACH).limit_length(1.0)
	elif event is InputEventScreenDrag:
		finger = ((event.position - CENTER) / REACH).limit_length(1.0)
	elif event is InputEventMouseButton and event.pressed:
		finger = ((event.position - CENTER) / REACH).limit_length(1.0)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		finger = ((event.position - CENTER) / REACH).limit_length(1.0)

func _physics_process(_delta: float) -> void:
	if phase == "wait":
		return
	if phase != "playing":
		if Input.is_action_pressed(&"ui_accept"):
			if phase == "ready":
				phase = "playing"
			else:
				prepare(level)
			queue_redraw()
		return
	step(s, finger)
	if s.result != "":
		phase = "won" if s.result == "won" else "lost"
	queue_redraw()

static func step(a: Dictionary, control: Vector2) -> void:
	if a.result != "":
		return
	a.tick += 1
	var target := CENTER + control.limit_length(1.0) * REACH
	var pos: Vector2 = a.pos
	pos = pos.move_toward(target, SPEED)
	a.pos = pos
	if pos.distance_to(light(a, int(a.tick))) > float(a.radius):
		a.result = "left the light"
	elif int(a.tick) >= LENGTH:
		a.result = "won"

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("#121427"))
	if s.is_empty():
		return
	draw_arc(CENTER, REACH, 0.0, TAU, 96, Color("#343951"), 2.0)
	var tick := int(s.tick)
	var pos := light(s, tick)
	draw_circle(pos, float(s.radius), Color("#2c626b"))
	draw_arc(pos, float(s.radius), 0.0, TAU, 64, Color("#8dedda"), 3.0)
	for i in range(1, 7):
		draw_circle(light(s, tick + 4 * i), 3.0, Color("#8dedda"))
	draw_circle(s.pos, 10.0, Color("#ffcb65"))
	draw_circle(s.pos, 3.0, Color.WHITE)
	draw_rect(Rect2(60, 509, 840, 6), Color("#343951"))
	draw_rect(Rect2(60, 509, 840.0 * tick / LENGTH, 6), Color("#8dedda"))
	var label := "Limelight   %d/6     Drag the spark inside the light     %s" % [level + 1, phase]
	if phase != "playing":
		label += "   Enter"
	draw_string(ThemeDB.fallback_font, Vector2(30, 32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
