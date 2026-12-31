extends Node2D

const CENTER := Vector2(480, 285)
const REACH := Vector2(400, 190)
const SPEED := 6.0
const RADIUS := 103.0
const PERIOD := 90
const DURATION := 630

var level := 0
var fault := false
var state := "wait"
var warning := 56
var offsets: Array[Vector2] = []
var live: Dictionary = {}
var finger := Vector2.ZERO
var touching := false

func prepare(index: int) -> void:
	level = index
	warning = 56 - 2 * level
	if fault and level == 1:
		warning = 27
	offsets.clear()
	for i in 7:
		offsets.append(Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(8.0, 23.0))
	finger = Vector2.ZERO
	touching = false
	live = {"at": CENTER, "mine": CENTER + offsets[0], "ticks": 0, "left": warning, "result": ""}
	state = "ready"
	queue_redraw()

func start() -> void:
	state = "playing"

func screen_point(control: Vector2) -> Vector2:
	var point := CENTER + control.clamp(Vector2(-1, -1), Vector2.ONE) * REACH
	return point * get_viewport_rect().size / Vector2(960, 540)

func read_point(point: Vector2) -> void:
	var local := point * Vector2(960, 540) / get_viewport_rect().size
	finger = ((local - CENTER) / REACH).clamp(Vector2(-1, -1), Vector2.ONE)

func _input(event: InputEvent) -> void:
	if state != "playing":
		return
	if event is InputEventScreenTouch:
		touching = event.pressed
		if touching:
			read_point(event.position)
	elif event is InputEventScreenDrag:
		touching = true
		read_point(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			touching = event.pressed
			if touching:
				read_point(event.position)
	elif event is InputEventMouseMotion:
		if touching:
			read_point(event.position)

func step(s: Dictionary, control: Vector2) -> void:
	if s.result != "":
		return
	var target := CENTER + control.clamp(Vector2(-1, -1), Vector2.ONE) * REACH
	var at: Vector2 = s.at
	s.at = at.move_toward(target, SPEED)
	s.ticks += 1
	if s.left > 0:
		s.left -= 1
		if s.left == 0:
			var now: Vector2 = s.at
			if now.distance_to(s.mine) < RADIUS:
				s.result = "caught in a blast"
				return
	if s.ticks >= DURATION:
		s.result = "won"
	elif int(s.ticks) % PERIOD == 0:
		var index := floori(float(s.ticks) / PERIOD)
		s.mine = s.at + offsets[index]
		s.left = warning

func _physics_process(_delta: float) -> void:
	if state != "playing":
		return
	var current: Vector2 = live.at
	var control := finger if touching else (current - CENTER) / REACH
	step(live, control)
	if live.result != "":
		state = "won" if live.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	if live.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, get_viewport_rect().size / Vector2(960, 540))
	draw_rect(Rect2(0, 0, 960, 540), Color("#151b30"))
	draw_string(ThemeDB.fallback_font, Vector2(24, 34), "BLAST PAD    %d / 6    Drag clear of the red circle" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_rect(Rect2(24, 51, 912.0 * float(live.ticks) / DURATION, 5), Color("#70e2c2"))
	draw_rect(Rect2(CENTER - REACH, REACH * 2.0), Color("#23364c"))
	for i in 9:
		var x := 80.0 + i * 100.0
		draw_line(Vector2(x, 95), Vector2(x, 475), Color("#344b62"), 1.0)
	for i in 5:
		var y := 95.0 + i * 95.0
		draw_line(Vector2(80, y), Vector2(880, y), Color("#344b62"), 1.0)
	if live.left > 0 or state == "lost":
		var mine: Vector2 = live.mine
		draw_circle(mine, RADIUS, Color(1.0, 0.2, 0.17, 0.23))
		draw_arc(mine, RADIUS, 0.0, TAU, 64, Color("#ff756b"), 3.0)
		var fuse := RADIUS * (1.0 - float(live.left) / warning)
		draw_circle(mine, maxf(2.0, fuse), Color(1.0, 0.35, 0.15, 0.42))
		draw_circle(mine, 6.0, Color("#ffdf84"))
	if touching:
		var target := CENTER + finger * REACH
		draw_line(live.at, target, Color("#86acbb"), 2.0)
		draw_arc(target, 9.0, 0.0, TAU, 20, Color.WHITE, 2.0)
	draw_circle(live.at, 12.0, Color("#64f1cc"))
	draw_circle(live.at, 4.0, Color.WHITE)
	if live.result != "":
		draw_string(ThemeDB.fallback_font, Vector2(360, 515), str(live.result), HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
