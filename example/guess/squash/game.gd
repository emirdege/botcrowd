extends Node2D

const COURT := Vector2(960, 540)
const TOP := 60.0
const BOTTOM := 480.0
const LEG := 42
const HITS := 7

var level: int = 0
var fault: bool = false
var phase: String = "wait"
var data: Dictionary = {}
var finger: float = 270.0

func _ready() -> void:
	scale = get_viewport_rect().size / COURT

func setup(index: int) -> void:
	level = index
	var radius := 78.0 - 6.0 * level
	if fault and level == 1:
		radius *= 0.5
	var slopes: Array[float] = []
	for i in HITS + 1:
		var direction := -1.0 if randf() < 0.5 else 1.0
		slopes.append(direction * randf_range(3.2, 5.8))
	finger = 270.0
	data = {
		"tick": 0, "hits": 0, "x": 120.0, "y": 270.0,
		"vy": slopes[0], "paddle": 270.0, "radius": radius,
		"slopes": slopes, "result": ""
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
		finger = event.position.y / scale.y
	elif event is InputEventScreenDrag:
		finger = event.position.y / scale.y
	elif event is InputEventMouseButton and event.pressed:
		finger = event.position.y / scale.y
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		finger = event.position.y / scale.y

static func reflect_y(y: float) -> float:
	var span := BOTTOM - TOP
	var offset := fposmod(y - TOP, span * 2.0)
	return TOP + span - absf(offset - span)

static func step(s: Dictionary, target: float) -> void:
	if s.result != "":
		return
	s.tick += 1
	s.paddle = clampf(target, TOP, BOTTOM)
	var beat := int(s.tick) % (LEG * 2)
	var travel := mini(beat, LEG * 2 - beat)
	s.x = 120.0 + 720.0 * float(travel) / LEG
	s.y += s.vy
	if s.y < TOP or s.y > BOTTOM:
		s.y = reflect_y(s.y)
		s.vy = -s.vy
	if beat == 0:
		if absf(s.paddle - s.y) > s.radius:
			s.result = "missed return"
			return
		s.hits += 1
		if s.hits == HITS:
			s.result = "won"
		else:
			s.vy = s.slopes[s.hits]

func _physics_process(_delta: float) -> void:
	if phase != "playing":
		return
	step(data, finger)
	if data.result != "":
		phase = "won" if data.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, COURT), Color("#10232c"))
	if data.is_empty():
		return
	draw_rect(Rect2(100, 60, 750, 420), Color("#194452"))
	draw_rect(Rect2(100, 60, 750, 420), Color("#79c4c2"), false, 3.0)
	draw_dashed_line(Vector2(480, 60), Vector2(480, 480), Color("#52878b"), 2.0)
	var y: float = data.paddle
	var r: float = data.radius
	draw_rect(Rect2(94, y - r, 16, r * 2.0), Color("#89f5cb"))
	draw_circle(Vector2(data.x, data.y), 10.0, Color("#ffcf62"))
	var direction := 1.0 if int(data.tick) % (LEG * 2) < LEG else -1.0
	var ball := Vector2(data.x, data.y)
	draw_line(ball, ball + Vector2(direction * 32.0, data.vy * 2.0), Color.WHITE, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(30, 34), "SQUASH   %d / %d     Drag vertically to return the ball" % [data.hits, HITS], HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
	if phase != "playing":
		draw_string(ThemeDB.fallback_font, Vector2(290, 520), "%s   |   Enter to continue" % phase, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
