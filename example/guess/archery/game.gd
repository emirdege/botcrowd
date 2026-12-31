extends Node2D

const CENTER_X := 480.0
const REACH := 390.0
const SLEW := 8.0
const AIM_TICKS := 66
const FLIGHT_TICKS := 30
const PERIOD := AIM_TICKS + FLIGHT_TICKS
const SHOTS := 6

var level := 0
var fault := false
var state := "wait"
var radius := 72.0
var targets: Array[float] = []
var drifts: Array[float] = []
var live: Dictionary = {}
var touching := false
var finger := 0.0

func prepare(index: int) -> void:
	level = index
	radius = 72.0 - 5.0 * level
	if fault and level == 3:
		radius *= 0.5
	targets.clear()
	drifts.clear()
	var side := -1.0 if randf() < 0.5 else 1.0
	for i in SHOTS:
		targets.append(side * randf_range(115.0, 265.0))
		drifts.append(randf_range(-85.0, 85.0))
		side = -side
	finger = 0.0
	touching = false
	live = {"ticks": 0, "shot": 0, "phase": 0, "aim": 0.0, "arrow": 0.0, "target": targets[0], "drift": drifts[0], "result": ""}
	state = "ready"
	queue_redraw()

func start() -> void:
	state = "playing"

func screen_point(control: Vector2) -> Vector2:
	var point := Vector2(CENTER_X + REACH * clampf(control.x, -1.0, 1.0), 445)
	return point * get_viewport_rect().size / Vector2(960, 540)

func read_point(point: Vector2) -> void:
	var x := point.x * 960.0 / get_viewport_rect().size.x
	finger = clampf((x - CENTER_X) / REACH, -1.0, 1.0)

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
	s.ticks += 1
	s.phase += 1
	if s.phase <= AIM_TICKS:
		var wanted := clampf(control.x, -1.0, 1.0) * REACH
		s.aim = move_toward(float(s.aim), wanted, SLEW)
		s.arrow = s.aim
	else:
		var flight := float(s.phase - AIM_TICKS) / FLIGHT_TICKS
		s.arrow = float(s.aim) + float(s.drift) * flight * flight
	if s.phase < PERIOD:
		return
	if absf(float(s.arrow) - float(s.target)) > radius:
		s.result = "arrow missed"
		return
	s.shot += 1
	if s.shot >= SHOTS:
		s.result = "won"
		return
	s.phase = 0
	s.aim = 0.0
	s.arrow = 0.0
	s.target = targets[s.shot]
	s.drift = drifts[s.shot]

func _physics_process(_delta: float) -> void:
	if state != "playing":
		return
	var axis := finger if touching else float(live.aim) / REACH
	step(live, Vector2(axis, 0.0))
	if live.result != "":
		state = "won" if live.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	if live.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, get_viewport_rect().size / Vector2(960, 540))
	draw_rect(Rect2(0, 0, 960, 540), Color("#1c3040"))
	draw_string(ThemeDB.fallback_font, Vector2(22, 34), "ARCHERY    %d / 6    Drag to aim before the automatic shot" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 21)
	draw_rect(Rect2(22, 50, 916.0 * float(live.ticks) / (PERIOD * SHOTS), 5), Color("#eccd80"))
	var target := Vector2(CENTER_X + float(live.target), 139)
	draw_circle(target, radius, Color("#efe2ba"))
	draw_circle(target, radius * 0.68, Color("#e36d52"))
	draw_circle(target, radius * 0.33, Color("#ffd670"))
	var wind := float(live.drift)
	var start_wind := Vector2(CENTER_X, 247)
	var end_wind := start_wind + Vector2(wind, 0)
	draw_line(start_wind, end_wind, Color("#97d7f2"), 4.0)
	if absf(wind) > 3.0:
		var back := -signf(wind) * 10.0
		draw_line(end_wind, end_wind + Vector2(back, -7), Color("#97d7f2"), 3.0)
		draw_line(end_wind, end_wind + Vector2(back, 7), Color("#97d7f2"), 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(390, 277), "Wind drift  %+.0f px" % wind, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_line(Vector2(90, 445), Vector2(870, 445), Color("#8caaaf"), 4.0)
	var bow := Vector2(CENTER_X + float(live.aim), 445)
	draw_arc(bow, 25.0, PI, TAU, 24, Color("#ebbd72"), 5.0)
	draw_line(bow - Vector2(25, 0), bow + Vector2(25, 0), Color.WHITE, 2.0)
	var flight := clampf(float(live.phase - AIM_TICKS) / FLIGHT_TICKS, 0.0, 1.0)
	var arrow := Vector2(CENTER_X + float(live.arrow), lerpf(430.0, 139.0, flight))
	draw_line(arrow, arrow + Vector2(0, 21), Color.WHITE, 3.0)
	draw_line(arrow, arrow + Vector2(-5, 7), Color.WHITE, 2.0)
	draw_line(arrow, arrow + Vector2(5, 7), Color.WHITE, 2.0)
	if live.phase < AIM_TICKS:
		var guide := Vector2(bow.x + wind, 139)
		draw_arc(guide, 7.0, 0.0, TAU, 20, Color("#67ffcf"), 3.0)
		var remaining := 1.0 - float(live.phase) / AIM_TICKS
		draw_rect(Rect2(90, 478, 780.0 * remaining, 8), Color("#67ffcf"))
	draw_string(ThemeDB.fallback_font, Vector2(24, 522), "Hits  %d / %d    %s" % [live.shot, SHOTS, live.result], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
