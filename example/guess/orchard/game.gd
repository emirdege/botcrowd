extends Node2D

const PERIOD := 84
const COUNT := 7
const SPEED := 9.0
const CENTER := 480.0
const REACH := 400.0

var level := 0
var fault := false
var phase := "wait"
var finger := 0.0
var s: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	var width := 88.0 - 6.0 * level
	if fault and level == 2:
		width *= 0.5
	var drops: Array[Vector2] = []
	var side := 1.0 if randf() < 0.5 else -1.0
	for i in COUNT:
		var landing := CENTER + side * randf_range(105.0, 285.0)
		var drift := randf_range(-85.0, 85.0)
		drops.append(Vector2(landing - drift, drift))
		side = -side
	s = {
		"tick": 0, "caught": 0, "x": CENTER,
		"width": width, "drops": drops, "result": ""
	}
	finger = 0.0
	phase = "ready"
	queue_redraw()

func _input(event: InputEvent) -> void:
	if phase != "playing":
		return
	if event is InputEventScreenDrag:
		finger = clampf((event.position.x - CENTER) / REACH, -1.0, 1.0)
	elif event is InputEventScreenTouch and event.pressed:
		finger = clampf((event.position.x - CENTER) / REACH, -1.0, 1.0)
	elif event is InputEventMouseButton and event.pressed:
		finger = clampf((event.position.x - CENTER) / REACH, -1.0, 1.0)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		finger = clampf((event.position.x - CENTER) / REACH, -1.0, 1.0)

func _physics_process(_delta: float) -> void:
	if phase == "wait":
		return
	if phase != "playing":
		if Input.is_action_pressed(&"ui_accept"):
			if phase != "ready":
				prepare(level)
			else:
				phase = "playing"
			queue_redraw()
		return
	step(s, finger)
	if s.result != "":
		phase = "won" if s.result == "won" else "lost"
	queue_redraw()

static func step(a: Dictionary, control: float) -> void:
	if a.result != "":
		return
	var target := CENTER + REACH * clampf(control, -1.0, 1.0)
	a.x = move_toward(float(a.x), target, SPEED)
	a.tick += 1
	if int(a.tick) % PERIOD != 0:
		return
	var fruit: Vector2 = a.drops[a.caught]
	if absf(float(a.x) - fruit.x - fruit.y) > float(a.width):
		a.result = "dropped fruit"
		return
	a.caught += 1
	if int(a.caught) == COUNT:
		a.result = "won"

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("#182e32"))
	if s.is_empty():
		return
	draw_line(Vector2(0, 465), Vector2(960, 465), Color("#759b74"), 2.0)
	var x := float(s.x)
	var w := float(s.width)
	draw_rect(Rect2(x - w, 465, 2.0 * w, 24), Color("#b87443"))
	draw_line(Vector2(x - w, 465), Vector2(x + w, 465), Color("#ffe0a0"), 6.0)
	if int(s.caught) < COUNT:
		var fruit: Vector2 = s.drops[s.caught]
		var t := float(int(s.tick) % PERIOD) / PERIOD
		var pos := Vector2(fruit.x + fruit.y * t, 65.0 + 400.0 * t)
		draw_line(pos, pos + Vector2(fruit.y, 400.0) * 0.12, Color("#779b95"), 2.0)
		draw_circle(pos, 13.0, Color("#ff795c"))
		draw_line(pos + Vector2(0, -10), pos + Vector2(6, -20), Color("#b7ed83"), 4.0)
	var label := "Orchard   %d/6     Drag the basket     %d/%d     %s" % [level + 1, s.caught, COUNT, phase]
	if phase != "playing":
		label += "   Enter"
	draw_string(ThemeDB.fallback_font, Vector2(30, 33), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
